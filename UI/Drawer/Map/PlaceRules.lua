-- Clean Quest Log: a goal's place in words, pure rule: what the page says of a goal under the pointer
-- (UI/Page/PageGoals.lua). Places come from Logic.MapPlaces (MapRules.lua).
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- A goal's place
----------------------------------------
-- Where an objective of Logic.MapPlaces is: its zone, or "Inside <dungeon>"; nil when no place is known.
function Logic.GoalWhere(o, zoneName)
	if not zoneName or zoneName == "" then
		return nil
	elseif o.pts then
		return zoneName
	end
	return o.why == "inside" and "Inside " .. zoneName or nil
end
