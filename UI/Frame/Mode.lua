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
end

-- The maximise button right beside the close box (Layout mm.max: L.SetMapLayout puts the lock and cog left of it).
function ns.PlaceTitleButtons()
	if F.maxBtn then
		local X = L.mm.max
		ns.Place(F.maxBtn, ns.frame, X.x, L.close.y, X.w, X.h)
	end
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
	bg:SetColorTexture(C.mapBg[1], C.mapBg[2], C.mapBg[3], 1)
	host.note = ns.Text(host, L.head.font, C.headLabel)
	host.note:SetPoint("CENTER", host, "CENTER", 0, 0)
	host.note:Hide()
	host:SetScript("OnMouseUp", function()
		ns.MapDock.Reopen() -- the game's map shut, or open on its own: a click asks for it again
	end)
	buildBand(f)
	ns.BuildMapChain(f) -- UI/Frame/MapChain.lua
	buildMax(f)
	ns.ApplyLevels()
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
end

----------------------------------------
-- Switching: ns.ApplyMode (the settings' setter calls it, and Boot when Map mode was saved)
----------------------------------------
-- Laying out: ns.ApplyMode (Boot, and the settings' setters for Map mode's options)
----------------------------------------
-- Lays the window out with Map mode's options (side, chain, Swap's view: UI/Frame/Swap.lua); the first call
-- builds Map mode's parts. The window keeps its top-left where it is.
function ns.ApplyMode()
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
	L.SetMapLayout({ side = ns.MapSide(), chain = ns.MapChain(), swap = ns.SwapView() })
	L.CutFooter(not ns.XPShow()) -- the XP bar off: the window closes up under the panes (Core/Layout/Settings.lua)
	if not first and left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		ns.SaveWindowPoint()
	end
	F.mmCrumbKey = nil
	ns.Relayout()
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
