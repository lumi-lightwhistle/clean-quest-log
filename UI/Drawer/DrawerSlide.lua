-- Clean Quest Log: opening and closing the chain drawer (PLAN.md 4.8, setDrawer / syncDrawer): the eased slide, the
-- wish (S.want) and step (S.step) the drawer owns, and Show on map.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The slide's easing
------------------------------------------------------------------------------------------------------------------------
-- CSS `ease` (cubic-bezier(.25, .1, .25, 1)), as the mock's transition.
local function ease(x)
	if x <= 0 then
		return 0
	elseif x >= 1 then
		return 1
	end
	local x1, y1, x2, y2 = 0.25, 0.1, 0.25, 1
	local t = x
	for _ = 1, 8 do
		local mt = 1 - t
		local bx = 3 * mt * mt * t * x1 + 3 * mt * t * t * x2 + t * t * t
		local dx = 3 * mt * mt * x1 + 6 * mt * t * (x2 - x1) + 3 * t * t * (1 - x2)
		if math.abs(dx) < 1e-6 then
			break
		end
		t = math.max(0, math.min(1, t - (bx - x) / dx))
	end
	local mt = 1 - t
	return 3 * mt * mt * t * y1 + 3 * mt * t * t * y2 + t * t * t
end
ns.Ease = ease

------------------------------------------------------------------------------------------------------------------------
-- Opening and closing (setDrawer / syncDrawer)
------------------------------------------------------------------------------------------------------------------------
local function place(D)
	local x = L.drawer.x + L.drawer.slide * ease(D.progress)
	F.drawer:ClearAllPoints()
	F.drawer:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", U(x), -U(L.drawer.y))
	-- A painted theme's frame reaches past the window's edge: the closed tab moves out with it, easing back to its
	-- own place as the drawer opens (THEMES-PLAN.md 8.3). Classic leaves the tab where BuildDrawer put it.
	local shift = ns.ThemeTabShift()
	if shift ~= 0 or F.tabShifted then
		ns.Place(F.tab, F.drawer, L.tab.x + shift * (1 - ease(D.progress)), L.tab.y, L.tab.w, L.tab.h)
		F.tabShifted = shift ~= 0
	end
end

-- Re-places the drawer and its tab where they are now (ns.ApplyTheme: a drawer at rest gets no slide step).
function ns.PlaceDrawer()
	place(F.drawerState)
end

local function tween(self, dt)
	local D = F.drawerState
	local step = dt / L.drawer.time
	if D.target > D.progress then
		D.progress = math.min(D.target, D.progress + step)
	else
		D.progress = math.max(D.target, D.progress - step)
	end
	place(D)
	if D.progress == D.target then
		self:SetScript("OnUpdate", nil)
		if D.target == 0 then
			F.drawerBody:Hide()
		end
	end
end

-- Moves the drawer toward open (true) or shut; instant skips the slide.
function ns.SlideDrawer(open, instant)
	local D = F.drawerState
	D.target = open and 1 or 0
	if open then
		F.drawerBody:Show()
	end
	F.tab.chevron:SetTexCoord(open and 1 or 0, open and 0 or 1, 0, 1)
	if instant or not ns.frame:IsShown() then
		D.progress = D.target
		place(D)
		F.drawer:SetScript("OnUpdate", nil)
		if not open then
			F.drawerBody:Hide()
		end
		return
	end
	if D.progress ~= D.target then
		F.drawer:SetScript("OnUpdate", tween)
	end
end

function ns.DrawerIsOpen()
	return F.drawerState.target > 0
end

-- The selected quest's chain, or nil (M3 fills this in through Questie).
function ns.SelectedChain()
	local S = ns.S
	return S.sel and ns.Questie.Chain(S.sel) or nil
end

function ns.HasChain()
	return ns.SelectedChain() ~= nil
end

function ns.SetDrawer(on)
	ns.S.want = on and true or false
	ns.SaveDrawerWant(ns.S.want)
	ns.SyncDrawer()
end

-- A new selection starts with its default step (UI/List/Selection.lua's SelectQuest).
function ns.ResetStep()
	ns.S.step = nil
end

-- The saved drawer wish, restored at login (App/Boot.lua).
function ns.RestoreDrawerWant()
	ns.S.want = ns.cdb.drawerWant
end

function ns.SyncDrawer(instant)
	ns.SlideDrawer(Logic.DrawerOpen(ns.S.want, ns.HasChain()), instant)
end

------------------------------------------------------------------------------------------------------------------------
-- Show on map: opens the game's world map at the NPC's zone, nothing more. The user asked (M3 in-game check) for no
-- waypoint, no TomTom and no route: PLAN.md 4.8's waypoint is deferred to a later milestone (BUILD-NOTES.md).
------------------------------------------------------------------------------------------------------------------------
-- Opens the world map at an NPC's place ({ name, zone, zoneID, x, y }). Returns the uiMapID shown, or nil with a toast
-- when the place has no map.
function ns.ShowOnMap(p)
	local map = p and p.zoneID and ns.Questie.UiMap(p.zoneID)
	local open = rawget(_G, "OpenWorldMap")
	if map and type(open) == "function" and pcall(open, map) then
		return map
	end
	ns.Toast("No map position for " .. (p and p.name or "?"))
	return nil
end
