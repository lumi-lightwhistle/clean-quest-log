-- Clean Quest Log: the zone map's words, pure rules with no frames (build 3, the mock P's app.js placesHTML, trayHTML
-- and the M4 strip's label; map.js rows): the folded strip's second line, the place rows (the map's pins; "Where to
-- go", which listed them, gave way to the selection panel) and their zones, and what the panel says for a picked
-- objective. The places come from Logic.MapPlaces (UI/Drawer/MapRules.lua).
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local format = string.format

local function lower(s)
	return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

------------------------------------------------------------------------------------------------------------------------
-- Words: the folded strip's line, the place rows, the panel's objective
------------------------------------------------------------------------------------------------------------------------
-- The folded strip's second line (the M4 strip's lab). stepName / stepN: the picked step in this zone, or nil.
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

-- The "Where to go" rows (rows()): each objective (icon kind, name, "n/m", "done", "inside", "no places"; dim when
-- done or placeless), then the turn-in (its x, y; grey until ready). Each { key (objective index or "end"), kind,
-- name, right, dim, grey, z }.
function Logic.PlaceRows(pl)
	local out = {}
	for _, o in ipairs(pl.objs) do
		local g = o.goal
		local prog = g and (g.have .. "/" .. g.need) or ""
		local right
		if o.done then
			right = "done"
		elseif o.pts then
			right = prog
		elseif o.why == "inside" then
			right = prog ~= "" and (prog .. " \194\183 inside") or "inside"
		else
			right = "no places"
		end
		out[#out + 1] = { key = o.i, kind = o.kind, name = o.name, right = right, z = o.z,
			dim = o.done or (not o.pts and o.why ~= "inside") }
	end
	local e = pl["end"]
	if e then
		out[#out + 1] = { key = "end", kind = "end", name = e.name, z = e.z, grey = not e.ready,
			right = e.x and format("%.1f, %.1f", e.x, e.y) or "" }
	end
	return out
end

-- The zones of the rows, in order of first appearance (false for rows with no zone).
function Logic.PlaceZones(rows)
	local out, seen = {}, {}
	for _, r in ipairs(rows) do
		local z = r.z or false
		if not seen[z] then
			seen[z] = true
			out[#out + 1] = z
		end
	end
	return out
end

-- The verb the tray gives an objective: the goal's own word (destroy, slay / kill), else its kind's.
function Logic.ObjVerb(o)
	local t = lower(o.goal and o.goal.text or "")
	if t:find("destroy", 1, true) then
		return "Destroy"
	elseif t:find("slain", 1, true) or t:find("kill", 1, true) then
		return "Kill"
	end
	return ({ slay = "Kill", loot = "Collect", object = "Use" })[o.kind] or "Use"
end

-- What the selection panel shows for a picked objective (dr.js model()'s "obj"): { name, count ("n/m" or nil), have,
-- need, line ("Kill · Zone", "Kill · Inside Zone" or "Kill · Questie knows no places"), noPlace }. zoneName: its
-- zone's name.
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
