-- Clean Quest Log: building at PLAYER_LOGIN, and the Kerzo notice.
local _, ns = ...
local I = ns.Input

----------------------------------------
-- Building, at PLAYER_LOGIN
----------------------------------------
function I.Build()
	if ns.frame then
		return
	end
	ns.Arrange() -- where every part goes (UI/Frame/Mode.lua)
	local f = ns.BuildFrame()
	ns.BuildToolbar()
	ns.BuildList()
	ns.BuildPage()
	ns.BuildSections()
	ns.BuildButtons()
	ns.BuildDrawer()
	ns.BuildLock()
	f:HookScript("OnShow", I.OnShow)
	f:HookScript("OnHide", I.OnHide)
	ns.BuildPad() -- after those: the map is asked for before the controller comes, and goes before it leaves
	ns.WantChain(ns.cdb.drawerWant, true)
	ns.RestoreSelection()
	ns.BuildMapMode() -- the map's place and what lies over it, then the one layering walk (UI/Frame/Mode.lua)
	ns.Relayout(true)
	ns.Redraw()

	I.BuildKeys()
	ns.Redirect.Install()

	I.ApplyToggleKeys()
	if C_AddOns.IsAddOnLoaded("Kerzo Classic Quest Log") then
		ns.Print("Kerzo Classic Quest Log is also loaded. Both add-ons bind the quest log key; disable one of them.")
	end
end

-- A build step failing at login: the error is kept as "build" (ns.Try: it goes on to the game's error handler too),
-- one chat line says so, and the half-built window stands down (ns.frame unset), so L, the redirect, Toggle and
-- OpenQuest leave the game's own quest log in charge (the user's pick, 15 Dec 2026). Before, the add-on stayed
-- half-built and silent.
local function standDown()
	if ns.frame then
		ns.frame:Hide()
		ns.frame = nil
	end
	I.DropToggleKeys()
	ns.Print("couldn't start, so the game's own quest log is in use. /reload tries again.")
end

ns.On("PLAYER_LOGIN", function()
	if ns.Try("build", I.Build) then
		ns.Questie.WhenReady(ns.Questie.BecameReady)
		I.StartWarmUp()
	else
		standDown()
	end
end)
