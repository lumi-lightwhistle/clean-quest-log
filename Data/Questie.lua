-- Clean Quest Log: the Questie bridge: its quests, NPC and object places, the XP fallback. Every Questie call is pcall'd; without
-- Questie ready there is no turn-in line and no chain (Data/QuestieChains.lua).
--
-- Data: QuestieDB's public versioned API first (GetLibQuestieDB), else Questie's internal module. Still internal only: zone ->
-- uiMapID (ZoneDB) and quest XP (QuestXP).
local ADDON, ns = ...
local Logic = ns.Logic

local Q = {}
ns.Questie = Q

----------------------------------------
-- Where the data comes from: QuestieDB's public API, else Questie's internal module
----------------------------------------
local FIELDS = { "name", "questLevel", "requiredLevel", "requiredRaces", "requiredClasses", "preQuestSingle", "preQuestGroup",
	"parentQuest", "nextQuestInChain", "childQuests", "startedBy", "finishedBy", "objectivesText", "zoneOrSort",
	"reputationReward", "objectives", "exclusiveTo", "breadcrumbForQuestId", "availableStartingWith",
	"availableUntilCompleted", "specialFlags" }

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

-- Field `name` ("Version") of add-on `addon`'s .toc, or nil.
function Q.Toc(addon, name)
	local ok, v = ns.CallOut("Questie", C_AddOns.GetAddOnMetadata, addon, name)
	return ok and type(v) == "string" and v or nil
end

Q.CONTRACT = 5 -- the QuestieDB this add-on was written for

-- QuestieDB, asked for by our name; one too old for that by its global, which later ones drop. False and why when it refuses CONTRACT,
-- nil when it isn't there.
local function ask()
	local by, old = rawget(_G, "GetLibQuestieDB"), rawget(_G, "LibQuestieDB")
	if type(by) == "function" then
		local ok, lib, why = ns.CallOut("Questie", by, Q.CONTRACT, ADDON)
		return ok and type(lib) == "table" and lib, why or lib
	elseif type(old) == "table" and type(old.RequireContract) == "function" then
		local ok, yes, why = ns.CallOut("Questie", old.RequireContract, Q.CONTRACT)
		return ok and yes == true and old, why or yes
	end
end

-- The same once it has Quest, Npc and Object readers (Q.Lib), else nil. Its answer stands till Q.Forget; a no is kept in its own words
-- (Q.refusal, for /cql check).
local api
local function public()
	if api == nil then
		local lib, why = ask()
		for _, kind in ipairs(lib and { "Quest", "Npc", "Object" } or {}) do
			local e = lib[kind]
			if type(e) ~= "table" or type(e.Get) ~= "function" then
				lib, why = false, "no reader of " .. kind
				break
			end
		end
		api, Q.refusal = lib, lib == false and tostring(why) or nil
	end
	return api or nil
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

-- Whether Questie, the add-on and not its database alone, is loaded: either it is there or none of what it knows is.
function Q.Loaded()
	return type(rawget(_G, "Questie")) == "table"
end

-- Questie's own word to other add-ons (its API), or nil.
local function word()
	local w = Q.Loaded() and rawget(_G, "Questie").API
	return type(w) == "table" and w or nil
end

-- Whether Questie is there and can be read: the one question for all that comes from it (docs/decisions/app.md, "No Questie, no chains").
-- Questie says so itself; one that doesn't say is as soon as it can be read; its database alone is no Questie.
function Q.Ready()
	local w = word()
	return Q.Loaded() and (not w or w.isReady == nil or w.isReady == true) and Q.Source() ~= nil
end

-- fn() once all can be read: now, or as Questie says so (one that can't tell is asked each second).
function Q.WhenReady(fn)
	local function now()
		ns.Try("questie", fn)
	end
	local w = word()
	if Q.Ready() then
		now()
	elseif w and type(w.RegisterOnReady) == "function" and ns.CallOut("Questie", w.RegisterOnReady, now) then
		return
	elseif Q.Loaded() then
		local clock
		clock = ns.Every(1, "questie", function()
			if Q.Ready() then
				clock:Cancel()
				now()
			end
		end)
	end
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

-- A quest's or item's field: kind "Quest" / "Item" (QuestieDB's reader, else QuestieDB's Query<kind>Single).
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

-- The area of that name in the client's language, one with a map (Booty Bay), or nil. Questie looks them all through at the first asked for.
function Q.AreaNamed(name)
	local zdb = Q.Ready() and module("ZoneDB")
	if zdb and type(zdb.GetAreaIdByName) == "function" then
		local ok, area = ns.CallOut("Questie", zdb.GetAreaIdByName, zdb, name)
		return ok and type(area) == "number" and area or nil
	end
	return nil
end

-- Q[what](zid): what the game and Questie say of a zone, asked once: { [zid] = answer, or false for none }, dropped with the rest (Q.Forget).
local zones = {}

function Q.Once(what, find)
	local kept = {}
	zones[#zones + 1] = kept
	Q[what] = function(zid)
		local v = zid and kept[zid]
		if v == nil and zid then
			v = find(zid) or false
			kept[zid] = v
		end
		return v or nil
	end
end

Q.Once("ZoneName", function(zid)
	if type(zid) ~= "number" or zid <= 0 then
		return nil
	end
	local ok, area = pcall(C_Map.GetAreaInfo, zid)
	if ok and type(area) == "string" and area ~= "" then
		return area
	end
	local zdb = module("ZoneDB")
	local ui = areaUiMap(zdb, zid)
	if ui then
		local info = ns.MapInfo(ui)
		if info and info.name then
			return info.name
		end
	end
	-- Questie's dungeon IDs (Dire Maul 10026 ...) are no area or map here: use ZoneDB's name
	local name = Q.DungeonName(zdb, zid)
	if name and name ~= "" then
		return name
	end
	return nil
end)

Q.Once("UiMap", function(zid)
	local ui = areaUiMap(module("ZoneDB"), zid)
	if type(ui) == "number" then
		return ui
	end
	-- no map in ZoneDB: try the area's ID as a map only when that map bears the area's name (the ID ranges overlap)
	local info = ns.MapInfo(zid)
	local name = select(2, pcall(C_Map.GetAreaInfo, zid))
	if info and info.name and (name == nil or info.name == name) then
		return zid
	end
	return nil
end)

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

-- What was read, dropped: Questie's data is in, or may be another (Data/QuestieChains.lua).
function Q.Forget()
	wipe(recCache)
	wipe(placeCache.npc)
	wipe(placeCache.object)
	for _, kept in ipairs(zones) do
		wipe(kept)
	end
	api = nil
	Q.ResetIndexes()
	Q.ResetPlaces()
end
