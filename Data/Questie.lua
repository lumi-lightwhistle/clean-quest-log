-- Clean Quest Log: the Questie bridge (PLAN.md 4.11): NPC and object places, the XP fallback and the Kerzo-style chain
-- walk. Every Questie call is pcall'd; Questie missing or not ready means no turn-in line, no chain and a greyed tab.
--
-- Where the data comes from: QuestieDB's public, versioned API first (QuestieDB 1.1: `LibQuestieDB.Quest / .Npc /
-- .Object` with `.Get(id, field)`, accepted once `LibQuestieDB.RequireContract(CONTRACT)` says yes). Questie reads
-- through the same functions (`QuestieDB.QueryQuestSingle = LibQuestieDB.Quest.Get`), so the data is the same as
-- Questie shows. Older installs, or a contract that no longer covers ours, fall back to Questie's internal module
-- (`QuestieLoader:ImportModule("QuestieDB")`). Still internal, with no public equivalent: zone -> uiMapID
-- (Questie's ZoneDB) and quest XP (Questie's QuestXP).
local _, ns = ...
local Logic = ns.Logic

local Q = {}
ns.Questie = Q

------------------------------------------------------------------------------------------------------------------------
-- Where the data comes from: QuestieDB's public API, else Questie's internal module
------------------------------------------------------------------------------------------------------------------------
local FIELDS = { "name", "questLevel", "requiredLevel", "requiredRaces", "preQuestSingle", "preQuestGroup",
	"parentQuest", "nextQuestInChain", "childQuests", "startedBy", "finishedBy", "objectivesText", "zoneOrSort",
	"reputationReward", "objectives" }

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

-- The QuestieDB contract this bridge was written against (Questie 12.18 asks for the same). RequireContract accepts
-- it while the installed QuestieDB still supports it, across additive releases.
Q.CONTRACT = 5

-- QuestieDB's public entities { Quest, Npc, Object }, or nil (absent, or the contract check fails).
local api
local function public()
	if api then
		return api
	end
	local lib = rawget(_G, "LibQuestieDB")
	if type(lib) ~= "table" or type(lib.RequireContract) ~= "function" then
		return nil
	end
	local ok, yes = pcall(lib.RequireContract, Q.CONTRACT)
	if not (ok and yes == true) then
		return nil
	end
	for _, kind in ipairs({ "Quest", "Npc", "Object" }) do
		local e = lib[kind]
		if type(e) ~= "table" or type(e.Get) ~= "function" then
			return nil
		end
	end
	api = { Quest = lib.Quest, Npc = lib.Npc, Object = lib.Object }
	return api
end

-- Questie's internal QuestieDB module (the fallback), or nil.
local function internal()
	local db = module("QuestieDB")
	if db and type(db.QueryQuestSingle) == "function" then
		return db
	end
	return nil
end

-- Where the data comes from: "public" (QuestieDB's API), "internal" (Questie's module) or nil (none).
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

-- Questie itself loaded and ready (its API says so), not QuestieDB alone: the chain pane and its Map button need it
-- (ns.PaneCan, build 2; BUILD-BRIEF section 7 "Without Questie: Map is greyed").
function Q.QuestieReady()
	local questie = rawget(_G, "Questie")
	return type(questie) == "table" and type(questie.API) == "table" and questie.API.isReady == true
		and Q.Source() ~= nil
end

------------------------------------------------------------------------------------------------------------------------
-- Quests, NPCs, objects and zones (pcall'd reads, cached)
------------------------------------------------------------------------------------------------------------------------
local function get(entity, id, name)
	local ok, v = pcall(entity.Get, id, name)
	if ok then
		return v
	end
	return nil
end

local function field(id, name)
	local a = public()
	if a then
		return get(a.Quest, id, name)
	end
	local db = internal()
	if db then
		local ok, v = pcall(db.QueryQuestSingle, id, name)
		if ok then
			return v
		end
	end
	return nil
end

-- An NPC's or object's { name, zoneID, spawns }, or nil when the database doesn't know it.
local function entity(id, kind)
	local isObject = kind == "object"
	local a = public()
	if a then
		local e
		if isObject then
			e = a.Object
		else
			e = a.Npc
		end
		local name = get(e, id, "name")
		if name == nil then
			return nil
		end
		return { name = name, zoneID = get(e, id, "zoneID"), spawns = get(e, id, "spawns") }
	end
	local db = internal()
	local fn
	if db then
		-- not "a and b or c": a missing GetObject must give no place, never GetNPC with an object's ID
		if isObject then
			fn = db.GetObject
		else
			fn = db.GetNPC
		end
	end
	if type(fn) ~= "function" then
		return nil
	end
	local ok, t = pcall(fn, db, id)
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
	if not Q.Source() then
		return nil
	end
	r = {}
	for _, f in ipairs(FIELDS) do
		r[f] = field(id, f)
	end
	if r.name == nil and r.questLevel == nil then
		r = false
	end
	recCache[id] = r
	return r or nil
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
	if zdb and zdb.GetUiMapIdByAreaId and C_Map and C_Map.GetMapInfo then
		local ok, ui = pcall(zdb.GetUiMapIdByAreaId, zdb, zid)
		if ok and ui then
			local ok2, info = pcall(C_Map.GetMapInfo, ui)
			if ok2 and info and info.name then
				return info.name
			end
		end
	end
	-- Questie's own IDs for dungeons (Dire Maul 10026, Blackrock Depths 1585 ...) are no area and no map in this
	-- client: the dungeon's name from ZoneDB
	if zdb and type(zdb.GetLocalizedDungeonName) == "function" then
		local ok, name = pcall(zdb.GetLocalizedDungeonName, zdb, zid)
		if ok and type(name) == "string" and name ~= "" then
			return name
		end
	end
	return nil
end

function Q.UiMap(zid)
	local zdb = module("ZoneDB")
	if zdb and zdb.GetUiMapIdByAreaId then
		local ok, ui = pcall(zdb.GetUiMapIdByAreaId, zdb, zid)
		if ok and type(ui) == "number" then
			return ui
		end
	end
	-- no map in ZoneDB: the area's ID is tried as a map's only when that map bears the area's name (the two ID
	-- ranges overlap, so an unrelated map can't be taken for it)
	if C_Map and C_Map.GetMapInfo then
		local ok, info = pcall(C_Map.GetMapInfo, zid)
		local name = C_Map.GetAreaInfo and select(2, pcall(C_Map.GetAreaInfo, zid))
		if ok and type(info) == "table" and info.name and (name == nil or info.name == name) then
			return zid
		end
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------------
-- Places, quest XP and turn-ins
------------------------------------------------------------------------------------------------------------------------
local function round1(v)
	return tonumber(string.format("%.1f", v))
end

-- An NPC's (kind "npc", the default) or object's (kind "object") place: { name, zone, x, y, zoneID } (x, y 0..100,
-- one decimal; absent when unknown). The zone is its own zoneID when it has spawns there, else the lowest zone ID
-- with spawns.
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
	local e = entity(id, kind)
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
		local ok, xp = pcall(mod.GetQuestLogRewardXP, mod, id, true)
		xp = ok and ns.Public(xp)
		if type(xp) == "number" and xp > 0 then
			return xp
		end
	end
	return nil
end

-- The quest's turn-in place: its first NPC, else its first object (Questie's and Kerzo's order), or nil (none until
-- Questie is ready, so nothing half-loaded is cached).
function Q.Turnin(id)
	if not (id and Q.Ready()) then
		return nil
	end
	local r = Q.Quest(id)
	return Logic.FirstPlace(r and r.finishedBy, Q.Place)
end

------------------------------------------------------------------------------------------------------------------------
-- The chain (Logic.Chain over QuestieDB) and the caches
------------------------------------------------------------------------------------------------------------------------
local accessor = {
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
}
Q.accessor = accessor

function Q.FactionMask()
	local faction = UnitFactionGroup and UnitFactionGroup("player")
	return Logic.FACTION_MASK[faction or ""]
end

-- The chain rows for a quest (Logic.Chain over QuestieDB), cached per quest until the log changes.
local chainCache = {}
function Q.Chain(id)
	if not id then
		return nil
	end
	local c = chainCache[id]
	if c ~= nil then
		return c or nil
	end
	if not Q.Ready() then
		return nil
	end
	local ok, res = pcall(Logic.Chain, id, accessor, Q.FactionMask())
	c = ok and res or false
	chainCache[id] = c
	return c or nil
end

-- Drop cached chains (the log changed) or everything (Questie became ready).
function Q.Reset(all)
	wipe(chainCache)
	if all then
		wipe(recCache)
		wipe(placeCache.npc)
		wipe(placeCache.object)
		api = nil
		if Q.ResetItems then
			Q.ResetItems() -- Data/QuestieRewards.lua
		end
		if Q.ResetPlaces then
			Q.ResetPlaces() -- Data/QuestiePlaces.lua
		end
	end
end

-- True once, the first time it sees Questie ready: every cache is dropped so the caller re-renders with Questie's
-- data (PLAN.md 4.11 "re-render once when Questie reports ready"). Polled by the render glue and the ticker.
local sawReady = false
function Q.BecameReady()
	if sawReady or not Q.Ready() then
		return false
	end
	sawReady = true
	Q.Reset(true)
	return true
end
