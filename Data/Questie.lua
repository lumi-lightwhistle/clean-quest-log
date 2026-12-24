-- Clean Quest Log: the Questie bridge: NPC and object places, the XP fallback and the chain walk. Every Questie call
-- is pcall'd; without Questie ready there is no turn-in line, no chain and a greyed tab.
--
-- Data: QuestieDB's public versioned API first (LibQuestieDB, accepted once RequireContract(CONTRACT) says yes), else
-- Questie's internal module. Still internal only: zone -> uiMapID (ZoneDB) and quest XP (QuestXP).
local _, ns = ...
local Logic = ns.Logic

local Q = {}
ns.Questie = Q

----------------------------------------
-- Where the data comes from: QuestieDB's public API, else Questie's internal module
----------------------------------------
local FIELDS = { "name", "questLevel", "requiredLevel", "requiredRaces", "requiredClasses", "preQuestSingle", "preQuestGroup",
	"parentQuest", "nextQuestInChain", "childQuests", "startedBy", "finishedBy", "objectivesText", "zoneOrSort",
	"reputationReward", "objectives", "exclusiveTo" }

-- Questie's module `name` (QuestieLoader:ImportModule), or nil.
function Q.Module(name)
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return nil
	end
	local ok, mod = ns.CallOut("Questie", loader.ImportModule, loader, name)
	if ok and type(mod) == "table" then
		return mod
	end
	return nil
end
local module = Q.Module

Q.CONTRACT = 5

-- LibQuestieDB once it accepts CONTRACT and has Quest, Npc and Object readers (Q.Lib), else nil.
local api
local function public()
	if api then
		return api
	end
	local lib = rawget(_G, "LibQuestieDB")
	if type(lib) ~= "table" or type(lib.RequireContract) ~= "function" then
		return nil
	end
	local ok, yes = ns.CallOut("Questie", lib.RequireContract, Q.CONTRACT)
	if not (ok and yes == true) then
		return nil
	end
	for _, kind in ipairs({ "Quest", "Npc", "Object" }) do
		local e = lib[kind]
		if type(e) ~= "table" or type(e.Get) ~= "function" then
			return nil
		end
	end
	api = lib
	return api
end
Q.Lib = public

local function internal()
	local db = module("QuestieDB")
	if db and type(db.QueryQuestSingle) == "function" then
		return db
	end
	return nil
end

function Q.Source()
	if public() then
		return "public"
	end
	if internal() then
		return "internal"
	end
	return nil
end

function Q.Ready()
	local questie = rawget(_G, "Questie")
	if type(questie) == "table" and type(questie.API) == "table" and questie.API.isReady ~= nil then
		return questie.API.isReady and Q.Source() ~= nil
	end
	return Q.Source() ~= nil
end

function Q.QuestieReady()
	local questie = rawget(_G, "Questie")
	return type(questie) == "table" and type(questie.API) == "table" and questie.API.isReady == true
		and Q.Source() ~= nil
end

