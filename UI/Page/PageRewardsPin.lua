-- Clean Quest Log: the rewards block pinned at the page's foot (the pinned-rewards round, 14 Dec 2026,
-- ../CQL-session-prompts/35-rewards-pin; db.mapRwPin "pin", the default): the text above scrolls, the rewards stay in
-- view. The block is PageRewards.lua's own parts, laid out in a frame of their own under the scroll area, which
-- shortens by it (ctx.pinH, as Blizzard's pinned block). The join: the scroll area's fade, then an engraved groove (the
-- dividers round, 15 Dec 2026: "Engraved, weight 2"; soft, as every divider on the page, the same day). At most
-- L.rw.pin.share of the room, never leaving the text less than `keep`; too tall, it steps down (Logic.RwPinPick): the
-- full block, a compact strip (icons, names in their tooltips), the medallions alone (the items at the text's end),
-- else the whole block in the flow. "Rewards" sits beside the medallions when they fit on its line; with the
-- medallions alone it stays with the items in the flow (one heading, not two).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.PageKit
local U = ns.U

local RW, PN = L.rw, L.rw.pin
local max = math.max

----------------------------------------
-- The pinned frame: the join's groove, the heading and its rule, the compact strip's divider, its own pools
----------------------------------------
-- The join: a dark line pressed into the parchment with a lighter lip under it (`gw`, `lip` units), each a soft rule
-- (PageInk.lua: full at its middle, clear at its ends).
local function groove(f)
	local j = CreateFrame("Frame", nil, f)
	j.lines = {
		{ y = 0, h = PN.gw, rule = K.SoftRule(j, C.rwGroove, C.rwGroove[4]) },
		{ y = PN.gw, h = PN.lip, rule = K.SoftRule(j, C.rwLip, C.rwLip[4]) },
	}
	return j
end

local function placeGroove(j, w)
	j:SetSize(U(w), U(PN.gw + PN.lip))
	for _, ln in ipairs(j.lines) do
		ln.rule:Place(j, 0, ln.y, w, ln.h)
	end
end

local function hairline(f, vert)
	return K.SoftRule(f, C.rule, L.rules.alpha, vert)
end

local function pinFrame()
	local f = F.rwPin
	if f then
		return f
	end
	-- a still clip at the block's place: Swap's slide moves the block inside it, as the text slides in its scroll area
	local clip = CreateFrame("Frame", nil, F.page)
	clip:SetClipsChildren(true)
	clip:SetFrameLevel(F.pageContent:GetFrameLevel() + 1)
	f = CreateFrame("Frame", nil, clip)
	F.rwPin = f
	f.clip = clip
	f:SetFrameLevel(clip:GetFrameLevel())
	f.join, f.rule, f.div = groove(f), hairline(f), hairline(f, true)
	f.head = ns.Text(f, ns.PageText.head.size, C.ink, nil, "OVERLAY", false)
	f.head:SetText("Rewards")
	f.B = { caps = {}, inks = {}, medals = {}, hollows = {}, rwIcons = {} }
	f:Hide()
	return f
end

-- The compact strip's icon: the item's icon with its quality ring (red when it can't be used), its count, its tooltip.
function K.MAKE.rwIcons(content)
	local b = CreateFrame("Button", nil, content)
	b:SetSize(U(PN.icon), U(PN.icon))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
	b.border:SetAllPoints(b)
	b.count = ns.Text(b, L.type.small, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -U(RW.countR), U(RW.countB))
	b:SetScript("OnEnter", K.ItemTip)
	b:SetScript("OnLeave", K.HideTip)
	b:SetScript("OnHide", K.ShutTip)
	return b
end

local function fillIcon(b, it)
	b.item = it
	b.icon:SetTexture(it.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
	if it.usable == false then
		b.icon:SetVertexColor(C.rwCantUse[1], C.rwCantUse[2], C.rwCantUse[3])
	else
		b.icon:SetVertexColor(1, 1, 1)
	end
	local q = it.quality
	local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if qc and q >= 2 then
		b.border:SetVertexColor(qc.r, qc.g, qc.b)
		b.border:Show()
	else
		b.border:Hide()
	end
	b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
	K.Retip(b)
end

----------------------------------------
-- Heights (units), before anything is placed
----------------------------------------
local function itemsH(choices, rewards)
	local h = 0
	if #choices > 0 then
		local H = RW.hollow
		h = H.top + RW.cap + RW.capMb + H.bottom
		h = h + math.ceil(#choices / 2) * RW.icon + (math.ceil(#choices / 2) - 1) * RW.gy
		if #rewards > 0 then
			h = h + RW.also + RW.cap + RW.capMb
		end
	end
	if #rewards > 0 then
		local cols = #rewards == 1 and 1 or 2
		local rows = math.ceil(#rewards / cols)
		h = h + rows * RW.icon + (rows - 1) * RW.gy
	end
	return h
end

-- The compact strip's boxes: the choices' icons, a divider, the fixed items' icons (widths, units).
local function stripWidths(choices, rewards)
	local w = {}
	for _ = 1, #choices do
		w[#w + 1] = PN.icon
	end
	if #choices > 0 and #rewards > 0 then
		w[#w + 1] = L.rules.line
	end
	for _ = 1, #rewards do
		w[#w + 1] = PN.icon
	end
	return w
end

----------------------------------------
-- Placing
----------------------------------------
-- How far the heading's line reaches down (units): with the medallions on it, also a reputation count's badge hanging
-- under them, so the rule clears it (the user, 15 Dec 2026: the rule ran through the badge).
local function lineDepth(list, inline)
	local lh, d = ns.PageText.head.lh, RW.medal.d
	if not inline then
		return lh
	end
	local rowH, hang = max(lh, d), 0
	for _, e in ipairs(list) do
		if e.m.badge:IsShown() then
			hang = RW.medal.badge / 2 - RW.medal.by
		end
	end
	return max(rowH, (rowH + d) / 2 + hang)
end

-- The heading's line: "Rewards", the medallions right-aligned on it when `inline`, else under it; the rule under the
-- line when something follows. Returns the height.
local function placeHead(p, f, list, inline, rule)
	local R, d = L.rules, RW.medal.d
	local lh = ns.PageText.head.lh
	local rowH = inline and max(lh, d) or lh
	f.head:ClearAllPoints()
	f.head:SetPoint("LEFT", f, "TOPLEFT", U(p.x0), -U(p.y + rowH / 2))
	f.head:Show()
	local h = rowH
	if rule then
		h = lineDepth(list, inline) + R.head.gap
		f.rule:Place(f, p.x0, p.y + h, p.W, R.line)
		h = h + R.line
	else
		f.rule:Hide()
	end
	if inline then
		local w = -RW.medal.gx
		for _, e in ipairs(list) do
			w = w + e.w + RW.medal.gx
		end
		K.LayMedals(p, list, p.x0 + p.W - w, p.y + (rowH - d) / 2, w + 1)
	elseif #list > 0 then
		h = h + L.block.heading.mb
		h = h + K.LayMedals(p, list, p.x0, p.y + h, p.W)
	end
	return h
end

local function placeStrip(p, f, choices, rewards)
	local tail = #choices > 0 and #rewards > 0 and ("Also " .. #rewards) or nil
	local h = K.RwCap(p, p.x0, p.y, #choices > 0 and "Choose one" or "Also", #choices > 0 and #choices or nil, tail)
	h = h + PN.capGap
	local x, row = 0, 0
	local function put(w)
		if x > 0 and x + w > p.W then
			x, row = 0, row + 1
		end
		local left, top = p.x0 + x, p.y + h + row * (PN.icon + PN.gap)
		x = x + w + PN.gap
		return left, top
	end
	f.div:Hide()
	for i, it in ipairs(choices) do
		local b = K.Next(p, "rwIcons")
		fillIcon(b, it)
		local left, top = put(PN.icon)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", U(left), -U(top))
		b:Show()
		if i == #choices and #rewards > 0 then
			left, top = put(L.rules.line)
			f.div:Place(f, left, top, PN.icon, L.rules.line)
		end
	end
	for _, it in ipairs(rewards) do
		local b = K.Next(p, "rwIcons")
		fillIcon(b, it)
		local left, top = put(PN.icon)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", U(left), -U(top))
		b:Show()
	end
end

local function placeItems(p, choices, rewards)
	local y = p.y
	if #choices > 0 then
		y = y + K.RwHollow(p, y, choices)
		if #rewards > 0 then
			y = y + RW.also
			y = y + K.RwAlso(p, y) + RW.capMb
		end
	end
	if #rewards > 0 then
		K.RwFixed(p, y, rewards)
	end
end

----------------------------------------
-- The pin
----------------------------------------
-- Before a render: the pinned block hidden (K.PinRewards shows it again).
function K.HidePin()
	if F.rwPin then
		F.rwPin:Hide()
	end
end

-- The block where it rests (f.at), its clip and itself sunk `sink` units right and down while the page is pressed,
-- the block slid `dx` more with the page's text.
local function placePin(f)
	local a, d = f.at, f.sink or 0
	ns.Place(f.clip, ns.frame, a[1] + d, a[2] + d, a[3], a[4])
	ns.Place(f, ns.frame, a[1] + d + (f.dx or 0), a[2] + d, a[3], a[4])
end

-- Swap's motion slides the page's text x units (SwapMotion.lua): the pinned block goes with it, as one page.
function ns.ShiftPin(x)
	local f = F.rwPin
	f = f and f.at and f
	if f then
		f.dx = x
		placePin(f)
	end
end

-- The page pressed (SwapPress.lua): the block sinks d units right and down with the text (0: back up).
function ns.SinkPin(d)
	local f = F.rwPin
	f = f and f.at and f
	if f then
		f.sink = d
		placePin(f)
	end
end

-- Pins the block for the render's ctx (s: xp, money, rep; choices, rewards: the items) if a step fits, and sets
-- ctx.pinH; returns "full", "compact" or "medals" (the items left for the flow), or nil (all of it for the flow).
function K.PinRewards(ctx, s, choices, rewards)
	local f = pinFrame()
	local p = { B = f.B, content = f, W = L.ps.contentW, x0 = L.ps.padL, used = {}, q = ctx.q, e = ctx.e }
	local list = (s.xp > 0 or s.money > 0 or #s.rep > 0) and K.MedalList(p, s) or {}
	local widths, need = {}, f.head:GetStringWidth() / L.k
	for i, e in ipairs(list) do
		widths[i] = e.w
		need = need + RW.medal.gx + e.w
	end
	local inline = #list > 0 and need <= p.W
	local hasItems = #choices + #rewards > 0
	local R = L.rules
	local function headH(rule)
		local h = inline and max(ns.PageText.head.lh, RW.medal.d) or ns.PageText.head.lh
		if rule then
			h = lineDepth(list, inline) + R.head.gap + R.line
		end
		if not inline and #list > 0 then
			h = h + L.block.heading.mb + Logic.RwWrapH(widths, p.W, RW.medal.gx, RW.medal.d, RW.medal.gy)
		end
		return h
	end
	local edges = PN.top + PN.foot
	local gap = L.block.heading.mb
	local heights = { full = edges + headH(hasItems) + (hasItems and gap + itemsH(choices, rewards) or 0) }
	if hasItems then
		local stripH = RW.cap + PN.capGap + Logic.RwWrapH(stripWidths(choices, rewards), p.W, PN.gap, PN.icon, PN.gap)
		heights.compact = edges + headH(true) + gap + stripH
		heights.medals = #list > 0 and (edges + Logic.RwWrapH(widths, p.W, RW.medal.gx, RW.medal.d, RW.medal.gy)) or nil
	end
	local room = L.page.y + L.page.h - L.ps.y
	local kind = Logic.RwPinPick(heights, Logic.RwPinMax(room, PN.share, PN.keep))
	if not kind then
		f:Hide()
		return nil
	end
	local h = heights[kind]
	f.at = { L.ps.x, L.page.y + L.page.h - h, L.ps.w, h }
	placePin(f)
	f.join:ClearAllPoints()
	f.join:SetPoint("TOPLEFT", f, "TOPLEFT", U(PN.gx), 0)
	placeGroove(f.join, L.ps.w - 2 * PN.gx)
	p.y = PN.top
	local items = kind ~= "medals" and hasItems
	f.div:Hide()
	if kind == "medals" then
		f.head:Hide()
		f.rule:Hide()
		K.LayMedals(p, list, p.x0, p.y, p.W)
	else
		p.y = p.y + placeHead(p, f, list, inline, items)
	end
	if items then
		p.y = p.y + gap
		if kind == "compact" then
			placeStrip(p, f, choices, rewards)
		else
			placeItems(p, choices, rewards)
		end
	end
	K.EndPools(p)
	f.kind = kind
	f:Show()
	ctx.pinH = h
	return kind
end
