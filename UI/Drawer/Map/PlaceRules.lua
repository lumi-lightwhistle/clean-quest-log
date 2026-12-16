-- Clean Quest Log: the quest's places in words, pure rules: an objective's verb and what the panel says for a picked
-- objective. Places come from Logic.MapPlaces (MapRules.lua).
local _, ns = ...
local Logic = ns.Logic


local function lower(s)
	return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

----------------------------------------
-- Words: an objective's verb, the panel's objective
----------------------------------------
function Logic.ObjVerb(o)
	local t = lower(o.goal and o.goal.text or "")
	if t:find("destroy", 1, true) then
		return "Destroy"
	elseif t:find("slain", 1, true) or t:find("kill", 1, true) then
		return "Kill"
	end
	return ({ slay = "Kill", loot = "Collect", object = "Use" })[o.kind] or "Use"
end

-- What the panel shows for a picked objective: { name, count, have, need, line ("Kill · Zone"), noPlace }.
function Logic.ObjTray(o, zoneName)
	local where
	if o.pts then
		where = zoneName or ""
	elseif o.why == "inside" then
		where = "Inside " .. (zoneName or "")
	else
		where = "Questie knows no places"
	end
	local g = o.goal
	return { name = o.name, count = g and (g.have .. "/" .. g.need) or nil, have = g and g.have, need = g and g.need,
		line = Logic.ObjVerb(o) .. " \194\183 " .. where, noPlace = not o.pts and o.why ~= "inside" }
end
