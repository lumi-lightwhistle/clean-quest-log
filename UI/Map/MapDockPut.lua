-- Clean Quest Log: the docked map at our size and place, though another add-on has a size and a place of its own for the game's map and sets them
-- whenever anything about it changes (the user, 29 Dec 2026, docs/decisions/map.md: MapUtils, over the maximised map).
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- A frame at a point of ours
----------------------------------------
-- f at one point of ours by the game's own function, not the one others have hooked on f: MapUtils answers each point the map is given with the
-- place and size the player gave it there, and keeps the point for later (seen in game, 29 Dec 2026).
function D.PinTo(f, ...)
	local own = getmetatable(f).__index
	own = type(own) == "table" and own or f -- (one another add-on has wrapped)
	own.ClearAllPoints(f)
	own.SetPoint(f, ...)
end

-- True while any of f's points still hangs on `slot` (the game re-anchors only one point of its own).
function D.OnSlot(f, slot)
	for i = 1, f:GetNumPoints() do
		if select(2, f:GetPoint(i)) == slot then
			return true
		end
	end
	return false
end

----------------------------------------
-- The map, whoever answers
----------------------------------------
-- The map at our size and place, whoever answers with others: MapUtils does in its OnSizeChanged, which the game runs later in the same frame, or
-- as soon as anyone asks where the map is. Ours are set once more in there, before that frame is drawn, and asked for at once, so that the game
-- tells of them while the other is still at its own (it answers itself no more). TRIES times at most, for one that answers that as well.
local TRIES = 3
local put -- what D.Put set last: { width, height, how often it may be again, the frame it was in }

local function pin(w)
	D.PinTo(w, "TOPLEFT", F.mmMap, "TOPLEFT", -D.IN_L, D.SPACER)
end

local function hold(w)
	if not put or put[4] ~= GetTime() then
		return
	end
	local width, height = w:GetSize()
	if put[3] > 0 and (math.abs(width - put[1]) > 0.5 or math.abs(height - put[2]) > 0.5) then
		put[3] = put[3] - 1
		w:SetSize(put[1], put[2])
		w:GetLeft()
	end
	if not D.OnSlot(w, F.mmMap) then
		pin(w)
	end
end

local heard
function D.Put(w, width, height)
	if not heard then
		heard = true
		w:HookScript("OnSizeChanged", hold)
	end
	put = { width, height, TRIES, GetTime() }
	w:SetSize(width, height)
	pin(w)
end

-- The map is the game's again: its size is no longer ours to hold.
function D.PutDone()
	put = nil
end
