-- Clean Quest Log: building at PLAYER_LOGIN, the key and combat handlers, and the Kerzo notice.
local _, ns = ...
local I = ns.Input

----------------------------------------
-- Building, at PLAYER_LOGIN
----------------------------------------
function I.Build()
	if ns.frame then
		return
	end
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
	ns.RestoreDrawerWant()
	ns.RestoreSelection()
	ns.ApplyMode() -- Map mode's lay-out and, building its parts, the one layering walk (UI/Frame/Mode.lua)

	I.BuildKeys()
	ns.Redirect.Install()

	I.ApplyToggleKeys()
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Kerzo Classic Quest Log") then
		ns.Print("Kerzo Classic Quest Log is also loaded. Both add-ons bind the quest log key; disable one of them.")
	end
end

-- A build step failing at login: the error goes on to the game's error handler, one chat line says so, and the
-- half-built window stands down (ns.frame unset), so L, the redirect, Toggle and OpenQuest leave the game's own quest
-- log in charge (the user's pick, 15 Dec 2026). Before, the add-on stayed half-built and silent.
local function failed(err)
	ns.lastError = err
	local handler = rawget(_G, "geterrorhandler")
	if handler then
		handler()(err)
	end
	return err
end

local function standDown()
	if ns.frame then
		ns.frame:Hide()
		ns.frame = nil
	end
	if I.keyOwner and not InCombatLockdown() then
		ClearOverrideBindings(I.keyOwner)
	end
	I.keyOwner, I.pendingKeys = nil, nil
	ns.Print("couldn't start, so the game's own quest log is in use. /reload tries again.")
end

ns.On("PLAYER_LOGIN", function()
	if xpcall(I.Build, failed) then
		I.StartWarmUp()
	else
		standDown()
	end
end)
ns.On("UPDATE_BINDINGS", function()
	if I.keyOwner then
		I.ApplyToggleKeys()
	end
end)
ns.On("PLAYER_REGEN_DISABLED", function()
	if not InCombatLockdown() then
		I.ClearArrows()
	else
		I.arrows = false -- the secure snippet clears them
	end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	if I.arrowOwner then
		ClearOverrideBindings(I.arrowOwner)
		I.arrows = false
	end
	if I.pendingKeys then
		I.ApplyToggleKeys()
	end
end)
