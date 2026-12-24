-- Clean Quest Log: the window (ButtonFrameTemplate), its opaque face, frame levels, and the drag with its saved
-- position. BuildFrame builds the rest in order (FrameArt, TitleBar).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

----------------------------------------
-- Levels: window L; face L+10; every other child L+12 and up; the sections' seams L+20; the XP bar's top layer L+22;
-- the NineSlice and its gild L+24, over all of that, so the inner art runs under the border (Blizzard's way of setting
-- a bar into a frame); the title bar's stone, inside its metal, L+25 (BarArt.lua); what sits on the border over it at L+26 (the book's ring, its corner L+27, the title,
-- the title-bar buttons, the chrome); the popup L+30. Re-run whenever L changes.
----------------------------------------
-- On the border, over the NineSlice: the template's frames and ours (F keys), those that exist.
local OVER_TEMPLATE = { "TitleContainer", "PortraitContainer", "CloseButton" }
local OVER_F = { "ring", "chrome", "cog", "lock", "maxBtn", "arrow", "maxCover", "shutCover",
	"editSwitch" }

local function overBorder(f)
	local out = {}
	for _, key in ipairs(OVER_TEMPLATE) do
		out[#out + 1] = f[key]
	end
	for _, key in ipairs(OVER_F) do
		out[#out + 1] = F[key]
	end
	return out
end

function ns.ApplyLevels()
	local f = ns.frame
	if not f then
		return
	end
	local base = f:GetFrameLevel()
	F.level = base
	local special = {}
	ns.SetTreeLevel(F.face, base + 10)
	special[F.face] = true
	if f.NineSlice then
		special[f.NineSlice] = true
	end
	if F.popup then
		special[F.popup] = true
	end
	if F.seams then
		special[F.seams] = true
	end
	if F.titleArt then
		special[F.titleArt] = true
	end
	local over = overBorder(f)
	for _, fr in ipairs(over) do
		special[fr] = true
	end
	for _, child in ipairs({ f:GetChildren() }) do
		if not special[child] then
			ns.SetTreeLevel(child, base + 12)
		end
	end
	if F.seams then
		ns.SetTreeLevel(F.seams, base + 20)
	end
	if F.xpf then
		ns.SetTreeLevel(F.xpf.top, base + 22)
	end
	if f.NineSlice then
		ns.SetTreeLevel(f.NineSlice, base + 24)
	end
	if F.titleArt then
		ns.SetTreeLevel(F.titleArt, base + 25)
	end
	for _, fr in ipairs(over) do
		ns.SetTreeLevel(fr, base + 26)
	end
	if F.popup then
		ns.SetTreeLevel(F.popup, base + 30)
	end
	ns.Stack(true)
end

-- A frame made after the window (a pooled row) gets its level from the same rule: its parent's level + 1.
function ns.LevelNew(frame)
	local parent = frame:GetParent()
	if parent then
		ns.SetTreeLevel(frame, parent:GetFrameLevel() + 1)
	end
end

----------------------------------------
-- One stack (the user, 14 Dec 2026: the whole window acts as one layer): the window, Blizzard's docked map
-- (UI/Frame/MapDock.lua) and the layer over the map (F.mmOver, UI/Frame/MapChain.lua) share the window's strata and
-- are raised together, in that order, so another window lies under all of it or over all of it: whichever was raised
-- last, as with Blizzard's own windows (a window in a higher strata, as some add-ons' are, always lies over it).
-- This client draws toplevel frames of a strata in the order they were raised (GetRaisedFrameLevel), whatever their
-- frame levels (in game, 14 Dec 2026: a click on the window put its face over the map, at frame levels 11 against 32);
-- a click raises the toplevel frame under it, and the game raises its map when it shows or sets it. So when one of
-- the three was raised, ns.Stack raises all three again in order. It runs once after each click anywhere while the
-- window shows (GLOBAL_MOUSE_DOWN, on the next OnUpdate: after the game's raise, before the frame draws), on each tick
-- of the dock's watch, and on a show, a dock or new levels (force). A raise of another window moves none of ours.
-- The game's own raise of its map is not a click on ours: its panel manager raises every open panel in order (left,
-- the map; then center, right) whenever one opens or shuts, so a panel just opened comes after the map. Ours go where
-- the map went and those panels are raised again after ours, in the game's order (the character pane opened over the
-- window stays over it). Raise is what a click on them does; a protected panel is left as it is in combat.
----------------------------------------
local stack = {} -- the raised levels seen last: a (window), m (docked map), v (the layer over the map)
local stacking

local function deepest(frame)
	local n = frame:GetFrameLevel()
	for _, child in ipairs({ frame:GetChildren() }) do
		n = math.max(n, deepest(child))
	end
	return n
end

