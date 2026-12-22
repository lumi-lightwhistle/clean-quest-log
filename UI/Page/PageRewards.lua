-- Clean Quest Log: the page's rewards: XP, money and one reputation medallion in a row under the heading (the rewards
-- round, 14 Dec 2026), the items in soft slots under them (PageSlots.lua). Also the money text.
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
-- The medallions: XP, money and one for reputation, its count and tooltip
----------------------------------------
local RW = L.rw
local MEDIA = "Interface\\AddOns\\CleanQuestLog\\Media\\"
local COIN = { "Interface\\Icons\\INV_Misc_Coin_01", "Interface\\Icons\\INV_Misc_Coin_03", "Interface\\Icons\\INV_Misc_Coin_05" }
local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01" -- the handshake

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

-- False for a header-only faction ("Alliance" shares every capital): TrayLists.lua's K.RealFaction (kits stay apart).
local function realFaction(id)
	local R = rawget(_G, "C_Reputation")
	if type(R) ~= "table" or type(R.GetFactionDataByID) ~= "function" then
		return true
	end
	local ok, d = pcall(R.GetFactionDataByID, id)
	return not (ok and d and d.isHeader and not d.isHeaderWithRep)
end

-- Shared with the items' own buttons (PageSlots.lua).
K.HideTip, K.Retip, K.ShutTip = hideTip, retip, shutTip

-- The block: pinned at the page's foot (always since 17 Dec 2026; K.PinRewards says what it pinned), else (a block that
-- fits no step, or the items the pin left out) in the page's flow under a Rewards heading.
function K.AddRewards(ctx)
	local q, e = ctx.q, ctx.e
	local choices, rewards = e.choices or {}, e.rewards or {}
	if #choices == 1 and not e.some then -- one to "choose" is no choice: you get it, as the game's own log says
		choices, rewards = {}, { choices[1], unpack(rewards) }
	end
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
		K.Add(ctx, 0, RW.also, K.RwGroup, "group", choices)
		if #rewards > 0 then
			K.Add(ctx, 0, RW.label.mb, K.RwAlso, "label")
		end
	end
	if #rewards > 0 then
		K.Add(ctx, 0, L.block.grid.mb, K.RwFixed, "grid", rewards)
	end
end
