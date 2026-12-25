-- simple (round 74, the user, 24 Dec 2026, docs/decisions/simple-headings.md): "Simple" headings, a bare name in a row of one height
-- (UI/List/Simple.lua, L.simple, Core/Layout/ListSize.lua); and for every heading a dungeon's mark, its icon or its word, by the name
-- or at the right (HeadMark.lua), and the two switches for what lies behind the quests (Settings/Textures.lua, OpenZone.lua).
local TOL = 0.02
local BRD, WG = "Blackrock Depths", "Warsong Gulch"

-- zones: { name, how many quests } each. opts: db, place (your zone).
local function open(zones, opts)
	opts = opts or {}
	local spec, id = {}, 90000
	for i, z in ipairs(zones) do
		spec[i] = { name = z[1] }
		for n = 1, z[2] do
			id = id + 1
			spec[i][n] = { id = id, title = "Quest " .. id, level = 58, desc = "x", obj = "y", xp = 500, objectives = { { "Thing slain", 1, 8 } } }
		end
	end
	T.MockLog()
	WOW.SetLog(spec)
	T.FakeQuestie({ extra = {}, zones = { ui = { [618] = 1452, [408] = 1427 }, dungeons = { [1584] = { BRD }, [2717] = { "Molten Core" } } } })
	WOW.areaNames = { [1584] = BRD, [2717] = "Molten Core", [3277] = WG }
	WOW.mapInfo = {}
	for ui, name in pairs({ [1452] = "Winterspring", [1427] = "Searing Gorge" }) do
		WOW.mapInfo[ui] = { name = name, mapType = 3 }
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	WOW.place = opts.place and { sub = "", real = opts.place }
	local db = opts.db or {}
	db.texHeads = db.texHeads or "line"
	local ns = T.Load({ db = db, cdb = {} })
	ns.KeepSettings({ sortGroups = "game" }) -- the headings in the order given
	ns.Show()
	WOW.Advance(1)
	return ns
end

local function find(ns, name)
	for _, rows in ipairs({ ns.F.rows, ns.F.listHeld and ns.F.listHeld.rows or {} }) do
		for _, r in ipairs(rows) do
			local d = r:IsShown() and r.data
			if d and (d.zone or d.q and d.q.title) == name then
				return r
			end
		end
	end
	T.fail("no row " .. name)
end

local function fold(ns, name)
	find(ns, name):Click()
	WOW.Advance(1)
end

-- A region's box in the row's units; where a name's words end.
local function box(ns, t, row)
	local b, k = T.box(ns, t, row), ns.Layout.k
	return { x = b.x / k, y = b.y / k, w = b.w / k, h = b.h / k }
end

local function ends(ns, row, t)
	return box(ns, t, row).x + t:GetStringWidth() / ns.Layout.k
end

local function bed(ns, zone)
	for _, b in ipairs(ns.F.openBeds) do
		if b:IsVisible() and b.zone == zone then
			return b
		end
	end
end

-- The pieces a zone's bed shows of `file`, and the strongest of them.
local function drawn(ns, zone, file)
	local n, most, light = 0, 0, 0
	local b = bed(ns, zone)
	for _, t in ipairs(b and b.m.pool or {}) do
		if t:IsShown() and tostring(t:GetTexture()):find(file, 1, true) then
			local g = t._calls.SetGradient
			n, most, light = n + 1, math.max(most, g[2].a, g[3].a), math.max(light, g[3].r, g[3].g, g[3].b)
		end
	end
	return n, most, light
end

local ART = { [BRD] = "DUNGEONBUTTON", ["Molten Core"] = "DUNGEONBUTTON", [WG] = "PlaceArt", Winterspring = "1452", ["Searing Gorge"] = "1427" }
local ALL = { { "Winterspring", 3 }, { "Searing Gorge", 1 }, { BRD, 2 }, { "Molten Core", 1 }, { WG, 3 } }

