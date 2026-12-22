-- Clean Quest Log: the page's rewards. The rewards round's block (14 Dec 2026, ../CQL-session-prompts/33-rewards round
-- 3b): XP, money and one reputation medallion in a row under the heading, the choices as ink rows in a soft hollow, the
-- fixed items as ink rows under it (before it, Blizzard's plates in one column). Also the money text.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local floor, max = math.floor, math.max
local K = ns.PageKit

local XP_ICON = "Interface\\Icons\\XP_Icon"

local U = ns.U

-- Money with coin icons: C_CurrencyInfo.GetCoinTextureString (this client), else GetMoneyString, else the old global;
-- plain "1g 2s 3c" when none.
local function moneyText(copper)
	local cur = rawget(_G, "C_CurrencyInfo")
	local fns = { cur and cur.GetCoinTextureString, rawget(_G, "GetMoneyString"), rawget(_G, "GetCoinTextureString") }
	for i = 1, 3 do
		local fn = fns[i]
		if type(fn) == "function" then
			local ok, text = pcall(fn, copper)
			if ok and type(text) == "string" and text ~= "" then
				return text
			end
		end
	end
	local g, sv, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then
		out[#out + 1] = g .. "g"
	end
	if sv > 0 then
		out[#out + 1] = sv .. "s"
	end
	if c > 0 or #out == 0 then
		out[#out + 1] = c .. "c"
	end
	return table.concat(out, " ")
end
ns.MoneyText = moneyText

----------------------------------------
-- The rewards round's block: one reputation medallion, its count and tooltip; ink rows; the soft hollow
----------------------------------------
local RW = L.rw
local MEDIA = "Interface\\AddOns\\CleanQuestLog\\Media\\"
local COIN = { "Interface\\Icons\\INV_Misc_Coin_01", "Interface\\Icons\\INV_Misc_Coin_03", "Interface\\Icons\\INV_Misc_Coin_05" }
local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01" -- the handshake

local function signed(n)
	return (n > 0 and "+" or "-") .. Logic.Fmt(math.abs(n))
end

-- True when the tooltip has lines (a call can return without error and fill nothing while the item loads).
local function filled() return not GameTooltip.NumLines or GameTooltip:NumLines() > 0 end

-- The game's tooltip on an item (as the reward cells show it): the quest log's, else the item's, else its name.
local function itemTip(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = false
	if GameTooltip.SetQuestLogItem and it.kind and it.index then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, ns.S.sel) and filled()
	end
	if not ok and it.itemID and GameTooltip.SetItemByID then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT") -- afresh: after an empty fill this client ignores what follows
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID) and filled()
	end
	if not ok and it.name then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
		GameTooltip:SetText(it.name, qc and qc.r or 1, qc and qc.g or 1, qc and qc.b or 1)
		ok = true
	end
	GameTooltip:SetShown(ok)
end

-- The reputation medallion's tooltip: every faction the quest moves, gains green, losses red.
local function repTip(self)
	local list = self.rep
	if not list or #list == 0 then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
	GameTooltip:AddLine(rawget(_G, "REPUTATION") or "Reputation", 1, 1, 1)
	for _, r in ipairs(list) do
		local c = r.amount > 0 and C.itemName[2] or C.repLoss
		GameTooltip:AddDoubleLine(r.name or "", signed(r.amount), 1, 1, 1, c[1], c[2], c[3])
	end
	GameTooltip:Show()
end

local function hideTip() GameTooltip:Hide() end

-- A pooled part hidden while its tooltip is open: the tooltip goes with it.
local function shutTip(self)
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

-- A pooled part refilled while its tooltip is open: the tooltip is redrawn for what it shows now (or shut).
local function retip(f)
	if GameTooltip:IsOwned(f) then
		GameTooltip:Hide()
		local fn = f:GetScript("OnEnter")
		if fn then
			fn(f)
		end
	end
end

-- A medallion: Codex's ring (Media/MedalRing) round a circled icon, the figure beside it; on reputation's, past one
-- faction, the count white and outlined on Codex's dark disc (Media/CountBadge).
function K.MAKE.medals(content)
	local m = CreateFrame("Frame", nil, content)
	m:SetSize(U(RW.medal.d), U(RW.medal.d))
	m.icon = m:CreateTexture(nil, "ARTWORK")
	m.icon:SetPoint("TOPLEFT", m, "TOPLEFT", U(RW.medal.inset), -U(RW.medal.inset))
	m.icon:SetSize(U(RW.medal.d - 2 * RW.medal.inset), U(RW.medal.d - 2 * RW.medal.inset))
	if m.CreateMaskTexture then
		local mask = m:CreateMaskTexture()
		mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(m.icon)
		m.icon:AddMaskTexture(mask)
	end
	m.ring = m:CreateTexture(nil, "OVERLAY")
	m.ring:SetTexture(MEDIA .. "MedalRing")
	ns.PaintLine(m.ring)
	m.ring:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
	m.ring:SetSize(U(RW.medal.d), U(RW.medal.d))
	m.text = ns.Text(m, RW.medal.fig, C.ink, nil, "OVERLAY", false)
	m.text:SetPoint("LEFT", m.ring, "RIGHT", U(RW.medal.gap), 0)
	m.badge = m:CreateTexture(nil, "OVERLAY", nil, 2)
	m.badge:SetTexture(MEDIA .. "CountBadge")
	m.badge:SetSize(U(RW.medal.badge), U(RW.medal.badge))
	m.badge:SetPoint("CENTER", m.ring, "BOTTOMRIGHT", -U(RW.medal.bx), U(RW.medal.by))
	m.count = ns.Text(m, L.type.small, C.rwBadge, nil, "OVERLAY", false)
	m.count:SetFont(ns.FRIZ, L.type.small * L.k, "OUTLINE")
	m.count:SetDrawLayer("OVERLAY", 3)
	m.count:SetJustifyH("CENTER")
	m.count:SetPoint("CENTER", m.badge, "CENTER", 0, 0)
	m:SetScript("OnEnter", repTip)
	m:SetScript("OnLeave", hideTip)
	m:SetScript("OnHide", shutTip)
	ns.ArmRightBack(m) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return m
end

-- An ink row: the icon with its quality ring (and red when the character can't use it) and the name in quality ink.
function K.MAKE.inks(content)
	local b = CreateFrame("Button", nil, content)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(U(RW.icon), U(RW.icon))
	b.icon:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
	b.border:SetAllPoints(b.icon)
	b.name = ns.Text(b, RW.two, C.ink, nil, "OVERLAY", false)
	b.name:SetWordWrap(true)
	if b.name.SetMaxLines then
		b.name:SetMaxLines(2)
	end
	b.name:SetPoint("LEFT", b.icon, "RIGHT", U(RW.nameL), 0)
	b.count = ns.Text(b, L.type.small, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", -U(RW.countR), U(RW.countB))
	b:SetScript("OnEnter", itemTip)
	b:SetScript("OnLeave", hideTip)
	b:SetScript("OnHide", shutTip)
	b:SetScript("OnClick", ns.ItemClick) -- Shift links, Ctrl tries on; a plain click does nothing
	ns.ArmRightBack(b)
	return b
end

function K.MAKE.caps(content)
	return ns.Text(content, L.type.tag, C.rwCap, nil, "OVERLAY", false)
end

-- The soft hollow: nine pieces of Media/RewardHollow (32 px corners of 128).
function K.MAKE.hollows(content)
	local h = CreateFrame("Frame", nil, content)
	h.parts = {}
	local cut = { 0, 32 / 128, 96 / 128, 1 }
	for row = 1, 3 do
		for col = 1, 3 do
			local t = h:CreateTexture(nil, "BACKGROUND", nil, 1)
			t:SetTexture(MEDIA .. "RewardHollow")
			t:SetTexCoord(cut[col], cut[col + 1], cut[row], cut[row + 1])
			h.parts[#h.parts + 1] = t
		end
	end
	return h
end

-- Lays the hollow's nine pieces over x, top, w, h (units, the hollow's own edge), its blur spilling past it.
local function placeHollow(ctx, hol, x, top, w, h)
	local s, c = RW.hollow.spill, RW.hollow.corner
	local W, H = w + 2 * s, h + 2 * s
	local xs, ws = { 0, c, W - c }, { c, W - 2 * c, c }
	local ys, hs = { 0, c, H - c }, { c, H - 2 * c, c }
	hol:ClearAllPoints()
	hol:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x - s), -U(top - s))
	hol:SetSize(U(W), U(H))
	for row = 1, 3 do
		for col = 1, 3 do
			local t = hol.parts[(row - 1) * 3 + col]
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", hol, "TOPLEFT", U(xs[col]), -U(ys[row]))
			t:SetSize(U(ws[col]), U(hs[row]))
		end
	end
	hol:Show()
end

-- Ink rows from x, top: `cols` columns across w. Returns the height.
local function inkRows(ctx, x, top, w, items, cols)
	local cw = cols == 1 and w or (w - RW.gx) / cols
	local size = cols == 1 and RW.one or RW.two
	local rowH = RW.icon
	for n, it in ipairs(items) do
		local b = K.Next(ctx, "inks")
		local col, row = (n - 1) % cols, floor((n - 1) / cols)
		b:SetSize(U(cw), U(rowH))
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x + col * (cw + RW.gx)), -U(top + row * (rowH + RW.gy)))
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
		ns.SetFontSize(b.name, size)
		local qi = ctx.lite and C.qualityLite or C.qualityInk -- on the plate (PagePlate.lua), the game's bright colours
		K.Ink(b.name, ctx.lite, qi[q or 1] or qi[1])
		b.name:SetWidth(U(cw - RW.icon - RW.nameL))
		b.name:SetText(it.name or "")
		b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
		b:Show()
		retip(b)
	end
	local rows = math.ceil(#items / cols)
	return rows * rowH + (rows - 1) * RW.gy
end

-- The small-caps label, "CHOOSE ONE · 1 of N" (the 1 of N softer; no n: the words alone), then " · " and `more` (the
-- compact strip's "ALSO 2"); returns its height.
local function capLabel(ctx, x, top, text, n, more, on)
	local fs = K.Ink(K.Next(ctx, "caps"), ctx.lite, ctx.lite and C.rwPlateCap or C.rwCap) -- on the plate, gold
	fs:SetParent(on or ctx.content) -- on the hollow inside it, above its shading
	local tail = n and (" |cff" .. K.Hex(ctx.lite and C.rwPlateSoft or C.rwCapSoft) .. "\194\183 1 of " .. n .. "|r") or ""
	fs:SetText(string.upper(text) .. tail .. (more and ("  \194\183  " .. string.upper(more)) or ""))
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x), -U(top + (RW.cap - L.type.tag) / 2))
	fs:Show()
	return RW.cap
end

-- The medallions: XP, money, then one for reputation however many factions (the biggest gain shown, the count on its
-- badge, every faction in its tooltip). Each from the pool, filled, not yet placed: { m, w } with w its width (units).
local function medalList(ctx, s)
	local list = {}
	local function add(icon, text, rep)
		local m = K.Next(ctx, "medals")
		m.icon:SetTexture(icon)
		K.Ink(m.text, ctx.lite, ctx.lite and C.rwPlateText or C.ink):SetText(text)
		m.rep = rep
		m:EnableMouse(rep ~= nil)
		local n = rep and #rep or 0
		m.badge:SetShown(n > 1)
		m.count:SetText(n > 1 and tostring(n) or "")
		m.count:SetPoint("CENTER", m.badge, "CENTER", U(RW.medal.nx[n] or 0), U(RW.medal.ny)) -- the digit's ink centred
		m.count:SetShown(n > 1)
		local w = RW.medal.d + RW.medal.gap + m.text:GetStringWidth() / L.k
		m:SetHitRectInsets(0, -U(w - RW.medal.d), 0, -U(n > 1 and RW.medal.badge / 2 - RW.medal.by or 0))
		retip(m)
		list[#list + 1] = { m = m, w = w }
	end
	if s.xp > 0 then
		add(XP_ICON, Logic.Fmt(s.xp))
	end
	if s.money > 0 then
		add(s.money >= 10000 and COIN[1] or s.money >= 100 and COIN[2] or COIN[3], moneyText(s.money))
	end
	if #s.rep > 0 then
		local best = s.rep[1].amount
		for _, r in ipairs(s.rep) do
			best = max(best, r.amount)
		end
		add(REP_ICON, signed(best), s.rep)
	end
	return list
end
K.MedalList = medalList

-- Lays medallions out from x (units), wrapping at x + w: returns the height.
local function layMedals(ctx, list, x0, top, w)
	local x, y = 0, 0
	for _, e in ipairs(list) do
		if x > 0 and x + e.w > w then
			x, y = 0, y + RW.medal.d + RW.medal.gy
		end
		e.m:ClearAllPoints()
		e.m:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x0 + x), -U(top + y))
		e.m:Show()
		x = x + e.w + RW.medal.gx
	end
	return y + RW.medal.d
