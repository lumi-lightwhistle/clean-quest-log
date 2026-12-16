-- Clean Quest Log: the keys: the L key, the Esc catcher and its order, the arrow keys over the list, and their frames.
local _, ns = ...
local F = ns.F
local I = ns.Input

----------------------------------------
-- The L key: a hidden button clicked by override bindings on the TOGGLEQUESTLOG keys, acting on one half.
----------------------------------------
local function rightHalf(down)
	local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
	return (down and true or false) == (useDown and true or false)
end

local function pressButton(name, fn)
	local b = CreateFrame("Button", name, UIParent)
	b:Hide()
	b:RegisterForClicks("AnyDown", "AnyUp")
	b:SetScript("OnClick", function(_, _, down)
		if rightHalf(down) then
			fn()
		end
	end)
	return b
end

function I.ApplyToggleKeys()
	if InCombatLockdown() then
		I.pendingKeys = true
		return
	end
	I.pendingKeys = false
	local keys = { GetBindingKey("TOGGLEQUESTLOG") }
	local sig = table.concat(keys, ",")
	if sig == I.keySig then
		return
	end
	ClearOverrideBindings(I.keyOwner)
	for _, key in ipairs(keys) do
		SetOverrideBindingClick(I.keyOwner, true, key, "CleanQuestLogToggleButton", "LeftButton")
	end
	I.keySig = sig
end

----------------------------------------
-- Esc: a hidden catcher in UISpecialFrames; one Esc closes the whole window, as one piece: the abandon popup, Swap's
-- quest page, the Map pane (saved as cdb.drawerWant) and the docked map go with it (the user, 14 Dec 2026: "escape
-- should just exit the entire thing"). The game's Esc (CloseAllWindows) shuts its UI panels, the docked map with them,
-- and UISpecialFrames in the same press, so no step could keep the map. Never RegisterGameMenuEscHandler from here: its
-- table.sort runs in our code and the game's own Esc handlers then run tainted (in game, 14 Dec 2026: SpellStopCasting
-- and SpellStopTargeting refused on every Esc).
----------------------------------------
----------------------------------------
-- Arrow keys: override bindings only while over the list (not while Swap's quest page hides it), out of combat; a
-- secure owner clears them on combat.
----------------------------------------
I.arrows = false

function I.ClearArrows()
	if I.arrows and not InCombatLockdown() then
		ClearOverrideBindings(I.arrowOwner)
	end
	I.arrows = false
end

function I.ArrowCheck()
	local f = ns.frame
	local want = f and f:IsShown() and not ns.SwapOpen() and F.list and F.list:IsMouseOver() and not ns.InCombat()
	if want and not I.arrows then
		SetOverrideBindingClick(I.arrowOwner, true, "UP", "CleanQuestLogUpButton", "LeftButton")
		SetOverrideBindingClick(I.arrowOwner, true, "DOWN", "CleanQuestLogDownButton", "LeftButton")
		I.arrows = true
	elseif not want and I.arrows then
		I.ClearArrows()
	end
end

----------------------------------------
-- Building the keys: their owner frame and its buttons
----------------------------------------
function I.BuildKeys()
	I.keyOwner = CreateFrame("Frame", "CleanQuestLogKeyOwner", UIParent)
	pressButton("CleanQuestLogToggleButton", ns.Toggle)
	pressButton("CleanQuestLogUpButton", function()
		if ns.MoveSelection then
			ns.MoveSelection(-1)
		end
	end)
	pressButton("CleanQuestLogDownButton", function()
		if ns.MoveSelection then
			ns.MoveSelection(1)
		end
	end)

	local esc = CreateFrame("Frame", "CleanQuestLogEscCatcher", UIParent)
	I.esc = esc
	esc:Hide()
	UISpecialFrames[#UISpecialFrames + 1] = "CleanQuestLogEscCatcher"
	esc:SetScript("OnHide", function(self)
		if self.quiet or not ns.frame:IsShown() then
			return
		end
		ns.Hide() -- Esc: the whole window, in one press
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
