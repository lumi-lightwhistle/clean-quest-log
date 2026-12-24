-- Clean Quest Log: the Questie bridge's places: a quest's objectives and their spawns, Questie's dungeon table
-- (ZoneDB), whether Questie is loaded and glows a quest on the map itself (the settings window's Questie rows, the
-- map's hover glow), and its placed map icons (UI/Frame/MapDim.lua); here because Data/Questie.lua is at its size
-- limit. Extends ns.Questie. Every read is
-- pcall'd or rawget'd; nothing is cached until Questie is ready.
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

-- Spot lists ({ [zoneID] = { { x, y }, ... } }) or a db ref's ({ { "monster" | "object" | "item", id }, ... }) spawns;
-- an item's from the creatures that drop it, else the objects (as the items objectives below).
local REF = { monster = "npc", killcredit = "npc", object = "object" }
local function spotsOf(spawns, refs)
	local out = {}
	addSpawns(out, spawns)
	for _, ref in ipairs(list(refs)) do
		local kind = type(ref) == "table" and type(ref[2]) == "number" and (ref[1] == "item" and "item" or REF[ref[1]])
		if kind == "item" then
			local from = spawnsOf(list(itemField(ref[2], "npcDrops")), "npc")
			addSpawns(out, next(from) and from or spawnsOf(list(itemField(ref[2], "objectDrops")), "object"))
		elseif kind then
			local e = spawner(ref[2], kind)
			addSpawns(out, e and e.spawns)
		end
	end
	return out
end

-- The quest's objectives: { name, kind ("slay", "loot", "object", "event"), icon (Questie's own number for it, where its
-- data gives one: a creature to talk to, not kill), spawns[, spot] }, cached once Questie is
-- ready. After QuestieDB's objectives, as Questie lists them (QuestieDB.GetQuest): its event (triggerEnd: an escort's
-- or an area's end), then its extra objectives (those describing a log row as rows; the rest after, `extra`). Events
-- and extras are `spot`: they choose the map (Fix 3, 17 Dec 2026), not a chain step's place.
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
		for _, t in ipairs(list(o[1])) do -- creatures: { npcID, text, icon }
			if type(t) == "table" and type(t[1]) == "number" then
				local spawns, name = spawnsOf({ t[1] }, "npc")
				out[#out + 1] = { name = t[2] or name, kind = "slay", icon = t[3], spawns = spawns }
			end
		end
		for _, t in ipairs(list(o[2])) do -- objects: { objectID, text, icon }
			if type(t) == "table" and type(t[1]) == "number" then
				local spawns, name = spawnsOf({ t[1] }, "object")
				put({ name = t[2] or name, kind = "object", icon = t[3], spawns = spawns }, objFirst)
			end
		end
		for _, t in ipairs(list(o[3])) do -- items: { itemID, text, icon }, from the creatures that drop them, else objects
			if type(t) == "table" and type(t[1]) == "number" then
				local npcs, objs = list(itemField(t[1], "npcDrops")), list(itemField(t[1], "objectDrops"))
				local spawns = spawnsOf(npcs, "npc")
				local kind = "loot"
				if next(spawns) == nil and #objs > 0 then
					spawns = spawnsOf(objs, "object")
					kind = "object"
				end
				put({ name = t[2] or itemField(t[1], "name"), kind = kind, icon = t[3], spawns = spawns }, itemFirst)
			end
		end
		for _, t in ipairs(list(o[5])) do -- kill credits: { { npcIDs }, baseID, baseText, icon }
			if type(t) == "table" and type(t[1]) == "table" then
				local spawns, name = spawnsOf(t[1], "npc")
				local base = type(t[2]) == "number" and spawner(t[2], "npc")
				put({ name = t[3] or (base and base.name) or name, kind = "slay", icon = t[4], spawns = spawns }, creditFirst)
			end
		end
	end
	local te = Q.Field("Quest", qid, "triggerEnd") -- { text, spots }
	if type(te) == "table" and type(te[2]) == "table" then
		put({ name = te[1], kind = "event", spawns = spotsOf(te[2]), spot = true }, first("eventObjectiveFirst", qid))
	end
	local rows = #out + (type(o) == "table" and type(o[4]) == "table" and 1 or 0) + #list(type(o) == "table" and o[6])
	-- Questie's rows, with reputation's (one pair, one row) and spells' (a list): they have no places
	for _, e in ipairs(list(Q.Field("Quest", qid, "extraObjectives"))) do -- { spots?, icon, text, row, refs? }
		if type(e) == "table" then
			local ref = type(e[5]) == "table" and type(e[5][1]) == "table" and e[5][1][1]
			local row = e[4] == rows + 1
			rows = row and rows + 1 or rows
			local kind = ref == "object" and "object" or ref == "item" and "loot" or ref and "slay" or "event"
			out[#out + 1] = { name = e[3], kind = kind, icon = e[2], spawns = spotsOf(e[1], e[5]), spot = true,
				extra = not row or nil }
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
	local ok, yes = ns.CallOut("Questie", zdb.IsDungeonZone, zid)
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
		local ok, locs = ns.CallOut("Questie", zdb.GetDungeonLocation, zdb, zid)
		local e = ok and type(locs) == "table" and locs[1]
		if type(e) == "table" and type(e[1]) == "number" then
			out.zoneID, out.x, out.y = e[1], e[2], e[3]
		end
	end
	return out
end

----------------------------------------
-- Where a chain step takes you (the chain panel's places; Logic.StepAt)
----------------------------------------
-- Area zid's kind: 0 a zone, 1 a dungeon, 2 a raid (Logic.RAIDS).
function Q.ZoneKind(zid)
	if not Q.IsDungeon(zid) then
		return 0
	end
	return Logic.RAIDS[zid] and 2 or 1
end

-- The dungeon an area is only a part of, as Questie files it ("Blackrock Depths Shadowforge City" in Blackrock Depths), or nil.
local function wholeOf(zid)
	local zdb = Q.IsDungeon(zid) and module("ZoneDB")
	if not zdb or type(zdb.GetParentZoneId) ~= "function" then
		return nil
	end
	local ok, up = ns.CallOut("Questie", zdb.GetParentZoneId, zdb, zid)
	return ok and up ~= zid and Q.IsDungeon(up) and up or nil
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
		for _, z in ipairs(o.spot and {} or zoneKeys(o.spawns)) do
			add(z, 1)
		end
	end
	return Logic.TopZone(counts, order)
end

-- A chain row's places { from, at, to }, each { name, k (Q.ZoneKind), z (its zone's id) } or nil; cached once Questie
-- is ready.
local stepCache = {}
function Q.StepPlaces(r)
	local c = r and (r.places or stepCache[r.id]) -- (places: an example step's own, Data/ExampleChain.lua)
	if c or not (r and r.id) then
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
		return { name = name, k = zid and Q.ZoneKind(zid) or 0, z = zid }
	end
	local s, e = r.start, r["end"]
	local from = s and place(s.zoneID, s.zone)
	local to = e and place(e.zoneID, e.zone)
	local fid = rec and type(rec.zoneOrSort) == "number" and rec.zoneOrSort > 0 and rec.zoneOrSort or nil
	local filed = fid and place(fid, r.zone) or nil
	local oz = objZone(r.id)
	c = { from = from, to = to, at = Logic.StepAt({ obj = oz and place(oz), inst = filed and filed.k > 0 and filed or nil,
		to = to, from = from, filed = filed }) }
	local up = c.at and c.at.k > 0 and wholeOf(c.at.z)
	if up then -- one dungeon by one name: its map stays the part's own
		c.at = { name = Q.ZoneName(up) or c.at.name, k = c.at.k, z = c.at.z }
	end
	stepCache[r.id] = c
	return c
end

function Q.ResetPlaces()
	wipe(cache)
	wipe(stepCache)
end

----------------------------------------
-- Questie itself: loaded, glowing a quest's map icons on its own, its fade level and its placed map icons
----------------------------------------
-- True when Questie (the add-on, not its database alone) is loaded: the settings window's Questie rows work.
function Q.Loaded()
	return type(rawget(_G, "Questie")) == "table"
end

-- The icon Questie marks an objective with on the map (Q.Objectives): its own `icon`, else its `kind`'s; the player's own
-- choice of it (Questie's usedIcons: read only); nil without the add-on, or before it has set them.
local KIND = { slay = "ICON_TYPE_SLAY", loot = "ICON_TYPE_LOOT", event = "ICON_TYPE_EVENT", object = "ICON_TYPE_OBJECT",
	complete = "ICON_TYPE_COMPLETE", incomplete = "ICON_TYPE_INCOMPLETE", giver = "ICON_TYPE_AVAILABLE_GRAY" }
function Q.KindIcon(kind, icon)
	local qt = rawget(_G, "Questie")
	local icons = type(qt) == "table" and rawget(qt, "usedIcons")
	if type(icons) ~= "table" then
		return nil
	end
	local n = KIND[kind] and rawget(qt, KIND[kind])
	local file = icon and rawget(icons, icon) or n and rawget(icons, n)
	return type(file) == "string" and file or nil
end

-- Questie's profile (Questie.db.profile), read through rawget (indexing an AceDB database can make a section): nothing
-- written. nil when there is none.
local function profile()
	local qt = rawget(_G, "Questie")
	local db = type(qt) == "table" and rawget(qt, "db")
	local prof = type(db) == "table" and rawget(db, "profile")
	return type(prof) == "table" and prof or nil
end

-- True when Questie keeps quest id's map icons glowing itself: its "Map Icons Glow" option (Questie.db.profile
-- .alwaysGlowMap, on by default) glows every quest's objective icons (QuestieFrame.lua's _ApplyBaseGlow), not only its
-- tracker's focused one (the tracker ping round, 16 Dec 2026: ours sat on Questie's for nearly every pick). Read only.
function Q.GlowsQuest(id)
	local prof = profile()
	return id ~= nil and prof ~= nil and rawget(prof, "alwaysGlowMap") and true or false