----------------------------------------
-- Quests, NPCs, objects and zones (pcall'd reads, cached)
----------------------------------------
-- entity.Get(id, name), pcall'd; nil when entity has no Get or the read fails.
function Q.Get(entity, id, name)
	if type(entity) ~= "table" or type(entity.Get) ~= "function" then
		return nil
	end
	local ok, v = ns.CallOut("Questie", entity.Get, id, name)
	if ok then
		return v
	end
	return nil
end
local get = Q.Get

-- A quest's or item's field: kind "Quest" / "Item" (LibQuestieDB's reader, else QuestieDB's Query<kind>Single).
local QUERY = { Quest = "QueryQuestSingle", Item = "QueryItemSingle" }
function Q.Field(kind, id, name)
	local a = public()
	if a then
		return get(a[kind], id, name)
	end
	local db = module("QuestieDB")
	local fn = db and db[QUERY[kind]]
	if type(fn) == "function" then
		local ok, v = ns.CallOut("Questie", fn, id, name)
		if ok then
			return v
		end
	end
	return nil
end

-- An NPC (kind "npc") or object ("object"): { name, zoneID, spawns }, or QuestieDB's own record; nil when unknown.
function Q.Entity(id, kind)
	local isObject = kind == "object"
	local a = public()
	if a then
		local e = isObject and a.Object or a.Npc -- both checked tables (public)
		local name = get(e, id, "name")
		if name == nil then
			return nil
		end
		return { name = name, zoneID = get(e, id, "zoneID"), spawns = get(e, id, "spawns") }
	end
	local db = internal()
	local fn
	if db then
		-- not "a and b or c": a missing GetObject must give no place, not GetNPC with an object's ID
		if isObject then
			fn = db.GetObject
		else
			fn = db.GetNPC
		end
	end
	if type(fn) ~= "function" then
		return nil
	end
	local ok, t = ns.CallOut("Questie", fn, db, id)
	if ok and type(t) == "table" then
		return t
	end
	return nil
end

local recCache = {}
function Q.Quest(id)
	local r = recCache[id]
	if r ~= nil then
		return r or nil
	end
	if id < 1 or not Q.Source() then -- (under 1: the settings' example quests)
		return nil
	end
	r = {}
	for _, f in ipairs(FIELDS) do
		r[f] = Q.Field("Quest", id, f)
	end
	if r.name == nil and r.questLevel == nil then
		r = false
	end
	recCache[id] = r
	return r or nil
end

-- ZoneDB's uiMapID for area zid (pcall'd; not checked), or nil.
local function areaUiMap(zdb, zid)
	if zdb and zdb.GetUiMapIdByAreaId then
		local ok, ui = ns.CallOut("Questie", zdb.GetUiMapIdByAreaId, zdb, zid)
		if ok then
			return ui
		end
	end
	return nil
end

-- ZoneDB's dungeon name for zid (a string, maybe ""), or nil.
function Q.DungeonName(zdb, zid)
	if zdb and type(zdb.GetLocalizedDungeonName) == "function" then
		local ok, name = ns.CallOut("Questie", zdb.GetLocalizedDungeonName, zdb, zid)
		if ok and type(name) == "string" then
			return name
		end
	end
	return nil
end

function Q.ZoneName(zid)
	if type(zid) ~= "number" or zid <= 0 then
		return nil
	end
	if C_Map and C_Map.GetAreaInfo then
		local ok, name = pcall(C_Map.GetAreaInfo, zid)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	local zdb = module("ZoneDB")
	local ui = C_Map and C_Map.GetMapInfo and areaUiMap(zdb, zid)
	if ui then
		local ok2, info = pcall(C_Map.GetMapInfo, ui)
		if ok2 and info and info.name then
			return info.name
		end
	end
	-- Questie's dungeon IDs (Dire Maul 10026 ...) are no area or map here: use ZoneDB's name
	local name = Q.DungeonName(zdb, zid)
	if name and name ~= "" then
		return name
	end
	return nil
end

function Q.UiMap(zid)
	local ui = areaUiMap(module("ZoneDB"), zid)
	if type(ui) == "number" then
		return ui
	end
	-- no map in ZoneDB: try the area's ID as a map only when that map bears the area's name (the ID ranges overlap)
	if C_Map and C_Map.GetMapInfo then
		local ok, info = pcall(C_Map.GetMapInfo, zid)
		local name = C_Map.GetAreaInfo and select(2, pcall(C_Map.GetAreaInfo, zid))
		if ok and type(info) == "table" and info.name and (name == nil or info.name == name) then
			return zid
		end
	end
	return nil
end

----------------------------------------
-- Places, quest XP and turn-ins
----------------------------------------
local function round1(v)
	return tonumber(string.format("%.1f", v))
end

-- An NPC's or object's place: { name, zone, x, y, zoneID } (x, y 0..100; absent when unknown). The zone is its own
-- zoneID when it has spawns there, else the lowest zone ID with spawns.
local placeCache = { npc = {}, object = {} }
function Q.Place(id, kind)
	kind = (kind == "object") and "object" or "npc"
	local cache = placeCache[kind]
	local p = cache[id]
	if p ~= nil then
		return p or nil
	end
	if not Q.Source() then
		return nil
	end
	local e = Q.Entity(id, kind)
	if not e then
		cache[id] = false
		return nil
	end
	p = { name = e.name }
	local spawns = e.spawns
	if type(spawns) == "table" then
		local zid = e.zoneID
		local pts = zid and spawns[zid]
		if type(pts) ~= "table" or not pts[1] then
			zid = nil
			for z, list in pairs(spawns) do
				if type(list) == "table" and list[1] and (zid == nil or z < zid) then
					zid = z
				end
			end
			pts = zid and spawns[zid]
		end
		if zid and type(pts) == "table" and type(pts[1]) == "table" then
			p.zoneID = zid
			p.zone = Q.ZoneName(zid) or ("#" .. tostring(zid))
			local x, y = pts[1][1], pts[1][2]
			if type(x) == "number" and type(y) == "number" and x >= 0 and x ~= -1 then
				p.x, p.y = round1(x), round1(y)
			end
		end
	end
	cache[id] = p
	return p
end

function Q.QuestXP(id)
	local mod = module("QuestXP") or rawget(_G, "QuestXP")
	if type(mod) == "table" and type(mod.GetQuestLogRewardXP) == "function" then
		local ok, xp = ns.CallOut("Questie", mod.GetQuestLogRewardXP, mod, id, true)
		xp = ok and ns.Public(xp)
		if type(xp) == "number" and xp > 0 then
			return xp
		end
	end
	return nil
end

-- The quest's turn-in place: its first NPC, else first object; nil until Questie is ready (nothing half-loaded cached).
function Q.Turnin(id)
	if not (id and Q.Ready()) then
		return nil
	end
	local r = Q.Quest(id)
	return Logic.FirstPlace(r and r.finishedBy, Q.Place)
end

----------------------------------------
-- The chain and the caches
----------------------------------------
Q.accessor = {
	quest = function(id)
		return Q.Quest(id)
	end,
	place = function(id, kind)
		return Q.Place(id, kind)
	end,
	zoneName = function(zid)
		return Q.ZoneName(zid)
	end,
	xp = function(id)
		return Q.QuestXP(id)
	end,
	had = function(id)
		return C_QuestLog.IsOnQuest(id) and 2 or C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) and 1 or nil
	end,
}

