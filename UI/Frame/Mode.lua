-- Clean Quest Log: Map mode, the window's one layout (CQL-session-prompts/29-map-mode/BUILD-PLAN.md; Lumi's mode was
-- removed 14 Dec 2026): the breadcrumb band over the map, the map's host (Blizzard's map docks into it,
-- UI/Frame/MapDock.lua) and Blizzard's maximise button. The boxes are
-- Core/Layout/MapMode.lua's.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U


----------------------------------------
-- The mode
----------------------------------------
-- Map mode is the window's one layout (true once it is laid out; the switch went with Lumi's mode).
function ns.InMapMode()
	return F.mode == "map"
end

local function title()
	return rawget(_G, "MAP_AND_QUEST_LOG") or "Map & Quest Log"
end

----------------------------------------
-- The title bar's maximise button (Blizzard's own)
----------------------------------------
-- Already maximised underneath the dock: release in place. Never schedule a second open over a pending one.
local function bigMap()
	local D = ns.MapDock
	if ns.InCombat() then
		ns.Print("The world map can be expanded after combat.")
		return
	elseif D.opening then
		ns.Print("The map is still opening. Click again when it appears.")
		return
	end
	local w = D.Map()
	if D.Docked() and w and w:IsShown() then
		if not D.Maxed(w) then
			ns.Print("Use the world map key to expand the map.")
			return
		end
		local ui = w:GetMapID()
		D.keep = true
		ns.Hide()
		D.Refresh(ui)
		return
	end
	local ui = F.mapCtx and F.mapCtx.ui
	ns.Hide()
	if C_Map and C_Map.OpenWorldMap and SetCVar then
		SetCVar("miniWorldMap", "0")
		if ui then
			C_Map.OpenWorldMap(ui)
		else
			C_Map.OpenWorldMap()
		end
	elseif type(rawget(_G, "ToggleWorldMap")) == "function" then
		ToggleWorldMap()
	end
end

local function buildMax(f)
	local b = CreateFrame("Button", nil, f)
	F.maxBtn = b
	ns.ButtonArt(b, "SetNormal", "RedButton-Expand", "Interface\\Buttons\\UI-Panel-BiggerButton-Up")
	ns.ButtonArt(b, "SetPushed", "RedButton-Expand-Pressed", "Interface\\Buttons\\UI-Panel-BiggerButton-Down")
	ns.ButtonArt(b, "SetHighlight", "RedButton-Highlight", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
	b:SetScript("OnEnter", function(self)
		ns.Tip(self, "Maximise", { { key = "The world map, full screen", dim = true } })
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", bigMap)
	ns.TitleButton(b, "GlyphMax", L.cog.glyph)
end

-- While the map is docked Blizzard's own button stands there (F.arrow, lent: UI/Frame/MapDockPanel.lua). In a look whose
-- buttons aren't the game's, ours is drawn over it and its art is clear; its clicks stay its own.
function ns.CoverArrow()
	local on = F.arrow ~= nil and C.art.btn ~= nil
	if F.arrow then
		F.arrow:SetAlpha(on and 0 or 1)
	end
	F.maxCover:SetShown(on)
end

local function buildCover(f)
	local c = CreateFrame("Frame", nil, f)
	F.maxCover = c
	c.raise = 4 -- over the lent frame's buttons
	c:SetAllPoints(F.maxBtn)
	c:EnableMouse(false)
	local set = ns.TitleArt(c, "GlyphMax", L.cog.glyph)
	c:SetScript("OnUpdate", function() -- shown only over a lent one, in such a look
		local b = F.arrow and F.arrow.MaximizeButton
		if b then
			set(b:GetButtonState() == "PUSHED", b:IsMouseOver())
		end
	end)
	ns.Paint(ns.CoverArrow)
end

-- The maximise button right beside the close box (Layout mm.max: L.SetMapLayout puts the lock and cog left of it).
function ns.PlaceTitleButtons()
	if F.maxBtn then
		local X = L.mm.max
		ns.Place(F.maxBtn, ns.frame, X.x, L.close.y, X.w, X.h)
	end
end

----------------------------------------
-- The quest list's hide arrow (round 40, the user's picks 21 Dec 2026: docs/decisions/frame.md "Hiding the quest list")
----------------------------------------
-- Blizzard's spellbook page arrow in the map's foot corner by the panel (L.mmBox.hide), over Blizzard's map corner
-- shadow, as their side-panel toggle sits (theirs stays hidden: UI/Frame/MapDock.lua). It points the way the window's
-- edge goes: left to hide a list on the right, right to bring it back (mirrored with the list on the left). It lives
-- in the layer over the docked map (F.mmOver, UI/Frame/MapChain.lua), under the chain's drawer (ns.LevelMapOver).
local ARROW = "Interface\\Buttons\\UI-SpellbookIcon-%sPage-%s"
local HILIGHT = "Interface\\Buttons\\UI-Common-MouseHilight"

-- "Prev" (the arrow points left) or "Next" for the list shown or hidden on its side.
function ns.ListArrow(hidden, side)
	return (hidden == (side ~= "left")) and "Next" or "Prev"
end

local function hideTip(self)
	ns.Tip(self, ns.ListHidden() and "Show quest list" or "Hide quest list",
		{ { key = "Stays as you leave it", dim = true } })
end

-- The corner's shadow: its atlas at its own size (else L.mm.hide.shadow's), mirrored for a corner on the map's left;
-- on the layer's own frame, so under the chain's drawer (its children) as it is under the map's.
local function buildShadow(over)
	local sh = over:CreateTexture(nil, "BACKGROUND")
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("MapCornerShadow-Right")
	if not (info and ns.Atlas(sh, "MapCornerShadow-Right")) then
		sh:Hide()
		return nil
	end
	sh.info = info
	sh.coords = sh.GetTexCoord and { sh:GetTexCoord() } or {} -- the atlas's corners (UL, LL, UR, LR); GetAtlasInfo gives none on this client
	return sh
