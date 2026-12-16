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
		T.eq(row.boxArt:GetAtlas(), "questlog-icon-ticksquare")
		T.ok(not row.poiGlow:IsShown(), "no glow")
		sawTracked = sawTracked or ns.IsTracked(q.id)
		sawUntracked = sawUntracked or not ns.IsTracked(q.id)
	end
	T.ok(sawTracked and sawUntracked, "the log has both")
end)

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
	Constants = { QuestWatchConsts = { MAX_QUEST_WATCHES = #WOW.watches } }
	C_QuestLog.GetNumQuestWatches = function()
		return #WOW.watches
	end
	QUEST_WATCH_TOO_MANY = "You can only track %d quests."
	local said = {}
	UIErrorsFrame = { AddMessage = function(_, text)
		said[#said + 1] = text
	end }
	local id
	for _, row in ipairs(quests(ns)) do
		if not ns.IsTracked(row.data.q.id) then
			id = row.data.q.id
		end
	end
	click(ns, id, "poi")
	T.eq(st.id, id, "focused")
	T.ok(not ns.IsTracked(id), "not tracked")
	T.eq(said[1], ("You can only track %d quests."):format(#WOW.watches))
	local row = rowFor(ns, id)
	T.ok(row.poiGlow:IsShown() and not row.check:IsShown(), "lit, its box empty")
end)

T.test("with no watch limit given the game's own 25 holds; a new player's watches can't be removed (as CQT)", function()
	QuestUtil.CanRemoveQuestWatch = function() -- the game's own check: false in the New Player Experience
		return false
	end
	local ns = open()
	C_QuestLog.GetNumQuestWatches = function()
		return 25
	end
	QUEST_WATCH_TOO_MANY = "You can only track %d quests."
	local said = {}
	UIErrorsFrame = { AddMessage = function(_, text)
		said[#said + 1] = text
	end }
	local free
	for _, row in ipairs(quests(ns)) do
		if not ns.IsTracked(row.data.q.id) then
			free = row.data.q.id
		end
	end
	T.eq(ns.ToggleTrack(free), false, "nothing added at 25")
	T.ok(not ns.IsTracked(free))
	T.eq(said[1], "You can only track 25 quests.")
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

T.test("geometry: the box ends the row at padR, the chain 4 before it, the title's room 4 before the chain", function()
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
	T.near(row.boxArt:GetRight() / k, rowR - Q.padR, 0.01, "the box at padR")
	T.near(row.boxArt:GetWidth() / k, Q.box.w, 0.01)
	T.ok(row.chain:IsShown(), "chained")
	T.near(row.chain:GetRight() / k, rowR - Q.padR - Q.box.w - Q.box.gap, 0.01, "the chain 4 before the box")
	local titleR = row.title:GetLeft() / k + row.title:GetWidth() / k
	T.ok(titleR <= row.chain:GetLeft() / k - Q.box.gap + 0.01, "the title stops 4 before the chain")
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

T.test("zone headers: the count beside the name, no rule; quest rows half a fold button further in", function()
	local ns = open()
	local L, k = ns.Layout, ns.Layout.k
	local zone
	for _, row in ipairs(ns.F.rows) do
		if not zone and row:IsShown() and row.data.kind == "zone" then
			zone = row
		end
	end
	T.near(zone.count:GetLeft() / k, zone.name:GetRight() / k + L.zone.countGap, 0.01, "the count after the name")
	T.ok(not zone.zline, "no rule")
	local q = quests(ns)[1]
	local iconC = q.poiDisc:GetLeft() / k + q.poiDisc:GetWidth() / k / 2 - q:GetLeft() / k
	local foldC = L.zone.padL + L.zone.icon.w / 2
	local alignedC = L.zone.padL + L.zone.icon.w + L.zone.gap + L.quest.poi.ring / 2
	T.near(iconC, (foldC + alignedC) / 2, 0.01, "the icon half way")
end)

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
	C_SuperTrack = nil
	GetSuperTrackedQuestID = function()
		return 6804
	end
	T.eq(ns.SuperTracked(), 6804, "the old global form")
	GetSuperTrackedQuestID = function()
		error("not here")
	end
	T.eq(ns.SuperTracked(), nil, "an error: none")
	GetSuperTrackedQuestID = nil
	T.eq(ns.SuperTracked(), nil, "no API: none")
end)
