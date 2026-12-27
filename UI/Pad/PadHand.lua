-- Clean Quest Log: the controller handed to the log and back, with the game's controller interface on (round 83, docs/decisions/gamepad.md;
-- what the client does: docs/agents/quirks/gamepad.md). The game's frame manager gets a plain frame of ours (`pad`) as a popup over its own map: with
-- one button (`spot`) that lies on whatever the pointer is on, so the game draws its pointer there. It never sees the log's frames.
--   the map     Left gives the pad back, and the same press, let through, moves the game on from its own quest list to its map; Right or B,
--               kept from it there, takes the pad again. So the map's own keys are all the game's.
--   a fight     the game takes no calls from add-ons then: the pad is given back as it starts, and comes back after it.
--   scrolling   the game's right stick scrolls a scroll frame of ours no one sees (`stick`); the log goes as far as that went.
-- Only the calls the game wraps for add-ons, none of them in a fight; its tables are read, never written, its functions never hooked.
local _, ns = ...
local F = ns.F
local P = ns.Pad

local pad, spot, stick
local focused = false -- the game says the log has the controller

----------------------------------------
-- What the game says
----------------------------------------
-- The controller interface is on: set as the UI loads, for as long as it runs.
function P.On()
	return InputUtil.IsGamepadUIEnabled() and true or false
end

-- The log is the player's with a controller too (Settings > General), not the game's own.
function ns.PadWanted()
	return P.On() and not ns.Setting("padStock")
end

-- The game refuses an add-on's calls by a restriction of its own that starts close to the lockdown, not with it. (Not ns.InCombat: that says
-- yes from the fight's first word on, while the pad can still be given back.)
local function restricted()
	return InCombatLockdown() or C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)
end
P.Restricted = restricted

-- f is one of the windows that can have the controller.
local function open(f)
	for _, one in ipairs(GamepadMode.FrameControlsManager.shownFrames) do
		if one == f then
			return true
		end
	end
	return false
end

local function held()
	return open(pad)
end

function P.Focused()
	return focused
end

----------------------------------------
-- Listening
----------------------------------------
-- A frame that takes the pad's presses keeps them all, unless it passes them on: turned off for the one kept, on again a frame later.
local passing = ns.EachFrame("controller", function()
	if not restricted() then
		pad:SetPropagateKeyboardInput(true)
	end
end)

local function listen(on)
	if not restricted() then
		if on then
			pad:SetPropagateKeyboardInput(true)
		end
		pad:EnableGamePadButton(on)
	end
end

-- The player is on the game's map in our slot, small: Right and B come back here.
local function onMap()
	local m, w = GamepadMode.FrameControlsManager, ns.MapDock.Here()
	return w and m.isUIFocused and m.focusedFrame == w and not ns.MapDock.Maxed(w)
end

local HOME = { PADDRIGHT = true, PAD2 = true }

local function down(_, key)
	if restricted() then
		return
	end
	local fn
	if focused then
		fn = P.KeyFor(key) -- PadKeys.lua
	elseif HOME[key] and onMap() then
		fn = P.Take
	end
	if fn then
		P.Hold(key, fn)
		pad:SetPropagateKeyboardInput(false) -- after it: taking the controller lets presses through
		passing:Go()
	end
end

-- A window has the controller in the log's stead (a chat box, the bags): as it shuts the game goes to the one furthest left, which may be the
-- map under the log. Then the log takes it again. Gone from it to the map by the player: it stays there.
local instead
local lent = ns.EachFrame("controller", function()
	local m, w = GamepadMode.FrameControlsManager, ns.MapDock.Here()
	local now = m.focusedFrame
	if focused or not held() or not m.isUIFocused then
		return false
	elseif now == w then
		if instead and not open(instead) then
			P.Take()
		end
		return false
	end
	instead = now
	return true
end)

