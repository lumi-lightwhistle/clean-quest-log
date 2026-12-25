-- Clean Quest Log: no black blink as the docked map turns to a zone not seen since the last /reload (the user, 25 Dec
-- 2026). The game hides a zone's art until all its files are read (Blizzard_MapCanvasDetailLayer.lua,
-- MapExplorationDataProvider.lua: alpha 0 while isWaitingForLoad), and reads them only once the map has turned: 1 to 7
-- frames of the dark behind it in game. So the zone shown before stays in view till the new one's art is in: our own
-- drawing of it (MapArt.lua), over the game's art and under its fog and pins. It is drawn a moment after the zone's art is in (SOON: not
-- in the frame that opens the window or turns the page, which have enough to do), unseen
-- (alpha 0: the game reads its files all the same, not a hidden frame's), as one drawn at the turn has tiles missing in its
-- first frame. Whoever turned the map: our draws, a path's crumb or a click on the map.
local _, ns = ...
local H = {}
ns.MapHold = H
local SOON = 0.1 -- (seconds)
local WAIT = 1 -- (seconds) a file that never comes (none in the client) doesn't keep the wrong zone up

local held -- our frame on the canvas; held.map: the zone drawn in it
local since -- when the art now waited for was first missing
local new, seen -- the zone still to be drawn, and since when its art is in
local pin -- what you have explored: the game's own pin

----------------------------------------
-- What is still being read, and a zone drawn
----------------------------------------
-- Whether map w's art, or what you have explored of it, is still being read.
local function reading(w, child)
	if not w:AreDetailLayersLoaded() then
		return true
	end
	if not pin or pin:GetParent() ~= child then
		pin = nil
		for _, k in ipairs({ child:GetChildren() }) do
			pin = k.pinTemplate == "MapExplorationPinTemplate" and k or pin
		end
	end
	return pin ~= nil and pin.isWaitingForLoad == true
end

-- Map w's zone in our frame, for the next turn.
local function draw(w, child)
	held = held or CreateFrame("Frame", nil, child)
	H.frame = held
	held:EnableMouse(false)
	held:SetParent(child)
	held:SetAllPoints(child)
	held:SetFrameLevel(ns.MapMarks.PinLevel(w, "PIN_FRAME_LEVEL_MAP_EXPLORATION", 2002) + 1)
	held.map = nil
	ns.DrawMapArt(held, w:GetMapID(), child:GetWidth(), child:GetHeight())
	held.map = w:GetMapID()
end

-- Whether there is more to do: a zone to draw, art that was still being read a frame ago, or what you have explored again now (cheap:
-- asked each frame).
function H.Reading()
	return new ~= nil or since ~= nil or pin ~= nil and pin.isWaitingForLoad == true
end

----------------------------------------
-- Each docked frame, and the end (UI/Map/MapDockWatch.lua, MapDockParts.lua)
----------------------------------------
-- Each docked frame, after the game's own look at what has been read and before the frame is drawn.
function H.Look(w)
	local child = w.ScrollContainer and w.ScrollContainer.Child
	if not (child and w.AreDetailLayersLoaded) then
		return
	elseif reading(w, child) then
		since = since or GetTime()
		if held then
			held:SetAlpha(GetTime() - since > WAIT and 0 or 1)
		end
		return
	end
	since = nil
	local map = w:GetMapID()
	if not held or held.map ~= map then
		if new ~= map then
			new, seen = map, GetTime()
		elseif GetTime() - seen >= SOON then
			new = nil
			draw(w, child)
		end
	end
	if held then
		held:SetAlpha(0)
		held:Show()
	end
end

-- The map leaves the slot: nothing of ours on it, and not the zone of before as it opens the next time.
function H.LetGo()
	since, new = nil, nil
	if held then
		held:Hide()
	end
end