end

local function buildHide()
	local b = CreateFrame("Button", nil, F.mmOver)
	F.listToggle = b
	b:RegisterForClicks("LeftButtonUp")
	b:SetHighlightTexture(HILIGHT, "ADD")
	F.listShadow = buildShadow(F.mmOver)
	b:SetScript("OnEnter", hideTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", function(self)
		ns.SetListHidden(not ns.ListHidden())
		if self:IsMouseOver() then
			hideTip(self) -- its new words under the pointer
		end
	end)
end

-- The arrow's art for the list's state, its box and the shadow's, and C1's seam and join (none with the list hidden;
-- the panel's own parts: ns.PlaceSwap), from ns.PlaceMapMode: only when one of them changed.
local function placeHide(B)
	local b, X = F.listToggle, B.hide
	if not (b and X) then
		return
	end
	local key = table.concat({ tostring(B.hidden), B.side, X.x, X.y, X.w, L.k or 1 }, "|")
	if b.key == key then
		return
	end
	b.key = key
	if F.seamParts then
		F.seamParts[1]:SetShown(not B.hidden)
	end
	if F.headJoin then
		F.headJoin:SetShown(not B.hidden)
	end
	local dir = ns.ListArrow(B.hidden, B.side)
	if b.dir ~= dir then
		b.dir = dir
		b:SetNormalTexture(ARROW:format(dir, "Up"))
		b:SetPushedTexture(ARROW:format(dir, "Down"))
	end
	ns.Place(b, ns.frame, X.x, X.y, X.w, X.h)
	local sh = F.listShadow
	if sh then
		local info, S = sh.info, L.mm.hide.shadow
		local w, h = info.width or S.w, info.height or S.h
		local c = X.corner
		ns.Place(sh, ns.frame, X.right and (c.x - w) or c.x, c.y - h, w, h)
		local q = sh.coords
		if #q == 8 then -- mirrored: the right corners where the left were
			if X.right then
				sh:SetTexCoord(unpack(q))
			else
				sh:SetTexCoord(q[5], q[6], q[7], q[8], q[1], q[2], q[3], q[4])
			end
		end
	end
end

-- Hides or shows the quest list (saved), the window laid out again at once (the user: instant). The window keeps
-- the map where it is on screen: its left edge with the list on the right, its right edge with the list on the left.
-- noDraw: the caller draws (ns.OpenSwap). True when the window was laid out.
function ns.SetListHidden(on, noDraw)
	on = on and true or false
	if on == ns.ListHidden() then
		return false
	end
	ns.SaveListHidden(on)
	local f = ns.frame
	if not (f and F.mode) then
		return false
	end
	local right = ns.MapSide() == "left" and f:GetRight()
	ns.ApplyMode(noDraw)
	local now = right and f:GetRight()
	if now then
		local left, top = f:GetLeft(), f:GetTop()
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (right - now), top)
		ns.SaveWindowPoint()
	end
	return true