-- The levels in the layer over the map (UI/Frame/MapChain.lua) from its own: the quest list's hide arrow (UI/Frame/
-- Mode.lua) just over it, so over the map; the chain pane over the arrow (the user, 21 Dec 2026: the arrow "should be
-- underneath the quest chain frame"), the drawer's edge over the pane; the button back to a zone (MapBack.lua) over the map
-- as the arrow, the small map (MapSmall.lua) over all of it.
function ns.LevelMapOver()
	local h = F.mmOver
	if not (h and F.drawer and F.mmEdge) then
		return
	end
	local base = h:GetFrameLevel()
	ns.SetTreeLevel(h, base)
	if F.listToggle then
		F.listToggle:SetFrameLevel(base + 1)
	end
	if F.mmClip then -- what the drawer slides in (SwapGlide.lua), at the drawer's level
		F.mmClip:SetFrameLevel(base + 2)
	end
	ns.SetTreeLevel(F.drawer, base + 2)
	F.mmEdge:SetFrameLevel(deepest(F.drawer) + 1)
	if F.mapSmall then
		ns.SetTreeLevel(F.mapSmall, F.mmEdge:GetFrameLevel() + 1)
	end
end

local function raised(frame)
	return frame.GetRaisedFrameLevel and frame:GetRaisedFrameLevel() or frame:GetFrameLevel()
end

local PANELS = { "left", "center", "right", "doublewide", "fullscreen" }

-- The game's open panels other than its map that it raised after the map (raised level over m), in that order.
local function panelsAfter(w, m)
	local get, out = rawget(_G, "GetUIPanel"), {}
	if type(get) ~= "function" then
		return out
	end
	for _, key in ipairs(PANELS) do
		local p = get(key)
		if p and p ~= w and p:IsShown() and raised(p) > m then
			out[#out + 1] = p
		end
	end
	table.sort(out, function(x, y)
		return raised(x) < raised(y)
	end)
	return out
end

-- The raise itself: the window f, the docked map w (at m), the layer o, the panels after the map, the settings window.
local function raiseAll(f, w, o, force, m)
	local after = (w and not force and m ~= stack.m) and panelsAfter(w, m) or {} -- none after a click on the map
	local strata = f:GetFrameStrata()
	f:Raise()
	if w then
		w:SetFrameStrata(strata)
		w:Raise()
	end
	if o then
		o:SetFrameStrata(strata)
		o:Raise()
	end
	for _, p in ipairs(after) do
		if not (ns.InCombat() and p.IsProtected and p:IsProtected()) then
			p:Raise()
		end
	end
	for _, key in ipairs({ "options", "edit" }) do -- the settings window, Edit mode: over the map (UI/Options/, UI/Edit/)
		local over = F[key]
		if over and over:IsShown() then
			over:SetFrameStrata(strata)
			over:Raise()
		end
	end
	stack.a, stack.m, stack.v = raised(f), w and raised(w), o and raised(o)
end

-- force: raise the three in order now (a show, a dock, new levels). True when it raised them. An error in the raise is
-- kept (ST1) and the flag cleared, so the next call raises again (before, one error stopped every raise till /reload).
function ns.Stack(force)
	local f, o = ns.frame, F.mmOver
	if not f or stacking or not f:IsShown() then
		return false
	end
	local D = ns.MapDock
	local w = D and D.Docked() and D.Map() or nil
	if w and ns.InCombat() and w.IsProtected and w:IsProtected() then
		w = nil -- the game's map is locked in combat: it keeps its place in the order till then
	end
	local a, m, v = raised(f), w and raised(w), o and raised(o)
	if not force and a == stack.a and m == stack.m and v == stack.v then
		return false
	end
	stacking = true
	local ok = ns.Try("stack", raiseAll, f, w, o, force, m)
	stacking = false
	return ok
end

-- After a click anywhere (the game raises a toplevel frame on the press), once, on the next OnUpdate.
local function watchRaises(f)
	local driver = CreateFrame("Frame")
	F.stackDriver = driver
	local function step(self)
		self:SetScript("OnUpdate", nil)
		ns.Stack()
	end
	driver:SetScript("OnEvent", function(self)
		self:SetScript("OnUpdate", step)
	end)
	f:HookScript("OnShow", function()
		pcall(driver.RegisterEvent, driver, "GLOBAL_MOUSE_DOWN")
		driver:SetScript("OnUpdate", step) -- the game raises a toplevel frame as it shows
	end)
	f:HookScript("OnHide", function()
		pcall(driver.UnregisterEvent, driver, "GLOBAL_MOUSE_DOWN")
		driver:SetScript("OnUpdate", nil)
	end)
end

----------------------------------------
-- Building
----------------------------------------
local function savePoint(f)
	local point, _, rel, x, y = f:GetPoint(1)
	if point then
		ns.SavePoint(point, rel, x, y)
	end
end

local function cursorInTitle(f)
	local _, y = GetCursorPosition()
	local top = f:GetTop()
	if not (y and top) then
		return false
	end
	y = y / f:GetEffectiveScale()
	return top - y <= U(L.titleDrag.h)
end

-- Saves the window's place after a move.
function ns.SaveWindowPoint()
	savePoint(ns.frame)
end

----------------------------------------
-- The window's scale: the art's 1 / k times the settings window's Scale (80 to 120 %; 100 = today's)
----------------------------------------
function ns.WindowScale(v) -- v: at that Scale
	return 1 / L.k * (v or ns.Scale()) / 100
end

-- A new scale: the window keeps its top-left where it is on screen; the popup, the settings window, the layer over the
-- map and Blizzard's docked map follow, then the lay-out again (ns.ApplyMode). The layer goes first: the chain's text
-- fitted at its old scale stayed cut at the new one (the settings review, 17 Dec 2026).
function ns.ApplyScale()
	local f = ns.frame
	if not f then
		return
	end
	local s = ns.WindowScale()
	if math.abs(f:GetScale() - s) < 1e-6 then
		return
	end
	local left, top, was = f:GetLeft(), f:GetTop(), f:GetEffectiveScale()
	f:SetScale(s)
	if left and top then
		local k = was / f:GetEffectiveScale()
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * k, top * k)
		ns.SaveWindowPoint()
	end
	if F.popup then
		F.popup:SetScale(s)
	end
	local D = ns.MapDock
	if F.options then -- the settings window: a toplevel of its own (above the docked map), at the window's scale
		F.options:SetScale(s)
	end
	if F.edit then -- Edit mode's layer (UI/Edit/EditMode.lua)
		F.edit:SetScale(s)
	end
	if F.mmOver then -- the layer over the map (UI/Frame/MapChain.lua): at the new scale before the lay-out fits its text
		F.mmOver:SetScale(s)
	end
	local w = D and D.Docked() and D.Map()
	if w and not (ns.InCombat() and w.IsProtected and w:IsProtected()) then
		D.Place(w)
		D.Refresh()
	elseif w then
		D.stale = true -- locked in combat: the watcher fits it to the new scale after (UI/Frame/MapDockWatch.lua)
	end
	ns.ApplyMode()
