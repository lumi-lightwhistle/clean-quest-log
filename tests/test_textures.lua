-- textures (the textures round, docs/decisions/panel-texture.md): what each part of the window wears: the rules
-- (Core/TextureRules.lua, UI/List/HeadRules.lua), the drawing (UI/Frame/SurfaceArt.lua, FootArt.lua, BarArt.lua,
-- UI/List/HeadMap.lua, the choices' box in UI/Page/PageSlots.lua) and Settings > Textures (UI/Options/OptionsTextures.lua,
-- OptionsLogPlan.lua, OptionsTexture.lua).
local TOL = 1e-6
local PANELS = { "list", "chain", "plate" }

-- Two zones with a map in the client, on a map of one file.
local function maps()
	WOW.mapInfo = { [2482] = { name = "Mount Hyjal", mapType = 3 }, [1452] = { name = "Winterspring", mapType = 3 } }
	for ui in pairs(WOW.mapInfo) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
end

local function open(db, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	T.FakeQuestie()
	maps()
	if opts.rewards then
		local q = WOW.quests[92069]
		q.choices, q.rewards = { 3001, 3002 }, { 3003 }
		for id = 3001, 3003 do
			WOW.items[id] = { name = "Thing " .. id, cached = true, icon = 134400, quality = 3 }
		end
		WOW.rewardData[92069] = true
	end
	if opts.long then -- a page that scrolls
		local q = WOW.quests[opts.sel]
		q.desc = (q.desc .. "\n\n"):rep(12)
	end
	local ns = T.Load({ db = db, cdb = { selected = opts.sel or 6184, drawerWant = true } })
	ns.Show()
	if opts.page then
		ns.OpenSwap()
	end
	WOW.Advance(1)
	WOW.FinishAnimations()
	return ns
end

local function shown(t)
	return t ~= nil and t:IsShown()
end

-- The Media file a texture shows.
local function file(t)
	return shown(t) and tostring(t:GetTexture()):match("([%w]+)$") or nil
end

local function call(t, name)
	return t._calls and t._calls[name] or {}
end

-- What a texture shows: its file, box, cut, colours and strength.
local function said(t)
	if not shown(t) then
		return "-"
	end
	local out = { tostring(t:GetTexture()), ("%.3f x %.3f"):format(t:GetWidth(), t:GetHeight()) }
	for _, v in ipairs(call(t, "SetTexCoord")) do
		out[#out + 1] = ("%.5f"):format(v)
	end
	local g = call(t, "SetGradient")
	for i = 2, 3 do
		out[#out + 1] = g[i] and ("%.4f %.4f %.4f %.4f"):format(g[i].r, g[i].g, g[i].b, g[i].a) or "-"
	end
	return table.concat(out, " ")
end

-- A surface's textures, whichever were made.
local function drawn(s)
	local keys, out = {}, {}
	for _, key in ipairs(s.keys) do
		if shown(s[key]) then
			keys[#keys + 1] = key
		end
	end
	table.sort(keys)
	for i, key in ipairs(keys) do
		out[i] = key .. ": " .. said(s[key])
	end
	return table.concat(out, "\n")
end

local function surfaces(ns)
	local F = ns.F
	return { list = F.listSurf, chain = F.drawerSurf, plate = F.rwPin and F.rwPin.plate }
end

----------------------------------------
-- The picks
----------------------------------------
local function choicesOf(Logic, part)
	return ({ title = Logic.TEX_TITLES, path = Logic.TEX_PATHS, heads = Logic.TEX_HEADS, open = Logic.TEX_OPEN, listFoot = Logic.TEX_FOOTS,
		chainFoot = Logic.TEX_FOOTS })[part] or Logic.TEX_LOOKS
end

T.test("everyone starts with the user's own picks of 23 Dec 2026, an odd save too; round 45's textures are dropped from a save", function()
	for _, db in ipairs({ {}, { texList = "torn", texTitle = 3, footList = "stone", texListDark = "much", panelArt = "horde",
		panelArtLevel = "clear", panelArtBlur = "lot", rewardArt = "web" } }) do
		local ns = open(db)
		local got = {}
		for part, f in pairs(ns.Logic.TEX_FIELDS) do
			for _, what in ipairs({ "look", "strong", "dark", "finish", "shade" }) do
				if f[what] then
					got[#got + 1] = part .. " " .. what .. " " .. tostring(ns.Tex(part, what))
				end
			end
		end
		table.sort(got)
		T.same(got, { "chain dark 20", "chain look coll", "chain strong 100", "chainFoot finish sunk", "chainFoot look none",
			"chainFoot shade nat", "chainFoot strong 100", "choose strong 110", "heads look map", "heads strong 90",
			"list dark 15", "list look book", "list strong 100", "listFoot finish sunk", "listFoot look roll",
			"listFoot shade nat", "listFoot strong 40", "open dark 50", "open look faint", "open strong 100", "path dark 20", "path look sand", "path strong 100",
			"plate dark 20", "plate look coll", "plate strong 100", "title dark 15", "title look sand", "title strong 100" })
		for _, key in ipairs({ "panelArt", "panelArtLevel", "panelArtBlur", "rewardArt" }) do
			T.eq(ns.db[key], nil, key .. " cleared")
		end
	end
end)

T.test("every choice a part offers is one it saves, and only those; every slider keeps to its ends", function()
	local ns = open({})
	local Logic = ns.Logic
	local function saves(part, what, choices)
		for _, c in ipairs(choices) do
			ns.SetTex(part, what, c[1])
			T.eq(ns.Tex(part, what), c[1], part .. " " .. what)
		end
		local was = ns.Tex(part, what)
		ns.SetTex(part, what, "torn")
		T.ok(ns.Tex(part, what) ~= "torn", part .. " " .. what .. ": was " .. was)
	end
	for part, f in pairs(Logic.TEX_FIELDS) do
		if f.look then
			saves(part, "look", choicesOf(Logic, part))
		end
		if f.finish then
			for _, shape in ipairs({ "scroll", "web" }) do
				ns.SetTex(part, "look", shape)
				saves(part, "finish", Logic.FOOT_FINISHES)
				saves(part, "shade", Logic.FOOT_SHADES)
			end
		end
		for _, what in ipairs({ "strong", "dark" }) do
			local n = f[what] and ns.NUMS[f[what]]
			if n then
				ns.SetTex(part, what, 999)
				T.eq(ns.Tex(part, what), n.max, part .. " " .. what)
				ns.SetTex(part, what, -5)
				T.eq(ns.Tex(part, what), n.min, part .. " " .. what)
			end
		end
	end
end)

T.test("the cobwebs keep a finish and a shade of their own: flat and pale to begin with, and the scrolls' as they were", function()
	local ns = open({})
	for _, part in ipairs({ "listFoot", "chainFoot" }) do
		ns.SetTex(part, "look", "scroll")
		ns.SetTex(part, "finish", "raised")
		ns.SetTex(part, "shade", "gold")
		ns.SetTex(part, "look", "web")
		T.eq(ns.Tex(part, "finish"), "flat")
		T.eq(ns.Tex(part, "shade"), "pale")
		ns.SetTex(part, "shade", "dark")
		ns.SetTex(part, "look", "leaf")
		T.eq(ns.Tex(part, "finish"), "raised", "leaves: as the scroll")
		T.eq(ns.Tex(part, "shade"), "gold")
		T.eq(ns.Tex(part, "shade", "web"), "dark", "the cobwebs' own, asked for")
	end
end)

----------------------------------------
-- The colours
----------------------------------------
local function grey(c)
	return 0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3]
end

T.test("a texture's colours in every look: what is cut in darker than its panel, what stands out lighter", function()
	local ns = T.Load()
	local Logic = ns.Logic
	for _, look in ipairs(Logic.LOOKS) do
		ns.SetLook(look[1])
		local t = Logic.TexTones(ns.C.surfMid, ns.C.gold)
		local panel = grey(ns.C.surfMid)
		T.ok(grey(t.dark) < panel * 0.6, look[1] .. ": dark")
		T.ok(grey(t.light) > panel * 1.5, look[1] .. ": light")
		T.ok(grey(t.pale) > grey(t.light), look[1] .. ": pale")
		for _, stone in ipairs({ "coll", "sand" }) do
			local c = Logic.TileTint(ns.Layout.tex.tile[stone], t)
			T.near(grey(c) * ns.Layout.tex.tile[stone].mean, grey(ns.Layout.tex.tile[stone].rgb), 0.012,
				look[1] .. ": the stone as light as in the game")
		end
	end
end)

T.test("the art at a foot: pressed in, its top edges dark and its foot edges lit; raised, the other way round over a shadow; "
	.. "flat, one shade; under rows only the light of it is quieter", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local t = Logic.TexTones(ns.C.surfMid, ns.C.gold)
	for _, s in ipairs(Logic.FOOT_SHADES) do
		local sunk, raised, flat = Logic.FootTones("sunk", s[1], t), Logic.FootTones("raised", s[1], t), Logic.FootTones("flat", s[1], t)
		T.ok(grey(sunk.up[1]) < grey(sunk.down[1]), s[1] .. ": lit from its foot")
		T.ok(grey(raised.up[1]) > grey(raised.down[1]), s[1] .. ": lit from its top")
		T.ok(raised.cast and not sunk.cast, "only what stands out throws a shadow")
		T.ok(flat.shape and not (flat.up or flat.down or flat.cast), "flat")
		for _, f in ipairs(Logic.FOOT_FINISHES) do
			local clear, under = Logic.FootTones(f[1], s[1], t), Logic.FootTones(f[1], s[1], t, true)
			for map, tone in pairs(clear) do
				if tone[1] == t.dark then
					T.near(under[map][2], tone[2], TOL, f[1] .. " " .. s[1] .. ": dark stays")
				else
					T.ok(under[map][2] < tone[2] * 0.31, f[1] .. " " .. s[1] .. ": light quietens")
				end
			end
		end
	end
end)

----------------------------------------
-- The panels
----------------------------------------
T.test("Collections, Deep book and Smooth: each on its own panel, no other changed; every picture shipped", function()
	local ns = open({ texList = "coll" }, { page = true, rewards = true, sel = 92069 })
	local all = surfaces(ns)
	T.eq(file(all.list.tile), "TileCollections")
	T.eq(file(all.list.shadeTop), "CornerShade")
	T.eq(file(all.chain.shadeTop), "CornerShadeChain", "the narrow panel's shadow")
	T.eq(call(all.list.tile, "SetTexture")[1], nil)
	T.eq(all.list.tile._texArgs[1], "REPEAT", "the stone repeats")
	for _, panel in ipairs(PANELS) do
		local rest = {}
		for _, other in ipairs(PANELS) do
			rest[other] = other ~= panel and drawn(all[other]) or nil
		end
		ns.SetTex(panel, "look", "book")
		T.eq(file(all[panel].book), "BookMap", panel)
		T.ok(not shown(all[panel].tile) and not shown(all[panel].shadeMid), panel .. ": no stone under the book")
		ns.SetTex(panel, "look", "smooth")
		T.ok(not (shown(all[panel].tile) or shown(all[panel].book) or shown(all[panel].ground)), panel .. ": Smooth")
		ns.SetTex(panel, "dark", 60)
		T.ok(shown(all[panel].over), panel .. ": Darker darkens a smooth panel too")
		for other, was in pairs(rest) do
			T.eq(drawn(all[other]), was, other .. " as it was, with " .. panel .. " changed")
		end
	end
	local T9 = ns.Layout.tex.tile
	for _, name in ipairs({ T9.coll.file, T9.sand.file, "BookMap", "CornerShade", "CornerShadeChain" }) do
		local f = io.open(CQL_ROOT .. "/Media/" .. name .. ".tga", "rb")
		T.ok(f and f:close(), name)
	end
	for key, shape in pairs(ns.Layout.foots) do
		if type(shape) == "table" then
			local f = io.open(CQL_ROOT .. "/Media/" .. shape.file .. ".tga", "rb")
			T.ok(f and f:close(), key)
		end
	end
end)

T.test("anything picked while the window is open draws as a fresh session in it has it", function()
	local SETS = {
		{ "book", 60, 0, "roll", "raised", "gold" }, { "smooth", 100, 40, "none", "sunk", "nat" },
		{ "coll", 40, 60, "carve", "flat", "dark" }, { "coll", 100, 20, "scroll", "sunk", "pale" },
	}
	local function pick(ns, s)
		for _, panel in ipairs(PANELS) do
			ns.SetTex(panel, "look", s[1])
			ns.SetTex(panel, "strong", s[2])
			ns.SetTex(panel, "dark", s[3])
		end
		for _, foot in ipairs({ "listFoot", "chainFoot" }) do
			ns.SetTex(foot, "look", s[4])
			ns.SetTex(foot, "finish", s[5])
			ns.SetTex(foot, "shade", s[6])
		end
	end
	local how = { page = true, rewards = true, sel = 92069 }
	local ns, live = open({}, how), {}
	for i, s in ipairs(SETS) do
		ns.SetLook(i % 2 == 0 and "midnight" or "classic")
		pick(ns, s)
		live[i] = {}
		for name, surf in pairs(surfaces(ns)) do
			live[i][name] = drawn(surf)
		end
	end
	for i, s in ipairs(SETS) do
		local db = { look = i % 2 == 0 and "midnight" or "classic" }
		for _, p in ipairs({ "List", "Chain", "Plate" }) do
			db["tex" .. p], db["tex" .. p .. "Strong"], db["tex" .. p .. "Dark"] = s[1], s[2], s[3]
		end
		for _, p in ipairs({ "List", "Chain" }) do
			db["foot" .. p], db["foot" .. p .. "Finish"], db["foot" .. p .. "Shade"] = s[4], s[5], s[6]
		end
		local n = 0
		for name, surf in pairs(surfaces(open(db, how))) do
			n = n + 1
			T.eq(live[i][name], drawn(surf), "set " .. i .. ", " .. name)
		end
		T.eq(n, 3)
	end
end)

T.test("a slice drawn over the rows shows the very art of the panel under it, clear toward the rows", function()
	local ns = open({})
	local f = CreateFrame("Frame", nil, UIParent)
	local W, H = ns.Layout.list.w, ns.Layout.list.h
	for _, look in ipairs({ "coll", "book" }) do
		ns.SetTex("list", "look", look)
		local whole, part = ns.Surface(f, "BACKGROUND", -8, "list"), ns.Surface(f, "BACKGROUND", -8, "list")
		ns.PlaceSurface(whole, W, H)
		local x, w, y0, y1 = 4, 300, H - 60, H - 4
		ns.PlaceSurface(part, W, H, x, w, y0, y1, 0, 1)
		local n = 0
		for _, key in ipairs({ "tile", "shadeFoot", "book", "foot_shape1", "foot_up1", "foot_down2" }) do
			local a, b = whole[key], part[key]
			T.eq(shown(a), shown(b), look .. ": " .. key)
			if shown(a) then
				n = n + 1
				local ca, cb = call(a, "SetTexCoord"), call(b, "SetTexCoord")
				local wide, high = a:GetWidth() / ns.U(1), a:GetHeight() / ns.U(1)
				local left, top = a.atX / ns.U(1), a.atY / ns.U(1)
				local cut = math.max(0, x - left)
				T.near(cb[1], ca[1] + (ca[2] - ca[1]) * cut / wide, 1e-5, look .. ", " .. key .. ": left")
				T.near(cb[3], ca[3] + (ca[4] - ca[3]) * math.max(0, y0 - top) / high, 1e-5, look .. ", " .. key .. ": top")
				local g, full = call(b, "SetGradient"), call(a, "SetGradient")
				if top <= y0 then
					T.near(g[3].a, 0, TOL, look .. ", " .. key .. ": clear toward the rows")
				end
				if top + high >= y1 then
					T.near(g[2].a, full[2].a, 1e-4, look .. ", " .. key .. ": whole at the solid end")
				end
			end
		end
		T.ok(n >= 4, look .. ": the texture and the scroll at the foot")
	end
end)

T.test("the rewards' plate, hidden, stays hidden when another texture is picked, and has it when it is back", function()
	local ns = open({})
	local f = CreateFrame("Frame", nil, UIParent)
	local s = ns.Surface(f, "BORDER", -8, "plate")
	ns.PlaceSurface(s, 330, 160)
	T.ok(shown(s.tile))
	ns.ShowSurface(s, false)
	ns.SetTex("plate", "look", "book")
	for _, key in ipairs(s.keys) do
		T.ok(not s[key]:IsShown(), key)
	end
	ns.PlaceSurface(s, 330, 160)
	T.eq(file(s.book), "BookMap")
end)

----------------------------------------
-- The art at a foot
----------------------------------------
T.test("the list's foot: whole under a short list; under a long one its light parts quieter, its dark ones as they were", function()
	local function foot(filter)
		local ns = open({}, { filter = filter })
		local s = ns.F.listSurf
		T.eq(file(s.foot_shape1), "FootRoll")
		return call(s.foot_down1, "SetGradient")[2].a, call(s.foot_up1, "SetGradient")[2].a
	end
	local n = 0
	local lit, dark = foot(function()
		n = n + 1
		return n <= 3
	end)
	local litUnder, darkUnder = foot()
	T.near(litUnder, lit * 0.3, 1e-4, "its lit edges")
	T.near(darkUnder, dark, 1e-6, "its dark ones")
end)

T.test("the chain's foot is its own: nothing to begin with, whatever the list's; picked, the panel makes room for it under the "
	.. "last step, and gives it back", function()
	local ns = open({}, { page = true })
	local s, L = ns.F.drawerSurf, ns.Layout
	T.ok(ns.DrawerIsOpen())
	local h = L.wing.h
	T.ok(not shown(s.foot_shape1))
	ns.SetTex("listFoot", "look", "leaf")
	T.ok(not shown(s.foot_shape1), "the list's pick is the list's")
	T.eq(L.wing.h, h)
	ns.SetTex("chainFoot", "look", "scroll")
	T.eq(file(s.foot_shape1), "FootScroll")
	T.near(L.wing.h, h + L.foots.room * L.wing.w / L.tex.wide, 1e-6, "as high as the art's own room more")
	T.near(ns.F.drawer:GetHeight(), ns.U(L.wing.h), 1e-6)
	local lit = ns.Logic.FootTones("sunk", "nat", ns.SurfaceArt.Tones()).down[2]
	T.near(call(s.foot_down1, "SetGradient")[2].a, lit, 1e-4, "clear of the steps: whole")
	T.eq(file(ns.F.listSurf.foot_shape1), "FootLeaf", "and the chain's pick is the chain's")
	ns.SetTex("chainFoot", "look", "none")
	T.eq(L.wing.h, h, "the room given back")
	T.ok(not shown(s.foot_shape1))
end)

----------------------------------------
-- The zone headings
----------------------------------------
local function heading(ns, zone)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "zone" and row.data.zone == zone then
			return row
		end
	end
	T.fail("no heading " .. zone)
end

-- Winterspring, and a heading that is no zone.
local function twoZones(q)
	return q.zone == "Winterspring" or q.zone == "Crafting"
end

local function slices(row)
	local n, first = 0, nil
	for _, t in ipairs(row.map and row.map.pool or {}) do
		if t:IsShown() then
			n = n + 1
			first = first or not tostring(t:GetTexture()):find("WHITE8X8", 1, true) and t or nil -- not its shade or lines
		end
	end
	return n, first
end

T.test("a slice of a map: where it was picked to lie, else the map's middle; always inside the map", function()
	local Logic = T.Load().Logic
	local x, y = Logic.SliceAt(1000, 600, 500, 40)
	T.same({ x, y }, { 250, 280 })
	x, y = Logic.SliceAt(1000, 600, 500, 40, { 700, 580 })
	T.same({ x, y }, { 500, 560 })
	x = Logic.SliceAt(1000, 600, 500, 40, { -80, 20 })
	T.eq(x, 0, "from the map's edge at the soonest")
	T.eq((Logic.SliceAt(1000, 600, 500, 40, { -80, 20 }, true)), -80, "unless it may start part-way in")
	local files = { { file = "a", sub = 0, x = 0, y = 0, w = 256, h = 256, u = 1, v = 1 },
		{ file = "b", sub = 0, x = 256, y = 0, w = 244, h = 256, u = 244 / 256, v = 1 },
		{ file = "far", sub = 0, x = 0, y = 256, w = 256, h = 256, u = 1, v = 1 } }
	local cut = Logic.CutMap(files, 200, 100, 200, 40)
	T.eq(#cut, 2, "the files it crosses")
	T.near(cut[1].w + cut[2].w, 200, TOL, "no gap")
	T.near(cut[2].x, 56, TOL)
	T.near(cut[1].u0, 200 / 256, TOL)
	T.near(cut[2].u1, 144 / 256, TOL)
	T.near(cut[1].v0, 100 / 256, TOL)
	local parts = Logic.FadeParts({ { 100, 0 }, { 200, 0.5 }, { 300, 1 } }, 0, 400)
	T.same(parts, { { 100, 200, 0, 0.5 }, { 200, 300, 0.5, 1 }, { 300, 400, 1, 1 } }, "clear before the first stop")
end)

T.test("a zone's heading wears its own map, one with none the thin line; Thin line gives every one its line back", function()
	local ns = open({}, { filter = twoZones })
	local with, without = heading(ns, "Winterspring"), nil
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "zone" and row.data.zone ~= "Winterspring" then
			without = row
		end
	end
	local n, first = slices(with)
	T.ok(n > 0 and not with.rule:IsShown(), "Winterspring: its map in the line's place")
	T.eq(first:GetTexture(), 1452, "its own")
	T.ok(without and without.rule:IsShown() and slices(without) == 0, "a zone with no map: the line")
	local at = ns.Layout.headSpots[1452]
	T.near(call(first, "SetTexCoord")[3], at[2] / 669, 1e-3, "from where it was picked")
	local strong = call(first, "SetGradient")[3].a
	ns.SetTex("heads", "strong", 45)
	T.near(call(first, "SetGradient")[3].a, strong / 2, 1e-4, "Strength, at once")
	ns.SetTex("heads", "look", "line")
	T.eq(slices(heading(ns, "Winterspring")), 0)
	T.ok(heading(ns, "Winterspring").rule:IsShown())
	ns.SetTex("heads", "look", "map")
	T.ok(slices(heading(ns, "Winterspring")) > 0, "back")
end)

T.test("a row that was a heading keeps no map as a quest; more of a map explored is drawn at once", function()
	local ns = open({}, { filter = twoZones })
	WOW.Collapse("Winterspring", true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(1)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind ~= "zone" then
			T.eq(slices(row), 0, "a quest's row")
		end
	end
	local before = slices(heading(ns, "Winterspring"))
	local real = C_MapExplorationInfo
	C_MapExplorationInfo = { GetExploredMapTextures = function(ui)
		return ui == 1452 and { { textureWidth = 1004, textureHeight = 669, offsetX = 0, offsetY = 0, isShownByMouseOver = false,
			fileDataIDs = { 77 } } } or {}
	end }
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	WOW.Advance(0.1)
	T.ok(slices(heading(ns, "Winterspring")) > before, "the newly seen ground over the old")
	C_MapExplorationInfo = real
end)

----------------------------------------
-- The two bars
----------------------------------------
T.test("the title bar: its own stone over the metal, or Plain: none; the path's row, one stone under every piece of it", function()
	local ns = open({})
	local art, F = ns.F.titleArt, ns.F
	T.ok(shown(art))
	T.eq(tostring(art.stone:GetTexture()):match("(%w+)$"), "TileSandstone")
	T.ok(art:GetFrameLevel() > ns.frame.NineSlice:GetFrameLevel(), "over the frame's opaque strip")
	T.ok(art:GetFrameLevel() < F.cog:GetFrameLevel(), "under the buttons")
	local bright = art.stone._vertex
	ns.SetTex("title", "dark", 60)
	T.ok(art.stone._vertex[1] < bright[1] * 0.75, "Darker")
	ns.SetTex("title", "strong", 50)
	T.near(art.stone._vertex[4], 0.5, TOL)
	ns.SetTex("title", "look", "now")
	T.ok(not art:IsShown(), "Plain: the metal as the game has it")
	ns.SetTex("title", "look", "coll")
	T.eq(tostring(art.stone:GetTexture()):match("(%w+)$"), "TileCollections")
	-- the row's pieces: each starts in the stone where it lies in the row
	local pieces, L = {}, ns.Layout
	for _, h in pairs(F) do
		if type(h) == "table" and type(h.art) == "table" and h.art.stone and h.art.w then
			pieces[#pieces + 1] = h.art
		end
	end
	T.ok(#pieces >= 1, "the row's headers")
	for _, b in ipairs(pieces) do
		T.eq(file(b.stone), "TileSandstone", "the title's pick is the title's")
		local c = call(b.stone, "SetTexCoord")
		T.near(c[1], (L.tex.tile.at.path[1] + b.x - L.sec.xl) / L.tex.tile.size, 1e-6, "one stone running on")
		T.near(b.dark._colorTex[4], ns.Logic.TexDark(20), TOL)
	end
	ns.SetTex("path", "look", "coll")
	T.eq(file(pieces[1].stone), "TileCollections")
end)

-- The user, 23 Dec 2026: "doesn't actually extend all the way to the left there behind the icon ... it's actually higher than the
-- frame on top of it ... This should actually sit as if it was like underneath the frame."
T.test("the title bar's stone starts under the book's ring, one stone on, and stays below the frame's edge", function()
	local ns = open({})
	local F, S = ns.F, ns.Layout.tex.title
	local art, cap = F.titleArt, F.titleCap
	T.ok(shown(cap) and cap:GetParent() == F.ringMetal, "on the ring's own frame, over its picture's bit of bar")
	T.ok(cap:GetFrameLevel() > F.ringMetal:GetFrameLevel(), "over it")
	for _, t in ipairs({ cap.stone, cap.top, cap.foot }) do
		T.eq(t._masks and t._masks[1], cap.mask, "each piece of it cut along the ring")
	end
	T.eq(file(cap.mask), "TitleRing")
	local l, top, r, foot = WOW.AbsRect(cap)
	local l2, top2, _, foot2 = WOW.AbsRect(art)
	T.near(r, l2, TOL, "no gap, no overlap")
	T.ok(top == top2 and foot == foot2, "as high")
	local ml, mt, mr, mf = WOW.AbsRect(cap.mask)
	T.ok(ml < l and mt > top and mr > r and mf < foot, "the mask past every side of it")
	local ring = ns.Layout.ring
	T.ok(S.cap < ring.x + ring.w and S.x > ring.x + ring.w, "from under the ring to past it")
	local _, wt = WOW.AbsRect(ns.frame)
	T.near(wt - top, ns.U(12.5 / 1.8), TOL, "under the gold and its dark line, 12 px down")
	local a, b = call(cap.stone, "SetTexCoord"), call(art.stone, "SetTexCoord")
	T.near(a[2], b[1], 1e-6, "one stone running on")
	ns.SetTex("title", "dark", 60)
	T.near(cap.stone._vertex[1], art.stone._vertex[1], 1e-6, "as dark")
	ns.SetTex("title", "look", "now")
	T.ok(not cap:IsShown(), "Plain: the game's own metal there too")
end)

-- The add-on on a quest whose page scrolls, in a client that says where these papers lie in their files.
local function onPaper(...)
	local real, at = C_Texture.GetAtlasInfo, {}
	for i, name in ipairs({ ... }) do
		at[name] = { file = 904010 + i, leftTexCoord = 0.2, rightTexCoord = 0.4, topTexCoord = 0.1, bottomTexCoord = 0.5 }
	end
	C_Texture.GetAtlasInfo = function(name)
		return at[name] or real(name)
	end
	local ns = open({}, { page = true, sel = 6184, long = true })
	C_Texture.GetAtlasInfo = real
	return ns, ns.F.pagePaper, ns.F.pageFadeFrame.paper
end

T.test("the page's paper: the game's Spellbook page, added to itself, its bright middle toned down; the text's soft foot is the same", function()
	local ns, page, foot = onPaper("spellbook-page-right-c60", "QuestDetailsBackgrounds")
	local F, lift = ns.F, ns.C.paperLift
	T.ok(not ns.Layout.page.paper.atlas:find("-2x$"), "by the name the game knows: it picks the big picture itself")
	T.eq(#page, 3, "three pieces")
	T.eq(page[1]:GetTexture(), 904011, "the Spellbook's")
	T.eq(page[2]:GetTexture(), 904011, "and again")
	T.eq(call(page[2], "SetBlendMode")[1], "ADD", "added to itself")
	T.ok(page[3]:GetTexture():find("PageShade", 1, true), "its middle toned down")
	local sub = -9
	for i, t in ipairs(page) do
		local _, s = t:GetDrawLayer()
		T.ok(s > sub, "piece " .. i .. " over the one before")
		sub = s
		T.ok(foot[i]:GetTexture() == t:GetTexture(), "the foot's piece " .. i)
		T.eq(foot[i]._masks[1], F.pageFadeFrame.mask, "clear at its top")
	end
	local _, s = F.pageBurn:GetDrawLayer()
	T.ok(s > sub, "the burn over them")
	-- the foot shows the part of the picture it lies over, as strong in the added piece
	local pl, pt, pr, pb = WOW.AbsRect(page[1])
	local l, top, r, b = WOW.AbsRect(foot[1])
	T.ok(l and r > l, "a page that scrolls")
	for i = 1, 3 do
		local a, c = call(page[i], "SetTexCoord"), call(foot[i], "SetTexCoord")
		T.near(c[1], a[1] + (a[2] - a[1]) * (l - pl) / (pr - pl), 1e-6, "foot, left " .. i)
		T.near(c[2], a[1] + (a[2] - a[1]) * (r - pl) / (pr - pl), 1e-6, "foot, right " .. i)
		T.near(c[3], a[3] + (a[4] - a[3]) * (pt - top) / (pt - pb), 1e-6, "foot, top " .. i)
		T.near(c[4], a[3] + (a[4] - a[3]) * (pt - b) / (pt - pb), 1e-6, "foot, foot " .. i)
	end
	local g, h = call(page[2], "SetGradient"), call(foot[2], "SetGradient")
	T.near(g[2].g, lift.left[2], 1e-6, "added at the left")
	T.near(g[3].g, lift.right[2], 1e-6, "more at the right")
	T.near(h[3].g, g[2].g + (g[3].g - g[2].g) * (r - pl) / (pr - pl), 1e-6, "the foot as much as the page there")
	-- another step's page: every piece paler, and back
	local D, own = ns.Layout.chainStep, ns.Layout.page.paper.grey
	ns.PageKit.PaperFor({})
	for _, p in ipairs({ page, foot }) do
		T.near(call(p[1], "SetDesaturation")[1], 1 - (1 - own) * (1 - D.pale), 1e-6, "paler")
		T.near(call(p[3], "SetDesaturation")[1], D.pale, 1e-6, "the tone over it too")
		T.near((p[3]:GetVertexColor()), D.bright, 1e-6)
	end
	T.near(call(page[2], "SetGradient")[3].g, lift.right[2] * D.bright, 1e-6, "the added piece too")
	ns.PageKit.PaperFor(nil)
	T.near(call(page[1], "SetDesaturation")[1], own, 1e-6, "its own again")
end)

T.test("a client without that page: the quest log's own paper, without its picture's black edge", function()
	local ns, page, foot = onPaper("QuestDetailsBackgrounds")
	T.eq(#page, 1, "alone")
	local c = call(page[1], "SetTexCoord")
	T.near(c[2], 0.4 - 0.2 * 2.5 / 287, 1e-6, "its black edge left out")
	T.eq(foot[1]:GetTexture(), ns.F.pageArt:GetTexture(), "the same file")
	T.eq(call(page[1], "SetDesaturation")[1], 0, "its own colours")
end)

T.test("the page's paper goes under the gold line at both sides", function()
	local ns = onPaper("spellbook-page-right-c60")
	local F, P = ns.F, ns.Layout.page
	local l, _, r = WOW.AbsRect(F.pageArt)
	local pl, _, pr = WOW.AbsRect(F.page)
	T.near(pl - l, ns.U(P.tuck), TOL, "left")
	T.near(r - pr, ns.U(P.tuck), TOL, "right")
	T.ok(P.tuck > 0 and P.tuck < ns.Layout.sec.seam, "no further than the line is wide")
end)

----------------------------------------
-- The box round the rewards you choose from
----------------------------------------
T.test("the reward choice box: 100% is exactly as it was, 0% nothing, more is stronger and never past whole", function()
	local ns = open({}, { page = true, rewards = true, sel = 92069 })
	T.ok(ns.ChooseBox(), "a box on this quest")
	local C = ns.C
	local real, got = ns.ShadeRound, nil
	local function shades(strong)
		ns.SetTex("choose", "strong", strong)
		local on = CreateFrame("Frame", nil, UIParent)
		got = {}
		ns.ShadeRound = function(b, fn, ...)
			if fn then
				got[#got + 1] = select(4, fn(0))
			end
			return real(b, fn, ...)
		end
		ns.PageKit.MAKE.groups(on).lite = true
		ns.ShadeRound = real
		return got
	end
	local on = C.rwGroupInk -- (its painter runs as it is made, before it knows it is on the dark plate)
	T.near(shades(100)[1], on.top[4], TOL, "today's own strength")
	T.near(shades(50)[1], on.top[4] / 2, TOL)
	T.eq(shades(0)[1], 0)
	T.eq(shades(0)[2], 0)
	T.near(shades(300)[1], math.min(1, on.top[4] * 3), TOL)
	T.ok(on.edge[4] * ns.Layout.rw.group.lit * 3 > 1, "three times its edge's light is past whole")
	T.eq(shades(300)[2], 1, "its edge's light, whole and no more")
	ns.SetTex("choose", "strong", 170)
	T.eq(ns.Tex("choose", "strong"), 170, "in tens")
end)

----------------------------------------
-- Settings > Textures
----------------------------------------
local function settings(db, opts)
	local ns = open(db, opts)
	ns.F.cog:Click()
	for i, P in ipairs(ns.OPTION_PAGES) do
		if P.name == "Textures" then
			ns.F.options.nav[i]:Click()
		end
	end
	WOW.Advance(0.1)
	local plan
	for _, c in ipairs(ns.Opt.controls) do
		plan = c.spots and c.names and c or plan
	end
	return ns, plan
end

local function pickPart(plan, key)
	for _, r in ipairs(plan.names) do
		if r.part.key == key then
			r:Click()
			return r
		end
	end
	T.fail("no part " .. key)
end

local function row(ns, label)
	for _, r in ipairs(ns.Opt.controls) do
		if r.spec and r.spec.label == label and r:IsVisible() then
			return r
		end
	end
end

T.test("Settings: the headings' pictures are of your own zones, first the one whose map shows best what Old paper does", function()
	for first, vivid in pairs({ Winterspring = { [1452] = 20 }, ["Alterac Valley"] = {} }) do
		local ns = open({})
		ns.Layout.opt.tile.vivid = vivid
		ns.F.cog:Click()
		for i, P in ipairs(ns.OPTION_PAGES) do
			if P.name == "Textures" then
				ns.F.options.nav[i]:Click()
			end
		end
		WOW.Advance(0.1)
		for _, c in ipairs(ns.Opt.controls) do
			if c.spots and c.names then
				pickPart(c, "heads")
			end
		end
		local n = 0
		for _, r in ipairs(ns.Opt.controls) do
			for _, b in ipairs(r.tiles or {}) do
				if b.heads and b:IsVisible() then
					n = n + 1
					T.eq(b.heads[1].name:GetText(), first, b.key .. ": the most colour first, else as in the list")
					T.eq(#b.heads, 2, "two of them")
					T.eq(slices(b.heads[1]) > 0, b.key ~= "line", b.key .. ": as picked")
				end
			end
		end
		T.eq(n, 3, "three choices")
	end
end)

-- The pictures in sight, by their choices.
local function tiles(ns)
	local out, n = {}, 0
	for _, r in ipairs(ns.Opt.controls) do
		for _, b in ipairs(r.tiles or {}) do
			if b:IsVisible() then
				out[b.key], n = b, n + 1
			end
		end
	end
	return out, n
end

local function picked(ns, b)
	return math.abs(b.edges[1]:GetHeight() - ns.U(1.5)) < TOL
end

T.test("Settings: each part by name or on the picture of the log, its own choices under it and the page no higher than them; "
	.. "the panels, the bars, the headings and the box need no scrolling", function()
	local ns, plan = settings({})
	local n = {}
	for _, part in ipairs(ns.Opt.TEX_PARTS) do
		local spots = 0
		for _, s in ipairs(plan.spots) do
			spots = spots + (s.part == part and 1 or 0)
		end
		T.ok(spots >= 1, part.name .. " is on the picture")
		pickPart(plan, part.key)
		local _, count = tiles(ns)
		n[#n + 1] = part.key .. " " .. count
		T.ok(row(ns, "Strength"), part.name .. " has its strength")
		local child = call(ns.F.options.scroll, "SetScrollChild")[1]
		if not part.key:find("Foot") then
			T.ok(child:GetHeight() <= ns.F.options.scroll:GetHeight(), part.name .. ": all of it in sight")
		end
	end
	T.same(n, { "title 3", "path 2", "list 3", "heads 3", "open 2", "listFoot 15", "chain 3", "chainFoot 15", "plate 3", "choose 0" })
	-- on the picture: the smaller part over the panel it lies on
	local level = {}
	for _, s in ipairs(plan.spots) do
		level[s.part.key] = s:GetFrameLevel()
	end
	T.ok(level.heads > level.list and level.listFoot > level.list and level.chainFoot > level.chain and level.choose > level.plate)
	for _, s in ipairs(plan.spots) do
		if s.part.key == "path" then
			s:Click()
		end
	end
	T.ok(tiles(ns).sand and not tiles(ns).now, "clicked on the picture: the path's own choices")
end)

T.test("Settings: a picture clicked is on that part of the log at once, and named beside it; the others as they were", function()
	local ns, plan = settings({}, { page = true, rewards = true, sel = 92069 })
	local all = surfaces(ns)
	local r = pickPart(plan, "plate")
	T.eq(r.now:GetText(), "Collections")
	T.ok(picked(ns, tiles(ns).coll) and not picked(ns, tiles(ns).book))
	local list = drawn(all.list)
	tiles(ns).book:Click()
	T.eq(ns.Tex("plate", "look"), "book")
	T.eq(file(all.plate.book), "BookMap", "behind the rewards")
	T.eq(drawn(all.list), list)
	T.eq(r.now:GetText(), "Deep book")
	T.ok(picked(ns, tiles(ns).book) and not picked(ns, tiles(ns).coll))
	local strong, dark = row(ns, "Strength"), row(ns, "Darker")
	T.ok(not strong.blocker:IsShown())
	tiles(ns).smooth:Click()
	T.ok(strong.blocker:IsShown() and not dark.blocker, "no texture to be strong; still a panel to darken")
	r = pickPart(plan, "listFoot")
	tiles(ns).web:Click()
	T.eq(r.now:GetText(), "Cobwebs")
	T.ok(picked(ns, tiles(ns).flat) and picked(ns, tiles(ns).pale), "the cobwebs' own finish and shade")
	T.eq(file(tiles(ns).sunk.surf.foot_shape1), "FootWeb", "the finishes shown on what is picked")
	tiles(ns).none:Click()
	T.ok(tiles(ns).sunk:GetParent().blocker:IsShown() and row(ns, "Strength").blocker:IsShown(), "nothing there: nothing to change")
	r = pickPart(plan, "choose")
	local s = row(ns, "Strength")
	s.more:Click()
	T.eq(ns.Tex("choose", "strong"), 120)
	T.eq(r.now:GetText(), "120%")
	ns.ResetSettings()
	T.eq(r.now:GetText(), "110%")
	T.eq(ns.Tex("plate", "look"), "coll")
	T.eq(ns.Tex("listFoot", "look"), "roll")
	T.ok(shown(all.plate.tile), "Reset: drawn again")
end)

T.test("Settings: pointing at a part, its choices or its sliders edges it on the log, with no tint over the shade it shows", function()
	local ns, plan = settings({}, { page = true, rewards = true, sel = 92069 })
	local function lit()
		local l = ns.F.optLight
		return l and l:IsShown() and l.chip.text:GetText() or nil
	end
	for part, tag in pairs({ title = "Title bar", path = "Path and tabs", plate = "Rewards", choose = "Reward choice box",
		list = "Quest list (Back shows it)", listFoot = "Foot of the list (Back shows it)", chainFoot = "Foot of the chain" }) do
		local r = pickPart(plan, part)
		WOW.RunScript(r, "OnEnter")
		T.eq(lit(), tag)
		T.ok(not ns.F.optLight.fill:IsShown(), "its edge alone")
		WOW.RunScript(r, "OnLeave")
		T.eq(lit(), nil)
		local s = row(ns, "Strength")
		WOW.RunScript(s, "OnEnter")
		T.eq(lit(), tag, part .. ": its slider")
		T.ok(not ns.F.optLight.fill:IsShown())
		WOW.RunScript(s, "OnLeave")
	end
	local box, light = ns.ChooseBox(), ns.F.optLight
	pickPart(plan, "choose")
	WOW.RunScript(plan.names[#plan.names], "OnEnter")
	T.near(light:GetLeft(), box:GetLeft(), 1e-3, "round the box itself")
	T.near(light:GetTop(), box:GetTop(), 1e-3)
	ns.Opt.Light("page")
	T.ok(light.fill:IsShown(), "another page's settings: tinted as ever")
end)

T.test("Settings: every picture's name fits it; the log's picture turns with the list's side", function()
	for _, side in ipairs({ "right", "left" }) do
		local ns, plan = settings({ mapSide = side })
		for _, part in ipairs(ns.Opt.TEX_PARTS) do
			pickPart(plan, part.key)
			for key, b in pairs((tiles(ns))) do
				T.ok(b.name:GetStringWidth() < b:GetWidth(), part.key .. ": " .. key)
			end
		end
		local at = {}
		for _, s in ipairs(plan.spots) do
			at[s.part.key] = s._points[1][4]
		end
		if ns.MapSide() == "left" then
			T.ok(at.list < at.chain, "the list on the left, the chain beside it")
		else
			T.ok(at.chain < at.list, "the list on the right")
		end
	end
end)