function Q.FactionMask()
	return Logic.FACTION_MASK[UnitFactionGroup and UnitFactionGroup("player") or ""]
end

-- A read that failed stays FAILED till the next Q.Reset (each rebuild), flagged on every read: Q.HasChain keeps none.
local chainCache, FAILED = {}, {}
function Q.Chain(id)
	local c = id and chainCache[id]
	if c == FAILED then
		Q.chainFailed = id
		return nil
	elseif c ~= nil or not (id and Q.Ready()) then
		return c or nil
	end
	local class = UnitClass and select(3, UnitClass("player"))
	local ok, res = ns.Try("chain", Logic.Chain, id, Q.accessor, Q.FactionMask(), class) -- an error kept, not only "no chain"
	if not ok then
		res, Q.chainFailed = FAILED, id -- Q.HasChain doesn't keep a failed read
	end
	chainCache[id] = res or false
	return res ~= FAILED and res or nil
end

-- Whether quest id is on a chain (the list's mark): kept until Questie becomes ready, never filled before.
local hasCache = {}
function Q.HasChain(id)
	local h = hasCache[id]
	if h == nil then
		if not (id and Q.Ready()) then return false end
		Q.chainFailed = nil
		h = Q.Chain(id) ~= nil
		if Q.chainFailed ~= id then
			hasCache[id] = h
		end
	end
	return h
end

function Q.Reset(all)
	wipe(chainCache)
	if all then
		wipe(hasCache)
		wipe(recCache)
		wipe(placeCache.npc)
		wipe(placeCache.object)
		api = nil
		if Q.ResetItems then
			Q.ResetItems()
		end
		if Q.ResetPlaces then
			Q.ResetPlaces()
		end
	end
end

-- True once, the first time Questie is seen ready: every cache is dropped so the caller re-renders.
local sawReady = false
function Q.BecameReady()
	if sawReady or not Q.Ready() then
		return false
	end
	sawReady = true
	Q.Reset(true)
	return true
end
