-- Clean Quest Log: the Questie bridge's places: a quest's objectives and their spawns, Questie's dungeon table
-- (ZoneDB), and whether Questie is loaded and glows a quest on the map itself (the cog's Questie section, the map's
-- hover glow; here because Data/Questie.lua is at its size limit). Extends ns.Questie. Every read is pcall'd or
-- rawget'd; nothing is cached until Questie is ready.
local _, ns = ...
local Q = ns.Questie
local L = ns.Layout
local Logic = ns.Logic

local module = Q.Module

----------------------------------------
-- NPCs, objects and items: a name and spawns ({ [zoneID] = { { x, y }, ... } })
----------------------------------------
-- An NPC's or object's name and spawns, or nil.
local function spawner(id, kind)
	local e = Q.Entity(id, kind)
	if e and e.name then
		return { name = e.name, spawns = e.spawns }
	end
	return nil
end

local function itemField(id, name)
	return Q.Field("Item", id, name)
end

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

----------------------------------------
-- A quest's objectives (QuestieDB's objectives: { creatures, objects, items, reputation, kill credits, spells })
----------------------------------------
local function first(name, qid)
	local a = rawget(_G, "LibQuestieDB")
	local t = type(a) == "table" and type(a.ObjectiveFirst) == "table" and a.ObjectiveFirst[name]
	if type(t) ~= "table" then
		local db = module("QuestieDB")
		t = db and db[name]
	end
	return type(t) == "table" and t[qid] and true or false
end

-- The quest's objectives: { name, kind ("slay", "loot", "object"), spawns }, cached once Questie is ready.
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

----------------------------------------
-- Dungeons (Questie's ZoneDB)
----------------------------------------
function Q.IsDungeon(zid)
	local zdb = module("ZoneDB")
	if not (zdb and type(zdb.IsDungeonZone) == "function" and type(zid) == "number") then
		return false
	end
	local ok, yes = pcall(zdb.IsDungeonZone, zid)
	return ok and yes == true
end

function Q.Dungeon(zid)
	if not Q.IsDungeon(zid) then
		return nil
	end
	local zdb = module("ZoneDB")
	local out = { name = Q.ZoneName(zid) }
	local n = Q.DungeonName(zdb, zid)
	if n then
		out.name = out.name or n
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

-- The uiMapID this client has for zone zid: its own, else a dungeon's entrance zone's (instance maps are missing).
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

----------------------------------------
-- Where a chain step takes you (the chain panel's Route and Overview; Logic.StepAt)
----------------------------------------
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

-- The zone most of quest qid's objectives are in (each spawn zone counts 1); nil if none.
local function objZone(qid)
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
	return Logic.TopZone(counts, order)
end

-- A chain row's places { from, at, to }, each { name, k } (Q.ZoneKind) or nil; cached once Questie is ready.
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
	local oz = objZone(r.id)
	c = { from = from, to = to, at = Logic.StepAt({ obj = oz and place(oz), inst = filed and filed.k > 0 and filed or nil,
		to = to, from = from, filed = filed }) }
	stepCache[r.id] = c
	return c
end

function Q.ResetPlaces()
	wipe(cache)
	wipe(stepCache)
end

----------------------------------------
-- Questie itself: loaded, and glowing a quest's map icons on its own
----------------------------------------
-- True when Questie (the add-on, not its database alone) is loaded: the cog's Questie section shows.
function Q.Loaded()
	return type(rawget(_G, "Questie")) == "table"
end

-- True when Questie keeps quest id's map icons glowing itself: its "always glow" option (Questie.db.profile
-- .alwaysGlowMap) on and id its tracker's focused quest (Questie.db.char.TrackerFocus: a quest ID, or "questID index"
-- for one objective). Read only, through rawget (indexing an AceDB database can make a section): nothing written.
function Q.GlowsQuest(id)
	local qt = rawget(_G, "Questie")
	local db = type(qt) == "table" and rawget(qt, "db")
	local prof = type(db) == "table" and rawget(db, "profile")
	local char = type(db) == "table" and rawget(db, "char")
	if not (id and type(prof) == "table" and rawget(prof, "alwaysGlowMap") and type(char) == "table") then
		return false
	end
	local f = rawget(char, "TrackerFocus")
	if type(f) == "string" then
		f = tonumber(f:match("^%s*(%d+)"))
	end
	return f == id
end
