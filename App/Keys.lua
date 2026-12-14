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
-- Esc: a hidden catcher in UISpecialFrames; each Esc hides it and its OnHide takes one step: the abandon popup, Swap's
-- quest page (back to the list, UI/Frame/Swap.lua), then the whole window. The Map pane is never a step (saved as
-- cdb.drawerWant).
----------------------------------------
local function escStep()
	if F.popup and F.popup:IsShown() then
		ns.Abandon.Close()
	elseif ns.SwapOpen() then
		ns.SwapBack()
	else
		ns.Hide()
		return
	end
	C_Timer.After(0, function()
		if ns.frame:IsShown() and not I.esc:IsShown() then
			I.esc:Show()
		end
	end)
end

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
		escStep()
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