----------------------------------------
-- Its row
----------------------------------------
T.test("every heading one height, folded or open, on whole pixels, its words in the middle; the first quest as near under each open one", function()
	local ns = open(ALL)
	local L, K, px = ns.Layout, ns.ListKit, ns.Px
	fold(ns, "Searing Gorge")
	fold(ns, WG)
	local n = 0
	for i, r in ipairs(K.scroll) do
		if r.kind == "zone" then
			n = n + 1
			local row, at = find(ns, r.zone), K.tops[i] / px(1)
			T.near(at, math.floor(at + 0.5), 1e-6, r.zone .. ": on a whole pixel")
			T.near(L.zone.h, px(44), 1e-6, "each row")
			T.near(row:GetHeight() / L.k, px(44), TOL, r.zone .. ": as high as the others")
			local b = box(ns, row.name, row)
			T.near(b.y + b.h / 2, L.zone.h / 2 + L.simple.drop, TOL, r.zone .. ": its capitals in the middle")
			T.near(b.x, px(20), TOL, r.zone .. ": from the quest icons' side")
			T.eq(row.count:IsShown(), not r.open, r.zone .. ": how many, only while folded")
			T.ok(not (row.map and row.map.cut), r.zone .. ": no picture of its own")
			if not r.open then
				T.near(box(ns, row.count, row).x - ends(ns, row, row.name), px(11), TOL, r.zone .. ": after the name")
			else
				T.near(K.tops[i + 1] - K.tops[i], px(22 + 16), 1e-6, r.zone .. ": its first quest")
			end
		end
	end
	T.eq(n, 5)
end)
-- Simple's rows not whole pixels high
T.catches("2 * floor((S.h + s.headHeight * 1.8 + gap) / 2 + 0.5)", "S.h + 1.3 + s.headHeight * 1.8 + gap")
-- a Simple name off the middle under an open zone
T.catches("\t\t\ty = Logic.Snap(y, G.snap)\n", "")

T.test("a fine line between every two zones, none over the first or under your card, one under the last picture", function()
	local ns = open(ALL)
	local L = ns.Layout
	fold(ns, "Searing Gorge")
	for i, z in ipairs(ALL) do
		local row = find(ns, z[1])
		T.eq(row.over and row.over:IsShown() or false, i > 1, z[1])
		if i > 1 then
			local b = box(ns, row.over, row)
			T.near(b.y + b.h, 0, TOL, "right over its row")
			T.near(b.x + b.w, row:GetWidth() / L.k - L.quest.padR, TOL, "to the tick boxes' side")
		end
	end
	T.ok(bed(ns, WG).lip:IsShown() and not bed(ns, BRD).lip:IsShown(), "the last one's picture ends on one")
	for _, r in ipairs(ns.F.rows) do
		T.ok(not (r:IsShown() and r.data.kind == "quest" and r.over and r.over:IsShown()), "none over a quest")
	end
	ns = open(ALL, { place = "Searing Gorge", db = { zoneFirst = true } })
	T.ok(find(ns, "Searing Gorge").data.here, "fixture: yours, held on top")
	T.ok(not (find(ns, "Winterspring").over and find(ns, "Winterspring").over:IsShown()), "none under your card")
	T.ok(find(ns, BRD).over:IsShown(), "the next one has its own")
end)
-- a line over Simple's first zone
T.catches("(K.flow and not row.still and K.mine or 0) + 1", "0")

