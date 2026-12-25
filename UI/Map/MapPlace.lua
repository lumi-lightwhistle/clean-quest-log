-- Clean Quest Log: the selected quest's place for Map mode's map (moved from the drawn zone map, removed with Lumi's
-- mode 14 Dec 2026): ns.MapContext (the zone the docked map shows, UI/Map/MapDockWatch.lua: the quest's, a picked chain
-- step's or place's), the breadcrumbs (ns.MapCrumbs, UI/Frame/Mode.lua) and the slot's placeholder map while the
-- game's isn't in it (ns.RenderMapRest; its art: MapArt.lua). Places come from Logic.MapPlaces (UI/Map/MapRules.lua).
local _, ns = ...
local Logic = ns.Logic
local L, C, U = ns.Layout, ns.C, ns.U

----------------------------------------
-- The map's slot at rest (UI/Frame/Mode.lua's band draw)
----------------------------------------
-- The slot at rest, while the game's map isn't in it (combat, shut, it can't open): the map it would show (the quest's
-- on its page, else the player's), its art greyed and dimmed, under the note on a plate (the user, 21 Dec 2026: "a
-- placeholder map ... dimmed or disabled", so it never reads as a blank or broken map).
function ns.RenderMapRest(host, note, ctx)
	local w, h = host:GetWidth(), host:GetHeight()
	local ui = note and (ns.SwapOpen() and ctx and ctx.ui or ns.MapDock.PlayerMap()) or nil
	local want = note and table.concat({ note, tostring(ui), w, h }, ":") or nil
	if want ~= host.restFor then -- drawn again only when the note, the map or the slot's size changes
		host.restFor = nil
		ns.DrawMapArt(host, ui, w, h, L.mm.rest.dim) -- MapArt.lua
		host.restFor = want
	end
	if note and not host.plate then -- made at the first note
		local R = L.mm.rest
		host.plate = ns.PaintSolid(host:CreateTexture(nil, "ARTWORK"), C.mapBg, R.a)
		host.plate:SetPoint("TOPLEFT", host.note, "TOPLEFT", -U(R.padX), U(R.padY))
		host.plate:SetPoint("BOTTOMRIGHT", host.note, "BOTTOMRIGHT", U(R.padX), -U(R.padY))
	end
	if host.plate then
		host.plate:SetShown(note ~= nil)
	end
end

----------------------------------------
-- The quest's place: ns.MapContext
----------------------------------------
local function questZone(q)
	local rec = ns.Questie.Quest(q.id)
	local z = rec and rec.zoneOrSort
	return type(z) == "number" and z > 0 and z or nil
end
ns.QuestZone = questZone

-- Where quest q's goals and its turn-in are (Logic.MapPlaces), for the map, its glows (MapMarks.lua) and the page's
-- goals (UI/Page/PageGoals.lua); worked out once for the same quest and data (Q.Objectives' table: a new one once
-- Questie's data is read anew, none before it is ready).
local held = {}
function ns.QuestPlaces(q)
	local Q = ns.Questie
	local raw = Q.Objectives(q.id)
	if not raw or held.q ~= q or held.raw ~= raw then
		held.q, held.raw = q, raw
		held.pl = Logic.MapPlaces(q, raw, { questZone = questZone(q), turnin = Q.Turnin(q.id), isDungeon = Q.IsDungeon })
	end
	return held.pl
end

-- The zone chain row r is done in (the place its panel lists it under), else where it starts or ends.
local function stepZone(r)
	local p = ns.Questie.StepPlaces(r)
	return p and p.at and p.at.z or r.start and r.start.zoneID or r["end"] and r["end"].zoneID or nil
end

-- The map zone z shows on, its ID. A dungeon with no art of its own (instances have no maps): its entrance zone's, then
-- that zone and the door ({ x, y, name }, when known).
function ns.ZoneMap(z)
	local Q = ns.Questie
	local ui, d = z and Q.UiMap(z), z and Q.Dungeon(z)
	if d and d.zoneID and not ns.MapArt(ui) then
		local door = Q.UiMap(d.zoneID)
		if ns.MapArt(door) then
			return door, d.zoneID, d.x and d.y and { x = d.x, y = d.y, name = d.name } or nil
		end
	end
	return ui
end

-- The quest the map is for: the settings' example chain's, else the one selected.
function ns.MapQuest()
	local M, S = ns.M, ns.S
	if ns.ExampleChain() then
		return ns.ExampleQuest()
	end
	return M and S.sel and M.byId[S.sel] or nil
end

-- The selected quest's map context (the settings' example chain in its place: your step's place, and no `sel`, so nothing of
-- the player's is marked for it): { sel, q, chain, pl, z (zone shown), zName, ui, stepZ (the picked step's), none,
-- dungeon, obj, chips }; also drops a picked place or chosen zone the quest no longer has.
function ns.MapContext()
	local S, made, q = ns.S, ns.ExampleChain(), ns.MapQuest()
	if not q then
		return nil
	end
	local Q = ns.Questie
	local chain = ns.SelectedChain()
	local turnin = Q.Turnin(q.id)
	local home = questZone(q)
	local pl = ns.QuestPlaces(q)
	local ctx = { sel = not made and S.sel or nil, q = q, chain = chain, pl = pl, none = Logic.NoPlaces(pl) }
	local at = S.panel.pick or made and made.current -- (a row a step)
	local r = chain and at and chain.rows[at]
	ctx.stepZ = r and stepZone(r) or nil
	ctx.z = Logic.MapZone(pl, S.panel.mapZ, ctx.stepZ, home or (turnin and turnin.zoneID))
	ctx.zName = ctx.z and Q.ZoneName(ctx.z) or q.zone
	ctx.dungeon = ctx.z and Q.Dungeon(ctx.z)
	ctx.ui, ctx.artZ, ctx.door = ns.ZoneMap(ctx.z) -- artZ: a dungeon on its entrance's map, its door marked
	ctx.obj = S.panel.obj == "end" and pl["end"] and S.panel.obj or nil
	ctx.chips = Logic.MapZones(pl)
	return ctx
