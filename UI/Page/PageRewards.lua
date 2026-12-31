-- Clean Quest Log: the page's rewards: XP, money and one reputation medallion in a row under the heading (the rewards
-- round, 14 Dec 2026), the items in soft slots under them (PageSlots.lua). Also the money text.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min
local K = ns.PageKit

local XP_ICON = "Interface\\Icons\\XP_Icon"

local U = ns.U

-- Copper in words, with the game's coins.
function ns.MoneyText(copper)
	return C_CurrencyInfo.GetCoinTextureString(copper)
end

----------------------------------------
-- The medallions: XP, money and one for reputation, its count and tooltip
----------------------------------------
local RW = L.rw
local MEDIA = "Interface\\AddOns\\CleanQuestLog\\Media\\"
local COIN = { "Interface\\Icons\\INV_Misc_Coin_01", "Interface\\Icons\\INV_Misc_Coin_03", "Interface\\Icons\\INV_Misc_Coin_05" }
local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01" -- the handshake
local WHOLE = { 0, 1, 0, 1 }

local function signed(n)
	return (n > 0 and "+" or "-") .. Logic.Fmt(math.abs(n))
end

-- The reputation medallion's tooltip: every faction the quest moves, gains green, losses red.
local function repTip(self)
	local list = self.rep
	if not list or #list == 0 then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
	GameTooltip:AddLine(REPUTATION, 1, 1, 1)
	for _, r in ipairs(list) do
		local c = r.amount > 0 and C.itemName[2] or C.repLoss
		GameTooltip:AddDoubleLine(r.name or "", signed(r.amount), 1, 1, 1, c[1], c[2], c[3])
	end
	GameTooltip:Show()
end

