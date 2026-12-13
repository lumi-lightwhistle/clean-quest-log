-- Clean Quest Log: the Questie bridge's places (the zone map, build 3): a quest's objectives and where Questie says
-- they are, read from the quest's `objectives` field (creatures, objects, items dropped by creatures or found in
-- objects, kill credits) and the spawns of each, and Questie's dungeon table (ZoneDB: the dungeon's name and its
-- entrance). Extends ns.Questie (Data/Questie.lua). Every read is pcall'd; nothing is cached until Questie is ready.
local _, ns = ...
local Q = ns.Questie -- created in Data/Questie.lua
local L = ns.Layout
local Logic = ns.Logic

local function module(name)
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return nil
	end
	local ok, mod = pcall(loader.ImportModule, loader, name)
	if ok and type(mod) == "table" then
		return mod
	end
	return nil
end

local function get(entity, id, name)
	if type(entity) ~= "table" or type(entity.Get) ~= "function" then
		return nil
	end
	local ok, v = pcall(entity.Get, id, name)
	if ok then
		return v
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------------
-- NPCs, objects and items: a name and spawns ({ [zoneID] = { { x, y }, ... } }), from the public API or the module
------------------------------------------------------------------------------------------------------------------------
local function lib()
	if Q.Source() ~= "public" then
		return nil
	end
	local t = rawget(_G, "LibQuestieDB")
	return type(t) == "table" and t or nil
end

-- An NPC's or object's { name, spawns }, or nil.
local function spawner(id, kind)
	local a = lib()
	if a then
		local e
		if kind == "object" then
			e = a.Object
		else
			e = a.Npc
		end
		local name = get(e, id, "name")
		if name == nil then
			return nil
		end
		return { name = name, spawns = get(e, id, "spawns") }
	end
	local db = module("QuestieDB")
	local fn
	if db and kind == "object" then
		fn = db.GetObject
	elseif db then
		fn = db.GetNPC
	end
	if type(fn) ~= "function" then
		return nil
	end
	local ok, t = pcall(fn, db, id)
	if ok and type(t) == "table" and t.name then
		return { name = t.name, spawns = t.spawns }
	end
	return nil
end

-- An item's field (name, npcDrops, objectDrops), or nil.
local function itemField(id, name)
	local a = lib()
	if a then
		return get(a.Item, id, name)
	end
	local db = module("QuestieDB")
	if db and type(db.QueryItemSingle) == "function" then
		local ok, v = pcall(db.QueryItemSingle, id, name)
		if ok then
			return v
		end
	end
	return nil
end

-- Adds a spawner's points to `into` ({ [zoneID] = list }), at most L.map.maxPts per zone.
local function addSpawns(into, spawns)
	if type(spawns) ~= "table" then
		return
	end
	for zid, list in pairs(spawns) do
		if type(zid) == "number" and type(list) == "table" then
			local out = into[zid]
			if not out then
				out = {}
				into[zid] = out
			end
			for _, p in ipairs(list) do
				if #out >= L.map.maxPts then
					break
				end
				if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
					out[#out + 1] = { p[1], p[2] }
				end
			end
		end
	end
end

local function spawnsOf(ids, kind)
	local out, name = {}, nil
	for _, id in ipairs(ids) do
		local e = type(id) == "number" and spawner(id, kind)
		if e then
			name = name or e.name
			addSpawns(out, e.spawns)
		end
	end
	return out, name
end

local function list(v)
	return type(v) == "table" and v or {}
end

------------------------------------------------------------------------------------------------------------------------
-- A quest's objectives (QuestieDB's objectives: { creatures, objects, items, reputation, kill credits, spells })
------------------------------------------------------------------------------------------------------------------------
-- Questie's own reordering (QuestieDB.lua's objective list): quests in objectObjectiveFirst, itemObjectiveFirst or
-- killCreditObjectiveFirst have that kind moved to the front, so its order is the log's. The tables live on
-- LibQuestieDB.ObjectiveFirst, and on the QuestieDB module for the internal path.
local function first(name, qid)
	local a = rawget(_G, "LibQuestieDB")
	local t = type(a) == "table" and type(a.ObjectiveFirst) == "table" and a.ObjectiveFirst[name]
	if type(t) ~= "table" then
		local db = module("QuestieDB")
		t = db and db[name]
	end
	return type(t) == "table" and t[qid] and true or false