T.test("the arrow comes with the pointer and goes with it; the row takes the mouse down to its first quest, no further", function()
	local ns = open(ALL)
	local L, row = ns.Layout, find(ns, "Winterspring")
	T.eq(row.fold:GetAlpha(), 0, "at rest: none")
	WOW.RunScript(row, "OnEnter")
	WOW.Advance(0.05)
	T.eq(row.fold:GetAlpha(), 1, "under the pointer")
	T.near(box(ns, row.fold, row).x - ends(ns, row, row.name), ns.Px(8), TOL, "after the words")
	WOW.RunScript(row, "OnLeave")
	WOW.Advance(1)
	T.eq(row.fold:GetAlpha(), 0, "gone again")
	local i = row._calls.SetHitRectInsets
	T.near(i[3], 0, 1e-6, "from its line")
	T.near(i[4], -ns.U(L.zone.below), 1e-6, "the first quest's own room is the quest's")
	local shade = L.softBox.shadeA
	WOW.RunScript(row, "OnEnter")
	WOW.Advance(0.05)
	T.near(row.foldShade:GetAlpha(), shade, 1e-6, "its shade as strong as any other heading's")
	ns.Repaint()
	T.eq(row.fold:GetAlpha(), 1, "another theme: still under the pointer")
	WOW.RunScript(row, "OnLeave")
	WOW.Advance(1)
	for _, fn in ipairs({ "PaintAll", "Repaint" }) do -- on its way in, and drawn
		ns[fn]()
		T.eq(row.fold:GetAlpha() + row.foldShade:GetAlpha(), 0, "another theme: still none, " .. fn)
	end
	ns.KeepSettings({ texHeads = "map" })
	T.eq(row.fold:GetAlpha(), 1, "Zone map: there")
	T.near(row.foldShade:GetAlpha(), shade, 1e-6, "its shade as it was")
	ns.KeepSettings({ texHeads = "line" })
	fold(ns, "Winterspring")
	T.near(find(ns, "Winterspring")._calls.SetHitRectInsets[4], 0, 1e-6, "folded: all of it")
end)
-- a Simple heading takes its first quest's clicks
T.catches("\t\tunder = min(0, U(L.zone.below))\n", "")
-- another theme leaves every arrow there
T.catches("\t\tK.PaintArrow(row)\n", "\t\tK.PaintArrow(row, 1)\n")
-- the arrow's shade too strong once Simple was picked
T.catches("L.softBox.shadeA * v", "v")