-- A medallion: Codex's ring (Media/MedalRing) round a circled icon, set into the bar with a line of its own colour round
-- it (Media/MedalSeat, round 63), the figure beside it; on reputation's, past one faction, the count white and outlined
-- on Codex's dark disc (Media/CountBadge).
local made = {}
function K.MAKE.medals(content)
	local m = CreateFrame("Frame", nil, content)
	m.seat = m:CreateTexture(nil, "BACKGROUND")
	m.seat:SetTexture(MEDIA .. "MedalSeat")
	m.seat:SetPoint("CENTER", m, "CENTER", 0, 0)
	m.icon = m:CreateTexture(nil, "ARTWORK") -- (m.wide: with its figure, units)
	m.icon:SetPoint("CENTER", m, "CENTER", 0, 0)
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
	m.text = ns.Text(m, RW.medal.fig, C.ink, nil, "OVERLAY", false)
	m.text:SetPoint("LEFT", m.ring, "RIGHT", U(RW.medal.gap), -U(RW.medal.down))
	m.badge = m:CreateTexture(nil, "OVERLAY", nil, 2)
	m.badge:SetTexture(MEDIA .. "CountBadge")
	m.badge:SetSize(U(RW.medal.badge), U(RW.medal.badge))
	m.count = ns.Text(m, L.type.small, C.rwBadge, nil, "OVERLAY", false)
	m.count:SetFont(ns.FRIZ, L.type.small * L.k, "OUTLINE")
	m.count:SetDrawLayer("OVERLAY", 3)
	m.count:SetJustifyH("CENTER")
	m.count:SetPoint("CENTER", m.badge, "CENTER", 0, 0)
	m:SetScript("OnEnter", repTip)
	m:SetScript("OnLeave", GameTooltip_Hide)
	m:SetScript("OnHide", ns.ShutTip)
	made[#made + 1] = m
	ns.ArmRightBack(m) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return m
end

-- One at the size they have now (L.SetMedalSize).
local function sized(m)
	local M = RW.medal
	if m.d == M.d then
		return
	end
	m.d = M.d
	local d, icon = U(M.d), U(M.d - 2 * M.inset)
	m:SetSize(d, d)
	m.ring:SetSize(d, d)
	m.icon:SetSize(icon, icon)
	m.seat:SetSize(U(M.seat), U(M.seat))
	m.badge:SetPoint("CENTER", m.ring, "BOTTOMRIGHT", -U(M.bx), U(M.by))
end

-- Reputation's (all: every one there is), wherever they are: they come and go softly while the settings are open (UI/Frame/Blend.lua).
function ns.RepMedals(all)
	local list = {}
	for _, m in ipairs(made) do
		list[#list + 1] = (all or m.rep) and m or nil
	end
	return list
end

-- The medallions: XP, money, then one for reputation however many factions (the biggest gain shown, the count on its
-- badge, every faction in its tooltip). Each from the pool, filled, not yet placed: { m, w } with w its width (units).
local function medalList(ctx, s)
	local list = {}
	local function add(icon, line, text, rep)
		local m = K.Next(ctx, "medals")
		sized(m)
		if m.line ~= line then -- a pooled one, refilled for another kind: its picture, crop and colour
			m.line = line
			m.icon:SetTexture(icon)
			m.icon:SetTexCoord(unpack(icon == XP_ICON and RW.medal.xpCrop or WHOLE))
			m.seat:SetVertexColor(line[1], line[2], line[3])
		end
		K.Ink(m.text, ctx.lite, ctx.lite and C.rwPlateText or C.ink):SetText(text)
		if m.rep and not rep then
			m:SetAlpha(1)
		end
		m.rep = rep
		m:EnableMouse(rep ~= nil)
		local n = rep and #rep or 0
		m.badge:SetShown(n > 1)
		m.count:SetText(n > 1 and tostring(n) or "")
		m.count:SetPoint("CENTER", m.badge, "CENTER", U(RW.medal.nx[n] or 0), U(RW.medal.ny)) -- the digit's ink centred
		m.count:SetShown(n > 1)
		local w = RW.medal.d + RW.medal.gap + m.text:GetStringWidth() / L.k
		m.wide = w
		m:SetHitRectInsets(0, -U(w - RW.medal.d), 0, -U(n > 1 and RW.medal.badge / 2 - RW.medal.by or 0))
		ns.Retip(m)
		list[#list + 1] = { m = m, w = w }
	end
	if s.xp > 0 then
		add(XP_ICON, C.rwMedal.xp, Logic.Fmt(s.xp))
	end
	if s.money > 0 then
		local coin = s.money >= 10000 and 1 or s.money >= 100 and 2 or 3 -- the largest it holds
		add(COIN[coin], C.rwMedal.coin[coin], ns.MoneyText(s.money))
	end
	if #s.rep > 0 then
		local best = s.rep[1].amount
		for _, r in ipairs(s.rep) do
			best = max(best, r.amount)
		end
		add(REP_ICON, C.rwMedal.rep, signed(best), s.rep)
	end
	return list
end
K.MedalList = medalList

-- Lays medallions out as far apart as fits: right-aligned on the heading's line with `beside` units of room past the
-- heading, else on a row of their own, wrapping. Returns the height.
local function layMedals(ctx, list, top, beside)
	local M = RW.medal
	local w, sum = beside or ctx.W - M.left, 0
	for _, e in ipairs(list) do
		sum = sum + e.w
	end
	local gaps = max(beside and #list or #list - 1, 1)
	local gx = max(M.gx, min(M.wide, (w - sum - 0.01) / gaps)) -- a hair less: the last never wraps for a rounding
	local x0 = ctx.x0 + (beside and ctx.W - sum - gx * (#list - 1) or M.left)
	local x, y = 0, 0
	for _, e in ipairs(list) do
		if x > 0 and x + e.w > w then
			x, y = 0, y + M.d + M.gy
		end
		e.m:ClearAllPoints()
		e.m:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(x0 + x), -U(top + y))
		e.m:Show()
		x = x + e.w + gx
	end
	return y + M.d
end
K.LayMedals = layMedals

-- The medallion row under the heading.
local function medalRow(ctx, top, s)
	return layMedals(ctx, medalList(ctx, s), top)
end

-- The block: pinned at the page's foot (always since 17 Dec 2026; K.PinRewards says what it pinned), else (a block that
-- fits no step, or the items the pin left out) in the page's flow under a Rewards heading.
function K.AddRewards(ctx)
	L.SetMedalSize(ns.Setting("medalSize"))
	local q, e = ctx.q, ctx.e
	local choices, rewards = e.choices or {}, e.rewards or {}
	if #choices == 1 and not e.some then -- one to "choose" is no choice: you get it, as the game's own log says
		choices, rewards = {}, { choices[1], unpack(rewards) }
	end
	local xp, money = q.xp or 0, e.money or 0
	local rep = ns.Setting("repMedal") and (q.rep or ns.Questie.RepOf(q.id)) or {} -- off: no reputation medallion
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
		K.Add(ctx, 0, RW.also, K.RwGroup, "group", choices)
		if #rewards > 0 then
			K.Add(ctx, 0, RW.label.mb, K.RwAlso, "label")
		end
	end
	if #rewards > 0 then
		K.Add(ctx, 0, L.block.grid.mb, K.RwFixed, "grid", rewards)
	end
end