end

-- Questie's "Icon fade level" (profile.iconFadeLevel, 0.3 by default): how faint its focus fade leaves another quest's
-- icons. Read only; nil when unknown.
function Q.FadeLevel()
	local prof = profile()
	local v = prof and rawget(prof, "iconFadeLevel")
	return type(v) == "number" and v or nil
end

-- The Questie version UI/Frame/MapDim.lua was made against (12.21.0, 17 Dec 2026): its major only. Another major, or a
-- module or function it reads gone, and nothing is dimmed (docs/decisions/map-dim.md).
Q.DIM_MAJOR = "12"
local mapIcons -- Questie's HereBeDragons pins module (HBDPins) once found; false: not this Questie

-- Questie's pins module when this Questie's icons can be dimmed, else nil. The version and the module are looked up
-- until found, or once Questie is ready (Questie.API.isReady): then kept.
local function pins()
	if mapIcons == nil then
		local qt = rawget(_G, "Questie")
		local api = type(qt) == "table" and rawget(qt, "API")
		if type(api) == "table" and rawget(api, "isReady") then
			mapIcons = false
		end
		local loader = rawget(_G, "QuestieLoader")
		local meta = C_AddOns and C_AddOns.GetAddOnMetadata
		local okv, v = false, nil
		if meta then
			okv, v = ns.CallOut("Questie", meta, "Questie", "Version")
		end
		if okv and type(v) == "string" and v:match("^(%d+)%.") == Q.DIM_MAJOR and type(loader) == "table"
			and type(loader.ImportModule) == "function" then
			local ok, hbd = ns.CallOut("Questie", loader.ImportModule, loader, "HBDPins")
			if ok and type(hbd) == "table" and type(hbd.EnumerateWorldMapIcons) == "function" then
				mapIcons = hbd
			end
		end
	end
	return mapIcons or nil
end

-- Questie loaded and its icons dimmable (the setting's row greyed without: UI/Options/OptionsPages.lua).
function Q.CanDim()
	return pins() ~= nil
end

-- The world-map icons Questie has placed on the shown map: pairs over its HereBeDragons layer's live index
-- (HBDPins.EnumerateWorldMapIcons; read only, never kept), else nil.
function Q.MapIcons()
	local hbd = pins()
	if not hbd then
		return nil
	end
	local ok, each, t, k = ns.CallOut("Questie", hbd.EnumerateWorldMapIcons)
	if ok and type(each) == "function" then
		return each, t, k
	end
	return nil
end
