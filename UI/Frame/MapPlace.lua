-- Clean Quest Log: the selected quest's place for Map mode's map (moved from the drawn zone map, removed with Lumi's
-- mode 14 Dec 2026): ns.MapContext (the zone the docked map shows, UI/Frame/MapDockWatch.lua: the quest's, a picked chain
-- step's or place's), the breadcrumbs (ns.MapCrumbs, UI/Frame/Mode.lua) and the slot's placeholder map while the
-- game's isn't in it (ns.RenderMapRest). Places come from Logic.MapPlaces (UI/Drawer/Map/MapRules.lua).
local _, ns = ...
local Logic = ns.Logic
local L, C, U = ns.Layout, ns.C, ns.U

----------------------------------------
-- A map's art (a dungeon with none shows on its entrance zone's map)
----------------------------------------
local function artLayer(ui)
	if not (ui and C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then
		return nil
	end
	local ok, layers = pcall(C_Map.GetMapArtLayers, ui)
	local info = ok and type(layers) == "table" and layers[1]
	if type(info) ~= "table" or not (info.layerWidth and info.layerWidth > 0 and info.tileWidth) then
		return nil
	end
	local ok2, tex = pcall(C_Map.GetMapArtLayerTextures, ui, 1)
	if not (ok2 and type(tex) == "table" and #tex > 0) then
		return nil
	end
	return info, tex
end

local function hasArt(ui)
	return artLayer(ui) ~= nil
end

----------------------------------------
-- The map's slot at rest (UI/Frame/Mode.lua's band draw)
----------------------------------------
-- The slot at rest, while the game's map isn't in it (combat, shut, it can't open): the map it would show (the quest's
-- on its page, else the player's), its art greyed and dimmed, under the note on a plate (the user, 21 Dec 2026: "a
-- placeholder map ... dimmed or disabled", so it never reads as a blank or broken map). ui nil: none drawn.
local function restTiles(host, ui, w, h)
	local R = L.mm.rest
	host.tiles = host.tiles or {}
	for _, t in ipairs(host.tiles) do
		t:Hide()
	end
	local info, tex = artLayer(ui)
	if not info then
		return
	end
	local tw, th = info.tileWidth, info.tileHeight or info.tileWidth
	local cols = math.ceil(info.layerWidth / tw)
	local kx, ky = w / info.layerWidth, h / info.layerHeight
	for i, file in ipairs(tex) do
		local x, y = ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th
		local cw, ch = math.min(tw, info.layerWidth - x), math.min(th, info.layerHeight - y) -- the art's edge tiles cut
		if cw > 0 and ch > 0 then
			local t = host.tiles[i] or host:CreateTexture(nil, "BORDER")
			host.tiles[i] = t
			t:SetTexture(file)
			t:SetTexCoord(0, cw / tw, 0, ch / th)
			t:SetDesaturated(true)
			t:SetVertexColor(R.dim, R.dim, R.dim)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", host, "TOPLEFT", x * kx, -y * ky)
			t:SetSize(cw * kx, ch * ky)
			t:Show()
		end
	end
end

function ns.RenderMapRest(host, note, ctx)
	local w, h = host:GetWidth(), host:GetHeight()
	local page = ns.SwapOpen() and ctx and ctx.ui or nil
	local want = note and table.concat({ note, tostring(page), w, h }, ":") or nil
	if want ~= host.restFor then -- drawn again only when the note, the page's map or the slot's size changes
		host.restFor = want
		restTiles(host, note and (page or ns.MapDock.PlayerView().ui) or nil, w, h)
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

-- The selected quest's map context: { sel, q, chain, pl, z (zone shown), zName, ui, stepZ (the picked step's), none,
-- dungeon, obj, chips }; also drops a picked place or chosen zone the quest no longer has.
function ns.MapContext()
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	if not q then
		return nil
	end
	local Q = ns.Questie
	local chain = ns.SelectedChain()
	local turnin = Q.Turnin(q.id)
	local home = questZone(q)
	local pl = ns.QuestPlaces(q)
	local ctx = { sel = S.sel, q = q, chain = chain, pl = pl, none = Logic.NoPlaces(pl) }
	local r = chain and S.pick and chain.rows[S.pick]
	ctx.stepZ = r and stepZone(r) or nil
	ctx.z = Logic.MapZone(pl, S.mapZ, ctx.stepZ, home or (turnin and turnin.zoneID))
	ctx.zName = ctx.z and Q.ZoneName(ctx.z) or q.zone
	ctx.dungeon = ctx.z and Q.Dungeon(ctx.z)
	ctx.ui = ctx.z and Q.UiMap(ctx.z)
	-- A dungeon with no art of its own (instances have no maps): its entrance zone's map, the door marked (artZ)
	local d = ctx.dungeon
	if d and d.zoneID and not hasArt(ctx.ui) then
		local door = Q.UiMap(d.zoneID)
		if hasArt(door) then
			ctx.ui, ctx.artZ = door, d.zoneID
			ctx.door = d.x and d.y and { x = d.x, y = d.y, name = d.name } or nil
		end
	end
	if S.obj == "end" and pl["end"] or r and (S.obj == "from" and r.start or S.obj == "to" and r["end"]) then
		ctx.obj = S.obj
	end
	ctx.chips = Logic.MapZones(pl)
	return ctx
end

-- True when zone z is still one the quest's map can show: the quest's own, or a step's of its chain (a place in the
-- chain's panel, who a step's page names).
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
	if not (ui and C_Map and C_Map.GetMapInfo) then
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
	if not ui and C_Map and C_Map.GetBestMapForUnit then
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
	elseif ui and C_Map and C_Map.GetMapInfo then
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