end
K.LayMedals = layMedals

-- The medallion row under the heading.
local function medalRow(ctx, top, s)
	return layMedals(ctx, medalList(ctx, s), ctx.x0, top, ctx.W)
end

-- The choices: the hollow flush with the heading, the label and two columns of ink rows inside.
local function hollowBlock(ctx, top, items)
	local H, place = RW.hollow, ctx.lite and K.PlaceWell or placeHollow -- on the plate, a gold-edged well (PagePlate.lua)
	local pad = ctx.lite and RW.pin.well or H -- its own room above and below inside it
	local x, w = ctx.x0 + H.side, ctx.W - 2 * H.side
	local hol, some = K.Next(ctx, ctx.lite and "wells" or "hollows"), ctx.e.some
	local h = pad.top + capLabel(ctx, x, top + pad.top, some or "Choose one", not some and #items, nil, hol) + RW.capMb
	h = h + inkRows(ctx, x, top + h, w, items, 2) + pad.bottom
	place(ctx, hol, ctx.x0, top, ctx.W, h)
	return h
end

local function alsoLabel(ctx, top)
	return capLabel(ctx, ctx.x0, top, "Also")
end

local function fixedRows(ctx, top, items)
	return inkRows(ctx, ctx.x0, top, ctx.W, items, #items == 1 and 1 or 2)
end

-- False for a header-only faction ("Alliance" shares every capital): TrayLists.lua's K.RealFaction (kits stay apart).
local function realFaction(id)
	local R = rawget(_G, "C_Reputation")
	if type(R) ~= "table" or type(R.GetFactionDataByID) ~= "function" then
		return true
	end
	local ok, d = pcall(R.GetFactionDataByID, id)
	return not (ok and d and d.isHeader and not d.isHeaderWithRep)
end

-- Shared with the pinned block (UI/Page/PageRewardsPin.lua), which lays the same parts out in its own frame.
K.RwHollow, K.RwAlso, K.RwFixed, K.RwCap, K.ItemTip, K.HideTip, K.Retip, K.ShutTip = hollowBlock, alsoLabel, fixedRows,
	capLabel, itemTip, hideTip, retip, shutTip

-- The block: pinned at the page's foot (always since 17 Dec 2026; K.PinRewards says what it pinned), else (a block that
-- fits no step, or the items the pin left out) in the page's flow under a Rewards heading.
function K.AddRewards(ctx)
	local q, e = ctx.q, ctx.e
	local choices, rewards = e.choices or {}, e.rewards or {}
	local xp, money = q.xp or 0, e.money or 0
	local Q = ns.Questie
	local rep = {}
	for _, r in ipairs(ns.RepMedal() and Q and Q.RepOf and Q.RepOf(q.id) or {}) do -- off: no reputation medallion
		if realFaction(r.id) then
			rep[#rep + 1] = r
		end
	end
	local purse = xp > 0 or money > 0 or #rep > 0
	if not (#choices > 0 or #rewards > 0 or purse) then
		return
	end
	local s = { xp = xp, money = money, rep = rep }
	local pinned = K.PinRewards(ctx, s, choices, rewards)
	if pinned == "full" or pinned == "compact" or (pinned == "medals" and #choices + #rewards == 0) then
		return
	end
	K.AddHeading(ctx, "Rewards")
	if purse and pinned ~= "medals" then
		K.Add(ctx, 0, RW.medal.mb, medalRow, "medals", s)
	end
	if #choices > 0 then
		K.Add(ctx, 0, RW.also, hollowBlock, "hollow", choices)
		if #rewards > 0 then
			K.Add(ctx, 0, RW.capMb, alsoLabel, "label")
		end
	end
	if #rewards > 0 then
		K.Add(ctx, 0, L.block.grid.mb, fixedRows, "grid", rewards)
	end
end