end

-- The quest's objectives Questie knows: a list of { name, kind ("slay", "loot", "object"), spawns }, in Questie's
-- order (creatures, objects, items, kill credits, with its "first" reordering). Cached per quest once Questie is ready; nil before.
local cache = {}
function Q.Objectives(qid)
	local c = qid and cache[qid]
	if c ~= nil then
		return c
	end
	if not (qid and Q.Ready()) then
		return nil
	end
	local rec = Q.Quest(qid)
	local o = rec and rec.objectives
	local out = {}
	local function put(e, front)
		if front then
			table.insert(out, 1, e)
		else
			out[#out + 1] = e
		end
	end
	if type(o) == "table" then
		local objFirst, itemFirst = first("objectObjectiveFirst", qid), first("itemObjectiveFirst", qid)
		local creditFirst = first("killCreditObjectiveFirst", qid)
		for _, t in ipairs(list(o[1])) do -- creatures: { npcID, text }
			if type(t) == "table" and type(t[1]) == "number" then
				local spawns, name = spawnsOf({ t[1] }, "npc")
				out[#out + 1] = { name = t[2] or name, kind = "slay", spawns = spawns }
			end
		end
		for _, t in ipairs(list(o[2])) do -- objects: { objectID, text }
			if type(t) == "table" and type(t[1]) == "number" then
				local spawns, name = spawnsOf({ t[1] }, "object")
				put({ name = t[2] or name, kind = "object", spawns = spawns }, objFirst)
			end
		end
		for _, t in ipairs(list(o[3])) do -- items: { itemID, text }, from the creatures that drop them, else objects
			if type(t) == "table" and type(t[1]) == "number" then
				local npcs, objs = list(itemField(t[1], "npcDrops")), list(itemField(t[1], "objectDrops"))
				local spawns = spawnsOf(npcs, "npc")
				local kind = "loot"
				if next(spawns) == nil and #objs > 0 then
					spawns = spawnsOf(objs, "object")
					kind = "object"
				end
				put({ name = t[2] or itemField(t[1], "name"), kind = kind, spawns = spawns }, itemFirst)
			end
		end
		for _, t in ipairs(list(o[5])) do -- kill credits: { { npcIDs }, baseID, baseText }
			if type(t) == "table" and type(t[1]) == "table" then
				local spawns, name = spawnsOf(t[1], "npc")
				local base = type(t[2]) == "number" and spawner(t[2], "npc")
				put({ name = t[3] or (base and base.name) or name, kind = "slay", spawns = spawns }, creditFirst)
			end
		end
	end
	cache[qid] = out
	return out
end

------------------------------------------------------------------------------------------------------------------------
-- Dungeons (Questie's ZoneDB)
------------------------------------------------------------------------------------------------------------------------
-- True when area zid is a dungeon (or one of a dungeon's own areas).
function Q.IsDungeon(zid)
	local zdb = module("ZoneDB")
	if not (zdb and type(zdb.IsDungeonZone) == "function" and type(zid) == "number") then
		return false
	end
	local ok, yes = pcall(zdb.IsDungeonZone, zid)
	return ok and yes == true
end

-- A dungeon's { name, zoneID, x, y } (zoneID, x, y: its first entrance), or nil when zid is not a dungeon.
function Q.Dungeon(zid)
	if not Q.IsDungeon(zid) then
		return nil
	end
	local zdb = module("ZoneDB")
	local out = { name = Q.ZoneName(zid) }
	if type(zdb.GetLocalizedDungeonName) == "function" then
		local ok, n = pcall(zdb.GetLocalizedDungeonName, zdb, zid)
		if ok and type(n) == "string" then
			out.name = out.name or n
		end
	end
	if type(zdb.GetDungeonLocation) == "function" then
		local ok, locs = pcall(zdb.GetDungeonLocation, zdb, zid)
		local e = ok and type(locs) == "table" and locs[1]
		if type(e) == "table" and type(e[1]) == "number" then
			out.zoneID, out.x, out.y = e[1], e[2], e[3]
		end
	end
	return out
end

-- A map this client has for zone zid: its own, else (a dungeon: ZoneDB's map IDs for instances are not in this
-- client) its entrance zone's. Returns uiMapID, the zone it shows; nil when there is none.
function Q.MapFor(zid)
	local ui = Q.UiMap(zid)
	local get = C_Map and C_Map.GetMapInfo
	local function exists(m)
		if not (m and get) then
			return false
		end
		local ok, info = pcall(get, m)
		return ok and type(info) == "table"
	end
	if exists(ui) then
		return ui, zid
	end
	local d = Q.Dungeon(zid)
	local door = d and d.zoneID and Q.UiMap(d.zoneID)
	if exists(door) then
		return door, d.zoneID
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------------
-- Where a chain step takes you (the chain panel's Route and Overview, 13 Dec 2026; Logic.StepAt)
------------------------------------------------------------------------------------------------------------------------
-- Area zid's kind: 0 a zone, 1 a dungeon, 2 a raid (Logic.RAIDS).
function Q.ZoneKind(zid)
	if not Q.IsDungeon(zid) then
		return 0
	end
	return Logic.RAIDS[zid] and 2 or 1
end

local function zoneKeys(t)
	local out = {}
	for z, v in pairs(type(t) == "table" and t or {}) do
		if type(z) == "number" and z > 0 and type(v) == "table" and v[1] ~= nil then
			out[#out + 1] = z
		end
	end
	table.sort(out)
	return out
end

-- The zone most of quest qid's objectives are in (the mock's data/objz.py): each objective's spawn zones count 1 (its
-- creatures, objects, the creatures or objects that drop its items, kill credits: Q.Objectives), an area to reach
-- (triggerEnd) 3. nil with none.
local function objZone(qid, rec)
	local counts, order = {}, {}
	local function add(z, w)
		if not counts[z] then
			counts[z] = 0
			order[#order + 1] = z
		end
		counts[z] = counts[z] + w
	end
	for _, o in ipairs(Q.Objectives(qid) or {}) do
		for _, z in ipairs(zoneKeys(o.spawns)) do
			add(z, 1)
		end
	end
	local tr = rec and rec.triggerEnd
	if type(tr) == "table" then
		for _, z in ipairs(zoneKeys(tr[2])) do
			add(z, 3)
		end
	end
	return Logic.TopZone(counts, order)
end

-- A chain row's three places (Logic.ChainSteps' placesOf): { from (the giver's zone), at (where it takes you:
-- Logic.StepAt), to (the ender's zone) }, each { name, k } (Q.ZoneKind) or nil. Cached per quest once Questie is
-- ready; nil before.
local stepCache = {}
function Q.StepPlaces(r)
	if not (r and r.id) then
		return nil
	end
	local c = stepCache[r.id]
	if c then
		return c
	end
	if not Q.Ready() then
		return nil
	end
	local rec = r.rec or Q.Quest(r.id)
	local function place(zid, name)
		name = name or (zid and Q.ZoneName(zid))
		if not name or name == "" then
			return nil
		end
		return { name = name, k = zid and Q.ZoneKind(zid) or 0 }
	end
	local s, e = r.start, r["end"]
	local from = s and place(s.zoneID, s.zone)
	local to = e and place(e.zoneID, e.zone)
	local fid = rec and type(rec.zoneOrSort) == "number" and rec.zoneOrSort > 0 and rec.zoneOrSort or nil
	local filed = fid and place(fid, r.zone) or nil
	local oz = objZone(r.id, rec)
	c = { from = from, to = to, at = Logic.StepAt({ obj = oz and place(oz), inst = filed and filed.k > 0 and filed or nil,
		to = to, from = from, filed = filed }) }
	stepCache[r.id] = c
	return c
end

-- Drop the cached objectives and step places (Questie became ready, Q.Reset(true)).
function Q.ResetPlaces()
	wipe(cache)
	wipe(stepCache)
end
