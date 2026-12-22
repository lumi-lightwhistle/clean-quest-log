-- Clean Quest Log: the page's two links (moved from PageBlocks.lua in the turn-in click round, 14 Dec 2026): the
-- turn-in in the objective's words (a click shows the NPC on the docked map) and the quest chain line under it (a
-- click shows or hides the chain), placed over the render's context (PageRender.lua adds them in order).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local P = ns.PageText
local K = ns.PageKit

local U = ns.U
local BM = L.block -- each block's CSS margins (mt, mb)

----------------------------------------
-- The turn-in, in the objective's words
----------------------------------------
-- The turn-in in the words (round 42, the user's pick "In the words", 21 Dec 2026; docs/decisions/page-links.md): where the
-- objective names the turn-in (Logic.TurninWords) the name is the link, in blue (C.turnin), underlined faintly, the map
-- icon after it; else "Turn in to <name>." follows the objective, or is the objective when the quest has none. Laid
-- line by line (K.LinkWords, PageInk.lua) so its place is known: B.metaBtn over the name and icon, B.metaLine under the
-- name, B.metaIcon in the room the spaces after the name keep for it. A click shows the turn-in on the docked map (ns.PickTurnin: its zone, then a glow and a ping,
-- UI/Frame/MapPing.lua); under the pointer the name turns C.turninHot, its underline full, the icon lit (B.metaLit, its
-- copy added on top); the tooltip says the NPC, where (zone and coordinates) and what a click does. L.meta: the icon
-- `icon` square, at least `gap` clear each side, on the capitals' middle, its lit copy at `lit`; the underline `line`
-- thick, `under` below the baseline, at `a` (1 when hot). Not an icon inside the text (|T): the game drew that with its
-- middle at the capitals' top and its offsets moved the art but not the words after it (seen in game, 21 Dec 2026:
-- "not vertically aligned correctly, and there's not any spacing").
local function dye(c)
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end

-- A link paragraph's text with the link's colour in place of its "\1": C.turnin, or C.turninHot under the pointer.
function K.LinkText(raw, hot)
	return (raw:gsub("\1", dye(hot and C.turninHot or C.turnin)))
end

local function tint(B, hot)
	local btn, M = B.metaBtn, L.meta
	btn.fs:SetText(K.LinkText(btn.raw, hot))
	local c = hot and C.turninHot or C.turnin
	B.metaLine:SetColorTexture(c[1], c[2], c[3], hot and 1 or M.a)
	B.metaLit:SetShown(hot)
end

-- The turn-in's tooltip: the NPC, where (zone and coordinates), what a click does.
local function turninTip(btn)
	local t = btn.turnin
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
	local questie = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie")
	B.metaIconPath = questie and K.MAP_ICON or (ns.MEDIA .. "ChainLink")
	B.metaLine = content:CreateTexture(nil, "OVERLAY")
	B.metaIcon = content:CreateTexture(nil, "OVERLAY")
	B.metaIcon:SetTexture(B.metaIconPath)
	B.metaIcon:SetSize(U(L.meta.icon), U(L.meta.icon))
	B.metaLit = content:CreateTexture(nil, "OVERLAY", nil, 1)
	B.metaLit:SetTexture(B.metaIconPath)
	B.metaLit:SetBlendMode("ADD")
	B.metaLit:SetAlpha(L.meta.lit)
	B.metaLit:SetSize(U(L.meta.icon), U(L.meta.icon))
	B.metaBtn = CreateFrame("Button", nil, content)
	B.metaBtn:SetScript("OnEnter", function(self)
		tint(B, true)
		turninTip(self)
	end)
	B.metaBtn:SetScript("OnLeave", function()
		tint(B, false)
		GameTooltip_Hide()
	end)
	B.metaBtn:SetScript("OnClick", function()
		ns.PickTurnin()
	end)
	ns.ArmRightBack(B.metaBtn) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	B.metaLine:Hide()
	B.metaIcon:Hide()
	B.metaLit:Hide()
	B.metaBtn:Hide()
