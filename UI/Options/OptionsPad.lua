-- Clean Quest Log: the settings with a controller (round 83, docs/decisions/gamepad.md): Left and Right change the setting the pointer is on, A turns a
-- switch or presses, LB and RB turn the page. What the pointer can go to is found by itself (UI/Pad/PadStops.lua): a setting's whole row stands
-- for its slider, switch or words; pictures and colours are gone to one by one.
local _, ns = ...
local K = ns.Opt
local W = K.Win

----------------------------------------
-- What each button does to it
----------------------------------------
-- The control of the row `stop` is, if Left and Right change it. way 0: only whether.
function ns.OptionsAcross(stop, way)
	local c = stop and stop.hot and stop.only
	if not (c and c.Next and not c.tiles) then
		return false
	end
	if way ~= 0 then
		K.Nudge(c, way, c.Click ~= nil and c.GetObjectType and c:GetObjectType() == "Button")
	end
	return true
end

function ns.OptionsPress(stop)
	local c = stop and stop.hot and stop.only
	if c and c.segs then -- words side by side: the next one, from the last to the first
		local first, last = c.segs[1], c.segs[#c.segs]
		K.Pick(c.spec, last.on and first.value or c.Next(1), c)
	elseif c and c.Click then
		if not (c.cover and c.cover:IsShown()) then
			c:Click("LeftButton")
		end
	elseif stop and stop.Click then
		stop:Click("LeftButton")
	end
end

-- The page after this one, or before it, round and round.
function ns.OptionsTurn(way)
	local n = #ns.OPTION_PAGES
	ns.OpenOptions(ns.OPTION_PAGES[(W.current - 1 + way) % n + 1].name)
end

ns.OptionsUndo = K.Undo

function ns.OptionsBack()
	if W.panel.no:IsVisible() and not W.panel.no:GetParent().padOut then -- "Reset what?"
		W.Ask(false)
	else
		W.Go()
	end
end