end

-- True when zone z is still one the quest's map can show: the quest's own, or a step's of its chain (who a step's page
-- names).
function ns.MapZoneKnown(ctx, z)
	if ctx.stepZ == z then
		return true
	end
	for _, r in ipairs(ctx.chain and ctx.chain.rows or {}) do
		if stepZone(r) == z or r.start and r.start.zoneID == z or r["end"] and r["end"].zoneID == z then
			return true
		end
	end
	for _, c in ipairs(ctx.chips) do
		if c.z == z then
			return true
		end
	end
	for _, o in ipairs(ctx.pl.objs) do
		if o.z == z then
			return true
		end
	end
	local e = ctx.pl["end"]
	return e ~= nil and e.z == z
end

----------------------------------------
-- The breadcrumbs
----------------------------------------
-- The continent map ui lies on (its GetMapInfo), or nil.
local function continent(ui)
	if not ui then
		return nil
	end
	for _ = 1, 8 do
		local ok, info = pcall(C_Map.GetMapInfo, ui)
		if not (ok and type(info) == "table") then
			return nil
		end
		if info.mapType == 2 then
			return info
		end
		ui = info.parentMapID
		if not ui or ui == 0 then
			return nil
		end
	end
	return nil
end

-- Map mode's breadcrumbs (UI/Frame/Mode.lua) after World: the continent, a dungeon's entrance zone, the zone shown;
-- with no ctx, where the player stands.
function ns.MapCrumbs(ctx)
	local Q = ns.Questie
	local ui, names = ctx and ctx.ui, {}
	if not ui then
		local ok, best = pcall(C_Map.GetBestMapForUnit, "player")
		ui = ok and best or nil
	end
	local cont = continent(ui)
	if cont and cont.name then
		names[#names + 1] = cont.name
	end
	if ctx then
		if ctx.artZ then
			names[#names + 1] = Q.ZoneName(ctx.artZ) -- a dungeon on its entrance's map
		end
		names[#names + 1] = ctx.zName
	elseif ui then
		local ok, info = pcall(C_Map.GetMapInfo, ui)
		if ok and type(info) == "table" and info.mapType ~= 2 then
			names[#names + 1] = info.name
		end
	end
	local out = {}
	for _, n in ipairs(names) do
		if type(n) == "string" and n ~= "" and n ~= out[#out] then
			out[#out + 1] = n
		end
	end
	return out
end