----------------------------------------
-- A press held: once, then again and again (the D-pad's), as the game's
----------------------------------------
local FIRST, NEXT = 0.4, 0.11 -- seconds
local hold -- { key, fn, left (till the next), again (it has gone on) }

local holding = ns.EachFrame("controller", function(dt)
	if not (hold and focused) then
		return false
	end
	hold.left = hold.left - dt
	if hold.left <= 0 then
		hold.left, hold.again = NEXT, true
		hold.fn(true)
	end
	return hold ~= nil
end, function()
	hold = nil
end)

function P.Hold(key, fn)
	hold = P.Repeats(key) and { key = key, fn = fn, left = FIRST } or nil
	ns.Try("controller", fn)
	if hold then
		holding:Go()
	end
end

-- True while the D-pad runs on: what it passes isn't pointed at yet.
function P.Running()
	return hold ~= nil and hold.again == true
end

local function up(_, key)
	if hold and hold.key == key then
		hold = nil
	end
end

----------------------------------------
-- The right stick
----------------------------------------
local FAR = 100000 -- how long the scroll frame is: the stick never gets to its end before it is put back
local at -- where it stands

local function rewind()
	at = FAR / 2
	stick:SetVerticalScroll(at)
end

local function scrolled(_, v)
	local d = v - (at or v)
	at = v
	if d ~= 0 and focused then
		ns.Try("controller", P.Scroll, d * UIParent:GetEffectiveScale()) -- PadSteps.lua; in the screen's own pixels
		if at < FAR / 4 or at > FAR * 3 / 4 then
			rewind()
		end
	end
end

----------------------------------------
-- The two frames
----------------------------------------
local function build()
	-- On nothing, plain and never hidden: the game has nothing to tidy up on it, in a fight either.
	pad = CreateFrame("Frame")
	P.pad = pad
	pad:SetAllPoints(ns.frame)
	pad:SetFrameStrata("DIALOG")
	pad:EnableMouse(false)
	spot = CreateFrame("Button", nil, pad)
	P.spot = spot
	spot:EnableMouse(false)
	spot:SetSize(1, 1)
	spot:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", 0, 0)
	stick = CreateFrame("ScrollFrame")
	P.stick = stick
	stick:SetSize(1, 1)
	stick:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", 0, 0)
	stick:SetAlpha(0)
	local long = CreateFrame("Frame", nil, stick)
	long:SetSize(1, FAR)
	stick:SetScrollChild(long)
	SmartNavigation_MarkScrollFrameMaintainPreviousButtonOnScroll(stick)
	stick:SetScript("OnVerticalScroll", scrolled)
	pad:SetScript("OnGamePadButtonDown", down)
	pad:SetScript("OnGamePadButtonUp", up)
	-- Called by the game as the pad comes and goes, whoever moved it (the triggers step from window to window).
	function pad.FocusGamepad()
		focused = true
		listen(true)
		SmartNavigation:SetTargetButtonForFrame(pad, spot)
		SmartNavigation:SetScrollFrameForFrame(pad, stick)
		rewind()
		ns.Try("controller", P.Come)
	end
	function pad.UnfocusGamepad()
		focused, hold, instead = false, nil, nil
		lent:Go()
		ns.Try("controller", P.Rest)
	end
	-- B, unless it was kept: answered, or the game looks for a close button to press.
	function pad.SmartNavigationCloseHandler()
		ns.Try("controller", P.Back)
		return true
	end
end

----------------------------------------
-- Taking it, and giving it back
----------------------------------------
-- forget: the game's pointer remembers no frame of ours, or it looks it over again in a fight, which is refused.
local function give(forget)
	if pad and held() then
		GamepadMode.FrameControlsManager:FrameHidden(pad)
	end
	if pad and forget then
		SmartNavigation:RemovePanelInfo(pad)
	end
end

function P.Take()
	local m = GamepadMode.FrameControlsManager
	if not (ns.PadWanted() and ns.frame:IsShown()) or restricted() then
		return
	end
	if not pad then
		build()
	end
	if held() then
		if focused then
			return
		end
		m:FrameHidden(pad) -- one it still holds, it doesn't show again
	end
	m:HandlePopupShown(pad)
	listen(true)
end

-- To the game's map: its press goes on to the game (never kept: P.KeyFor gives nothing for it). False when there is none to go to.
function P.ToMap()
	if not ns.MapDock.Docked() then
		return false
	end
	give()
	return true
end

-- As the log opens the game opens its map in it, which takes the controller: ours comes after, so what is closed over it leads back there.
local arriving = ns.EachFrame("controller", function()
	if not (ns.frame:IsShown() and ns.PadWanted()) or restricted() then
		return false
	elseif ns.MapDock.Busy() and not ns.MapDock.Docked() then
		return true
	end
	P.Take()
end)

local function leave(forget)
	arriving:Stop()
	hold = nil
	if pad and not restricted() then
		give(forget)
		listen(false)
	end
end

----------------------------------------
-- A fight
----------------------------------------
-- As the game says its restriction comes (not there yet: calls still go through), and as the fight starts, should that not come.
local function fight()
	leave(true)
end

local function over()
	if ns.frame:IsShown() and not restricted() then
		if pad and not focused then
			listen(false)
		end
		arriving:Go()
	end
end

----------------------------------------
-- From the window's making on
----------------------------------------
-- Hung on the window as it is built (App/Boot.lua), after what opens and shuts its map: the map goes first, or the game would go to it.
function ns.BuildPad()
	if not P.On() then
		return
	end
	ns.frame:HookScript("OnShow", function()
		arriving:Go()
	end)
	ns.frame:HookScript("OnHide", function()
		leave(true)
		P.Forget()
	end)
	for _, script in ipairs({ "OnEditFocusGained", "OnEditFocusLost" }) do -- the search box, however it opens and shuts
		F.search:HookScript(script, function()
			ns.Try("controller", P.Say)
		end)
	end
	ns.On("PLAYER_REGEN_DISABLED", fight)
	ns.On("PLAYER_REGEN_ENABLED", over)
	ns.On("ADDON_RESTRICTION_STATE_CHANGED", function(_, kind, state)
		if kind ~= Enum.AddOnRestrictionType.Combat then
			return
		elseif state == Enum.AddOnRestrictionState.Activating then
			fight()
		elseif state == Enum.AddOnRestrictionState.Inactive then
			over()
		end
	end)
end

-- The setting picked: the game's log from the next opening on.
function ns.PadChanged()
	if P.On() and ns.frame and ns.frame:IsShown() then
		arriving:Go()
	end
end