end

function ns.BuildFrame()
	local f = CreateFrame("Frame", "CleanQuestLogFrame", UIParent, "ButtonFrameTemplate")
	ns.frame = f
	F.window = f
	f:SetSize(U(L.win.w), U(L.win.h))
	f:SetScale(ns.WindowScale())
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:Hide()
	local p = ns.db.point
	f:ClearAllPoints()
	if p and p[1] then
		f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
	else
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
	if f.Inset then
		f.Inset:Hide()
	end

	-- The face: an opaque, mouse-enabled frame over the window's rectangle. The template's regions move to it (font
	-- strings to the chrome frame), so nothing under it (the drawer) draws or takes input inside the window.
	local face = CreateFrame("Frame", nil, f)
	F.face = face
	face:SetAllPoints(f)
	face:EnableMouse(true)
	local chrome = CreateFrame("Frame", nil, f)
	F.chrome = chrome
	chrome:SetAllPoints(f)
	chrome:EnableMouse(false)
	F.faceRegions = {}
	for _, region in ipairs({ f:GetRegions() }) do
		if region:IsObjectType("FontString") then
			region:SetParent(chrome)
		else
			region:SetParent(face)
			F.faceRegions[#F.faceRegions + 1] = region
		end
	end
	face:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" and ns.Unlocked() and cursorInTitle(f) then
			F.moving = true
			f:StartMoving()
		end
	end)
	face:SetScript("OnMouseUp", function()
		if F.moving then
			F.moving = false
			f:StopMovingOrSizing()
			ns.SaveWindowPoint()
			ns.RenderDrawer() -- its grooves on whole pixels where it stands now (UI/Frame/Groove.lua)
		end
	end)

	ns.BuildFrameStone(f, face)
	ns.BuildTitleBar(f, face)
	ns.BuildFrameGild(f)
	ns.BuildTitleArt(f) -- BarArt.lua
	ns.BuildRing(f)
	watchRaises(f)
	return f
end

-- The title row and what follows the window's width: the close box, the cog, the lock, the maximise button, the
-- seams and the line over the headers. The title, the NineSlice and the stone follow by themselves.
function ns.PlaceTitleRow()
	local f = ns.frame
	ns.PlaceTitleArt()
	if F.close then
		ns.Place(F.close, f, L.close.x, L.close.y, L.close.w, L.close.h)
	end
	if F.cog then
		ns.Place(F.cog, f, L.cog.x, L.cog.y, L.cog.w, L.cog.h)
	end
	if F.lock then
		ns.Place(F.lock, f, L.lock.x, L.lock.y, L.lock.w, L.lock.h)
	end
	if ns.PlaceTitleButtons then
		ns.PlaceTitleButtons() -- Map mode's maximise (UI/Frame/Mode.lua)
	end
	ns.PlaceEditSwitch() -- UI/Edit/EditSwitch.lua
	ns.PlaceSeams()
	if F.headTopLine then
		local S = L.sec
		ns.Place(F.headTopLine, f, S.xl, L.head.topLine, S.xr - S.xl, L.head.line)
	end
end