T.test("the sizes picked change its rows too, still even and whole; any other heading after it is as it was", function()
	local ns = open(ALL, { db = { texHeads = "map" } })
	local L, px = ns.Layout, ns.Px
	local function sizes()
		local out = { L.openZone.under, L.here.padB, L.listPad.top, L.listPad.foot }
		for _, k in ipairs({ "h", "above", "after", "below", "over" }) do
			out[#out + 1] = L.zone[k]
		end
		local row = find(ns, "Winterspring")
		local a, b = box(ns, row.name, row), box(ns, row.fold, row)
		out[#out + 1], out[#out + 2], out[#out + 3], out[#out + 4], out[#out + 5] = a.x, a.y, b.x, b.w, row.fold:GetAlpha()
		return out
	end
	local was = sizes()
	ns.KeepSettings({ texHeads = "line" })
	T.near(L.zone.h, px(44), 1e-6, "Simple")
	for _, p in ipairs({ { "headHeight", -4 }, { "headHeight", 10 }, { "zoneGap", 16 }, { "questPad", 0 }, { "questPad", 16 } }) do
		ns.KeepSettings({ [p[1]] = p[2] })
		local h = L.zone.h / px(2)
		T.near(h, math.floor(h + 0.5), 1e-6, p[1] .. " " .. p[2] .. ": even")
		T.ok(L.zone.h + L.zone.below > L.zone.h / 2 + px(10), p[1] .. " " .. p[2] .. ": its first quest clear of the name")
		T.ok(L.zone.after >= 0, p[1] .. " " .. p[2] .. ": never over the last quest")
		ns.KeepSettings({ [p[1]] = ns.SETTINGS[p[1]].default })
	end
	ns.KeepSettings({ texHeads = "map" })
	for i, v in ipairs(sizes()) do
		T.near(v, was[i], 1e-6, "back as it was, " .. i)
	end
	T.ok(find(ns, "Winterspring").count:IsShown(), "its count")
end)
-- the list starts at the pane's edge after Simple
T.catches("top, L.listPad.foot = BASE.top,", "foot =")

T.test("the sort panel's groups are as they were: their pictures, their icons, as far as they take the mouse", function()
	local function groups(look)
		local ns = open(ALL, { db = { texHeads = look, headMark = "word", headMarkAt = "name" } })
		ns.F.sortButton:Click()
		WOW.Advance(0.3)
		local out = {}
		for key, s in pairs(ns.F.sortPanel.strips) do
			local row, icon = s.row, s.row.placeIcon
			out[#out + 1] = table.concat({ key, row._calls.SetHitRectInsets and row._calls.SetHitRectInsets[3] or 0, icon and icon:IsShown() and box(ns, icon, row).x or 0,
				tostring(row.placeWord ~= nil), row.map and row.map.n or 0, row.name:IsShown() and box(ns, row.name, row).y or 0 }, " ")
		end
		table.sort(out)
		return table.concat(out, ", ")
	end
	local was = groups("map")
	T.ok(was:find("raid", 1, true), "fixture: " .. was)
	T.eq(groups("line"), was)
end)

----------------------------------------
-- The mark, on every heading
----------------------------------------
T.test("a dungeon's, a raid's and a battleground's mark: its icon or its word, by the name or at the right, on every heading", function()
	local WORD = { [BRD] = "Dungeon", ["Molten Core"] = "Raid", [WG] = "PvP" }
	for _, look in ipairs({ "line", "map", "paper", "carve" }) do
		local ns = open(ALL, { db = { texHeads = look } })
		local L = ns.Layout
		local Q, simple = L.quest, look == "line"
		fold(ns, WG)
		for _, as in ipairs({ "icon", "word" }) do
			for _, at in ipairs({ "name", "right" }) do
				ns.KeepSettings({ headMark = as })
				ns.KeepSettings({ headMarkAt = at })
				for zone, says in pairs(WORD) do
					local row, note = find(ns, zone), table.concat({ look, as, at, zone }, " ")
					local icon, word = row.placeIcon and row.placeIcon:IsShown() or false, row.placeWord and row.placeWord:IsShown() or false
					T.eq(tostring(icon) .. tostring(word), as == "icon" and "truefalse" or "falsetrue", note .. ": the one picked alone")
					local t = as == "icon" and row.placeIcon or row.placeWord
					local b, side, name, count = box(ns, t, row), row:GetWidth() / L.k, ends(ns, row, row.name), row.count:IsShown() and box(ns, row.count, row)
					if as == "word" then
						T.eq(t:GetText(), says, note)
					end
					if at == "name" and simple and as == "word" and count then
						T.ok(count.x > name and b.x > count.x + count.w, note .. ": the number first: \"Dungeon 4\" reads as a name")
					elseif at == "name" then
						T.near(b.x - name, ns.Px(as == "icon" and 9 or simple and 11 or 12), TOL, note .. ": just after the name")
						T.ok(not count or count.x > b.x + b.w, note .. ": the number after it")
					elseif simple then
						T.near(side - (as == "icon" and b.x + b.w / 2 or b.x + b.w), Q.padR + (as == "icon" and Q.box.w / 2 or 0), TOL, note .. ": over the tick boxes")
					else
						T.ok(b.x + b.w < count.x, note .. ": before the number")
						local from = Q.padR + Q.box.w + Q.box.gap + Q.chain / 2
						T.near(side - (as == "icon" and b.x + b.w / 2 or b.x + b.w), as == "icon" and from or from - ns.Px(12), TOL, note .. ": in the chain icons' column")
					end
					T.near(b.y + b.h / 2, row:GetHeight() / L.k / 2 + (as == "word" and simple and L.simple.drop or 0), TOL, note .. ": level")
				end
			end
		end
		local row = find(ns, "Winterspring")
		T.ok(not (row.placeIcon and row.placeIcon:IsShown()) and not (row.placeWord and row.placeWord:IsShown()), look .. ": a zone has none")
	end
end)
-- "Dungeon 4": the number after a word by the name
T.catches("\tif not word then\n", "\tif true then\n")
-- a word at the right over the count's room
T.catches(" - P.icon.size[k] / 2 + P.mark.over", "")

T.test("'You are here' stands before a mark at the right, at the end where there is none; a long name leaves its pin", function()
	for _, look in ipairs({ "line", "map" }) do
		for _, as in ipairs({ "icon", "word" }) do
			local ns = open(ALL, { place = "Molten Core", db = { texHeads = look, headMark = as, zoneFirst = true } })
			local L, row, note = ns.Layout, find(ns, "Molten Core"), look .. " " .. as
			local tag, mark = box(ns, row.hereTag, row), box(ns, as == "icon" and row.placeIcon or row.placeWord, row)
			T.ok(row.data.here and row.hereTag:IsShown(), note .. ": yours")
			if as == "word" then
				local name = box(ns, row.name, row)
				T.near(mark.y + mark.h / 2, name.y + name.h / 2, TOL, note .. ": level with the name")
			end
			T.near(mark.x - (tag.x + tag.w), L.headPlace.icon.gap, TOL, note .. ": just before it")
			ns.KeepSettings({ headMarkAt = "name" })
			tag, mark = box(ns, row.hereTag, row), box(ns, as == "icon" and row.placeIcon or row.placeWord, row)
			T.ok(tag.x > mark.x + mark.w, note .. ": by the name: after it")
			local side = row:GetWidth() / L.k
			if look == "line" then
				T.near(side - tag.x - tag.w, L.quest.padR, TOL, "at the end")
			else
				T.ok(tag.x + tag.w < box(ns, row.count, row).x, "before the number")
			end
			T.ok(row.hereTag.note:IsShown(), note .. ": with its words")
			row.name:SetText(("Long "):rep(9))
			row.bare = row.bare and {}
			ns.ListKit.FillMark(row, row.data)
			ns.ListKit.FillHere(row, row.data)
			T.ok(not row.hereTag.note:IsShown(), note .. ": no room: the pin alone")
		end
	end
end)
-- "You are here" over a mark at the right
T.catches('markLeft and "mark" or row.', "")
-- the mark's word higher than the name on your card
T.catches("row.simple and -L.simple.drop or 0", "up - (row.simple and L.simple.drop or 0)")

----------------------------------------
-- Behind the quests
----------------------------------------
T.test("Simple: a dungeon's picture from line to line, folded too, a zone's map with its name on it; each by its own switch", function()
	local ns = open(ALL)
	local L, K = ns.Layout, ns.ListKit
	fold(ns, "Molten Core")
	fold(ns, "Searing Gorge")
	for i, z in ipairs(ALL) do
		local b, row = bed(ns, z[1]), find(ns, z[1])
		if z[1] == "Searing Gorge" then
			T.eq(b, nil, "a folded zone: nothing")
		else
			T.ok(drawn(ns, z[1], ART[z[1]]) > 0, z[1] .. ": its own")
			T.ok(not b.base:IsShown() and not b.under:IsShown(), z[1] .. ": on the bare list")
			local at, r = T.box(ns, b, ns.F.listHolder), T.box(ns, row, ns.F.listHolder)
			T.near(at.y, r.y, TOL, z[1] .. ": from the line over its name")
			if ALL[i + 1] then
				T.near(at.y + at.h, T.box(ns, find(ns, ALL[i + 1][1]), ns.F.listHolder).y, TOL, z[1] .. ": to the next line")
			end
		end
	end
	local _, a, light = drawn(ns, BRD, ART[BRD])
	T.near(a, L.simple.pic.a, 1e-6, "as faint as picked")
	ns.KeepSettings({ texOpenStrong = 50 })
	T.near(select(2, drawn(ns, BRD, ART[BRD])), a / 2, 1e-6, "Strength")
	WOW.RunScript(find(ns, BRD), "OnEnter")
	WOW.Advance(0.05)
	T.ok(select(3, drawn(ns, BRD, ART[BRD])) > light, "a little brighter under the pointer")
	WOW.RunScript(find(ns, BRD), "OnLeave")
	WOW.Advance(1)
	T.near(select(3, drawn(ns, BRD, ART[BRD])), light, 1e-6, "and back")
	WOW.RunScript(find(ns, "Molten Core"), "OnEnter")
	WOW.Advance(0.05)
	local lit = select(3, drawn(ns, "Molten Core", ART[BRD]))
	find(ns, "Molten Core"):Click()
	T.near(select(3, drawn(ns, "Molten Core", ART[BRD])), lit, 1e-6, "opened under the pointer: as bright as it was")
	WOW.RunScript(find(ns, "Molten Core"), "OnLeave")
	fold(ns, "Molten Core")
	ns.KeepSettings({ openPics = false })
	T.eq(drawn(ns, BRD, ART[BRD]) + drawn(ns, WG, ART[WG]) + drawn(ns, "Molten Core", ART[BRD]), 0, "off: no dungeon has one")
	T.ok(drawn(ns, "Winterspring", "1452") > 0 and not K.ArtThroughout(), "the zones keep theirs")
	ns.KeepSettings({ openPics = true })
	ns.KeepSettings({ openMaps = false })
	T.eq(drawn(ns, "Winterspring", "1452"), 0, "and the other way round")
	T.ok(drawn(ns, BRD, ART[BRD]) > 0)
	T.ok(K.ArtThroughout() and drawn(ns, BRD, "TileCollections") > 0, "the list's own picture everywhere, plain stone under a dungeon's")
	ns.KeepSettings({ texList = "coll" })
	T.eq(drawn(ns, BRD, "TileCollections"), 0, "none under it where the list is plain")
end)
-- dungeons' pictures follow the zone maps' switch
T.catches("\t\ton = pics\n", "")
-- a painting stays lit
T.catches("\tif was and was ~= b and was.by == row then\n\t\theat(was, 0)\n\tend\n", "")

T.test("Simple: a lit heading that goes from under the pointer leaves no light and no arrow behind", function()
	local many = { { "Winterspring", 1 }, { BRD, 2 }, { "Molten Core", 1 } }
	for i = 1, 16 do
		many[#many + 1] = { "Zone " .. i, 3 }
	end
	local ns = open(many)
	local rest = select(3, drawn(ns, BRD, ART[BRD]))
	local function none(note)
		for _, r in ipairs(ns.F.rows) do
			T.eq(r.fold:GetAlpha(), 0, note .. ": no arrow")
		end
		T.near(select(3, drawn(ns, BRD, ART[BRD])), rest, 1e-6, note .. ": its painting as before")
	end
	local function lit()
		local row = find(ns, BRD)
		WOW.RunScript(row, "OnEnter")
		WOW.Advance(0.05)
		T.ok(row.fold:GetAlpha() == 1 and select(3, drawn(ns, BRD, ART[BRD])) > rest, "lit")
		return row
	end
	local row = lit()
	WOW.RunScript(row, "OnLeave")
	WOW.NextFrame()
	ns.ListKit.Wheel(900)
	WOW.Advance(1)
	ns.ListKit.Wheel(-900)
	WOW.Advance(1)
	none("scrolled away and back")
	row = lit()
	ns.SetSearch("Zone 3")
	WOW.RunScript(row, "OnLeave")
	WOW.Advance(1)
	ns.SetSearch("")
	WOW.Advance(1)
	none("searched")
	row = lit()
	ns.KeepSettings({ texHeads = "map" })
	WOW.RunScript(row, "OnLeave")
	WOW.Advance(1)
	ns.KeepSettings({ texHeads = "line" })
	none("another heading picked while lit")
end)
-- a heading scrolled away lit leaves its arrow
T.catches('K.LightSimple(row, kind == "zone" and v or 0) -- Simple.lua', 'if kind == "zone" then\n\t\tK.LightSimple(row, v)\n\tend')
-- a painting lit as another heading is picked stays lit
T.catches("K.LightSimple(row, 0) ", "")

T.test("Simple picked and a new theme while a search hides headings: none of them comes back with its old picture", function()
	local many = {}
	for i = 1, 9 do
		many[i] = { "Zone " .. i, 1 }
	end
	local ns = open(many, { db = { texHeads = "carve" } })
	for _, z in ipairs(many) do
		fold(ns, z[1])
	end
	ns.SetSearch("Zone 3")
	ns.KeepSettings({ texHeads = "line" })
	ns.Repaint()
	ns.SetSearch("")
	WOW.Advance(1)
	for _, z in ipairs(many) do
		for _, t in ipairs(find(ns, z[1]).map.pool) do
			T.ok(not t:IsShown(), z[1] .. ": nothing behind it")
		end
	end
end)
-- old pictures behind Simple's headings
T.catches("\t\t\tK.FillMap(m.row, m.r)\n", "\t\t\tm.cut = nil\n")

T.test("Simple: the line under the last picture is as thick as the others at every window scale", function()
	local ns = open({ { "Winterspring", 2 }, { BRD, 2 } })
	for _, scale in ipairs({ 80, 120, 100 }) do
		ns.KeepSettings({ scale = scale })
		WOW.Advance(1)
		T.near(bed(ns, BRD).lip:GetHeight(), find(ns, BRD).over:GetHeight(), 1e-6, scale .. "%")
		local pixels = find(ns, BRD).over:GetHeight() / ns.Layout.k / ns.Pixel()
		T.near(pixels, math.max(1, math.floor(pixels + 0.5)), 1e-6, scale .. "%: whole screen pixels, so no line is thinner than the next")
	end
end)
-- a line a fraction of a pixel thick: uneven from row to row
T.catches("return math.max(ns.Pixel(), ns.Whole(v))", "return v")
-- the last picture's line keeps the old scale's thickness
T.catches(", L.k, ns.Pixel(), big or", ", L.k, big or")

T.test("Simple: an empty card's line starts under the zone's name", function()
	local ns = open(ALL, { place = "Tanaris", db = { zoneFirst = true } })
	for _, look in ipairs({ "line", "map", "line" }) do
		ns.KeepSettings({ texHeads = look })
		local head, none = find(ns, "Tanaris"), nil
		for _, r in ipairs(ns.F.listHeld.rows) do
			none = r:IsShown() and r.data and r.data.kind == "none" and r or none
		end
		T.near(box(ns, none.none, none).x, box(ns, head.name, head).x, TOL, look)
	end
end)
-- an empty card's line not under its zone's name
T.catches("K.IsSimple(row, r) and L.simple.x or ", "")

T.test("any other heading: the switches too; a battleground's small picture behind its quests, in the drawings' brown", function()
	for _, look in ipairs({ "map", "paper", "carve" }) do
		local ns = open(ALL, { db = { texHeads = look } })
		T.ok(drawn(ns, BRD, "LOREBG") > 0 and drawn(ns, BRD, ART[BRD]) == 0, look .. ": a dungeon's big one alone")
		T.ok(drawn(ns, WG, "PlaceArt") > 0 and bed(ns, WG).base:IsShown(), look .. ": on its own ground")
		local g = nil
		for _, t in ipairs(bed(ns, WG).m.pool) do
			g = t:IsShown() and t._calls.SetGradient[3] or g
			T.ok(not t:IsShown() or t.grey == 1, look .. ": none of its own colour")
		end
		T.ok(g.r > g.b * 1.2, look .. ": brown")
		ns.KeepSettings({ openPics = false })
		T.eq(drawn(ns, BRD, "LOREBG") + drawn(ns, WG, "PlaceArt"), 0, look .. ": off")
		T.ok(drawn(ns, "Winterspring", "1452") > 0 and bed(ns, WG).base:IsShown(), look .. ": the ground stays, and the zones' maps")
	end
end)
-- no picture behind a battleground's quests
T.catches("elseif p and p.pic then", "elseif bare then")
-- a battleground's picture in its own colours
T.catches(", nil, not L.zone.simple and 1 or nil", "")

T.test("your zone's card: the picture behind its quests goes with its switch, its heading's stays", function()
	for zone, what in pairs({ Winterspring = "openMaps", [BRD] = "openPics" }) do
		local ns = open(ALL, { place = zone, db = { texHeads = "map", zoneFirst = true } })
		local row, on = find(ns, zone), ns.F.listHeld
		local function down()
			local n = 0
			for _, m in ipairs(on.card.down or {}) do
				for _, t in ipairs(m.pool) do
					n = n + (t:IsShown() and 1 or 0)
				end
			end
			return n
		end
		T.ok(down() > 0, zone .. ": behind its quests")
		ns.KeepSettings({ [what == "openMaps" and "openPics" or "openMaps"] = false })
		T.ok(down() > 0, zone .. ": the other switch leaves it")
		ns.KeepSettings({ [what] = false })
		T.eq(down(), 0, zone .. ": off: gone at once")
		T.ok(row.map.cut, zone .. ": its heading's own stays")
		ns.KeepSettings({ [what] = true })
		T.ok(down() > 0, zone .. ": back")
	end
end)
-- your card's picture stays with its switch off
T.catches("OpenStrong(r.zone) > 0 and ns.", "")

----------------------------------------
-- The settings
----------------------------------------
T.test("Settings and Edit mode: what a pick leaves with nothing to do is faint and says why; Simple keeps what is set", function()
	local ns = open(ALL, { db = { texHeads = "map", headMark = "word", texHeadsStrong = 40, texOpenDark = 70, headText = 16 } })
	ns.F.cog:Click()
	T.SettingsPage(ns, "Quest list", "Background")
	local function faint(field)
		local r = T.SettingRow(ns, field)
		return r.cover:IsShown() and r:GetAlpha() < 1 and r:GetParent().off
	end
	local function says(field)
		return T.SettingRow(ns, field):GetParent().note:GetText()
	end
	local HEAD, DARK, STRONG = "texHeadsStrong", "texOpenDark", "texOpenStrong"
	T.eq(tostring(faint(HEAD)) .. tostring(faint(DARK)) .. tostring(faint(STRONG)), "falsefalsefalse", "Zone map: all of them")
	ns.KeepSettings({ texHeads = "line" })
	ns.Opt.Refresh()
	T.eq(tostring(faint(HEAD)) .. tostring(faint(DARK)) .. tostring(faint(STRONG)), "truetruefalse", "Simple")
	T.eq(says(HEAD) .. " / " .. says(DARK), "Simple has nothing to make stronger / Not with Simple headings", "it says why")
	T.eq(table.concat({ ns.Setting("headMark"), ns.Setting("texHeadsStrong"), ns.Setting("texOpenDark") }, " "), "word 40 70", "kept")
	T.SettingRow(ns, "openMaps"):Click()
	T.ok(not faint(STRONG), "one of the two is enough")
	T.SettingRow(ns, "openPics"):Click()
	T.ok(faint(STRONG) and says(STRONG) == "Turn one on first", "both off: nothing to be strong")
	T.eq(tostring(ns.db.openMaps) .. tostring(ns.db.openPics), "falsefalse", "saved")
	T.eq(#ns.errors, 0)
end)
-- a strength with nothing to do looks as if it did
T.catches('gate = pictured, needs = "Simple has nothing', 'gate = ns.Look, needs = "Simple has nothing')
