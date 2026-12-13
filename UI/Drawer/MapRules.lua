-- Clean Quest Log: the zone map's pure rules, no frames (build 3, the mock P's map.js and app.js mapCtx, focusPt,
-- placesHTML and trayHTML): a quest's places (Questie's objectives matched to the log's goals, the turn-in), the zones
-- it touches, which zone the map shows, spawn points grouped into areas, the view's zoom and offset, a pin held on the
-- view's edge, close pins grouped under a "+N" bead, and the "Where to go" rows, so the offline tests check them.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua
local L = ns.Layout

local min, max, sqrt, atan2 = math.min, math.max, math.sqrt, math.atan2

-- The map art's canvas in pixels (the game's world-map canvas as the mock's art had it; only its aspect matters).
local MW, MH = 1024, 683

------------------------------------------------------------------------------------------------------------------------
-- A quest's places
------------------------------------------------------------------------------------------------------------------------
local function lower(s)
	return (tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Which of the log's goals each objective is: first the goals named exactly as an objective; then, longest objective
-- name first (so "Wolf Pelt" takes "Wolf Pelt: 2/5" before "Wolf" can), the goal that contains the name or is
-- contained in it; else, when the lists are the same length, the goal at its index. Returns { [objective i] =
-- goal j } and the set of goals used.
function Logic.MatchGoals(objs, goals)
	goals = goals or {}
	local out, used = {}, {}
	local gn = {}
	for j, g in ipairs(goals) do
		gn[j] = lower(g.name or g.text)
	end
	for i, o in ipairs(objs) do
		local n = lower(o.name)
		for j = 1, #goals do
			if not used[j] and n ~= "" and gn[j] == n then
				out[i], used[j] = j, true
				break
			end
		end
	end
	local order = {}
	for i in ipairs(objs) do
		order[#order + 1] = i
	end
	table.sort(order, function(a, b)
		local la, lb = #lower(objs[a].name), #lower(objs[b].name)
		if la ~= lb then
			return la > lb
		end
		return a < b
	end)
	for _, i in ipairs(order) do
		local n = lower(objs[i].name)
		if not out[i] and n ~= "" then
			for j = 1, #goals do
				local g = gn[j]
				if not used[j] and g ~= "" and (g:find(n, 1, true) or n:find(g, 1, true)) then
					out[i], used[j] = j, true
					break
				end
			end
		end
	end
	if #objs == #goals then
		for i = 1, #objs do
			if not out[i] and not used[i] then
				out[i], used[i] = i, true
			end
		end
	end
	return out, used
end

-- An objective's zone and points: the quest's own zone when it has points there, else the zone with the most points;
-- a dungeon when it has none outside one ("inside"). Returns z, pts (nil when none), why ("inside" or nil).
local function pickZone(spawns, questZone, isDungeon)
	local best, bestN, dungeon
	for z, pts in pairs(spawns or {}) do
		if isDungeon(z) then
			dungeon = dungeon and min(dungeon, z) or z
		else
			local ok = {}
			for _, p in ipairs(pts) do
				if p[1] >= 0 and p[2] >= 0 then
					ok[#ok + 1] = p
				end
			end
			if #ok > 0 then
				if z == questZone then
					return z, ok, nil
				end
				if not best or #ok > bestN or (#ok == bestN and z < best.z) then
					best, bestN = { z = z, pts = ok }, #ok
				end
			end
		end
	end
	if best then
		return best.z, best.pts, nil
	end
	if dungeon then
		return dungeon, nil, "inside"
	end
	return nil, nil, nil
end

-- The kind a log goal with no Questie objective is drawn as.
local function goalKind(g)
	local t = lower(g.text or g.name)
	if t:find("slain", 1, true) or t:find("kill", 1, true) then
		return "slay"
	end
	return "interact"
end

-- The quest's places: { objs = { { i, name, kind, z, pts, why, goal = { have, need, text }, gi, done } }, end = { name,
-- z, x, y, ready } }. q: the model's quest (goals, ready); raw: Questie's objectives (Q.Objectives); ctx: { questZone,
-- turnin (Q.Turnin's place), isDungeon(z) }. Log goals with no Questie objective are kept, with no places. gi: the
-- log goal's index (the selection panel's objective rows pick their place by it).
function Logic.MapPlaces(q, raw, ctx)
	ctx = ctx or {}
	local isDungeon = ctx.isDungeon or function()
		return false
	end
	local goals = q and q.goals or {}
	raw = raw or {}
	local match, used = Logic.MatchGoals(raw, goals)
	local list = {}
	for i, o in ipairs(raw) do
		list[#list + 1] = { name = o.name, kind = o.kind, spawns = o.spawns, goal = match[i] and goals[match[i]], gi = match[i] }
	end
	for j, g in ipairs(goals) do
		if not used[j] then
			list[#list + 1] = { name = g.name or g.text, kind = goalKind(g), goal = g, gi = j }
		end
	end
	local home = ctx.questZone or (ctx.turnin and ctx.turnin.zoneID)
	local ready = q and q.ready and true or false
	local objs = {}
	for i, o in ipairs(list) do
		local z, pts, why = pickZone(o.spawns, ctx.questZone, isDungeon)
		local g = o.goal
		local goal = g and (g.need or 0) > 0 and { have = g.have or 0, need = g.need, text = g.text } or nil
		objs[i] = { i = i, name = o.name or "?", kind = o.kind or "interact", z = z or home, pts = pts, why = why,
			goal = goal, gi = o.gi, done = ready or (goal ~= nil and goal.have >= goal.need) or (g ~= nil and g.finished == true) }
	end
	local t = ctx.turnin
	local e = t and t.zoneID and { name = t.name or "?", z = t.zoneID, x = t.x, y = t.y, ready = ready } or nil
	return { objs = objs, ["end"] = e }
end

-- True when Questie knows no place at all for the quest (no turn-in, no objective with points or inside a dungeon).
function Logic.NoPlaces(pl)
	if pl["end"] then
		return false
	end
	for _, o in ipairs(pl.objs) do
		if o.pts or o.why == "inside" then
			return false
		end
	end
	return true
end

-- The zones a quest touches, in the order a player needs them (zonesOf): objectives not done ("objectives", or
-- "inside" for a dungeon), then the turn-in ("turn in"). Returns { { z, what = { ... } } }.
function Logic.MapZones(pl)
	local out = {}
	local function add(z, what)
		if z == nil then
			return
		end
		for _, e in ipairs(out) do
			if e.z == z then
				for _, w in ipairs(e.what) do
					if w == what then
						return
					end
				end
				e.what[#e.what + 1] = what
				return
			end
		end
		out[#out + 1] = { z = z, what = { what } }
	end
	for _, o in ipairs(pl.objs) do
		if not o.done and (o.pts or o.why == "inside") then
			add(o.z, o.why == "inside" and "inside" or "objectives")
		end
	end
	if pl["end"] then
		add(pl["end"].z, "turn in")
	end
	return out
end

-- The zone the map shows (focusZone): the one the player chose (a chip, a place row), else the picked step's, else
-- the first zone the quest touches, else `fallback` (the quest's own zone).
function Logic.MapZone(pl, mapZ, pickZ, fallback)
	if mapZ then
		return mapZ
	end
	if pickZ then
		return pickZ
	end
	local zs = Logic.MapZones(pl)
	return zs[1] and zs[1].z or fallback
end

------------------------------------------------------------------------------------------------------------------------
-- Areas, the view, the edge and close pins
------------------------------------------------------------------------------------------------------------------------
-- Spawn points (percent) grouped into areas (clusters): a point joins the first area whose centre is within
-- L.map.cluster map pixels. Returns { x0, x1, y0, y1 (map pixels), cx, cy (percent), n }, the biggest first.
function Logic.MapClusters(pts)
	local R = L.map.cluster
	local cs = {}
	for _, p in ipairs(pts or {}) do
		local px, py = p[1] / 100 * MW, p[2] / 100 * MH
		local c
		for _, a in ipairs(cs) do
			local dx, dy = a.cx - px, a.cy - py
			if sqrt(dx * dx + dy * dy) < R then
				c = a
				break
			end
		end
		if not c then
			c = { ps = {}, sx = 0, sy = 0, k = #cs + 1 }
			cs[#cs + 1] = c
		end
		c.ps[#c.ps + 1] = { px, py }
		c.sx, c.sy = c.sx + px, c.sy + py
		c.cx, c.cy = c.sx / #c.ps, c.sy / #c.ps
	end
	local out = {}
	for _, c in ipairs(cs) do
		local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ipairs(c.ps) do
			x0, x1, y0, y1 = min(x0, p[1]), max(x1, p[1]), min(y0, p[2]), max(y1, p[2])
		end
		out[#out + 1] = { x0 = x0, x1 = x1, y0 = y0, y1 = y1, cx = c.cx / MW * 100, cy = c.cy / MH * 100, n = #c.ps,
			k = c.k }
	end
	table.sort(out, function(a, b)
		if a.n ~= b.n then
			return a.n > b.n
		end
		return a.k < b.k
	end)
	return out
end

-- The view (map.js view): a w x h box showing the map at `zoom` (1 = the whole map across w), centred on cx, cy
-- (percent) as far as the edges allow. Returns { iw, ih, ox, oy, k } (the map's drawn size, its offset, units per
-- map pixel).
function Logic.MapView(w, h, zoom, cx, cy)
	local aspect = MH / MW
	local iw = w * (zoom or 1)
	local ih = iw * aspect
	if ih < h then
		ih = h
		iw = h / aspect
	end
	local ox = max(0, min(iw - w, (cx or 50) / 100 * iw - w / 2))
	local oy = max(0, min(ih - h, (cy or 50) / 100 * ih - h / 2))
	return { iw = iw, ih = ih, ox = ox, oy = oy, k = iw / MW }
end

-- A place (percent) in the view's units.
function Logic.MapPoint(v, x, y)
	return x / 100 * v.iw - v.ox, y / 100 * v.ih - v.oy
end

-- A pin outside the view is held on its edge (edge()): returns x, y and, when held, the angle it lies at (radians,
-- screen y down). top / bot: the room kept at the top (chips) and the bottom.
function Logic.MapEdge(px, py, w, h, top, bot)
	local E = L.map.edge
	top, bot = top or E.m, h - (bot or E.m)
	if px >= E.m and px <= w - E.m and py >= top and py <= bot then
		return px, py, nil
	end
	local x = min(w - E.e, max(E.e, px))
	local y = min(bot - E.e + E.m, max(top + E.e - E.m, py))
	return x, y, atan2(py - y, px - x)
end

-- Close pins (within L.map.group units) are one place: the first in `pins` (most important first) stays, the rest
-- hide behind a "+N" bead L.map.groupX right of it. Sets pin.hidden; returns the beads { x, y, n, names }.
function Logic.MapGroups(pins)
	local G = L.map.group
	local keep, beads = {}, {}
	for _, p in ipairs(pins) do
		local host
		for _, k in ipairs(keep) do
			local dx, dy = k.x - p.x, k.y - p.y
			if sqrt(dx * dx + dy * dy) < G then
				host = k
				break
			end
		end
		if host then
			p.hidden = true
			host.more = host.more or {}
			host.more[#host.more + 1] = p.name
		else
			p.hidden = false
			keep[#keep + 1] = p
		end
	end
	for _, k in ipairs(keep) do
		if k.more then
			beads[#beads + 1] = { x = k.x + L.map.groupX, y = k.y, n = #k.more, names = k.more }
		end
	end
	return beads
end

-- Where a zoomed map is centred (focusPt): the picked step, the chosen objective, the turn-in once ready (or chosen),
-- else the first objective area in the zone; a dungeon's middle; the turn-in; the map's middle. step: the picked
-- step's place or nil; obj: S.obj.
function Logic.MapFocus(pl, z, step, obj)
	if step and step.zoneID == z and step.x then
		return step.x, step.y
	end
	local pick, first
	for _, o in ipairs(pl.objs) do
		if o.z == z and o.pts and not o.done then
			first = first or o
			if obj == o.i then
				pick = o
			end
		end
	end
	local ready = pl["end"] and pl["end"].ready
	local main = pick
	if not main and obj ~= "end" and not ready then
		main = first
	end
	if main then
		local c = Logic.MapClusters(main.pts)[1]
		return c.cx, c.cy
	end
	local e = pl["end"]
	if e and e.z == z and e.x then
		return e.x, e.y
	end
	return 50, 50
end
