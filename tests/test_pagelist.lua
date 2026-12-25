-- pagelist: Settings > Background, Zone bars and List size (UI/Options/PageList.lua; round 82, 25 Dec 2026, docs/decisions/settings.md):
-- an example list beside each (UI/List/ListSample.lua), so each choice shows whatever is in the log; every picture a piece of the real
-- list (UI/List/ListPiece.lua). Nothing of the example is the player's: no click, no count, no fold, nothing saved.
local TOL = 0.01
local SOON = 0.6 -- by then what the settings do is there (Core/Motion.lua)

local function open(db, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	T.FakeQuestie(opts.maps and { zones = { ui = { [618] = 1452, [493] = 1450 }, dungeons = { [2017] = { "Stratholme" } } } } or nil)
	WOW.mapInfo = opts.maps and {} or WOW.mapInfo
	WOW.areaNames = opts.maps and { [2017] = "Stratholme" } or WOW.areaNames
	for ui, name in pairs(opts.maps and { [1452] = "Winterspring", [1450] = "Moonglade" } or {}) do
		WOW.mapInfo[ui] = { name = name, mapType = 3 }
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	if db then
		db.schema = 4
	end
	local ns = T.Load({ db = db, cdb = opts.cdb or { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

local function part(ns, name)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	return T.SettingsPage(ns, name)
end

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function tile(r, v)
	for _, b in ipairs(r.tiles) do
		if b.value == v then
			return b
		end
	end
	T.fail("no picture " .. tostring(v))
end

local function enter(b)
	WOW.mouseOver[b] = true
	WOW.RunScript(b, "OnEnter")
	WOW.Advance(SOON)
end

local function leave(b)
	WOW.mouseOver[b] = nil
	WOW.RunScript(b, "OnLeave")
	WOW.Advance(SOON)
end

-- The list's rows from the top, "Zone" or "- quest".
local function shown(ns)
	local out = {}
	for _, r in ipairs(ns.rows) do
		out[#out + 1] = r.kind == "zone" and r.zone or r.kind == "quest" and "- " .. r.q.title or nil
	end
	return table.concat(out, " / ")
end

local function named(b, what)
	T.near(b.says:GetLeft() + b.says:GetWidth() / 2, b:GetLeft() + b:GetWidth() / 2, TOL, what .. ": its name in the middle")
	T.ok(b.says:GetTop() < b:GetBottom(), what .. ": under it")
end

-- The rows in a picture that are in sight, from the top.
local function pictured(b)
	local out = {}
	local function look(f)
		for _, c in ipairs({ f:GetChildren() }) do
			if c.still and c:IsShown() and c.data then
				out[#out + 1] = c
			end
			look(c)
		end
	end
	look(b.pic)
	return out
end

----------------------------------------
-- The example lists
----------------------------------------
-- The one example list with every kind of quest, as "kind: name".
local function kinds(ns)
	local out = {}
	for _, r in ipairs(ns.rows) do
		if r.kind == "quest" then
			out[#out + 1] = ns.QuestKind(r.q) .. ": " .. r.q.title
		end
	end
	return table.concat(out, " / ")
end

T.test("each page an example list that has what it changes, from its top; My quests: the player's own, where it was; then theirs again", function()
	local ns = open()
	ns.S.listPos = 40
	ns.DrawRows()
	local own, was = shown(ns), ns.S.listPos
	T.eq(was, 40, "fixture: they had scrolled")
	part(ns, "Background")
	T.eq(ns.S.listPos, 0, "the example from its top")
	T.eq(shown(ns), "Winterspring / - A quest in this zone / - Another one / - One more / - The last one / Western Plaguelands / Stratholme"
		.. " / - A quest in a dungeon / - Another one / - One more", "a zone and a dungeon open")
	T.eq(ns.F.all.count:GetText(), ns.M.count .. "/" .. ns.M.max, "the player's own count over it")
	part(ns, "Zone bars")
	T.eq(shown(ns), "Tanaris / - A quest in this zone / - Another quest / Winterspring / Western Plaguelands / Stratholme / - A quest in a dungeon"
		.. " / Molten Core / Warsong Gulch", "your zone at the top, a dungeon, a raid, a battleground")
	T.ok(ns.DrawerIsOpen(), "the chain with it, whose places' names it changes too")
	for _, name in ipairs({ "Quest names", "List size" }) do
		part(ns, name)
		T.eq(kinds(ns), "deadly: A very hard quest / hard: A hard quest / normal: A quest at your level / easy: An easy quest / grey: A very easy quest"
			.. " / ready: A quest you did / normal: A dungeon quest", name .. ": one of each kind, named so")
	end
	local pick = ns.F.options.show.pick
	T.Choice(pick, "My quests"):Click()
	T.eq(shown(ns) .. tostring(ns.S.listPos), own .. tostring(was), "My quests: their list, where it was")
	T.Choice(pick, "Example quests"):Click()
	T.eq(ns.S.listPos, 0)
	ns.F.options.done:Click()
	T.eq(shown(ns) .. tostring(ns.S.listPos), own .. tostring(was), "Done: theirs, where it was")
	T.eq(#ns.errors, 0)
end)
-- the player's place in their list lost to the example
T.catches("place, S.listPos = place or S.listPos, 0", "place, S.listPos = 0, 0")

T.test("a tracked quest clicked beside the example list, then Back: the example still, for as long as the settings are on it; then their own list", function()
	local seen = {}
	for _, beside in ipairs({ false, true }) do
		local ns = open()
		ns.S.listPos = 640 -- (the quest selected is in sight there, and isn't from the top)
		ns.DrawRows()
		if beside then
			part(ns, "Background")
		end
		ns.OpenQuest(ns.S.sel)
		WOW.Advance(1)
		T.eq(ns.SwapView(), "page")
		ns.SwapBack()
		WOW.Advance(1)
		if beside then
			T.ok(ns.ListSampled() and shown(ns):find("The last one"), "the example")
			ns.F.options:Hide()
			WOW.Advance(1)
		end
		seen[#seen + 1] = shown(ns) .. " at " .. ns.S.listPos
		T.eq(#ns.errors, 0)
	end
	T.ok(seen[1]:find(" at 640$"), "fixture: where they had it")
	T.eq(seen[2], seen[1], "as without the settings, and where it was")
end)
-- the example goes while the page that was opened still comes in
T.catches("was.sample and { sample = was.sample } or nil, nil", "nil, nil")
-- the example's quests stay in the list once the settings are off it, till something else draws it
T.catches("if same and was.sample ~= to.sample then", "if same and v and was.sample ~= to.sample then")

T.test("its quests are as hard as real ones of their level; the game, which knows neither them nor the same rule by level, isn't asked", function()
	local asked = 0
	C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id)
		asked = asked + (id < 1 and 1 or 0)
		return 2
	end }
	GetDifficultyColor = function()
		return { r = 1, g = 0.82, b = 0 }
	end
	local ns = open()
	local byLevel = GetQuestDifficultyColor
	GetQuestDifficultyColor = function()
		return { r = 0.5, g = 0.5, b = 0.5 }
	end
	part(ns, "Quest names")
	local said = kinds(ns)
	T.Choice(ns.F.options.show.pick, "My quests"):Click()
	C_PlayerInfo, GetDifficultyColor, GetQuestDifficultyColor = nil, nil, byLevel
	T.ok(said:find("deadly: A very hard quest / hard: A hard quest", 1, true), "each the kind its name says: " .. said)
	T.eq(asked, 0)
	T.eq(#ns.errors, 0)
end)
T.test("a player too low for a quest far below them: the examples are called what they are all the same", function()
	local level = UnitLevel
	UnitLevel = function()
		return 3
	end
	local ns = open()
	part(ns, "Quest names")
	local said = kinds(ns)
	T.Choice(ns.F.options.show.pick, "My quests"):Click()
	UnitLevel = level
	T.ok(said:find("easy: An easy quest / grey: A very easy quest", 1, true), said)
end)
-- the examples as hard as their level says, which stops at 1
T.catches("if q.ready or q.kind then\n\t\treturn q.ready and \"ready\" or q.kind", "if q.ready then\n\t\treturn \"ready\"")

T.test("the example's rows take no click, menu, tick or hover card; folds, search and what is saved stay the player's", function()
	local ns = open()
	local first = ns.M.zones[1]
	ns.cdb.closed[first] = true
	ns.RenderList()
	local own = shown(ns)
	local kept = {}
	for k, v in pairs(ns.cdb) do
		kept[k] = type(v) == "table" and "table" or v
	end
	part(ns, "Zone bars")
	local example = shown(ns)
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() then
			for _, button in ipairs({ "LeftButton", "RightButton" }) do
				WOW.RunScript(r, "OnMouseDown", button)
				r:Click(button)
			end
			WOW.RunScript(r, "OnEnter")
			WOW.Advance(1)
			T.ok(not GameTooltip:IsShown(), "no card")
			WOW.RunScript(r, "OnLeave")
		end
	end
	WOW.Advance(SOON)
	T.eq(shown(ns), example, "as it was")
	T.eq(ns.S.sel .. " " .. ns.SwapView(), "6184 list", "nothing picked")
	-- a search is of the player's own quests
	ns.SetSearch(ns.M.quests[1].title)
	T.ok(shown(ns):find(ns.M.quests[1].title, 1, true), "a search finds theirs")
	ns.SetSearch("")
	T.eq(shown(ns), example)
	ns.F.options.done:Click()
	WOW.Advance(1)
	T.eq(shown(ns), own, "Done: their list, its fold too")
	T.ok(ns.cdb.closed[first])
	for k, v in pairs(ns.cdb) do
		T.eq(type(v) == "table" and "table" or v, kept[k], k)
	end
	T.eq(#ns.errors, 0)
end)
-- a search finds nothing while the example shows
T.catches(' and (ns.S.q or "") == ""', "")

T.test("an empty log, the log shut on it, a quest picked meanwhile: the example goes with the page", function()
	local ns = open(nil, { filter = function()
		return false
	end })
	part(ns, "Background")
	T.ok(shown(ns):find("The last one", 1, true), "an empty log: the example all the same")
	ns.Hide()
	ns.Show()
	WOW.Advance(1)
	T.eq(shown(ns), "", "shut and opened: none")
	ns = open()
	local own = shown(ns)
	part(ns, "Zone bars")
	ns.PickQuest(3509)
	WOW.Advance(1)
	ns.F.options:Hide()
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. ns.S.sel, "page 3509", "a quest picked: still on it")
	ns.SwapBack()
	WOW.Advance(1)
	T.eq(shown(ns), own, "Back: their list")
	T.eq(#ns.errors, 0)
end)

T.test("a dungeon's mark: a picture or a word, by the name or at the end; each at once, unsaved while it is pointed at", function()
	local ns = open()
	part(ns, "Zone bars")
	local as, where = row(ns, "Show it as"), row(ns, "Where")
	local function now()
		return ns.Setting("headMark") .. " " .. ns.Setting("headMarkAt")
	end
	T.ok(T.Choice(as, "Picture").on and T.Choice(where, "At the end").on, "as it comes")
	enter(T.Choice(as, "Word"))
	T.eq(now(), "word right", "tried")
	T.eq(ns.db.headMark, nil, "not saved")
	leave(T.Choice(as, "Word"))
	T.eq(now(), "icon right")
	T.Choice(as, "Word"):Click()
	T.Choice(where, "By the name"):Click()
	T.eq(now() .. " " .. ns.db.headMark .. " " .. ns.db.headMarkAt, "word name word name", "kept")
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- Background
----------------------------------------
T.test("five backgrounds, each a picture of its own; a side's emblem stands in one of three ways, asked only while one of the two is picked", function()
	local ns = open()
	local p = part(ns, "Background")
	local back, names = row(ns, "Background"), {}
	for i, b in ipairs(back.tiles) do
		names[i] = b.says:GetText()
		named(b, names[i])
		T.near(b:GetTop(), back.tiles[i < 4 and 1 or 4]:GetTop(), TOL, "in its line")
		T.near(b:GetLeft(), back.tiles[(i - 1) % 3 + 1]:GetLeft(), TOL, "under the one over it")
	end
	T.eq(table.concat(names, ", "), "Stone, Old book, Plain, Alliance, Horde")
	local function ways()
		local on = {}
		for _, b in ipairs(p.where.list) do
			on[#on + 1] = p.where:IsVisible() and b.on and b.label:GetText() or nil
		end
		return p.where:IsVisible() and table.concat(on, ",") or "not there"
	end
	T.eq(ways(), "not there")
	tile(back, "lion"):Click()
	T.eq(ns.db.texList .. ": " .. ways(), "lionTop: In the middle")
	enter(p.where.list[2])
	T.eq(ns.Setting("texList") .. " " .. ns.db.texList, "lionSide lionTop", "one pointed at: tried")
	leave(p.where.list[2])
	p.where.list[3]:Click()
	T.eq(ns.db.texList .. ": " .. ways(), "lionBanner: On a flag")
	T.ok(tile(back, "lion").on, "still the Alliance's")
	tile(back, "sign"):Click()
	T.eq(ns.db.texList, "signBanner", "the other side's: the same way")
	tile(back, "coll"):Click()
	WOW.Advance(0.6)
	T.eq(ns.Setting("texList") .. ": " .. ways(), "coll: not there", "gone again")
	tile(back, "lion"):Click()
	T.eq(ns.db.texList, "lionBanner", "and as it stood last")
	T.eq(#ns.errors, 0)
end)
-- a side's background isn't lit
T.catches("return emblem() or ns", "return ns")
-- the emblem's way forgotten with another side's
T.catches("\tlastHow = how or lastHow\n", "")

T.test("behind an open zone's quests: a strength for a zone's map, one for a dungeon's picture; at 0 there is none; one brightness for all of it", function()
	local ns = open(nil, { maps = true })
	part(ns, "Background")
	local function drawn(zone)
		local n = 0
		for _, b in ipairs(ns.F.openBeds) do
			for _, t in ipairs(b:IsVisible() and b.zone == zone and b.m and b.m.pool or {}) do
				n = n + (t:IsShown() and 1 or 0)
			end
		end
		return n > 0
	end
	local map, pic = row(ns, "openMapStrong"), row(ns, "openPicStrong")
	T.eq(map.words:GetText() .. " " .. pic.words:GetText(), "50% 50%", "as they come")
	T.eq(tostring(drawn("Winterspring")) .. tostring(drawn("Stratholme")), "truetrue", "both there")
	ns.Opt.Pick(map.spec, 0)
	WOW.Advance(SOON)
	T.ok(not drawn("Winterspring") and drawn("Stratholme"), "0: no map; the dungeon's stays")
	ns.Opt.Pick(pic.spec, 0)
	WOW.Advance(SOON)
	T.ok(not drawn("Stratholme"))
	ns.Opt.Pick(row(ns, "listLight").spec, 100)
	WOW.Advance(SOON)
	T.eq(ns.ListDark() .. " " .. ns.ZoneDark(), "0 0", "as light as they go, the list's ground and an open zone's")
	T.eq(#ns.errors, 0)
end)
-- a dungeon's picture goes with the zones' maps
T.catches("ns.HeadKind(zone) and pic or 0", "ns.HeadKind(zone) and pic * map or 0")

----------------------------------------
-- The pieces of the list
----------------------------------------
T.test("the bars' pictures are the list's own at their real size, each in its choice and called by it, whatever is picked; a click keeps one", function()
	local ns = open({ headText = 16, headHeight = 10 })
	part(ns, "Zone bars")
	local bars, L, names = row(ns, "Zone bars"), ns.Layout, {}
	for i, b in ipairs(bars.tiles) do
		local r = pictured(b)[1]
		names[i] = r.name:GetText()
		T.eq(r.heads, b.value, names[i] .. ": drawn as it")
		T.near(select(2, r.name:GetFont()), ns.LIST_SIZES.standard.headText * L.k, 1e-6, names[i] .. ": in the size everyone starts with")
		T.near((r.name:GetTop() + r.name:GetBottom()) / 2, (b:GetTop() + b:GetBottom()) / 2, 0.8, names[i] .. ": in the middle of its height")
		T.ok(not r.count:IsShown() and not r.fold:IsShown(), names[i] .. ": no count, no arrow")
	end
	T.eq(table.concat(names, ", "), "Colour map, Old map, Carved stone, Simple")
	T.near(L.zone.font, 16, 1e-6, "the list's own size is as it was")
	tile(bars, "carve"):Click()
	T.eq(ns.db.texHeads, "carve")
	T.ok(tile(bars, "carve").on)
	T.eq(#ns.errors, 0)
end)

T.test("a picture is drawn again in another theme, and takes no mouse", function()
	local ns = open()
	part(ns, "Zone bars")
	local r = pictured(tile(row(ns, "Zone bars"), "line"))[1]
	local was = { r.name:GetTextColor() }
	ns.SetLook("ember")
	ns.RefreshOptions()
	WOW.Advance(1)
	local now, want = { r.name:GetTextColor() }, ns.C.zone
	T.ok(math.abs(now[3] - was[3]) > 0.001 or math.abs(want[3] - was[3]) < 0.001, "its name in the theme's colour")
	T.near(now[1], want[1], 1e-3)
	T.near(now[3], want[3], 1e-3)
	T.ok(not r:IsMouseEnabled(), "no mouse")
end)

----------------------------------------
-- List size
----------------------------------------
T.test("three sizes as pictures of the list, each at its own; under them each size by itself", function()
	local ns = open()
	part(ns, "List size")
	local size, names, pitch = row(ns, "Size"), {}, {}
	for i, b in ipairs(size.tiles) do
		names[i] = b.says:GetText()
		named(b, names[i])
		local rows = pictured(b)
		pitch[i] = rows[2]:GetTop() - rows[3]:GetTop()
	end
	T.eq(table.concat(names, ", "), "Small, Normal, Big")
	T.ok(pitch[1] < pitch[2] and pitch[2] < pitch[3], "closer, usual, wider")
	T.near(pitch[2], ns.U(ns.Layout.row.h), TOL, "at its real size")
	T.SettingsPage(ns, "List size", "Zone bars")
	local high = row(ns, "headHeight")
	T.eq(high.words:GetText(), "20", "Bar height is the height drawn")
	tile(size, "roomy"):Click()
	T.eq(high.words:GetText(), "24")
	T.near(ns.Layout.zone.h, 24, 0.5)
end)

T.test("the settings' pictures of the list aren't drawn while nobody sees them; as they come back they wear what was picked", function()
	local ns = open(nil, { maps = true })
	part(ns, "Zone bars")
	local n, all = nil, {}
	for _, f in ipairs(WOW.frames) do
		if f.still and f.map then
			all[#all + 1] = f
		end
	end
	T.ok(#all > 1, "fixture: their headings")
	ns.ToggleOptions()
	WOW.Advance(1)
	local function painted() -- those drawn in the look worn
		n = 0
		for _, f in ipairs(all) do
			n = n + (f.map.worn == ns.C.worn and 1 or 0)
		end
		return n
	end
	T.eq(painted(), #all, "fixture")
	ns.SetLook("wine")
	WOW.Advance(1)
	T.eq(painted(), 0, "unseen: not drawn")
	ns.ToggleOptions()
	part(ns, "Zone bars")
	WOW.Advance(1)
	T.eq(painted(), #all, "in the new look as they come")
	T.eq(#ns.errors, 0)
end)
-- drawn with the log for the rest of the session
T.catches("if m.row.still and not m.row:IsVisible() then", "if false then")