end

-- The objective holding the turn-in (ctx.turnin) in `fs` at `top`, with the drop cap when it is free; its height.
function K.PlaceTurninPara(ctx, fs, top)
	local B, x0, W, t, M = ctx.B, ctx.x0, ctx.W, ctx.turnin, L.meta
	local before, name, after = ns.Logic.TurninWords(ctx.e.obj, t.name or "?")
	local spec, DF = P.body, L.dropcap.friz
	local sp = K.Measure("x x") - K.Measure("xx") -- a space
	local n = math.max(1, math.ceil((M.icon + 2 * M.gap) / sp))
	local link = K.LinkWords(before, name, after, (" "):rep(n)) -- the icon's room, kept by the words
	local room = n * sp
	local h, at
	if ctx.capFree then
		ctx.capFree = false
		h, at = K.PlaceDropCap(P.body, x0, top, W, nil, link)
		if h then
			fs:Hide()
		end
	end
	if not h then
		h, at = K.PlaceLinkPara(fs, P.body, x0, top, W, link)
	end
	local btn = B.metaBtn
	btn.turnin, btn.fs, btn.raw = t, at.fs, at.raw
	btn.at = t.x and t.y and (tostring(t.x) .. ", " .. tostring(t.y)) or nil
	local nw = K.Measure(name)
	local base = at.y + (spec.lh - spec.size) / 2 + (DF.top + DF.cap) * spec.size -- the name's baseline
	B.metaLine:ClearAllPoints()
	B.metaLine:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(at.x), -U(base + M.under))
	B.metaLine:SetSize(U(nw), U(M.line))
	B.metaLine:Show()
	for _, tex in ipairs({ B.metaIcon, B.metaLit }) do -- in the middle of its room, on the capitals' middle
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", ctx.content, "TOPLEFT", U(at.x + nw + room / 2), -U(base - DF.cap * spec.size / 2))
	end
	B.metaIcon:Show()
	btn:ClearAllPoints()
	btn:SetPoint("TOPLEFT", ctx.content, "TOPLEFT", U(at.x), -U(at.y))
	btn:SetSize(U(nw + room), U(spec.lh))
	btn:Show()
	tint(B, false)
	return h
end

