-- Clean Quest Log: the rewards block pinned at the page's foot (the pinned-rewards round, 14 Dec 2026,
-- ../CQL-session-prompts/35-rewards-pin; always pinned since 17 Dec 2026): the text above scrolls, the rewards stay in
-- view. The block is PageRewards.lua's own parts, laid out in a frame of their own under the scroll area, which
-- shortens by it (ctx.pinH). It stands on the frame plate (PagePlate.lua: the dividers
-- round, 15 Dec 2026, "Plate"), its writing light; the join: the scroll area's fade, the plate's gold edge. At most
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
local max, floor = math.max, math.floor

----------------------------------------
-- The pinned frame: the heading and its rule, the compact strip's divider, its own pools (on the plate: the writing
-- light, the rule old gold, the divider gold; soft rules, PageInk.lua)
----------------------------------------
local function pinFrame()
	local f = F.rwPin
	if f then
		return f
	end
	-- a still clip at the block's place: Swap's slide moves the block inside it, as the text slides in its scroll area.
	-- Over the text (the page + 2), on a cold open and after any reopen alike (raise, kept by ns.SetTreeLevel; the
	-- user's pick, 15 Dec 2026: the layer a cold open always had)
	local clip = CreateFrame("Frame", nil, F.page)
	clip:SetClipsChildren(true)
	clip.raise = 3
	clip:SetFrameLevel(F.page:GetFrameLevel() + clip.raise)
	f = CreateFrame("Frame", nil, clip)
	F.rwPin = f
	f.clip = clip
	ns.LevelNew(f)
	f.rule, f.div = K.SoftRule(f, C.rwPlateRule, C.rwPlateRule[4]), K.SoftRule(f, C.rwPlateDiv, C.rwPlateDiv[4], true)
	f.head = ns.Text(f, ns.PageText.head.size, C.rwPlateText, nil, "OVERLAY") -- with the game's dark shadow
	f.head:SetText("Rewards")
	f.B = { caps = {}, slots = {}, medals = {}, groups = {}, rwIcons = {} }
	f:Hide()
	return f
end

----------------------------------------
-- Placing
----------------------------------------
-- The compact strip's columns (Logic.RwStrip): its labels measured, as each side is at least as wide as its own.
local function stripPlan(p, choices, rewards)
	local function wide(items, text)
		if #items == 0 then
			return 0
		end
		local fs = K.Next(p, "caps")
		p.used.caps = p.used.caps - 1 -- only measured: whatever is placed takes it again
		fs:SetText(text)
		return fs:GetStringWidth() / L.k
	end
	return Logic.RwStrip(#choices, #rewards, wide(choices, K.RwChoose(p, choices)), wide(rewards, "Also"), p.W, RW)
end

-- How far the heading's line reaches down (units): with the medallions on it, also their own line or a reputation count's
-- badge hanging under them, so the rule clears it (the user, 15 Dec 2026: the rule ran through the badge).
local function lineDepth(list, inline)
	local lh, d = ns.PageText.head.lh, RW.medal.d
	if not inline then
		return lh
	end
	local rowH, hang = max(lh, d), RW.medal.out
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
	f.head:SetPoint("LEFT", f, "TOPLEFT", U(p.x0), -U(p.y + rowH / 2 + (inline and RW.medal.down or 0)))
	f.head:Show()
	local h = rowH
	if rule then
		h = lineDepth(list, inline) + PN.rule
		f.rule:Place(f, p.x0, p.y + h, p.W, R.line)
		h = h + R.line
	else
		f.rule:Hide()
	end
	if inline then
		K.LayMedals(p, list, p.y + (rowH - d) / 2, p.W - f.head:GetStringWidth() / L.k)
	elseif #list > 0 then
		h = h + PN.drop + (rule and RW.medal.out or 0) -- clear of the rule by their own line
		h = h + K.LayMedals(p, list, p.y + h)
	end
	return h
end

-- The compact strip: the choices' icons under their label, a line, the ones you always get under "Also", each side in as
-- many columns as Logic.RwStrip gave it.
local function placeStrip(p, f, choices, rewards, plan)
	local SP = RW.strip
	local step, y = SP.icon + SP.gap, p.y + RW.label.h + SP.label
	local function side(x, items, cols, text)
		K.RwLabel(p, x, p.y, text)
		for i, it in ipairs(items) do
			local b = K.Next(p, "rwIcons")
			K.RwFill(b, it, true)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", f, "TOPLEFT", U(x + (i - 1) % cols * step), -U(y + floor((i - 1) / cols) * step))
			b:Show()
		end
	end
	local x = p.x0
	if #choices > 0 then
		side(x, choices, plan.a, K.RwChoose(p, choices))
		x = x + plan.x
	end
	if #rewards > 0 then
		side(x, rewards, plan.b, "Also")
	end
	if #choices > 0 and #rewards > 0 then
		f.div:Place(f, x - SP.side - SP.line, p.y, plan.h, SP.line)
	end
end

local function placeItems(p, choices, rewards)
	local y = p.y
	if #choices > 0 then
		y = y + K.RwGroup(p, y, choices)
		if #rewards > 0 then
			y = y + RW.also
			y = y + K.RwAlso(p, y) + RW.label.mb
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
		K.HidePlate(F.rwPin)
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
	local p = { B = f.B, content = f, W = L.ps.contentW, x0 = L.ps.padL, used = {}, q = ctx.q, e = ctx.e, lite = true }
	local list = (s.xp > 0 or s.money > 0 or #s.rep > 0) and K.MedalList(p, s) or {}
	local widths, need = {}, f.head:GetStringWidth() / L.k
	for i, e in ipairs(list) do
		widths[i] = e.w
		need = need + RW.medal.gx + e.w
	end
	local inline = #list > 0 and need <= p.W
	local hasItems = #choices + #rewards > 0
	local R = L.rules
	local function rowsH() -- the medallions on rows of their own
		return Logic.RwWrapH(widths, p.W - RW.medal.left, RW.medal.gx, RW.medal.d, RW.medal.gy)
	end
	local function headH(rule)
		local h = inline and max(ns.PageText.head.lh, RW.medal.d) or ns.PageText.head.lh
		if rule then
			h = lineDepth(list, inline) + PN.rule + R.line
		end
		if not inline and #list > 0 then
			h = h + PN.drop + (rule and RW.medal.out or 0) + rowsH()
		end
		return h
	end
	local edges = PN.top + PN.foot
	local gap = PN.loot
	local heights = { full = edges + headH(hasItems) + (hasItems and gap + K.RwItemsH(choices, rewards) or 0) }
	local plan
	if hasItems then
		plan = stripPlan(p, choices, rewards)
		heights.compact = plan and edges + headH(true) + gap + plan.h
		heights.medals = #list > 0 and (edges + rowsH()) or nil
	end
	local room = L.page.y + L.page.h - K.ViewY()
	local kind = Logic.RwPinPick(heights, Logic.RwPinMax(room, PN.share, PN.keep))
	if not kind then
		f:Hide()
		K.HidePlate(f)
		return nil
	end
	local h = heights[kind]
	f.at = { L.ps.x, L.page.y + L.page.h - h, L.ps.w, h }
	placePin(f)
	K.ShowPlate(f, h)
	p.y = PN.top
	local items = kind ~= "medals" and hasItems
	f.div:Hide()
	if kind == "medals" then
		f.head:Hide()
		f.rule:Hide()
		K.LayMedals(p, list, p.y)
	else
		p.y = p.y + placeHead(p, f, list, inline, items)
	end
	if items then
		p.y = p.y + gap
		if kind == "compact" then
			placeStrip(p, f, choices, rewards, plan)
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