end

-- A quest opened while the list is hidden brings it back, its page shown (the user's pick): true when laid out
-- (ns.OpenSwap, UI/Frame/Swap.lua). Undrawn, the XP bar is still drawn at its new width: the pick's draw (the list,
-- the page) leaves it.
function ns.ShowListForQuest(noDraw)
	if not (ns.ListHidden() and ns.SetListHidden(false, noDraw)) then
		return false
	end
	if noDraw and ns.M then
		ns.RenderXP()
	end
	return true
end

----------------------------------------
-- The breadcrumbs: World, the continent, the zone (Blizzard's nav bar when the client has it, else a line of text)
----------------------------------------
local function buildBand(f)
	local band = ns.Header(0, 1, f)
	F.mmBand = band
	local nav
	local init = rawget(_G, "NavBar_Initialize")
	if type(init) == "function" then
		local ok, bar = pcall(CreateFrame, "Frame", nil, band, "NavBarTemplate")
		if ok and bar and bar.home and bar.overflow then
			if pcall(init, bar, "NavButtonTemplate", { name = rawget(_G, "WORLD") or "World" }, bar.home, bar.overflow) then
				nav = bar
			else
				bar:Hide()
			end
		end
	end
	F.mmNav = nav
	-- where the crumbs go: ours, or the docked map's own nav bar; and the docked map's filter button (UI/Frame/MapDock.lua)
	F.mmCrumbSlot = CreateFrame("Frame", nil, band)
	F.mmFilterSlot = CreateFrame("Frame", nil, band)
	band.text = ns.Text(band, L.mm.crumb.font, C.gold)
	band.text:SetShown(nav == nil)
end

local function renderCrumbs(ctx)
	local names = ns.MapCrumbs(ctx)
	local key = table.concat(names, "\n")
	if F.mmCrumbKey == key then
		return
	end
	F.mmCrumbKey = key
	local nav = F.mmNav
	if nav then
		NavBar_Reset(nav)
		for i, n in ipairs(names) do
			NavBar_AddButton(nav, { name = n, id = i })
		end
		for _, b in ipairs(nav.navList or {}) do
			b:EnableMouse(false) -- a label of where the map is, not a way round it (yet)
		end
		return
	end
	local world = rawget(_G, "WORLD") or "World"
	F.mmBand.text:SetText(world .. (names[1] and ("  \194\183  " .. table.concat(names, "  \194\183  ")) or ""))
end

----------------------------------------
-- Building (the first time Map mode shows) and placing
----------------------------------------
local function buildMapMode()
	if F.mmMap then
		return
	end
	local f = ns.frame
	local host = CreateFrame("Frame", nil, f)
	F.mmMap = host
	host:EnableMouse(true)
	local bg = host:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(host)
	ns.PaintSolid(bg, C.mapBg)
	host.note = ns.Text(host, L.head.font, C.headLabel)
	host.note:SetPoint("CENTER", host, "CENTER", 0, 0)
	host.note:Hide()
	host:SetScript("OnMouseUp", function()
		ns.MapDock.Reopen() -- the game's map shut, or open on its own: a click asks for it again
	end)
	buildBand(f)
	ns.BuildMapChain(f) -- UI/Frame/MapChain.lua
	buildMax(f)
	buildCover(f)
	buildHide()
	ns.ApplyLevels()
	ns.LevelMapOver()
end

-- Map mode's parts on L.mmBox (Core/Layout/MapMode.lua).
function ns.PlaceMapMode()
	if not (ns.InMapMode() and L.mmBox) then
		return
	end
	local f, B, H, R = ns.frame, L.mmBox, L.head, L.mm.crumb
	ns.PlaceBox(F.mmMap, f, B.map)
	local band = F.mmBand
	ns.PlaceBox(band, f, B.band)
	local cap = B.band.h - H.line
	band.fill:SetHeight(U(cap))
	-- the bar centred in the band (flush with its fill); the filter button at the band's end, centred in the fill
	-- (both at R.scale: their sizes are Blizzard's, times it here; our own nav bar's place is in its own units)
	local x, Fl, s = (B.side == "right") and R.ring or R.pad, R.filter, R.scale
	local size = Fl.size * s
	local w = math.min(B.band.w - x - Fl.r - size - Fl.gap * s, 600)
	local y = (cap - R.bar * s) / 2
	ns.Place(F.mmCrumbSlot, band, x, y, w, R.bar * s)
	if F.mmNav then
		F.mmNav:SetScale(s)
		ns.Place(F.mmNav, band, x / s, y / s, w / s, R.bar)
	end
	ns.Place(F.mmFilterSlot, band, B.band.w - Fl.r - size, (cap - size) / 2, size, size)
	ns.Anchor(band.text, "LEFT", band, "TOPLEFT", U(x), -U(cap / 2))
	placeHide(B)
end

----------------------------------------
-- Switching: ns.ApplyMode (the settings' setter calls it, and Boot when Map mode was saved)
----------------------------------------
-- Laying out: ns.ApplyMode (Boot, and the settings' setters for Map mode's options)
----------------------------------------
-- Lays the window out with Map mode's options (side, chain, Swap's view: UI/Frame/Swap.lua, the quest list hidden);
-- the first call builds Map mode's parts. The window keeps its top-left where it is. noDraw: the caller draws.
function ns.ApplyMode(noDraw)
	local f = ns.frame
	if not f then
		return
	end
	local first = F.mode == nil
	if first then
		buildMapMode()
		F.mode = "map"
		if f.SetTitle then
			f:SetTitle(title())
		end
	end
	local left, top = f:GetLeft(), f:GetTop()
	L.SetMapLayout({ side = ns.MapSide(), chain = ns.MapChain(), swap = ns.SwapView(), hidden = ns.ListHidden() })
	L.CutFooter(not ns.XPShow()) -- the XP bar off: the window closes up under the panes (Core/Layout/Settings.lua)
	if not first and left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		ns.SaveWindowPoint()
	end
	F.mmCrumbKey = nil
	ns.Relayout(noDraw)
end

----------------------------------------
-- Rendering: the band over the map (from ns.RenderDrawer, which draws Map mode's map)
----------------------------------------
-- ctx: the map's (nil without a quest or without Questie).
function ns.RenderMapBand(ctx)
	if not ns.InMapMode() then
		return
	end
	local Dock = ns.MapDock
	local note = Dock.Note()
	F.mmMap.note:SetText(note or "")
	F.mmMap.note:SetShown(note ~= nil)
	ns.RenderMapRest(F.mmMap, note, ctx) -- a placeholder map under the note (UI/Frame/MapPlace.lua)
	-- the game's map brings its own crumbs (its nav bar, in the same place): ours only while it isn't here
	local ours = not Dock.Busy()
	if F.mmNav then
		F.mmNav:SetShown(ours)
	end
	F.mmBand.text:SetShown(ours and F.mmNav == nil)
	if ours then
		renderCrumbs(ctx)
	end
end
