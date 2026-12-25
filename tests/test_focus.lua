-- focus: the list's quest icon and tick box (UI/List/RowFocus.lua), as Blizzard's own log row: the icon on every quest,
-- the same tracked or not, lit for the game's focused (super-tracked) quest; its click as the game's quest icon click
-- (focus, tracking first; shift untracks; again stops), the watch limit, the tick box, the row menu, the geometry.
local SIDE = 6184

-- The game's super-track, as the client keeps it: a change fires SUPER_TRACKING_CHANGED.
local function stubSuperTrack()
	local st = { id = 0, sets = 0 }
	C_SuperTrack = {
		GetSuperTrackedQuestID = function()
			return st.id
		end,
		SetSuperTrackedQuestID = function(id)
			st.id, st.sets = id, st.sets + 1
			WOW.Fire("SUPER_TRACKING_CHANGED")
		end,
		ClearAllSuperTracked = function()
			st.id = 0
			WOW.Fire("SUPER_TRACKING_CHANGED")
		end,
	}
	return st
end

local function open(sel)
	T.MockLog()
	C_QuestLog.AddQuestWatch(6184) -- two tracked quests
	C_QuestLog.AddQuestWatch(6804)
	local st = stubSuperTrack()
	local ns = T.Load({ cdb = { selected = sel or SIDE } })
	ns.Show()
	WOW.RunTimers()
	return ns, st
end

local rowFor = T.rowFor

