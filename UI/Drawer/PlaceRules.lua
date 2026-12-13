-- Clean Quest Log: the zone map's words, pure rules: the folded strip's second line, the place rows and their zones,
-- and what the panel says for a picked objective. Places come from Logic.MapPlaces (MapRules.lua).
local _, ns = ...
local Logic = ns.Logic


local function lower(s)
	return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

----------------------------------------
-- Words: the folded strip's line, the place rows, the panel's objective
----------------------------------------
-- The folded strip's second line. stepName / stepN: the picked step in this zone, or nil.
function Logic.MapStripLine(pl, z, none, dungeon, stepN, stepName)
	if none then
		return "No places known"
	end
	if dungeon then
		for _, o in ipairs(pl.objs) do
			if o.z == z and not o.done then
				return "Inside \194\183 " .. o.name
			end
		end
	end
	if stepN then
		return "Step " .. stepN .. " \194\183 " .. (stepName or "?")
	end
	local e = pl["end"]
	if e and e.ready then
		return "Turn in \194\183 " .. e.name
	end
	for _, o in ipairs(pl.objs) do
		if o.z == z and not o.done and o.pts then
			return "Objectives \194\183 " .. o.name
		end
	end
	return e and ("Turn in \194\183 " .. e.name) or ""
end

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