----------------------------------------
-- The chain link
----------------------------------------
-- The chain link (B.link): icon and text. A click shows the chain or, showing, hides it (the turn-in click round, 14 Dec
-- 2026: a toggle). Round 42 (the user's pick "Raised, then pressed", toned down, 21 Dec 2026; docs/decisions/page-links.md):
-- the line stands on a raised plate with rounded corners and room round it (L.link.pocket x, y), the whole plate the
-- click's target; open, the plate is pressed in, its arrow pointing left (at the chain over the map) and the icon lit
-- (its copy added on top). Under the pointer the plate and the text brighten (C.linkHot, the icon lit), never
-- underlined (the user, 17 Dec 2026). The press is one smooth change (the user, 17 Dec 2026: "smoothly presses that
-- background bit, which is the end result"; no middle step): from the button's down the line goes to the look the click
-- leaves, the pressed pocket easing in over the plate or out (linkEase), and the release changes nothing; a press let
-- go off the line eases back. The tooltip says what a click does.
local NEXT, BACK = " \226\128\186", " \226\128\185" -- the arrow: shut, open

-- A three-sliced texture frame (Media/<art>, 16 px ends of 64, its own height) under the line: the plate or the pocket.
local function slab(content, art)
	local PK = L.link.pocket
	local f = CreateFrame("Frame", nil, content)
	local l, m, r = f:CreateTexture(nil, "BACKGROUND"), f:CreateTexture(nil, "BACKGROUND"), f:CreateTexture(nil, "BACKGROUND")
	local cut = { 0, 0.25, 0.75, 1 }
	for i, t in ipairs({ l, m, r }) do
		ns.Media(t, art)
		t:SetTexCoord(cut[i], cut[i + 1], 0, 1)
	end
	l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	l:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	l:SetWidth(U(PK.cap))
	r:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	r:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	r:SetWidth(U(PK.cap))
	m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
	m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", 0, 0)
	f:Hide()
	return f
end

-- The plate (Media/LinkRaised) and the pocket (Media/LinkPressed), siblings under the line (the link a level over them,
-- `raise`), the art's spill past the plate's box; the line's hit box grown to the plate. L.link.pocket: `x`, `y` the
-- room round the line (the block 2y taller); the art `h` high with `cap` ends; the plate at `rest`, `hot` under the
-- pointer; the pocket at `a` while open, eased over `ease` seconds.
local function buildPocket(link, content)
	local PK = L.link.pocket
	link.plate = slab(content, "LinkRaised")
	link.pocket = slab(content, "LinkPressed")
	link.pocket.link = link
	link.raise = 2 -- a level over its sibling plate and pocket, kept by ns.SetTreeLevel (siblings otherwise tie: quirks.md)
	link:SetFrameLevel(link.pocket:GetFrameLevel() + 1)
	local spill = (PK.h - (P.small.lh + 2 * PK.y)) / 2
	for _, f in ipairs({ link.plate, link.pocket }) do
		f:SetPoint("TOPLEFT", link, "TOPLEFT", -U(PK.x + spill), U(PK.y + spill))
	end
	link:SetHitRectInsets(-U(PK.x), -U(PK.x), -U(PK.y), -U(PK.y))
end

-- The plate under the pocket: as clear as the pocket is pressed in, at `rest` (`hot` under the pointer).
local function plateLook(link)
	local pk, PK = link.pocket, L.link.pocket
	local a = (1 - (pk:IsShown() and pk:GetAlpha() or 0) / PK.a) * (link.hot and PK.hot or PK.rest)
	link.plate:SetAlpha(a)
	link.plate:SetShown(a > 0 and link:IsShown())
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
	plateLook(link)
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
		plateLook(link)
		return
	end
	local shown = pk:IsShown()
	if (shown and math.abs(pk:GetAlpha() - want) < 1e-6 and not pk.ease) or (not shown and want == 0) then
		plateLook(link)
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
		local spill = (PK.h - (P.small.lh + 2 * PK.y)) / 2
		for _, f in ipairs({ link.plate, link.pocket }) do
			f:SetSize(U(2 * (PK.x + spill) + iw + link.tw), U(PK.h))
		end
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
	ns.PaintGold(link.icon)
	ns.PaintGold(link.lit)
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
		plateLook(self)
	end)
	link:SetScript("OnHide", function(self)
		if self.down then -- a press cut short (the page hidden mid-hold): its look as if let go, so OnShow shows that
			self.down = nil
			linkLook(self)
		end
		self.pocket.ease = nil
		self.pocket:SetScript("OnUpdate", nil)
		self.pocket:Hide()
		self.plate:Hide()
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

-- Chain link: opens the drawer; its own line box, the link mt and the plate's room down, the room under it too;
-- L.link.mb is the block's margin (it collapses).
local function chainLink(ctx, top, chain)
	local B, content, x0, LK = ctx.B, ctx.content, ctx.x0, L.link
	local y = LK.pocket.y
	local link = B.link
	link.step = ("Quest chain \194\183 step %d of %d"):format(chain.current, chain.total)
	link.iw = LK.icon + LK.gap
	link.icon:Show()
	link:ClearAllPoints()
	link:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top + LK.mt + y))
	link:Show()
	linkLook(link)
	return LK.mt + y + P.small.lh + y
end

function K.AddChain(ctx)
	local chain = ns.SelectedChain and ns.SelectedChain()
	if chain then
		K.Add(ctx, BM.chain.mt, L.link.mb, chainLink, "chain", chain)
	end
end
