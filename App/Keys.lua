-- Clean Quest Log: the keys: the L key, the Esc catcher and its order, the arrow keys over the list, and their frames.
local _, ns = ...
local F = ns.F
local I = ns.Input

----------------------------------------
-- The L key: a hidden button clicked by override bindings on the TOGGLEQUESTLOG keys, acting on one half. A secure one:
-- first it clicks Blizzard's close button on the docked map (F.shut, UI/Map/MapDockPanel.lua; disabled while no map is
-- docked), so the game shuts its map in combat too; then our toggle, by what the press found open. Its parent is
-- UIParent: anything it hung on would be locked in combat with it.
----------------------------------------
local function rightHalf(down)
	return (down and true or false) == (GetCVarBool("ActionButtonUseKeyDown") and true or false)
end

local function pressButton(name, script, fn, template)
	local b = CreateFrame("Button", name, UIParent, template)
	if not template then
		b:Hide()
		b:RegisterForClicks("AnyDown", "AnyUp")
	end
	b:SetScript(script, function(_, _, down)
		if rightHalf(down) then
			fn()
		end
	end)
	return b
end

local function toggleButton()
	local open
	local b = pressButton("CleanQuestLogToggleButton", "PostClick", function()
		if open then
			ns.Hide()
		else
			ns.Show()
		end
	end, "SecureActionButtonTemplate")
	b:SetScript("PreClick", function()
		open = ns.frame and ns.frame:IsShown()
	end)
	I.toggle = b
end

local owed -- asked for in a fight: bound once it ends

function I.ApplyToggleKeys()
	owed = InCombatLockdown()
	if owed then
		return
	end
	local keys = { GetBindingKey("TOGGLEQUESTLOG") }
	local sig = table.concat(keys, ",")
	if sig == I.keySig then
		return
	end
	I.toggle:Hide() -- (these four are refused in combat, on a /reload in a fight too)
	I.toggle:RegisterForClicks("AnyDown", "AnyUp")
	I.toggle:SetAttribute("type", "click")
	I.toggle:SetAttribute("clickbutton", F.shut)
	ClearOverrideBindings(I.keyOwner)
	for _, key in ipairs(keys) do
		SetOverrideBindingClick(I.keyOwner, true, key, "CleanQuestLogToggleButton", "LeftButton")
	end
	I.keySig = sig
end

-- Not ours after all (the window didn't build, App/Boot.lua): the game's own log on its keys.
function I.DropToggleKeys()
	if I.keyOwner and not InCombatLockdown() then
		ClearOverrideBindings(I.keyOwner)
	end
	I.keyOwner, owed = nil, nil
end

ns.On("UPDATE_BINDINGS", function()
	if I.keyOwner then
		I.ApplyToggleKeys()
	end
end)

----------------------------------------
-- Esc: a hidden catcher in UISpecialFrames; one Esc closes the whole window, as one piece: the abandon popup, Swap's
-- quest page, the Map pane (saved as cdb.drawerWant) and the docked map go with it (the user, 14 Dec 2026: "escape
-- should just exit the entire thing"). The game's Esc (CloseAllWindows) shuts its UI panels, the docked map with them,
-- and UISpecialFrames in the same press, so no step could keep the map. Never RegisterGameMenuEscHandler from here: its
-- table.sort runs in our code and the game's own Esc handlers then run tainted (in game, 14 Dec 2026: SpellStopCasting
-- and SpellStopTargeting refused on every Esc).
----------------------------------------
----------------------------------------
-- Arrow keys: override bindings only while over the list (not while Swap's quest page hides it) or over one of the settings'
-- controls (round 75, UI/Options/OptionsHand.lua), out of combat; a secure owner clears them on combat.
----------------------------------------
I.arrows = false -- or which of these are on
local ARROWS = {
	list = { UP = "CleanQuestLogUpButton", DOWN = "CleanQuestLogDownButton" },
	row = { LEFT = "CleanQuestLogLessButton", RIGHT = "CleanQuestLogMoreButton" },
	lines = { LEFT = "CleanQuestLogLessButton", RIGHT = "CleanQuestLogMoreButton", UP = "CleanQuestLogLineUpButton",
		DOWN = "CleanQuestLogLineDownButton" },
}

function I.ClearArrows()
	if I.arrows and not InCombatLockdown() then
		ClearOverrideBindings(I.arrowOwner)
	end
	I.arrows = false
end

local function wanted()
	local f = ns.frame
	if not (f and f:IsShown()) then
		return false
	end
	local n = ns.Opt.KeysFor()
	local want = n and (n > 1 and "lines" or "row") or not ns.SwapOpen() and F.list and F.list:IsMouseOver() and "list"
	return want and not ns.InCombat() and want or false -- the fight asked about last: this runs all the time
end

function I.ArrowCheck()
	local want = wanted()
	if want ~= I.arrows then
		I.ClearArrows()
		for key, button in pairs(want and ARROWS[want] or {}) do
			SetOverrideBindingClick(I.arrowOwner, true, key, button, "LeftButton")
		end
		I.arrows = want
	end
end

ns.On("PLAYER_REGEN_DISABLED", I.ClearArrows) -- mostly the lockdown comes after it; else the secure snippet clears them
ns.On("PLAYER_REGEN_ENABLED", function()
	if I.arrowOwner then
		ClearOverrideBindings(I.arrowOwner)
		I.arrows = false
	end
	if owed then
		I.ApplyToggleKeys()
	end
end)

----------------------------------------
-- Building the keys: their owner frame and its buttons
----------------------------------------
function I.BuildKeys()
	I.keyOwner = CreateFrame("Frame", "CleanQuestLogKeyOwner", UIParent)
	ns.MapDock.BuildShut()
	toggleButton()
	pressButton("CleanQuestLogUpButton", "OnClick", function()
		if ns.MoveSelection then
			ns.MoveSelection(-1)
		end
	end)
	pressButton("CleanQuestLogDownButton", "OnClick", function()
		if ns.MoveSelection then
			ns.MoveSelection(1)
		end
	end)
	for name, d in pairs({ Less = { -1, 0 }, More = { 1, 0 }, LineUp = { 0, -1 }, LineDown = { 0, 1 } }) do
		pressButton("CleanQuestLog" .. name .. "Button", "OnClick", function()
			ns.Opt.Key(d[1], d[2])
		end)
	end

	local esc = CreateFrame("Frame", "CleanQuestLogEscCatcher", UIParent)
	I.esc = esc
	esc:Hide()
	UISpecialFrames[#UISpecialFrames + 1] = "CleanQuestLogEscCatcher"
	esc:SetScript("OnHide", function(self)
		if not self:IsShown() then -- (else the whole UI is hidden, Alt+Z: the window's own OnHide shuts it)
			ns.Hide() -- Esc: the whole window, in one press
		end
	end)

	local owner = CreateFrame("Frame", "CleanQuestLogArrowOwner", WorldFrame, "SecureHandlerStateTemplate")
	I.arrowOwner = owner
	owner:SetAttribute("_onstate-combat", [[
		if newstate == "combat" then
			self:ClearBindings()
		end
	]])
	RegisterStateDriver(owner, "combat", "[combat]combat;peace")
end
