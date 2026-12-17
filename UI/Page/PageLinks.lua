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
-- click round, 14 Dec 2026) it reads as one: C.turninHot, the icon lit (its copy added on top, a button's highlight)
-- and a tooltip saying what a click does; never underlined (the user, 17 Dec 2026, as the chain line).
local KEY = "Turn in to"
local function tint(B, c, hot)
	for _, fs in ipairs({ B.metaKey, B.metaVal, B.metaWrap }) do
		fs:SetTextColor(c[1], c[2], c[3])
	end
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

-- Turn in: the quest's turn-in NPC and place from Questie; the icon, key and place are one link
-- (B.metaBtn) that opens the map with the turn-in picked.
local function meta(ctx, top, turnin)
	local B, content, W, x0 = ctx.B, ctx.content, ctx.W, ctx.x0
	local M, LK = L.meta, L.link
	local value = (turnin.name or "?") .. (turnin.zone and turnin.zone ~= "" and (", " .. turnin.zone) or "")
	B.metaBtn.at = turnin.x and turnin.y and (tostring(turnin.x) .. ", " .. tostring(turnin.y)) or nil
	B.metaBtn.turnin = turnin
	local iw = LK.icon + LK.gap
	local tx, tw = x0 + iw, W - iw
	local icon, btn = B.metaIcon, B.metaBtn
	icon:ClearAllPoints()
	icon:SetPoint("LEFT", content, "TOPLEFT", U(x0), -U(top + P.small.lh / 2 + LK.iconY))
	icon:Show()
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
-- The chain link (B.link): icon and text. A click shows the chain or, showing, hides it (the turn-in click round, 14 Dec
-- 2026: a toggle, as the map's chain button). Open reads pressed (round 41, the user's pick "Pressed", 17 Dec 2026:
-- docs/decisions/page.md): the line in a pocket (the rewards' hollow, Media/RewardHollow, drawn small), its arrow
-- pointing left (at the chain over the map) and the icon lit (its copy added on top). Under the pointer it brightens as
-- the turn-in line does (C.linkHot, the icon lit), never underlined (the user, 17 Dec 2026). The press is one smooth
-- change (the user, 17 Dec 2026: "smoothly presses that background bit, which is the end result"; no middle step): from
-- the button's down the line goes to the look the click leaves, the pocket easing in or out (linkEase), and the release
-- changes nothing; a press let go off the line eases back. The tooltip says what a click does.
local NEXT, BACK = " \226\128\186", " \226\128\185" -- the arrow: shut, open

-- The pocket: its own frame under the line (the link a level above it, `raise`), Media/RewardHollow nine-sliced (32 px corners
-- of 128) at `corner`, an eighth of that the blur's spill. L.link.pocket: `l`, `r`, `t`, `b` past the line's box, from
-- the ink measured in game (the icon's 0.55 in, the arrow's 0.67 short of the end, the icon 2.78 to 13.9 down the
-- 15.5 line), so 3.6 clear on every side; at `a` while open, eased over `ease` seconds. Hidden with the line.
local function buildPocket(link, content)
	local PK, c = L.link.pocket, L.link.pocket.corner
	local s = c / 8
	local pk = CreateFrame("Frame", nil, content)
	link.raise = 2 -- a level over its sibling pocket, kept by ns.SetTreeLevel (siblings otherwise tie: quirks.md)
	link:SetFrameLevel(pk:GetFrameLevel() + 1)
	pk:SetPoint("TOPLEFT", link, "TOPLEFT", -U(PK.l + s), U(PK.t + s))
	pk:Hide()
	pk.link = link
	local cut, at = { 0, 32 / 128, 96 / 128, 1 }, { "TOP", "", "BOTTOM" }
	local side = { "LEFT", "", "RIGHT" }
	local parts = {}
	for row = 1, 3 do
		for col = 1, 3 do
			local t = pk:CreateTexture(nil, "BACKGROUND")
			ns.Media(t, "RewardHollow")
			t:SetTexCoord(cut[col], cut[col + 1], cut[row], cut[row + 1])
			parts[(row - 1) * 3 + col] = t
		end
	end
	for row = 1, 3, 2 do -- the corners
		for col = 1, 3, 2 do
			local t, p = parts[(row - 1) * 3 + col], at[row] .. side[col]
			t:SetPoint(p, pk, p, 0, 0)
			t:SetSize(U(c), U(c))
		end
	end
	local TL, TR, BL, BR = parts[1], parts[3], parts[7], parts[9]
	parts[2]:SetPoint("TOPLEFT", TL, "TOPRIGHT", 0, 0)
	parts[2]:SetPoint("BOTTOMRIGHT", TR, "BOTTOMLEFT", 0, 0)
	parts[8]:SetPoint("TOPLEFT", BL, "TOPRIGHT", 0, 0)
	parts[8]:SetPoint("BOTTOMRIGHT", BR, "BOTTOMLEFT", 0, 0)
	parts[4]:SetPoint("TOPLEFT", TL, "BOTTOMLEFT", 0, 0)
	parts[4]:SetPoint("BOTTOMRIGHT", BL, "TOPRIGHT", 0, 0)
	parts[6]:SetPoint("TOPLEFT", TR, "BOTTOMLEFT", 0, 0)
	parts[6]:SetPoint("BOTTOMRIGHT", BR, "TOPRIGHT", 0, 0)
	parts[5]:SetPoint("TOPLEFT", TL, "BOTTOMRIGHT", 0, 0)
	parts[5]:SetPoint("BOTTOMRIGHT", BR, "TOPLEFT", 0, 0)
	link.pocket = pk
end

-- The pocket's ease: from where it stands to `link.want`, smooth at both ends (smoothstep), restarted only when the want
-- changes; a want that flips and back in one frame (the release, then the click: linkLook twice) is one frame's
-- reading, so the ease runs on unbroken. Unseen (the line hidden), it stands at the want at once.
local function easePocket(pk, elapsed)
	local link = pk.link
	local want = link.want or 0
	local e = pk.ease
	if not e or e.to ~= want then
		e = { from = pk:GetAlpha() * (pk:IsShown() and 1 or 0), to = want, t = 0 }
		pk.ease = e
	end
	e.t = e.t + elapsed
	local u = math.min(1, e.t / L.link.pocket.ease)
	local a = e.from + (e.to - e.from) * u * u * (3 - 2 * u)
	pk:SetAlpha(a)
	if u >= 1 then
		pk.ease = nil
		pk:SetScript("OnUpdate", nil)
		pk:SetShown(want > 0 and link:IsShown())
	end
end

local function pocketTo(link, want)
	local pk = link.pocket
	link.want = want
	if not link:IsVisible() then
		pk.ease = nil
		pk:SetScript("OnUpdate", nil)
		if want > 0 then
			pk:SetAlpha(want)
		end
		pk:SetShown(want > 0 and link:IsShown())
		return
	end
	local shown = pk:IsShown()
	if (shown and math.abs(pk:GetAlpha() - want) < 1e-6 and not pk.ease) or (not shown and want == 0) then
		return
	end
	if not shown then
		pk:SetAlpha(0)
		pk:Show()
	end
	pk:SetScript("OnUpdate", easePocket)
end

-- The line's look, open or shut, under the pointer, pressed (the look the click will leave); each part set only when
-- it changes (a drawer render calls it).
local function linkLook(link)
	local open = ns.MapChainOpen()
	local PK = L.link.pocket
	link.open = open
	open = open ~= (link.down == true) -- held down: the click's end
	local text = (link.step or "") .. (open and BACK or NEXT)
	if link.shown ~= text then
		link.shown = text
		link.text:SetText(text)
		link.tw = link.text:GetStringWidth() / L.k
	end
	local iw = link.iw or 0
	local key = iw .. "/" .. link.tw
	if link.placed ~= key then
		link.placed = key
		link.icon:SetPoint("LEFT", link, "LEFT", 0, -U(L.link.iconY))
		link.text:SetPoint("LEFT", link, "LEFT", U(iw), 0)
		link:SetSize(U(iw + link.tw), U(P.small.lh))
		local s = PK.corner / 8
		link.pocket:SetSize(U(PK.l + iw + link.tw + PK.r + 2 * s), U(PK.t + P.small.lh + PK.b + 2 * s))
	end
	pocketTo(link, open and PK.a or 0)
	local hot = link.hot == true
	if link.hotLook ~= hot then
		link.hotLook = hot
		local c = hot and C.linkHot or C.link
		link.text:SetTextColor(c[1], c[2], c[3])
	end
	link.lit:SetShown((open or hot) and link.icon:IsShown())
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
	buildPocket(link, content)
	link:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then
			self.down = true
			linkLook(self)
		end
	end)
	link:SetScript("OnMouseUp", function(self, button)
		if button == "LeftButton" and self.down then
			self.down = nil
			linkLook(self) -- over the line the click follows in the same frame and wants the same look again
		end
	end)
	link:SetScript("OnShow", function(self) -- where it stands, no ease (nothing moves unseen)
		local pk = self.pocket
		pk.ease = nil
		pk:SetScript("OnUpdate", nil)
		local want = self.want or 0
		if want > 0 then
			pk:SetAlpha(want)
		end
		pk:SetShown(want > 0)
	end)
	link:SetScript("OnHide", function(self)
		if self.down then -- a press cut short (the page hidden mid-hold): its look as if let go, so OnShow shows that
			self.down = nil
			linkLook(self)
		end
		self.pocket.ease = nil
		self.pocket:SetScript("OnUpdate", nil)
		self.pocket:Hide()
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
	link.step = ("Quest chain \194\183 step %d of %d"):format(chain.current, chain.total)
	link.iw = LK.icon + LK.gap
	link.icon:Show()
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
