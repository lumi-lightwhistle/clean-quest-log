-- textures (the textures round, docs/decisions/panel-texture.md): what each part of the window wears: the rules
-- (Core/TextureRules.lua, UI/List/HeadRules.lua), the drawing (UI/Frame/SurfaceArt.lua, BarArt.lua,
-- UI/List/HeadMap.lua, the choices' box in UI/Page/PageSlots.lua). Picked in Settings > Quest list and Quest page (options).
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
	if opts.explored then
		WOW.Explore(1452)
	end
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
T.test("everyone starts with the user's own picks of 24 Dec 2026, an odd save too; round 45's textures are dropped from a save", function()
	for _, db in ipairs({ {}, { schema = 3, texList = "torn", texTitle = 3, texListDark = "much",
		panelArt = "horde", panelArtLevel = "clear", panelArtBlur = "lot", rewardArt = "web" } }) do
		local ns = open(db)
		local got = {}
		for field in pairs(ns.SETTINGS) do
			if field:find("^tex") or field:find("^headMark") or field:find("^open") or field == "chooseStrong" then
				got[#got + 1] = field .. " " .. tostring(ns.Setting(field))
			end
		end
		table.sort(got)
		T.same(got, { "chooseStrong 120", "headMark icon", "headMarkAt right", "openMaps true", "openPics true", "texHeads map",
			"texHeadsStrong 90", "texList book", "texListDark 65", "texOpenDark 20", "texOpenStrong 100" })
		for _, key in ipairs({ "panelArt", "panelArtLevel", "panelArtBlur", "rewardArt", "texTitle" }) do
			T.eq(ns.db[key], nil, key .. " cleared")
		end
	end
end)

T.test("the rest is the same for everyone (round 66): Collections on the chain and the rewards' plate, whatever was saved", function()
	local ns = open({ schema = 2, texChain = "book", texPlate = "smooth", texTitle = "now", texPath = "coll", footChain = "scroll" },
		{ page = true, rewards = true, sel = 92069 })
	local all = surfaces(ns)
	T.eq(file(all.chain.tile) .. " " .. file(all.plate.tile), "TileCollections TileCollections")
	T.eq(tostring(ns.F.titleArt.stone:GetTexture()):match("(%w+)$"), "TileSandstone")
	T.same({ ns.Tex("chain", "dark"), ns.Tex("plate", "dark"), ns.Tex("title", "dark") }, { 15, 30, 30 })
end)

T.test("every choice a setting offers is one it saves, and only those; every slider keeps to its ends", function()
	local ns = open({})
	for field, p in pairs(ns.SETTINGS) do
		if p.o and not (p.outside or p.values) then
			for _, c in ipairs(p.o) do
				ns.KeepSettings({ [field] = c[1] })
				T.eq(ns.Setting(field), c[1], field)
			end
			ns.KeepSettings({ [field] = "torn" })
			T.eq(ns.Setting(field), p.default, field .. ": none it has")
		elseif p.min then
			ns.KeepSettings({ [field] = 999 })
			T.eq(ns.Setting(field), p.max, field)
			ns.KeepSettings({ [field] = -999 })
			T.eq(ns.Setting(field), p.min, field)
		end
	end
end)

T.test("the list's footer went (the user, 24 Dec 2026): a save with one drops it, and nothing is drawn under the quests", function()
	local ns = open({ schema = 3, footList = "web", footListStrong = 80 })
	T.same({ ns.db.footList, ns.db.footListStrong }, {})
	for _, key in ipairs(ns.F.listSurf.keys) do
		T.ok(not key:find("^foot_"), key)
	end
end)

-- The list's darkness and an opened zone's (round 66, the user: two settings).
T.test("the list's darkness and an opened zone's: each brighter to darker all the way, whatever the other is", function()
	local Logic = T.Load().Logic
	T.near(Logic.ListLight(25), 1.072, TOL, "25: a little brighter than the game's stone, as approved")
	for d = 5, 100, 5 do
		T.ok(Logic.ListLight(d) < Logic.ListLight(d - 5), "the list at " .. d)
		T.ok(Logic.OpenLight(d) < Logic.OpenLight(d - 5), "a zone at " .. d)
	end
	T.ok(Logic.OpenLight(50) < Logic.ListLight(25), "as they come: the zone darker than the list round it")
end)

----------------------------------------
-- The colours
----------------------------------------
local function grey(c)
	return 0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3]
end

T.test("a texture's colours in every look: what catches the light lighter than its panel; the stones as light as the game's", function()
	local ns = T.Load()
	local Logic = ns.Logic
	for _, look in ipairs(Logic.LOOKS) do
		ns.SetLook(look[1])
		local t = Logic.TexTones(ns.C.surfMid, ns.C.gold)
		local panel = grey(ns.C.surfMid)
		T.ok(grey(t.light) > panel + 0.15, look[1] .. ": light")
		for _, stone in ipairs({ "coll", "sand" }) do
			local c = Logic.TileTint(ns.Layout.tex.tile[stone], t)
			T.near(grey(c) * ns.Layout.tex.tile[stone].mean, grey(ns.Layout.tex.tile[stone].rgb), 0.012,
				look[1] .. ": the stone as light as in the game")
		end
	end
end)

----------------------------------------
-- The panels
----------------------------------------
-- Bare headings and no zone maps: the list's picture is whole on the panel (test_openzone.lua has the rest of the rule).
local BARE = { texHeads = "line", openMaps = false }

T.test("Collections, a picture worked into it and Smooth on the list; the chain and the rewards as they were; every picture shipped", function()
	local ns = open({ texList = "coll", texHeads = "line", openMaps = false }, { page = true, rewards = true, sel = 92069 })
	local all = surfaces(ns)
	T.eq(file(all.list.tile), "TileCollections")
	T.eq(file(all.list.shadeTop), "CornerShade")
	T.eq(file(all.chain.shadeTop), "CornerShadeChain", "the narrow panel's shadow")
	T.eq(all.list.tile._texArgs[1], "REPEAT", "the stone repeats")
	local rest = drawn(all.chain) .. drawn(all.plate)
	local stone, art = drawn(all.list), ns.Logic.TEX_ART
	T.ok(not shown(all.list.art), "Collections: the stone alone")
	local light = ns.SurfaceArt.Tones().light
	for _, look in ipairs(ns.Logic.TEX_LOOKS) do
		if art[look[1]] then
			ns.KeepSettings({ texList = look[1] })
			T.eq(file(all.list.art), art[look[1]], look[2])
			T.ok(shown(all.list.tile) and shown(all.list.shadeMid), look[2] .. ": in the list's own stone")
			local lit = all.list.lift
			T.near(call(all.list.art, "SetGradient")[3].g, light[2] * lit, TOL, look[2] .. ": in the look's light, as bright as the list")
			ns.KeepSettings({ texList = "coll" })
			T.eq(drawn(all.list), stone, look[2] .. ": gone without a trace")
		end
	end
	ns.KeepSettings({ texList = "smooth" })
	T.ok(not (shown(all.list.tile) or shown(all.list.art) or shown(all.list.shadeTop)), "Smooth")
	ns.KeepSettings({ texListDark = 60 })
	T.ok(shown(all.list.over), "Darkness darkens a smooth list too")
	T.eq(drawn(all.chain) .. drawn(all.plate), rest)
	local T9 = ns.Layout.tex.tile
	local names = { T9.coll.file, T9.sand.file, "CornerShade", "CornerShadeChain" }
	for _, name in pairs(art) do
		names[#names + 1] = name
	end
	T.eq(#names, 11, "the book and six engravings")
	for _, name in ipairs(names) do
		local f = io.open(CQL_ROOT .. "/Media/" .. name .. ".tga", "rb")
		T.ok(f and f:close(), name)
	end
end)
-- a picture in the stone without its light
T.catches("SA.Tones().light, k)", "BLACK, k)")

T.test("anything picked while the window is open draws as a fresh session in it has it", function()
	local SETS = { { "book", 0 }, { "smooth", 40 }, { "coll", 100 }, { "coll", 20 } }
	local how = { page = true, rewards = true, sel = 92069 }
	local ns, live = open({}, how), {}
	for i, s in ipairs(SETS) do
		ns.SetLook(i % 2 == 0 and "midnight" or "classic")
		ns.KeepSettings({ texList = s[1] })
		ns.KeepSettings({ texListDark = s[2] })
		live[i] = {}
		for name, surf in pairs(surfaces(ns)) do
			live[i][name] = drawn(surf)
		end
	end
	for i, s in ipairs(SETS) do
		local n = 0
		for name, surf in pairs(surfaces(open({ schema = 3, look = i % 2 == 0 and "midnight" or "classic", texList = s[1],
			texListDark = s[2] }, how))) do
			n = n + 1
			T.eq(live[i][name], drawn(surf), "set " .. i .. ", " .. name)
		end
		T.eq(n, 3)
	end
end)

T.test("no faction's picture is ever worn unasked: the old book for either side, until the player picks another", function()
	for _, side in ipairs({ "Alliance", "Horde" }) do
		UnitFactionGroup = function()
			return side, side
		end
		local ns = open({})
		T.eq(ns.Setting("texList"), "book", side)
	end
end)
-- the Horde's sign on its players' lists unasked
T.catches('default = "book", redraw', 'default = UnitFactionGroup("player") == "Horde" and "signTop" or "book", redraw')

T.test("a slice drawn over the rows shows the very art of the panel under it, clear toward the rows", function()
	local ns = open(BARE)
	local f = CreateFrame("Frame", nil, UIParent)
	local W, H = ns.Layout.list.w, ns.Layout.list.h
	for _, look in ipairs({ "coll", "book" }) do
		ns.KeepSettings({ texList = look })
		local whole, part = ns.Surface(f, "BACKGROUND", -8, "list"), ns.Surface(f, "BACKGROUND", -8, "list")
		ns.PlaceSurface(whole, W, H)
		local x, w, y0, y1 = 4, 300, H - 60, H - 4
		ns.PlaceSurface(part, W, H, x, w, y0, y1, 0, 1)
		local n = 0
		for _, key in ipairs({ "tile", "shadeFoot", "art", "over" }) do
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
		T.ok(n >= 2, look .. ": the texture")
	end
end)
-- a fade over the rows shows another part of the picture than the panel
T.catches(" + (left - x) * du, u0 + (right - x", ", u0 + (right - left")

T.test("a surface hidden stays hidden when another texture is picked, and has it when it is back", function()
	local ns = open({ texHeads = "line", openMaps = false, texList = "coll" })
	local f = CreateFrame("Frame", nil, UIParent)
	local s = ns.Surface(f, "BORDER", -8, "list")
	ns.PlaceSurface(s, 330, 160)
	T.ok(shown(s.tile))
	ns.ShowSurface(s, false)
	ns.KeepSettings({ texList = "book" })
	for _, key in ipairs(s.keys) do
		T.ok(not s[key]:IsShown(), key)
	end
	ns.PlaceSurface(s, 330, 160)
	T.eq(file(s.art), "ListBook")
end)
-- another texture picked shows a hidden rewards' plate
T.catches("if s.k and not s.pick", "if s.H and not s.pick")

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

T.test("a zone's heading wears its own map, one with none the thin line; Simple takes both away", function()
	local ns = open({}, { filter = twoZones, explored = true })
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
	ns.KeepSettings({ texHeadsStrong = 45 })
	T.near(call(first, "SetGradient")[3].a, strong / 2, 1e-4, "Strength, at once")
	ns.KeepSettings({ texHeads = "line" })
	T.eq(slices(heading(ns, "Winterspring")), 0)
	T.ok(not heading(ns, "Winterspring").rule:IsShown())
	ns.KeepSettings({ texHeads = "map" })
	T.ok(slices(heading(ns, "Winterspring")) > 0, "back")
end)
-- a heading's slice from the map's middle, not where it was picked
T.catches("at and { at[1] * px, (at[2] - up) * px }", "nil")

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
	WOW.Explore(1452)
	WOW.Fire("MAP_EXPLORATION_UPDATED")
	WOW.Advance(0.1)
	T.ok(slices(heading(ns, "Winterspring")) > before, "the newly seen ground over the old")
end)

----------------------------------------
-- The two bars
----------------------------------------
T.test("the title bar: its own stone over the metal, darker; the path's row, one stone under every piece of it", function()
	local ns = open({})
	local art, F = ns.F.titleArt, ns.F
	T.ok(shown(art))
	T.eq(tostring(art.stone:GetTexture()):match("(%w+)$"), "TileSandstone")
	T.ok(art:GetFrameLevel() > ns.frame.NineSlice:GetFrameLevel(), "over the frame's opaque strip")
	T.ok(art:GetFrameLevel() < F.cog:GetFrameLevel(), "under the buttons")
	local tint = ns.Logic.TileTint(ns.Layout.tex.tile.sand, ns.SurfaceArt.Tones(), 1 - ns.Logic.TexDark(30))
	T.near(art.stone._vertex[1], tint[1], TOL, "a third darker")
	-- the row's pieces: each starts in the stone where it lies in the row
	local pieces, L = {}, ns.Layout
	for _, h in pairs(F) do
		if type(h) == "table" and type(h.art) == "table" and h.art.stone and h.art.w then
			pieces[#pieces + 1] = h.art
		end
	end
	T.ok(#pieces >= 1, "the row's headers")
	for _, b in ipairs(pieces) do
		T.eq(file(b.stone), "TileSandstone")
		local c = call(b.stone, "SetTexCoord")
		T.near(c[1], (L.tex.tile.at.path[1] + b.x - L.sec.xl) / L.tex.tile.size, 1e-6, "one stone running on")
	end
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
	T.near(cap.stone._vertex[1], art.stone._vertex[1], 1e-6, "as dark")
end)
-- the title bar's stone starts anew past the ring
T.catches(', "title", x - S.cap', ', "title", 0')
-- the title bar's stone over the book's ring
T.catches("\t\tpiece:AddMaskTexture(mask)\n", "")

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
-- the text's foot shows another part of the paper
T.catches("paper, (x0 + pg.tuck)", "paper, x0")
-- the text's foot not as pale as another step's page
T.catches("\tK.TonePaper(F.pageFadeFrame.paper, grey, bright)\n", "")
-- as much paper added at its left as at its right
T.catches("return (a + (b - a) * u)", "return b")

T.test("a client without that page: the quest log's own paper, without its picture's black edge", function()
	local ns, page, foot = onPaper("QuestDetailsBackgrounds")
	T.eq(#page, 1, "alone")
	local c = call(page[1], "SetTexCoord")
	T.near(c[2], 0.4 - 0.2 * 2.5 / 287, 1e-6, "its black edge left out")
	T.eq(foot[1]:GetTexture(), ns.F.pageArt:GetTexture(), "the same file")
	T.eq(call(page[1], "SetDesaturation")[1], 0, "its own colours")
end)
-- the old paper's black edge shown
T.catches("= { 0, 1 - 2.5 / 287", "= { 0, 1")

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
	T.ok(ns.F.rwPin.B.groups[1].back[1]:IsVisible(), "a box on this quest")
	local C = ns.C
	local real, got = ns.ShadeRound, nil
	local function shades(strong)
		ns.KeepSettings({ chooseStrong = strong })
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
	ns.KeepSettings({ chooseStrong = 170 })
	T.eq(ns.Setting("chooseStrong"), 170, "in tens")
end)
-- the reward choice box stronger than whole
T.catches('min(1, a * ns.Setting("chooseStrong") / 100)', 'a * ns.Setting("chooseStrong") / 100')
