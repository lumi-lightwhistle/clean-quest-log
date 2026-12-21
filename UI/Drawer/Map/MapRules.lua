-- Clean Quest Log: the quest's places, pure rules, no frames: goals matched to objectives, places and zones.
-- The drawn map's rules (and Logic.Stripe's lines: textures with 8-argument texcoords) went 16 Dec 2026: git history.
local _, ns = ...
local Logic = ns.Logic

local min = math.min

----------------------------------------
-- A quest's places
----------------------------------------
-- Which log goal each objective is: exact names first; then, longest name first, a goal containing or contained in it;
-- else the goal at the same index when the lists match. Returns { [obj i] = goal j } and the goals used.
function Logic.MatchGoals(objs, goals)
	goals = goals or {}
	local out, used = {}, {}
	local gn = {}
	for j, g in ipairs(goals) do
		gn[j] = Logic.Lower(g.name or g.text)
	end
	for i, o in ipairs(objs) do
		local n = Logic.Lower(o.name)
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
		local la, lb = #Logic.Lower(objs[a].name), #Logic.Lower(objs[b].name)
		if la ~= lb then
			return la > lb
		end
		return a < b
	end)
	for _, i in ipairs(order) do
		local n = Logic.Lower(objs[i].name)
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

-- An objective's zone and points: the quest's zone when it has points there, else the zone with most; a dungeon when
-- none outside one. Returns z, pts (nil when none), why ("inside" or nil).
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

local function goalKind(g)
	local t = Logic.Lower(g.text or g.name)
	if t:find("slain", 1, true) or t:find("kill", 1, true) then
		return "slay"
	end
	return "interact"
end

-- The quest's places: { objs = { { i, name, kind, z, pts, why, goal, gi, done } }, end = { name, z, x, y, ready } }.
-- raw: Questie's objectives; ctx: { questZone, turnin, isDungeon(z) }. Log goals with no objective are kept, no places;
-- Questie's extra objectives that describe no log row (`extra`) come last, matched to no goal.
function Logic.MapPlaces(q, raw, ctx)
	ctx = ctx or {}
	local isDungeon = ctx.isDungeon or function()
		return false
	end
	local goals = q and q.goals or {}
	local rows, extras = {}, {}
	for _, o in ipairs(raw or {}) do
		local into = o.extra and extras or rows
		into[#into + 1] = o
	end
	local match, used = Logic.MatchGoals(rows, goals)
	local list = {}
	for i, o in ipairs(rows) do
		list[#list + 1] = { name = o.name, kind = o.kind, spawns = o.spawns, goal = match[i] and goals[match[i]], gi = match[i] }
	end
	for j, g in ipairs(goals) do
		if not used[j] then
			list[#list + 1] = { name = g.name or g.text, kind = goalKind(g), goal = g, gi = j }
		end
	end
	for _, o in ipairs(extras) do
		list[#list + 1] = { name = o.name, kind = o.kind, spawns = o.spawns }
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

-- Spots ({ x, y }, 0..100) closer than `near` on a cw x ch canvas kept once (the first): a ping's twin spawns, an
-- item and its dropper (Fix 2 of the noticeable-ping round, 17 Dec 2026).
function Logic.MergeSpots(list, cw, ch, near)
	local out = {}
	for _, p in ipairs(list) do
		local dup = false
		for _, o in ipairs(out) do
			dup = dup or ((o[1] - p[1]) * cw / 100) ^ 2 + ((o[2] - p[2]) * ch / 100) ^ 2 < near ^ 2
		end
		if not dup then
			out[#out + 1] = p
		end
	end
	return out
end

-- A pulse's rings on spots ({ x, y }, 0..100; cw x ch canvas units): per spot { bold, size (x its full), str }. Bold
-- where no other spot is within `room`; else the crowd's (c: L.mm.ping.crowd): its gap to the nearest over `fit`
-- (`small` at least), at c.str x the root of c.many / the crowd's count, at most 1 (the crowded-quests round, 17 Dec).
function Logic.RingLooks(list, cw, ch, room, fit, c)
	local gaps, n, out = {}, 0, {}
	for i, p in ipairs(list) do
		local d = math.huge
		for j, o in ipairs(list) do
			d = j ~= i and math.min(d, ((o[1] - p[1]) * cw / 100) ^ 2 + ((o[2] - p[2]) * ch / 100) ^ 2) or d
		end
		gaps[i] = math.sqrt(d)
		n = n + (gaps[i] < room and 1 or 0)
	end
	local str = c.str * math.min(1, math.sqrt(c.many / math.max(1, n)))
	for i, g in ipairs(gaps) do
		out[i] = g >= room and { bold = true, size = 1, str = 1 }
			or { size = math.max(c.small, math.min(1, g / fit)), str = str }
	end
	return out
end

-- Each spot's rings for a ping ({ size, str }; A: L.mm.ping): `soft` (a pulse on Questie's objective icons) bold alone,
-- soft in crowds (RingLooks; k: the rings' scale on the cw x ch canvas), else all bold at full strength. The docked
-- map's (UI/Frame/MapPing.lua) and the map-icons question's cards' (UI/Frame/MapAskArt.lua): they ping alike.
function Logic.PulseLooks(list, cw, ch, k, soft, A)
	local out = {}
	local looks = soft and Logic.RingLooks(list, cw, ch, A.ring * A.to * k, A.crowd.ring * A.to * k, A.crowd) or {}
	for i in ipairs(list) do
		local o = looks[i] or { bold = true }
		out[i] = { size = o.bold and A.ring or A.crowd.ring * o.size, str = not soft and 1 or o.bold and A.soft.str or o.str }
	end
	return out
end

-- One Questie map icon's frame alpha while a quest is open (UI/Frame/MapDim.lua): base, Questie's own (1, or 0.5 for a
-- party member's objective); mine: the open quest's (full); else k of it, counting a fade Questie already gave the icon
-- (its focus fade, `faded` at level lvl) so another quest ends at k overall, never fainter.
function Logic.DimAlpha(base, mine, faded, lvl, k)
	if mine then
		return base
	end
	if faded and type(lvl) == "number" and lvl > 0 then
		return base * min(1, k / lvl)
	end
	return base * k
end

-- The quest a left click on the docked map opens (UI/Frame/MapClick.lua; the user, 21 Dec 2026), from what took the
-- click: hit { questie = true, id, type, manual, mini } (Questie's icon: its quest's objectives and turn-in, not a quest
-- it offers, nor its town icons, nor the minimap's) or { pin = true, id } (Blizzard's quest pin); hit.mod: a modifier
-- held or the chat box open (the click is Questie's or the game's own then: a link, untrack, TomTom). Only a quest in
-- the log (onQuest(id)); else nil.
function Logic.MapClickQuest(hit, onQuest)
	if type(hit) ~= "table" or hit.mod or not (hit.questie or hit.pin) then
		return nil
	end
	local id = tonumber(hit.id)
	if not id or id <= 0 or id % 1 ~= 0 then
		return nil
	end
	if hit.questie and (hit.manual or hit.mini or hit.type == "available" or hit.type == "manual") then
		return nil
	end
	if not (onQuest and onQuest(id)) then
		return nil
	end
	return id
end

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

-- The zones a quest touches in the order needed: objectives not done, then the turn-in.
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

-- The zone the map shows: the chosen one, else the picked step's, else the quest's first, else `fallback`.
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