local function quests(ns)
	local out = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			out[#out + 1] = row
		end
	end
	return out
end

local function click(ns, id, part, button)
	WOW.RunScript(rowFor(ns, id)[part], "OnClick", button or "LeftButton")
	WOW.RunTimers()
end

local function withShift(fn)
	local was = IsShiftKeyDown
	IsShiftKeyDown = function()
		return true
	end
	fn()
	IsShiftKeyDown = was
end

T.test("every quest row: the game's quest icon in the slot, the same tracked or not; the tick box ticked when tracked", function()
	local ns = open()
	local rows = quests(ns)
	T.ok(#rows > 3, "quest rows drawn")
	local sawTracked, sawUntracked = false, false
	for _, row in ipairs(rows) do
		local q = row.data.q
		T.ok(row.poi:IsShown() and row.box:IsShown(), "icon and box on " .. q.id)
		T.eq(row.poiDisc:GetAtlas(), "UI-QuestPoi-QuestNumber", "not lit")
		T.eq(row.poiGlyph:GetAtlas(), q.ready and "UI-QuestIcon-TurnIn-Normal" or "Quest-In-Progress-Icon-yellow")
		T.eq((row.poiDisc:GetVertexColor()), 1, "no tint: untracked looks the same")
		T.eq(row.check:IsShown(), ns.IsTracked(q.id), "the tick follows tracking")
		T.eq(row.checkShade:IsShown(), row.check:IsShown(), "its shade with it")
		T.ok(not row.poiGlow:IsShown(), "no glow")
		sawTracked = sawTracked or ns.IsTracked(q.id)
		sawUntracked = sawUntracked or not ns.IsTracked(q.id)
	end
	T.ok(sawTracked and sawUntracked, "the log has both")
end)
-- an untracked quest's box keeps the tick's shade
T.catches("\t\trow.checkShade:SetShown(q.tracked and true or false)\n", "")

T.test("icon click: an untracked quest is tracked and focused; again stops focusing (still tracked)", function()
	local ns, st = open()
	local id
	for _, row in ipairs(quests(ns)) do
		if not ns.IsTracked(row.data.q.id) then
			id = row.data.q.id
		end
	end
	T.ok(id, "an untracked quest")
	local sel = ns.S.sel
	click(ns, id, "poi")
	T.ok(ns.IsTracked(id), "tracked first")
	T.eq(st.id, id, "focused")
	T.eq(ns.S.sel, sel, "the icon doesn't select")
	local row = rowFor(ns, id)
	T.eq(row.poiDisc:GetAtlas(), "UI-QuestPoi-QuestNumber-SuperTracked", "lit")
	T.ok(row.poiGlow:IsShown(), "its glow")
	T.ok(row.check:IsShown(), "ticked")
	click(ns, id, "poi")
	T.eq(st.id, 0, "stopped")
	T.ok(ns.IsTracked(id), "still tracked")
	T.eq(rowFor(ns, id).poiDisc:GetAtlas(), "UI-QuestPoi-QuestNumber", "unlit")
end)
-- the quest icon focuses an untracked quest without tracking it
T.catches("else\n\t\tns.ToggleTrack(id)\n\tend", "end")

T.test("shift-click on a tracked quest's icon untracks it without focusing; on an untracked one tracks and focuses", function()
	local ns, st = open()
	local id
	for _, row in ipairs(quests(ns)) do
		if ns.IsTracked(row.data.q.id) then
			id = row.data.q.id
		end
	end
	withShift(function()
		click(ns, id, "poi")
	end)
	T.ok(not ns.IsTracked(id), "untracked")
	T.eq(st.sets, 0, "not focused")
	withShift(function()
		click(ns, id, "poi")
	end)
	T.ok(ns.IsTracked(id) and st.id == id, "tracked and focused")
end)

T.test("at the watch limit the icon still focuses, untracked, and the game's red line says why", function()
	local ns, st = open()
	Constants.QuestWatchConsts.MAX_QUEST_WATCHES = #WOW.watches
	local id
	for _, row in ipairs(quests(ns)) do
		if not ns.IsTracked(row.data.q.id) then
			id = row.data.q.id
		end
	end
	click(ns, id, "poi")
	T.eq(st.id, id, "focused")
	T.ok(not ns.IsTracked(id), "not tracked")
	T.eq(WOW.redLines[1][1], OBJECTIVES_WATCH_TOO_MANY)
	local row = rowFor(ns, id)
	T.ok(row.poiGlow:IsShown() and not row.check:IsShown(), "lit, its box empty")
end)

T.test("a new player's watches can't be removed (the game's own check, as CQT)", function()
	QuestUtil.CanRemoveQuestWatch = function() -- the game's own check: false in the New Player Experience
		return false
	end
	local ns = open()
	T.ok(ns.IsTracked(SIDE))
	T.eq(ns.F.track:IsEnabled(), false, "the footer's Track greyed on a held watch (SIDE: tracked and selected)")
	local held
	for _, row in ipairs(quests(ns)) do
		if ns.IsTracked(row.data.q.id) then
			held = row.data.q.id
		end
	end
	T.eq(ns.TrackClick(held), false, "the tick box can't untrack it")
	withShift(function()
		click(ns, held, "poi")
	end)
	T.ok(ns.IsTracked(held), "nor the icon's shift-click: still tracked")
	local m = T.FakeMenu()
	WOW.RunScript(rowFor(ns, held), "OnClick", "RightButton")
	T.eq(m.Find(m.items, "Untrack").enabled, false, "the row menu's Untrack greyed")
	QuestUtil.CanRemoveQuestWatch = function()
		return true
	end
	T.eq(ns.TrackClick(held), true)
	T.ok(not ns.IsTracked(held), "untracked once the game allows it")
end)
-- a new player's watch untracked
T.catches("if not canUntrack() then", "if false then")

T.test("focus set elsewhere (the tracker, the map) lights the row; the tick box tracks and untracks", function()
	local ns = open()
	local row = quests(ns)[2]
	local id = row.data.q.id
	C_SuperTrack.SetSuperTrackedQuestID(id)
	T.eq(rowFor(ns, id).poiDisc:GetAtlas(), "UI-QuestPoi-QuestNumber-SuperTracked")
	local was = ns.IsTracked(id)
	click(ns, id, "box")
	T.eq(ns.IsTracked(id), not was)
	T.eq(rowFor(ns, id).check:IsShown(), not was)
	click(ns, id, "box")
	T.eq(ns.IsTracked(id), was)
end)

T.test("the row menu: Focus after Track, which focuses without tracking; then Stop focusing", function()
	local ns, st = open()
	local items
	MenuUtil = { CreateContextMenu = function(_, gen)
		items = {}
		local root = {}
		local function add(it)
			items[#items + 1] = it
			return { SetEnabled = function() end }
		end
		function root:CreateTitle(text)
			return add({ text = text })
		end
		function root:CreateButton(text, fn)
			return add({ text = text, fn = fn })
		end
		function root:CreateDivider()
			return add({ text = "--" })
		end
		gen(nil, root)
	end }
	local id
	for _, row in ipairs(quests(ns)) do
		if not ns.IsTracked(row.data.q.id) then
			id = row.data.q.id
		end
	end
	click(ns, id, "poi", "RightButton")
	T.eq(items[2].text, "Track")
	T.eq(items[3].text, "Focus")
	items[3].fn()
	T.eq(st.id, id)
	T.ok(not ns.IsTracked(id), "the menu's Focus tracks nothing (as Blizzard's)")
	click(ns, id, "box", "RightButton")
	T.eq(items[3].text, "Stop focusing")
	items[3].fn()
	T.eq(st.id, 0)
end)

T.test("geometry: the box ends the row at padR, the chain after the name, both 4 before the box", function()
	local ns = open()
	local L, k = ns.Layout, ns.Layout.k
	local Q = L.quest
	local id -- a row with nothing else at its right
	for _, row in ipairs(quests(ns)) do
		if not id and (row.right:GetText() or "") == "" and not row.types[1]:IsShown() then
			id = row.data.q.id
		end
	end
	T.ok(id, "a plain row")
	ns.Questie.HasChain = function(qid)
		return qid == id
	end
	ns.RenderList()
	local row = rowFor(ns, id)
	local rowR = row:GetRight() / k
	-- the soft box (RowArt.lua): 3 / 4 of its art, at its button's middle
	local art = row.box.fill
	local mid, half = (art:GetLeft() + art:GetRight()) / 2 / k, art:GetWidth() / k * 3 / 8
	T.near(half * 2, Q.box.w, 0.01, "as wide as pictured")
	T.near(mid + half, rowR - Q.padR, 0.01, "the box at padR")
	T.ok(row.chain:IsShown(), "chained")
	local titleR = row.title:GetLeft() / k + row.title:GetWidth() / k
	titleR = titleR + (row.tag:IsShown() and row.tag:GetStringWidth() / k or 0)
	T.near(row.chain:GetLeft() / k, titleR + Q.link, 0.01, "the chain right after the name (round 49, \"72\")")
	T.ok(row.chain:GetRight() / k <= rowR - Q.padR - Q.box.w - Q.box.gap + 0.01, "and 4 before the box at the most")
	T.near(row.poiDisc:GetLeft() / k + row.poiDisc:GetWidth() / k / 2, row:GetLeft() / k + Q.padL + Q.ready.w / 2,
		0.01, "the icon centred in the slot")
end)

T.test("our own focus change is read at once, before the game's event (the icon's tooltip after a click)", function()
	local ns, st = open()
	ns.FocusedQuest() -- cached
	C_SuperTrack.SetSuperTrackedQuestID = function(id)
		st.id = id -- the event comes later
	end
	C_SuperTrack.ClearAllSuperTracked = function()
		st.id = 0
	end
	ns.FocusClick(6184)
	T.eq(ns.FocusedQuest(), 6184, "focused at once")
	ns.FocusClick(6184)
	T.eq(ns.FocusedQuest(), nil, "stopped at once")
end)

T.test("zone headers: the arrow, the name, a thin line, the count at the row's end; quest icons under the arrow", function()
	local ns = open()
	local L = ns.Layout
	local Z = L.zone
	local zone
	for _, row in ipairs(ns.F.rows) do
		if not zone and row:IsShown() and row.data.kind == "zone" then
			zone = row
		end
	end
	local function at(o)
		return T.box(ns, o, zone)
	end
	local fold, name, line, count = at(zone.fold), at(zone.name), at(zone.rule), at(zone.count)
	T.near(fold.x, Z.padL, 0.01)
	T.near(name.x, Z.x, 0.01, "the name after its arrow")
	T.near(count.x + count.w / 2, zone:GetWidth() / L.k - L.quest.padR - L.quest.box.w / 2, 0.01, "the count over the tick boxes")
	T.near(line.x, name.x + name.w + Z.line.gap, 0.01, "the line clear of the name")
	T.near(line.x + line.w, count.x - Z.line.gap, 0.01, "and of the count")
	for _, scale in ipairs({ 100, 90, 115 }) do -- the window's sizes
		ns.KeepSettings({ scale = scale })
		local pixels = zone.rule:GetHeight() / L.k / ns.Pixel()
		T.near(pixels, math.floor(pixels + 0.5), 1e-6, scale .. "%: whole screen pixels, so no line is thinner than the next")
		T.near(pixels, Z.line.h / ns.Pixel(), 0.5 + 1e-6, "as near its size as they come")
	end
	ns.KeepSettings({ scale = 100 })
	T.ok(line.w > 50, "between the two")
	local g = zone.rule._calls.SetGradient
	T.ok(g[1] == "HORIZONTAL" and g[2].a > g[3].a, "fading toward the count")
	local q = quests(ns)[1]
	local disc = T.box(ns, q.poiDisc, q)
	T.near(disc.x + disc.w / 2, L.quest.padL + L.quest.ready.w / 2, 0.01)
	T.near(disc.x + disc.w / 2, fold.x + fold.w / 2, 0.01, "a quest's icon in line with its zone's arrow")
	T.near(T.box(ns, q.level, q).x, name.x, 0.01, "a quest's level in line with its zone's name")
end)
-- a quest's level out of line with its zone's name
T.catches("level = { x = L.zone.x", "level = { x = px(66)")
-- a zone's arrow left of its quests' icons
T.catches("padL = px(33 - 19 / 2", "padL = px(18")
-- a heading's line a fraction of a pixel thick: uneven from row to row
T.catches("return math.max(ns.Pixel(), ns.Whole(v))", "return v")

-- The user, 23 Dec 2026: "dungeons ... and group quests, they're all flush ... That's the way all of them should be."
T.test("every quest's level starts right after its icon and its title right after that, with a letter or not", function()
	local ns = open()
	local V, seen = ns.Layout.quest.level, {}
	for _, q in ipairs(quests(ns)) do
		local level, title = T.box(ns, q.level, q), T.box(ns, q.title, q)
		local text = q.level:GetText()
		seen[text:find("%a%]$") and "letter" or text:find("%+%]$") and "group" or "plain"] = true
		T.near(level.x, V.x, 0.01, text .. ": the level at the same place")
		T.near(level.w, q.level:GetStringWidth() / ns.Layout.k, 0.01, text .. ": as wide as its text")
		T.near(title.x - (level.x + level.w), V.gap, 0.01, text .. ": the same gap to its title")
	end
	T.ok(seen.letter and seen.plain, "dungeon and plain quests both in view")
	-- round 50, "Lined up, a little air": from the icon's ring to the level's bracket, which starts 2 px into its text
	local Q = ns.Layout.quest
	local after = V.x + ns.Px(2) - (Q.padL + Q.ready.w / 2 + Q.poi.ring / 2)
	T.near(after, ns.Px(16), ns.Px(1), "16 px of room after a quest's icon")
end)
-- a level with no letter leaves a gap before the title
T.catches('.level, "RIGHT", U(Q.level.gap', ', "LEFT", U(Q.x')

-- The arrow: down while its zone is open, right while shut; it turns only on the heading you click.
T.test("a zone's arrow turns as its heading is clicked, and only then", function()
	local ns = open()
	local function heads()
		local out = {}
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() and row.data.kind == "zone" then
				out[#out + 1] = row
			end
		end
		table.sort(out, function(a, b)
			return a.idx < b.idx
		end)
		return out
	end
	local SHUT = math.pi / 2
	local row = heads()[1]
	local zone = row.data.zone
	T.eq(row.fold:GetRotation(), 0, "open: down")
	row:Click()
	T.eq(ns.cdb.closed[zone], true)
	T.eq(row.fold:GetRotation(), 0, "on its way")
	WOW.Advance(0.05)
	local part = row.fold:GetRotation()
	T.ok(part > 0 and part < SHUT, "turning")
	T.eq(row.foldShade:GetRotation(), part, "its shade with it")
	ns.RenderList() -- a redraw meanwhile
	WOW.Advance(0.3)
	T.near(row.fold:GetRotation(), SHUT, 1e-9, "shut: right")
	for _, other in ipairs(heads()) do
		T.eq(other.fold:GetRotation(), other.data.open and 0 or SHUT, other.data.zone .. ": as its zone is")
	end
	row:Click()
	ns.Hide() -- mid-turn
	ns.Show()
	WOW.Advance(0.3)
	T.eq(heads()[1].fold:GetRotation(), 0, "open again")
	ns.F.fold:Click() -- every zone at once: no turning
	for _, other in ipairs(heads()) do
		T.near(other.fold:GetRotation(), SHUT, 1e-9, other.data.zone .. ": shut at once")
	end
	local first, second = heads()[1], heads()[3]
	second:Click()
	WOW.Advance(0.3)
	first:Click()
	WOW.Advance(0.05)
	T.ok(first.fold:GetRotation() > 0, "fixture: still turning")
	for _, other in ipairs(heads()) do -- one further down, before the first has finished
		if other.idx > first.idx and not other.data.open then
			second = other
		end
	end
	second:Click()
	T.eq(first.fold:GetRotation(), 0, "the last one's done at once")
	WOW.Advance(0.3)
	T.eq(second.fold:GetRotation(), 0, "and this one turns")
end)
-- zones' arrows turning though nobody clicked them
T.catches("K.clicked == r.zone and ", "")
-- a zone's arrow stuck half way when another heading is clicked at once
T.catches("settle() -- another heading", "-- another heading")

T.test("one read of the game's focus (ns.SuperTracked): the list keeps it until SUPER_TRACKING_CHANGED", function()
	local ns, st = open()
	T.eq(ns.FocusedQuest(), nil, "no focus: nil (the game's 0 read through ns.SuperTracked)")
	st.id = SIDE -- changed with no event yet: the list keeps what it read
	T.eq(ns.SuperTracked(), SIDE, "read now")
	T.eq(ns.FocusedQuest(), nil, "kept until the event")
	local reads, read = 0, ns.SuperTracked
	ns.SuperTracked = function()
		reads = reads + 1
		return read()
	end
	WOW.Fire("SUPER_TRACKING_CHANGED")
	T.eq(ns.FocusedQuest(), SIDE, "read again after the event")
	local n = reads
	T.ok(n >= 1, "through ns.SuperTracked")
	for _ = 1, 5 do
		ns.FocusedQuest()
	end
	T.eq(reads, n, "then kept: no read per row")
	C_SuperTrack.GetSuperTrackedQuestID = function()
		error("not here")
	end
	T.eq(ns.SuperTracked(), nil, "an error: none")
end)
-- the list reads the game's focus itself (not ns.SuperTracked)
T.catches("known = ns.SuperTracked()", "known = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID() or nil")

