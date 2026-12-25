-- pagelist: Settings > Quest list (UI/Options/PageList.lua; the user's pick, 24 Dec 2026, docs/decisions/settings.md) in its three
-- parts: Background and Zone headings on an example list (UI/List/ListSample.lua), so each choice shows whatever is in the log;
-- Size and spacing on the player's own, the size pointed at lit in it (UI/Options/OptionsLight.lua); every picture a piece of the
-- real list (UI/List/ListPiece.lua). Nothing of the example is the player's: no click, no count, no fold, nothing saved.
local TOL = 0.01
local SOON = 0.6 -- by then what the settings do is there (Core/Motion.lua)

local function open(db, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	T.FakeQuestie()
	if db then
		db.schema = 3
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
	return T.SettingsPage(ns, "Quest list", name)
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
T.test("Background and Zone headings show an example list: a zone and a dungeon open, and one of each kind of place; the sizes the player's own", function()
	local ns = open()
	ns.S.listPos = 40
	ns.DrawRows()
	local own, was = shown(ns), ns.S.listPos
	T.eq(was, 40, "fixture: they had scrolled")
	part(ns, "Background")
	T.eq(ns.S.listPos, 0, "the example from its top")
	T.eq(shown(ns), "Winterspring / - Winterfall Runners / Stratholme / - The Flesh Does Not Lie")
	T.eq(ns.F.all.count:GetText(), ns.M.count .. "/" .. ns.M.max, "the player's own count over it")
	part(ns, "Zone headings")
	T.eq(shown(ns), "Moonglade / - Rabine Saturna / - Wasteland / Stratholme / - The Flesh Does Not Lie / - The Active Agent / "
		.. "Molten Core / Warsong Gulch")
	local marks = {}
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.kind == "zone" then
			marks[#marks + 1] = r.data.tag or "none"
		end
	end
	part(ns, "Size and spacing")
	T.eq(shown(ns), own, "the player's own")
	part(ns, "Background")
	T.SettingsPage(ns, "General")
	T.eq(shown(ns) .. tostring(ns.S.listPos), own .. tostring(was), "another page: their list, where it was")
	T.eq(#ns.errors, 0)
end)
-- the player's place in their list lost to the example
T.catches("\t\tplace = S.listPos\n", "\t\tplace = 0\n")

T.test("their place in the list comes back whichever goes first, the example or what a setting pointed at shows", function()
	for _, first in ipairs({ "peek", "example" }) do
		local ns = open()
		ns.S.listPos = 40
		ns.PeekList("open")
		ns.S.listPos = 10 -- as far as the folded one goes
		ns.Opt.ShowLog("grounds")
		T.eq(ns.S.listPos, 0, "the example from its top")
		if first == "peek" then
			ns.PeekList(nil)
			T.eq(ns.S.listPos, 0, "still")
			ns.Opt.ShowLog(nil)
		else
			ns.Opt.ShowLog(nil)
			ns.PeekList(nil)
		end
		T.eq(ns.S.listPos, 40, first .. " first")
	end
end)
-- each puts it back by itself
T.catches("elseif place and not next(by) then", "elseif place then")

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
			T.ok(ns.ListKit.Sampled() and shown(ns):find("Winterfall Runners"), "the example")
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
	part(ns, "Zone headings")
	local kinds = {}
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.q then
			kinds[#kinds + 1] = r.data.q.level .. " " .. ns.QuestKind(r.data.q)
		end
	end
	part(ns, "Size and spacing")
	C_PlayerInfo, GetDifficultyColor, GetQuestDifficultyColor = nil, nil, byLevel
	T.eq(table.concat(kinds, ", "), "55 normal, 57 normal, 60 hard, 60 hard", "by their level, for a player of 56")
	T.eq(asked, 0)
	T.eq(#ns.errors, 0)
end)
-- the example's quests all as at your level
T.catches("if q.id and q.id < 1", "if false")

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
	part(ns, "Zone headings")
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
	T.ok(shown(ns):find("Winterspring", 1, true), "an empty log: the example all the same")
	ns.Hide()
	ns.Show()
	WOW.Advance(1)
	T.eq(shown(ns), "", "shut and opened: none")
	ns = open()
	local own = shown(ns)
	part(ns, "Zone headings")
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

T.test("each choice of the two parts changes what the example shows, at once and unsaved while it is pointed at", function()
	local ns = open()
	part(ns, "Background")
	for _, name in ipairs({ "openMaps", "openPics" }) do
		local n = 0
		for _, b in ipairs(ns.ListKit.beds or {}) do
			n = n + (b:IsShown() and 1 or 0)
		end
		T.ok(row(ns, name).on, name .. ": on")
	end
	local leaf = part(ns, "Zone headings")
	T.ok(leaf:IsVisible())
	local function band()
		for _, r in ipairs(ns.F.rows) do
			if r:IsShown() and r.data.zone == "Stratholme" then
				return r
			end
		end
	end
	local marks, icon = row(ns, "Mark"), band().badge
	T.ok(tile(marks, "icon right").on, "the icon at the right, as it comes")
	enter(tile(marks, "word name"))
	T.eq(ns.Setting("headMark") .. " " .. ns.Setting("headMarkAt"), "word name", "tried")
	T.eq(ns.db.headMark, nil, "not saved")
	leave(tile(marks, "word name"))
	T.eq(ns.Setting("headMark") .. " " .. ns.Setting("headMarkAt"), "icon right")
	tile(marks, "word right"):Click()
	T.eq(ns.Setting("headMark") .. " " .. ns.Setting("headMarkAt") .. " " .. ns.db.headMark, "word right word", "kept")
	T.ok(tile(marks, "word right").on and not tile(marks, "icon right").on)
	T.ok(icon == nil or band() ~= nil)
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- Background
----------------------------------------
T.test("five backgrounds, a side's emblem in one of three ways; the emblem faint till one of the two is picked; each wears its own", function()
	local ns = open()
	part(ns, "Background")
	local back, how = row(ns, "Background"), row(ns, "Emblem")
	local names = {}
	for i, b in ipairs(back.tiles) do
		names[i] = b.says:GetText()
		named(b, names[i])
		T.near(b:GetTop(), back.tiles[1]:GetTop(), TOL, "one line")
	end
	T.eq(table.concat(names, ", "), "Stone, Old book, Plain, Alliance, Horde")
	T.near(back.tiles[1]:GetLeft(), back.tiles[1]:GetParent():GetLeft() , TOL, "from the page's left")
	local set = how:GetParent()
	T.eq(tostring(how.cover:IsShown()) .. " " .. set.note:GetText(), "true For Alliance and Horde")
	tile(back, "lion"):Click()
	T.eq(ns.db.texList, "lionTop")
	T.eq(tostring(how.cover:IsShown()) .. " " .. set.note:GetText(), "false How the lion is shown")
	T.Choice(how, "Banner"):Click()
	T.eq(ns.db.texList, "lionBanner")
	T.ok(tile(back, "lion").on, "still the Alliance's")
	tile(back, "sign"):Click()
	T.eq(ns.db.texList, "signBanner", "the other side's: shown the same way")
	T.eq(set.note:GetText(), "How the crest is shown")
	for look, file in pairs({ book = ns.Logic.TEX_ART.book, sign = ns.Logic.TEX_ART.signBanner, lion = ns.Logic.TEX_ART.lionBanner }) do
		local art = tile(back, look).surf.art
		T.eq(tostring(art:GetTexture()):match("(%w+)$"), file, look)
		T.near(art._calls.SetTexCoord[3], 0, 1e-6, look .. ": the whole of it")
		T.near(art._calls.SetTexCoord[4], 1, 1e-6, look)
	end
	tile(back, "coll"):Click()
	T.eq(ns.Setting("texList"), "coll")
	T.ok(how.cover:IsShown(), "faint again")
	tile(back, "lion"):Click()
	T.eq(ns.db.texList, "lionBanner", "and as it stood last")
	T.eq(#ns.errors, 0)
end)
-- a side's background isn't lit
T.catches("return emblem() or ns", "return ns")
-- the emblem's way forgotten with another side's
T.catches("\tlastHow = how or lastHow\n", "")

T.test("open zones: two switches and two sliders; the strength waits for one switch, the darkness for headings with a picture", function()
	local ns = open()
	part(ns, "Background")
	local maps, pics, dark, strong = row(ns, "openMaps"), row(ns, "openPics"), row(ns, "texOpenDark"), row(ns, "texOpenStrong")
	T.ok(not dark.cover:IsShown() and not strong.cover:IsShown())
	maps:Click()
	T.ok(not strong.cover:IsShown(), "one is enough")
	pics:Click()
	T.eq(tostring(strong.cover:IsShown()) .. " " .. strong:GetParent().note:GetText(), "true Turn one on first")
	ns.KeepSettings({ texHeads = "line" })
	ns.Opt.Refresh()
	T.eq(tostring(dark.cover:IsShown()) .. " " .. dark:GetParent().note:GetText(), "true Not with Simple headings")
end)

----------------------------------------
-- The pieces of the list
----------------------------------------
T.test("the headings' pictures are the list's own rows at their real size, each in its choice, whatever is picked; a click keeps one", function()
	local ns = open({ headText = 16, headHeight = 10 })
	part(ns, "Zone headings")
	local heads, L = row(ns, "Zone headings"), ns.Layout
	local names = {}
	for i, b in ipairs(heads.tiles) do
		names[i] = b.says:GetText()
		named(b, names[i])
		local rows = pictured(b)
		T.eq(#rows .. " " .. rows[1].data.zone .. " " .. rows[2].data.zone, "2 Moonglade Stratholme", names[i])
		T.eq(rows[1].heads, b.value, names[i] .. ": drawn as it")
		T.near(select(2, rows[1].name:GetFont()), ns.LIST_SIZES.standard.headText * L.k, 1e-6, names[i] .. ": in the size everyone starts with")
		T.ok(rows[2].name:GetLeft() >= b:GetLeft() and rows[2].name:GetTop() <= b:GetTop(), names[i] .. ": its name whole in it")
	end
	T.eq(table.concat(names, ", "), "Colour map, Old map, Carved stone, Simple")
	T.eq(L.listSize or ns.Setting("headText"), L.listSize or 16, "the list's own size is as it was")
	T.near(L.zone.font, 16, 1e-6)
	tile(heads, "carve"):Click()
	T.eq(ns.db.texHeads, "carve")
	T.ok(tile(heads, "carve").on)
	T.eq(#ns.errors, 0)
end)

T.test("a picture is drawn again in another theme, and takes no mouse", function()
	local ns = open()
	part(ns, "Zone headings")
	local b = tile(row(ns, "Zone headings"), "line")
	local r = pictured(b)[1]
	local was = { r.name:GetTextColor() }
	ns.SetLook("ember")
	ns.RefreshOptions()
	WOW.Advance(1)
	local now = { r.name:GetTextColor() }
	local want = ns.C.zone
	T.ok(math.abs(now[3] - was[3]) > 0.001 or math.abs(want[3] - was[3]) < 0.001, "its name in the theme's colour")
	T.near(now[1], want[1], 1e-3)
	T.near(now[3], want[3], 1e-3)
	T.ok(not r:IsMouseEnabled(), "no mouse")
end)

----------------------------------------
-- Size and spacing
----------------------------------------
T.test("three sizes as pictures of the list, each at its own; the seven sizes under their names, in two groups", function()
	local ns = open()
	part(ns, "Size and spacing")
	local size, names, pitch = row(ns, "Size"), {}, {}
	for i, b in ipairs(size.tiles) do
		names[i] = b.says:GetText()
		named(b, names[i])
		local rows = pictured(b)
		pitch[i] = rows[2]:GetTop() - rows[3]:GetTop()
	end
	T.eq(table.concat(names, ", "), "Compact, Standard, Roomy")
	T.ok(pitch[1] < pitch[2] and pitch[2] < pitch[3], "closer, usual, wider")
	T.near(pitch[2], ns.U(ns.Layout.row.h), TOL, "at its real size")
	local left, right = row(ns, "headText"):GetParent():GetLeft(), row(ns, "questText"):GetParent():GetLeft()
	for field, x in pairs({ headText = left, headHeight = left, zoneGap = left, questText = right, listGap = right, questPad = right,
		questIndent = right }) do
		T.near(row(ns, field):GetParent():GetLeft(), x, TOL, field)
	end
	T.ok(left < right)
	local high = row(ns, "headHeight")
	T.eq(high.words:GetText(), "20", "Height is the height drawn")
	tile(size, "roomy"):Click()
	T.eq(high.words:GetText(), "24")
	T.near(ns.Layout.zone.h, 24, 0.5)
end)

T.test("a quest's size pointed at with every zone shut opens one to see it on; then as it was", function()
	local ns = open()
	for _, zone in ipairs(ns.M.zones) do
		ns.cdb.closed[zone] = true
	end
	ns.RenderList()
	part(ns, "Size and spacing")
	T.ok(not shown(ns):find("- ", 1, true), "fixture: every zone folded")
	local gap = row(ns, "listGap")
	enter(gap)
	T.ok(shown(ns):find("- ", 1, true), "a zone open")
	leave(gap)
	WOW.RunScript(gap:GetParent(), "OnLeave")
	WOW.Advance(0.1)
	T.ok(not shown(ns):find("- ", 1, true), "folded again")
	T.ok(ns.cdb.closed[ns.M.zones[1]], "nothing of it saved")
end)
-- a quest's size pointed at with every zone shut shows nothing
T.catches("\t\tns.PeekList(on.peek)\n", "")

T.test("a size pointed at is lit in the list exactly where it is, follows it as it changes, and goes with the pointer", function()
	local ns = open()
	part(ns, "Size and spacing")
	-- The lit pieces on frame `on`: { x, y, w, h } in the picture's pixels.
	local function lit(on)
		local out = {}
		local function look(f)
			for _, c in ipairs({ f:GetChildren() }) do
				if c.boxes and c:IsShown() and c:GetAlpha() > 0.99 then
					for _, b in ipairs(c.boxes) do
						if b:IsShown() then
							out[#out + 1] = T.box(ns, b, on)
						end
					end
				end
			end
		end
		look(on)
		return out
	end
	local list = ns.F.list
	T.eq(#lit(list), 0)
	local high = row(ns, "headHeight"):GetParent()
	enter(high)
	local zones = {}
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.kind == "zone" then
			zones[#zones + 1] = T.box(ns, r, list)
		end
	end
	local got = lit(list)
	T.eq(#got, #zones, "each heading's bar")
	for i, z in ipairs(zones) do
		T.near(got[i].y, z.y, 0.02, "from its top")
		T.near(got[i].h, z.h, 0.02, "as high")
	end
	WOW.RunScript(row(ns, "headHeight"), "OnMouseWheel", 1)
	WOW.Advance(SOON)
	T.near(lit(list)[1].h, zones[1].h + ns.SETTINGS.headHeight.step, 0.6, "higher with it")
	leave(high)
	T.eq(#lit(list), 0, "gone")
	for _, field in ipairs({ "headText", "zoneGap", "questText", "listGap", "questPad", "questIndent" }) do
		local r = row(ns, field):GetParent()
		enter(r)
		T.ok(#lit(list) > 0, field .. ": lit")
		leave(r)
	end
	-- the gap between zones: over each heading but the first, where one zone's ground ends and the next one's map begins
	ns.KeepSettings({ zoneGap = 10 })
	WOW.Advance(SOON)
	ns.S.listPos = 0
	ns.DrawRows()
	local gap = row(ns, "zoneGap"):GetParent()
	enter(gap)
	zones = {}
	for _, r in ipairs(ns.F.rows) do
		if r:IsShown() and r.data.kind == "zone" then
			zones[#zones + 1] = T.box(ns, r, list)
		end
	end
	got = lit(list)
	T.eq(#got, #zones - 1, "one before each heading but the first")
	T.near(got[1].h, 10, 0.02, "as high as it is")
	T.near(got[1].y + got[1].h, zones[2].y - ns.Layout.zone.over, 0.02, "down to the next heading's map")
	leave(gap)
	T.eq(#ns.errors, 0)
end)

T.test("the settings' pictures of the list aren't drawn while nobody sees them; as they come back they wear what was picked", function()
	local ns = open()
	part(ns, "Zone headings")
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
	part(ns, "Zone headings")
	WOW.Advance(1)
	T.eq(painted(), #all, "in the new look as they come")
	T.eq(#ns.errors, 0)
end)
-- drawn with the log for the rest of the session
T.catches("if m.row.still and not m.row:IsVisible() then", "if false then")
