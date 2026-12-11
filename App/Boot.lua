-- Clean Quest Log: building at PLAYER_LOGIN in today's order (the window, the areas, levels, the saved state, the
-- keys), the key and combat handlers, and the Kerzo notice.
local _, ns = ...
local I = ns.Input

------------------------------------------------------------------------------------------------------------------------
-- Building, at PLAYER_LOGIN
------------------------------------------------------------------------------------------------------------------------
function I.Build()
	if ns.frame then
		return
	end
	local f = ns.BuildFrame()
	ns.BuildToolbar()
	ns.BuildList()
	ns.BuildPage()
	ns.BuildSections()
	ns.BuildXP()
	ns.BuildButtons()
	ns.BuildDrawer()
	ns.ApplyTheme() -- a saved painted theme (classic: nothing to do)
	ns.ApplyLevels()
	f:HookScript("OnShow", I.OnShow)
	f:HookScript("OnHide", I.OnHide)
	ns.RestoreDrawerWant()
	ns.RestoreSelection()

	I.BuildKeys()

	I.ApplyToggleKeys()
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Kerzo Classic Quest Log") then
		ns.Print("Kerzo Classic Quest Log is also loaded. Both add-ons bind the quest log key; disable one of them.")
	end
end

ns.On("PLAYER_LOGIN", function()
	I.Build()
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
