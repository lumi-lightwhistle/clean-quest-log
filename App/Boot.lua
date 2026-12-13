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
	local w = ns.Widths()
	ns.Layout.SetWidths(w.list, w.page, w.chain) -- every box at the pane widths before anything is placed
	ns.Layout.SetHeight(ns.Height()) -- and at the window's height (M4)
	local f = ns.BuildFrame()
	ns.BuildToolbar()
	ns.BuildList()
	ns.BuildPage()
	ns.BuildSections()
	ns.BuildXP()
	ns.BuildButtons()
	ns.BuildDrawer()
	ns.BuildResize() -- UI/Frame/Resize.lua: the lock and the handles
	ns.ApplyLevels()
	f:HookScript("OnShow", I.OnShow)
	f:HookScript("OnHide", I.OnHide)
	ns.RestoreDrawerWant()
	ns.RestoreSelection()

	I.BuildKeys()
	ns.Redirect.Install() -- App/Redirect.lua: quest requests to the game's log open this window

	I.ApplyToggleKeys()
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Kerzo Classic Quest Log") then
		ns.Print("Kerzo Classic Quest Log is also loaded. Both add-ons bind the quest log key; disable one of them.")
	end
end

ns.On("PLAYER_LOGIN", function()
	I.Build()
	I.StartWarmUp() -- the first open's work done ahead, once Questie is ready (App/Lifecycle.lua)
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
