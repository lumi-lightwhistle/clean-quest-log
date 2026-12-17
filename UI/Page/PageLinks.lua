-- Clean Quest Log: the page's two links under the objective (moved from PageBlocks.lua in the turn-in click round,
-- 14 Dec 2026): the turn-in line (a click shows the NPC on the docked map) and the quest chain link (a click shows or
-- hides the chain), each a place function over the render's context (PageRender.lua adds them in order).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local P = ns.PageText
local K = ns.PageKit

local U = ns.U
local BM = L.block -- each block's CSS margins (mt, mb)

----------------------------------------
-- The turn-in line
----------------------------------------
-- The turn-in line, a sentence (the page review's "Sentence", 14 Dec 2026): the map icon on the left, then "Turn in to",
-- L.meta.gap, "NPC, zone"; one wrapping string when it would not fit. Laid out as the chain link under it (L.link: the
-- icon's square and gap, so both lines' words start in one column) and coloured as it, in blue (C.turnin; the user,
-- 14 Dec 2026). The coordinates are in the tooltip. The whole line is a link: a click shows the turn-in NPC on the
-- docked map (ns.PickTurnin: its zone, then a glow and a ping, UI/Frame/MapPing.lua). Under the pointer (the turn-in
-- click round, 14 Dec 2026) it reads as one: C.turninHot, underlined as the chain link (one-line form), the icon lit
-- (its copy added on top, a button's highlight) and a tooltip saying what a click does.
local KEY = "Turn in to"
local function tint(B, c, hot)
	for _, fs in ipairs({ B.metaKey, B.metaVal, B.metaWrap }) do
		fs:SetTextColor(c[1], c[2], c[3])
	end
	B.metaUnder:SetShown(hot and B.metaKey:IsShown())
	B.metaIconHi:SetShown(hot and B.metaIcon:IsShown())
end

-- The turn-in's tooltip: the NPC, where (zone and coordinates), what a click does.
local function turninTip(btn)
	local t = btn.turnin
	if not t then
		return
	end
	local at = t.zone and t.zone ~= "" and t.zone or nil
	if btn.at then
		at = (at and (at .. " \194\183 ") or "") .. btn.at
	end
	local lines = {}
	if at then
		lines[1] = { key = at, dim = true }
	end
	lines[#lines + 1] = { key = "Click to show " .. (t.name or "them") .. " on the map" }
	ns.Tip(btn, "Turn in to " .. (t.name or "?"), lines)
end

function K.BuildTurnin(B, content)
	B.metaKey = ns.Text(content, P.small.size, C.turnin, nil, "OVERLAY", false)
	B.metaKey:SetText(KEY)
	B.metaVal = ns.Text(content, P.small.size, C.turnin, nil, "OVERLAY", false)
	B.metaWrap = K.Para(content, P.small, C.turnin)
	B.metaIcon = content:CreateTexture(nil, "OVERLAY")
	B.metaIcon:SetSize(U(L.link.icon), U(L.link.icon))
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie") then
		B.metaIcon:SetTexture(K.MAP_ICON)
	else
		ns.Media(B.metaIcon, "ChainLink")
	end
	B.metaIconHi = content:CreateTexture(nil, "OVERLAY", nil, 1)
	B.metaIconHi:SetTexture(B.metaIcon:GetTexture())
	B.metaIconHi:SetBlendMode("ADD")
	B.metaIconHi:SetAlpha(L.meta.lit)
	B.metaIconHi:SetAllPoints(B.metaIcon)
	B.metaIconHi:Hide()
	B.metaUnder = content:CreateTexture(nil, "OVERLAY")
	B.metaUnder:SetColorTexture(C.turninHot[1], C.turninHot[2], C.turninHot[3], 1)
	B.metaUnder:SetHeight(U(L.link.under))
	B.metaUnder:SetPoint("TOPLEFT", B.metaKey, "BOTTOMLEFT", 0, -U(L.link.under))
	B.metaUnder:SetPoint("TOPRIGHT", B.metaVal, "BOTTOMRIGHT", 0, -U(L.link.under))
	B.metaUnder:Hide()
	B.metaBtn = CreateFrame("Button", nil, content)
	B.metaBtn:SetScript("OnEnter", function(self)
		tint(B, C.turninHot, true)
		turninTip(self)
	end)
	B.metaBtn:SetScript("OnLeave", function()
		tint(B, C.turnin, false)
		GameTooltip_Hide()
	end)
	B.metaBtn:SetScript("OnClick", function()
		ns.PickTurnin()
	end)
	ns.ArmRightBack(B.metaBtn) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	B.metaIcon:Hide()
	B.metaBtn:Hide()
end

-- Turn in: the quest's turn-in NPC and place from Questie; the icon (with the icons idea), key and place are one link
-- (B.metaBtn) that opens the map with the turn-in picked.
local function meta(ctx, top, turnin)
	local B, content, W, x0 = ctx.B, ctx.content, ctx.W, ctx.x0
	local M, LK = L.meta, L.link
	local value = (turnin.name or "?") .. (turnin.zone and turnin.zone ~= "" and (", " .. turnin.zone) or "")
	B.metaBtn.at = turnin.x and turnin.y and (tostring(turnin.x) .. ", " .. tostring(turnin.y)) or nil
	B.metaBtn.turnin = turnin
	local iconsOn = ns.Idea("icons")
	local iw = iconsOn and (LK.icon + LK.gap) or 0
	local tx, tw = x0 + iw, W - iw
	local icon, btn = B.metaIcon, B.metaBtn
	icon:ClearAllPoints()
	icon:SetPoint("LEFT", content, "TOPLEFT", U(x0), -U(top + P.small.lh / 2 + LK.iconY))
	icon:SetShown(iconsOn)
	btn:ClearAllPoints()
	btn:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top))
	local ty = top + (P.small.lh - P.small.size) / 2
	local kw = B.metaKey:GetStringWidth() / L.k
	B.metaVal:SetText(value)
	local vw = (B.metaVal.GetUnboundedStringWidth and B.metaVal:GetUnboundedStringWidth()
		or B.metaVal:GetStringWidth()) / L.k
	if kw + M.gap + vw <= tw then -- one line: key, gap, value
		B.metaKey:ClearAllPoints()
		B.metaKey:SetPoint("TOPLEFT", content, "TOPLEFT", U(tx), -U(ty))
		B.metaKey:Show()
		B.metaVal:ClearAllPoints()
		B.metaVal:SetPoint("TOPLEFT", content, "TOPLEFT", U(tx + kw + M.gap), -U(ty))
		B.metaVal:Show()
		btn:SetSize(U(iw + kw + M.gap + vw), U(P.small.lh))
		btn:Show()
		return P.small.lh
	end
	local h = K.PlacePara(B.metaWrap, P.small, tx, top, tw, KEY .. " " .. value)
	btn:SetSize(U(W), U(h))
	btn:Show()
	return h
end

function K.AddTurnin(ctx)
	local turnin = ns.Questie.Turnin(ctx.q.id)
	if turnin then
		K.Add(ctx, BM.meta.mt, BM.meta.mb, meta, "meta", turnin)
	end
end

----------------------------------------
-- The chain link
----------------------------------------
-- The chain link (B.link): icon, text, and an underline under the pointer. A click shows the chain or, showing, hides it
-- (the turn-in click round, 14 Dec 2026: a toggle, as the map's chain button). Open reads pressed (round 41, the user's
-- pick "Pressed", 17 Dec 2026, no underline: docs/decisions/page.md): the line sunk into a pocket (the rewards' hollow,
-- Media/RewardHollow, drawn small), its arrow pointing left (at the chain over the map) and the icon lit (its copy
-- added on top); the click presses it (the pocket deeper, or a shallow one while shut); the tooltip says what a click
-- does.
local NEXT, BACK = " \226\128\186", " \226\128\185" -- the arrow: shut, open

-- The pocket: Media/RewardHollow in three pieces (its 32 px sides of 128, the middle stretched), behind the line
-- (L.link.pocket: `l` before it, `r` past it, `y` over and under, its sides `corner` wide (an eighth of it the blur's spill), at
-- `a`; pressed `down` x deeper, or `shut` x while shut; the line `sink` right and down while open).
local function buildPocket(link)
	local cut = { 0, 32 / 128, 96 / 128, 1 }
	link.pocket = {}
	for i = 1, 3 do
		local t = link:CreateTexture(nil, "BACKGROUND")
		ns.Media(t, "RewardHollow")
		t:SetTexCoord(cut[i], cut[i + 1], 0, 1)
		t:Hide()
		link.pocket[i] = t
	end
end

-- Lays the pocket round the line (w units wide; again only when w changes) at alpha a, or hides it (a nil).
local function placePocket(link, w, a)
	local PK = L.link.pocket
	if a and link.pw ~= w then
		link.pw = w
		local s, c = PK.corner / 8, PK.corner
		local W, H = PK.l + w + PK.r + 2 * s, P.small.lh + 2 * PK.y + 2 * s
		local xs, ws = { 0, c, W - c }, { c, W - 2 * c, c }
		for i, t in ipairs(link.pocket) do
			t:SetPoint("TOPLEFT", link, "TOPLEFT", U(xs[i] - PK.l - s), U(PK.y + s))
			t:SetSize(U(ws[i]), U(H))
		end
	end
	local alpha, shown = a and a ~= link.pa, (a ~= nil) ~= (link.pshown == true)
	for _, t in ipairs(link.pocket) do
		if alpha then
			t:SetAlpha(a)
		end
		if shown then
			t:SetShown(a ~= nil)
		end
	end
	link.pa, link.pshown = a or link.pa, a ~= nil
end

-- The line's look, open or shut, pressed or not; each part set only when it changes (a drawer render calls it).
local function linkLook(link)
	local open = ns.MapChainOpen()
	local PK = L.link.pocket
	link.open = open
	local text = (link.step or "") .. (open and BACK or NEXT)
	if link.shown ~= text then
		link.shown = text
		link.text:SetText(text)
		link.tw = link.text:GetStringWidth() / L.k
	end
	local iw, sink = link.iw or 0, open and PK.sink or 0
	local key = iw .. "/" .. sink .. "/" .. link.tw
	if link.placed ~= key then
		link.placed = key
		link.icon:SetPoint("LEFT", link, "LEFT", U(sink), -U(L.link.iconY + sink))
		link.text:SetPoint("LEFT", link, "LEFT", U(iw + sink), -U(sink))
		link:SetSize(U(iw + link.tw), U(P.small.lh))
	end
	local a = open and PK.a * (link.down and PK.down or 1) or link.down and PK.a * PK.shut or nil
	placePocket(link, iw + link.tw, a)
	link.under:SetShown(not open and link.hot == true)
	link.lit:SetShown(open and link.icon:IsShown())
end

local function linkTip(link)
	ns.Tip(link, "Quest chain", { { key = (link.open and "Hide" or "Show") .. " the chain over the map", dim = true } })
end

function K.BuildLink(B, content)
	local LK = L.link
	local link = CreateFrame("Button", nil, content)
	B.link = link
	link.icon = link:CreateTexture(nil, "ARTWORK")
	ns.Media(link.icon, "ChainLink")
	link.icon:SetSize(U(LK.icon), U(LK.icon))
	link.lit = link:CreateTexture(nil, "ARTWORK", nil, 1)
	ns.Media(link.lit, "ChainLink")
	link.lit:SetBlendMode("ADD")
	link.lit:SetAlpha(L.meta.lit)
	link.lit:SetAllPoints(link.icon)
	link.lit:Hide()
	link.text = ns.Text(link, P.small.size, C.link, nil, "OVERLAY", false)
	link.under = link:CreateTexture(nil, "OVERLAY")
	link.under:SetColorTexture(C.link[1], C.link[2], C.link[3], 1)
	link.under:SetHeight(U(LK.under))
	link.under:SetPoint("TOPLEFT", link.text, "BOTTOMLEFT", 0, -U(LK.under))
	link.under:SetPoint("TOPRIGHT", link.text, "BOTTOMRIGHT", 0, -U(LK.under))
	link.under:Hide()
	buildPocket(link)
	link:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then
			self.down = true
			linkLook(self)
		end
	end)
	link:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" and self.down then
			self.down = nil
			linkLook(self)
		end
	end)
	link:SetScript("OnHide", function(self)
		self.down = nil
	end)
	link:SetScript("OnEnter", function(self)
		self.hot = true
		linkLook(self)
		linkTip(self)
	end)
	link:SetScript("OnLeave", function(self)
		self.hot = false
		linkLook(self)
		GameTooltip_Hide()
	end)
	link:SetScript("OnClick", function(self)
		if ns.MapChainOpen() then
			ns.HideChain()
		else
			ns.ShowChain() -- the drawer or the Chain tab (UI/Frame/MapChain.lua)
		end
		linkLook(self)
		if self.hot then
			linkTip(self)
		end
	end)
	ns.ArmRightBack(link) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
end

-- The chain shown or hidden from anywhere (the map's button, the row menu, Esc): the page's link follows
-- (ns.SyncDrawer, every drawer render).
function ns.SyncChainLink()
	local B = F.pageBlocks
	local link = B and B.link
	if link and link:IsShown() then
		linkLook(link)
	end
end

-- Chain link: opens the drawer; its own line box, the link mt down; L.link.mb is the block's margin (it collapses).
local function chainLink(ctx, top, chain)
	local B, content, x0, LK = ctx.B, ctx.content, ctx.x0, L.link
	local link = B.link
	local iconsOn = ns.Idea("icons")
	link.step = ("Quest chain \194\183 step %d of %d"):format(chain.current, chain.total)
	link.iw = iconsOn and (LK.icon + LK.gap) or 0
	link.icon:SetShown(iconsOn)
	link:ClearAllPoints()
	link:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top + LK.mt))
	link:Show()
	linkLook(link)
	return LK.mt + P.small.lh
end

function K.AddChain(ctx)
	local chain = ns.SelectedChain and ns.SelectedChain()
	if chain then
		K.Add(ctx, BM.chain.mt, L.link.mb, chainLink, "chain", chain)
	end
end
