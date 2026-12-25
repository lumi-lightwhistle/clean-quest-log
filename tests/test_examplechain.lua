-- examplechain: Settings > Quest chain, Theme's Chain steps and Edit mode's Quest chain on a made-up chain (Data/ExampleChain.lua,
-- UI/Page/PageExample.lua; the user, 24 Dec 2026, docs/decisions/settings.md): every choice of the page changes what is on
-- screen, the page beside it tells the same story, nothing of the player's is touched or saved, and their own view is back
-- however the page is left.
local TOL = 0.01
local SOON = 0.6 -- by then what the settings do is there (Core/Motion.lua)
local ZONES = { ui = { [28] = 1422, [139] = 1423 }, dungeons = { [2017] = { "Stratholme", { { 139, 31, 16 } } } } }

-- The rest of what moves; the game's map set as it is asked to (tests/harness.lua's T.FakeMap).
local function rest(w)
	for _ = 1, w and 4 or 0 do
		w.deliver()
	end
	WOW.Advance(1)
	for _ = 1, w and 4 or 0 do
		w.deliver()
	end
end

local function open(opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	if opts.questie ~= false then
		T.FakeQuestie({ zones = ZONES, ready = opts.ready })
	end
	local w = opts.map and T.FakeMap() or nil
	for _, ui in ipairs({ 1422, 1423 }) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	WOW.mapInfo = { [1422] = { name = "Western Plaguelands" }, [1423] = { name = "Eastern Plaguelands" } }
	local db = opts.db or {}
	db.schema = 3
	local ns = T.Load({ db = db, cdb = { selected = opts.sel or 6184, drawerWant = opts.want or false } })
	ns.Show()
	rest(w)
	return ns, w
end

local function page(ns, name, part)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	T.SettingsPage(ns, name, part)
end

local function choice(ns, label, words)
	return T.Choice(T.SettingRow(ns, label) or T.fail("no setting " .. label), words)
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

-- What the chain says: { "4 Title | its second line", ... }, and how many have one.
local function steps(ns)
	local out, n = {}, 0
	for i, row in ipairs(ns.F.chainRows) do
		if row:IsShown() and row.data then
			local two = row.sub:IsShown()
			n = n + (two and 1 or 0)
			out[i] = i .. " " .. row.data.title .. (two and " | " .. row.sub:GetText() or "")
		end
	end
	return out, n
end

-- Everything of the player's a page could touch.
local function state(ns)
	local S = ns.S
	return { sel = S.sel, page = ns.SwapView(), open = ns.DrawerIsOpen(), pick = S.panel.pick or false, view = S.panel.view or "steps",
		want = S.want, title = S.swapOpen and ns.F.pageBlocks.title:GetText() or false, off = S.panel.off or 0,
		fold = ns.DrawerKit.FoldOpen() or false }
end

local function saved(ns)
	local out = {}
	for name, t in pairs({ db = ns.db, cdb = ns.cdb }) do
		for k, v in pairs(t) do
			out[name .. "." .. k] = type(v) == "table" and "table" or v
		end
	end
	return out
end

local function example(ns)
	return ns.ExampleChain() ~= nil and ns.DrawerIsOpen()
end

----------------------------------------
-- What it shows
----------------------------------------
T.test("Quest chain shows an example chain: you between its ends, over three places with a dungeon; the header and the page say the same", function()
	local ns = open()
	page(ns, "Quest chain")
	local F, chain = ns.F, ns.ExampleChain()
	T.ok(chain and F.drawerChain == chain and ns.DrawerIsOpen(), "drawn as any chain")
	local n, kinds, seen = { done = 0, current = 0, ahead = 0 }, {}, {}
	for i, r in ipairs(chain.rows) do
		local s = (r.state == "done" or r.state == "current") and r.state or "ahead"
		n[s] = n[s] + 1
		T.eq(r.step, i)
		T.ok(r.level and r.xp and r.zone and #r.obj > 5, i .. ": a level, a place, something to do")
		T.ok(not ns.M.byId[r.id] and not seen[r.title], i .. ": in no log, a name of its own")
		seen[r.title] = true
	end
	T.ok(n.done >= 1 and n.current == 1 and n.ahead >= 2, "a finished one, yours, some to come")
	local places = {}
	for i, h in ipairs(F.chainHeads) do
		if h:IsShown() then
			places[i] = h.label and h.label:GetText() or true
		end
	end
	for _, pt in ipairs(ns.Logic.ChainParts(chain.rows, ns.Questie.StepPlaces)) do
		kinds[pt.k] = (kinds[pt.k] or 0) + 1
	end
	T.eq(#places, 3)
	T.ok(kinds[0] == 2 and kinds[1] == 1, "two zones and a dungeon")
	-- the header and the page
	local mine = chain.rows[chain.current]
	T.ok(F.chainBar:IsVisible())
	T.eq(F.chainBar.word:GetText(), ("Step %d of %d"):format(chain.current, chain.total))
	T.eq(F.chainBar.name:GetText(), chain.rows[chain.current + 1].title)
	T.eq(F.pageBlocks.title:GetText(), mine.title)
	T.ok(F.pageBlocks.level:GetText():find(tostring(mine.level), 1, true))
	T.eq(ns.ExampleQuest().goals[1].name .. ".", mine.obj, "its goal is what the step says to do")
	T.eq(ns.S.sel, 6184, "the player's own stays the selected one")
	T.eq(#ns.errors, 0)
end)
-- Quest chain shows the player's own quest
T.catches(', example = can and "chain" or nil', "")

T.test("each choice of the page, tried and picked, changes what the example shows", function()
	local ns = open()
	page(ns, "Quest chain")
	local seen = {}
	local function look(what)
		local all, n = steps(ns)
		local s = table.concat(all, "\n")
		T.ok(not seen[s], what .. ": like no other")
		seen[s] = true
		return n, all
	end
	local mine = ns.ExampleChain().current
	T.eq((look("Current")), 1)
	enter(choice(ns, "Steps with text", "Unfinished"))
	T.eq((look("Unfinished, pointed at")), 1 + ns.ExampleChain().total - mine)
	leave(choice(ns, "Steps with text", "Unfinished"))
	T.eq(select(2, steps(ns)), 1, "and back")
	choice(ns, "Steps with text", "All"):Click()
	WOW.Advance(SOON)
	local n, was = look("All")
	T.eq(n, ns.ExampleChain().total)
	enter(choice(ns, "Text under a step", "Zone"))
	local _, now = look("Zone")
	for i in ipairs(now) do
		T.ok(now[i] ~= was[i], i .. ": says another thing")
	end
	leave(choice(ns, "Text under a step", "Zone"))
	local x = ns.Layout.wing.x
	enter(choice(ns, "Chain position", "Left side"))
	T.ok(ns.Layout.wing.x < x and example(ns), "the chain on the map's other side")
	leave(choice(ns, "Chain position", "Left side"))
	T.near(ns.Layout.wing.x, x, TOL)
	T.eq(T.SettingRow(ns, "Auto-open chains"), nil, "the quest page's own tick does that (the user, 24 Dec 2026)")
	page(ns, "Quest chain")
	ns.KeepSettings({ autoChain = false })
	WOW.Advance(1)
	T.ok(example(ns), "off: the example stays open")
	T.eq(#ns.errors, 0)
end)
-- you on the example's last step: Unfinished looks as Current
T.catches("local YOU = 2 --", "local YOU = 4 --")

T.test("all of it fits over the settings, on both sides, with every detail, in a small and a large window; no scrolling, nothing folded", function()
	for _, scale in ipairs({ 80, 100, 120 }) do
		for _, side in ipairs({ "right", "left" }) do
			for _, at in ipairs({ "near", "far" }) do
				for _, line in ipairs({ "todo", "where" }) do
					local ns = open({ db = { scale = scale, mapSide = side, mapChain = at, chainRows = "all", chainLine = line } })
					page(ns, "Quest chain")
					local F, what = ns.F, table.concat({ scale, side, at, line }, " ")
					T.ok(example(ns), what)
					local strip = select(2, WOW.AbsRect(F.options))
					local _, _, _, foot = WOW.AbsRect(F.drawer)
					T.ok(foot >= strip - 1e-3, what .. ": over the settings")
					T.eq(F.drawerThumb and F.drawerThumb:IsShown() or false, false, what .. ": no scrolling")
					T.eq(F.chainFold.row:IsShown(), false, what .. ": nothing folded")
					local all, n = steps(ns)
					T.eq(#all .. " " .. n, "4 4", what)
					for i, row in ipairs(F.chainRows) do
						for _, words in ipairs({ row.title, row.sub }) do
							local s = words:GetText()
							T.ok(not s:find("…", 1, true) and not s:find("%.%.%.$"), what .. " " .. i .. ": uncut: " .. s)
						end
						T.ok(row.sub:GetStringWidth() <= row.sub:GetWidth() + TOL, what .. " " .. i .. ": its details fit: " .. row.sub:GetText())
					end
					T.eq(#ns.errors, 0)
				end
			end
		end
	end
end)
-- a step's details longer than the panel is wide
T.catches("letters to the captain", "three letters to the captain of the city's guard")

T.test("a step clicked shows on the page, a dungeon's too; Back to your step; the Rewards view has some; none of it kept", function()
	local ns = open()
	page(ns, "Quest chain")
	local F, chain = ns.F, ns.ExampleChain()
	for _, i in ipairs({ 1, 3, 4 }) do
		F.chainRows[i]:Click()
		WOW.Advance(SOON)
		T.eq(F.pageBlocks.title:GetText(), chain.rows[i].title)
		T.eq(F.chainBar.word:GetText(), ("Step %d of %d"):format(i, chain.total))
		T.ok(F.stepBack:IsVisible())
	end
	T.ok(F.rwPin:IsVisible(), "the last one's rewards")
	F.stepBack:Click()
	WOW.Advance(SOON)
	T.eq(F.pageBlocks.title:GetText(), chain.rows[chain.current].title)
	T.ok(F.tray:IsShown(), "the final reward under the steps")
	F.chainTabs.tabs[2]:Click()
	WOW.Advance(SOON)
	local groups = ns.DrawerKit.RewardGroups(chain)
	T.ok(#groups >= 2 and groups[#groups].n == chain.total, "items on the way, and at the end")
	local pays = ns.ChainGold(chain)
	T.ok(pays and pays.left > 0 and pays.all > pays.left, "gold had and to come")
	F.chainRows[1]:Click()
	page(ns, "General")
	page(ns, "Quest chain")
	T.eq(ns.S.panel.pick, nil, "afresh")
	T.ok(not ns.DrawerKit.OnRewards())
	T.eq(#ns.errors, 0)
end)
-- a step of the example clicked shows nothing
T.catches("and (ns.ExampleChain() or not ns.ExampleQuest()", "and not ns.ExampleQuest(")

T.test("the maps are the example's places: the docked one, the path over it, the dungeon's door", function()
	local ns, w = open({ map = true })
	ns.PickQuest(6184)
	rest(w)
	local own = w:GetMapID()
	page(ns, "Quest chain")
	rest(w)
	T.eq(w:GetMapID(), 1423, "your step's zone")
	T.eq(ns.F.mapCtx.zName, ns.ExampleChain().rows[2].zone)
	T.eq(ns.F.mapCtx.sel, nil, "no quest of the player's marked there")
	ns.F.chainRows[1]:Click()
	rest(w)
	T.eq(w:GetMapID(), 1422, "another step's")
	ns.F.chainRows[4]:Click()
	rest(w)
	T.ok(w:GetMapID() == 1423 and ns.F.mapCtx.door, "the dungeon: its door's zone")
	ns.F.options:Hide()
	rest(w)
	T.eq(w:GetMapID(), own, "the player's own again")
	-- turned by hand before the settings came: that one, the example's own zone too; one turn, on the page and on the list
	for _, list in ipairs({ false, true }) do
		if list then
			ns.SwapBack()
			rest(w)
		end
		for _, ui in ipairs({ 1455, 1423 }) do
			w.setMap(ui)
			page(ns, "Quest chain")
			rest(w)
			T.eq(w:GetMapID(), 1423)
			if ui == 1455 then
				ns.F.options.done:Click()
			else
				page(ns, "General")
			end
			T.ok(#w.queue <= 1, "one turn")
			rest(w)
			T.eq(w:GetMapID(), ui, "as they had turned it")
			ns.F.options:Hide()
			rest(w)
			T.eq(w:GetMapID(), ui)
		end
	end
	T.eq(#ns.errors, 0)
end)
-- the map stays where it was
T.catches(" or made and made.current", "")
-- a map the player had turned is lost
T.catches("\t\tns.MapDock.Next(mine.map)\n", "")

----------------------------------------
-- Nothing of the player's
----------------------------------------
T.test("nothing of the player's is touched: its buttons are off, no link, no party, nothing tracked or saved", function()
	local ns = open({ want = true })
	ns.PickQuest(6184)
	WOW.Advance(1)
	local was, watched, linked = saved(ns), {}, {}
	C_QuestLog.AddQuestWatch = function(id)
		watched[#watched + 1] = id
	end
	C_QuestLog.RemoveQuestWatch = C_QuestLog.AddQuestWatch
	ChatFrameUtil = { InsertLink = function(s)
		linked[#linked + 1] = s
		return true
	end, OpenChat = function(s)
		linked[#linked + 1] = s
	end, GetActiveWindow = function()
		return UIParent
	end }
	GetQuestLink = function(id) -- the game asked for one
		linked[#linked + 1] = id
	end
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = setmetatable({}, { __index = function()
		return true
	end }) } }
	local asked = {}
	C_QuestLog.RequestLoadQuestByID = function(id)
		asked[#asked + 1] = id
	end
	local money = GetQuestLogRewardMoney
	GetQuestLogRewardMoney = function(id)
		asked[#asked + 1] = id < 1 and id or nil
		return money(id)
	end
	page(ns, "Quest chain")
	WOW.Advance(4)
	T.eq(#asked, 0, "the game never asked what a made-up quest pays")
	local F = ns.F
	for _, b in ipairs({ F.abandon, F.track, F.share }) do
		T.eq(b:IsEnabled(), false)
	end
	for _, row in ipairs(F.chainRows) do
		T.ok(not (row.party and row.party:IsShown()), "nobody on it")
	end
	IsModifiedClick = function(what)
		return what == "CHATLINK"
	end
	for _, on in ipairs({ F.chainBar.name, F.chainBar.word, F.pageBlocks.title }) do
		WOW.mouseOver = { [on] = true }
		F.chainBar:Click()
		WOW.RunScript(F.page, "OnMouseUp", "LeftButton")
	end
	WOW.mouseOver = {}
	F.chainRows[3]:Click()
	WOW.mouseOver = { [F.pageBlocks.title] = true }
	WOW.RunScript(F.page, "OnMouseUp", "LeftButton")
	WOW.mouseOver, IsModifiedClick = {}, nil
	T.eq(#linked, 0, "nothing for chat")
	-- its header shuts and opens it, as any chain's
	ns.HideChain()
	T.ok(not ns.DrawerIsOpen())
	F.chainBar:Click()
	T.ok(example(ns))
	F.chainTabs.tabs[2]:Click()
	ns.HideChain()
	F.options:Hide()
	WOW.Advance(1)
	T.eq(#watched, 0)
	T.same(saved(ns), was, "nothing saved")
	T.ok(not ns.ExampleQuest() and ns.DrawerIsOpen(), "the player's own chain again")
	T.eq(#ns.errors, 0)
end)
-- the example shut saves the player's chain as shut
T.catches("if not lent and not ns.ExampleChain()", "if not lent")
-- a made-up quest linked in chat
T.catches("not (id and id > 0 and ", "not (id and ")
-- the game asked what a made-up quest pays
T.catches("\tlocal made = ns.Questie.MadeStep(id)\n\tif made then\n\t\treturn made.gold\n\tend\n", "")
-- the party counted on a made-up step
T.catches("if r.id < 1 or not IsInGroup()", "if not IsInGroup()")

----------------------------------------
-- Leaving it
----------------------------------------
-- The player's own view before: a quest's page with its chain open; on it another step picked, or the Rewards view, or a long
-- chain with its finished steps folded out, scrolled.
local OWN = {
	step = function(ns)
		ns.F.chainRows[5]:Click()
	end,
	rewards = function(ns)
		ns.F.chainTabs.tabs[2]:Click()
	end,
	long = function(ns)
		ns.F.chainFold.row:Click()
		WOW.Advance(1)
		ns.F.chainRows[3]:Click()
		WOW.RunScript(ns.F.drawerBody, "OnMouseWheel", -1)
	end,
}

local function mine(how, opts)
	local ns, w = open(opts)
	ns.PickQuest(how == "long" and 3509 or 6184)
	rest(w)
	ns.ShowChain()
	OWN[how](ns)
	rest(w)
	return ns, w
end

local LEAVE = {
	["another page"] = function(ns)
		page(ns, "General")
	end,
	["Done"] = function(ns)
		ns.F.options.done:Click()
	end,
	["the cog"] = function(ns)
		ns.F.cog:Click()
	end,
}

T.test("left by another page, Done or the cog: the player's page, step, view and chain as they were", function()
	for name, go in pairs(LEAVE) do
		for how in pairs(OWN) do
			for _, auto in ipairs({ true, false }) do
				local ns = mine(how, { db = { autoChain = auto } })
				local own, was, what = state(ns), saved(ns), name .. ", " .. how .. (auto and "" or ", Auto-open off")
				T.ok(own.open and (own.pick or own.view == "rewards") and (how ~= "long" or own.fold and own.off > 0), "fixture")
				page(ns, "Quest chain")
				T.ok(ns.ExampleChain() and ns.DrawerIsOpen() and ns.S.panel.pick == nil and state(ns).view == "steps" and state(ns).off == 0, what .. ": the example, on your step")
				ns.F.chainRows[1]:Click()
				go(ns)
				WOW.Advance(1)
				T.ok(ns.frame:IsShown() and not ns.ExampleQuest(), what .. ": gone")
				T.same(state(ns), own, what)
				T.same(saved(ns), was, what .. ": nothing saved")
				T.eq(#ns.errors, 0)
			end
		end
	end
	-- and from the list, which has none of it
	local ns = open()
	local own = state(ns)
	page(ns, "Quest chain")
	page(ns, "Quest page")
	page(ns, "Quest chain")
	ns.F.options:Hide()
	WOW.Advance(1)
	T.same(state(ns), own, "the list")
	-- the quest list hidden: out for the page, away again after
	ns = open()
	ns.SetListHidden(true)
	WOW.Advance(1)
	page(ns, "Quest chain")
	T.ok(example(ns) and not ns.ListHidden() and ns.F.page:IsVisible(), "a hidden list")
	ns.F.options.done:Click()
	WOW.Advance(1)
	T.ok(ns.ListHidden() and not ns.ExampleQuest() and not ns.F.page:IsVisible(), "away again")
	T.eq(#ns.errors, 0)
end)
-- the player's view and scroll of their own chain lost
T.catches("ns.TurnPanel(mine.panel)", "ns.TurnPanel()")
-- the player's own panel used for the example
T.catches("mine.panel = ns.TurnPanel()", "mine.panel = ns.S.panel")

-- Seen in game, 25 Dec 2026: the page scrolled, Settings gone through and left: it stood at its top.
T.test("the player's page is scrolled as they left it, its finished goals out, after an example; a quest they open is at its top", function()
	for _, name in ipairs({ "Quest page", "Quest chain" }) do
		local ns = open()
		ns.PickQuest(6184)
		WOW.Advance(1)
		ns.F.pageHeight = ns.F.pageHeight + 400
		ns.ScrollPage(50)
		ns.S.goalsOpen = true
		T.near(ns.S.pageOff, 50, TOL, "fixture")
		page(ns, name)
		T.ok(ns.ExampleQuest() and ns.S.pageOff == 0, name .. ": the example at its top")
		local h = ns.SlimScroll
		ns.SlimScroll = function(content, area, thumb, x, off, total, H) -- (as long as it was)
			return h(content, area, thumb, x, off, content == ns.F.pageContent and total + 400 or total, H)
		end
		page(ns, "General")
		WOW.Advance(1)
		T.near(ns.S.pageOff, 50, TOL, name .. ": as it was")
		T.eq(ns.S.goalsOpen, true, name .. ": its finished goals")
		page(ns, name)
		ns.Hide()
		CleanQuestLog.OpenQuest(6184)
		WOW.Advance(1)
		T.ok(ns.SwapOpen(), "fixture")
		T.eq(ns.S.pageOff, 0, name .. ": opened anew")
		T.eq(ns.S.goalsOpen, nil, name .. ": opened anew, folded")
		T.eq(#ns.errors, 0)
	end
end)
T.catches("ns.PageBack(to.page and mine.left or nil)", "ns.PageBack()")
T.catches("local as = not reset and left or nil", "local as = left")

T.test("the log shut on it (Esc, its X, its key), or hidden with the whole UI: it opens as the player left it", function()
	for name, shut in pairs({ ["its X"] = function(ns)
		ns.F.close:Click()
	end, ["its key"] = function(ns)
		ns.Toggle()
	end, ["Esc"] = function(ns)
		WOW.PressEscape()
	end }) do
		for _, from in ipairs({ "list", "page" }) do
			local ns = open({ want = from == "list" })
			if from == "page" then
				ns.PickQuest(6184)
				WOW.Advance(1)
			end
			page(ns, "Quest chain")
			T.ok(ns.ExampleQuest(), "fixture")
			shut(ns)
			WOW.Advance(1)
			T.eq(ns.frame:IsShown(), false, name)
			ns.Show()
			WOW.Advance(1)
			T.ok(not ns.ExampleQuest(), name .. " from the " .. from .. ": gone")
			T.eq(ns.SwapView() .. " " .. ns.S.sel, "list 6184")
			T.ok(ns.F.list:IsVisible() and not ns.F.page:IsShown(), "the list drawn")
			T.eq(ns.DrawerIsOpen(), from == "list", name .. " from the " .. from .. ": the chain as shutting the log leaves it")
			T.eq(ns.cdb.drawerWant, from == "list")
			ns.PickQuest(6184)
			WOW.Advance(1)
			T.ok(ns.F.pageBlocks.title:GetText() ~= nil and ns.F.pageFor == 6184)
			T.eq(#ns.errors, 0)
		end
	end
	-- Alt+Z, a cinematic: the log is only out of sight
	local ns = mine("step")
	local own = state(ns)
	page(ns, "Quest chain")
	UIParent:Hide()
	WOW.Advance(1)
	UIParent:Show()
	WOW.Advance(1)
	if ns.F.options:IsShown() then
		ns.F.options:Hide()
	end
	WOW.Advance(1)
	T.same(state(ns), own, "the whole UI hidden")
	T.eq(#ns.errors, 0)
end)

T.test("a fight starting on it, and left in the fight: no error, the player's own back, the map turned once it ends", function()
	local ns, w = mine("step", { map = true })
	local own, at = state(ns), w:GetMapID()
	page(ns, "Quest chain")
	rest(w)
	T.eq(w:GetMapID(), 1423)
	WOW.EnterCombat()
	rest(w)
	ns.F.chainRows[1]:Click()
	rest(w)
	ns.F.options:Hide()
	rest(w)
	T.same(state(ns), own)
	WOW.LeaveCombat()
	rest(w)
	T.eq(w:GetMapID(), at, "the map with it")
	-- opened and left in a fight: the map the example asked for never comes after it
	WOW.EnterCombat()
	page(ns, "Quest chain")
	ns.F.options:Hide()
	rest(w)
	T.same(state(ns), own)
	WOW.LeaveCombat()
	rest(w)
	T.eq(w:GetMapID(), at, "nothing owed")
	WOW.EnterCombat()
	page(ns, "Quest chain")
	T.ok(example(ns))
	ns.Hide()
	WOW.LeaveCombat()
	rest(w)
	ns.Show()
	rest(w)
	T.ok(not ns.ExampleQuest() and ns.SwapView() == "list")
	T.eq(#ns.errors, 0)
end)
-- the example's map comes once a fight it was left in ends
T.catches("\t\tat.owed = nil\n\t\tif ui == shown then", "\t\tif ui == shown then")

T.test("/reload on it, or on another page: nothing of what it showed was kept", function()
	for _, name in ipairs({ "Quest chain", "Map", "Quest page" }) do
		local ns = open({ want = true })
		ns.PickQuest(6184)
		page(ns, name)
		if name == "Quest chain" then
			ns.F.chainRows[1]:Click()
		end
		WOW.Advance(1)
		local db, cdb = CleanQuestLogDB, CleanQuestLogCharDB
		ns = T.Load({ db = db, cdb = cdb })
		ns.Show()
		WOW.Advance(1)
		T.ok(not ns.ExampleQuest() and not ns.ExampleChain())
		T.eq(ns.S.sel .. " " .. tostring(ns.S.want) .. " " .. tostring(ns.S.panel.pick), "6184 true nil", name)
	end
end)
-- a settings page's view of the chain saved as the player's own
T.catches("if not lent and not ns.ExampleChain()", "if not ns.ExampleChain()")

T.test("a quest picked while it shows, the same one or another: that quest, and it stays; Back: the list, nothing saved", function()
	for _, id in ipairs({ 6184, 3509 }) do
		local ns = open()
		page(ns, "Quest chain")
		ns.PickQuest(id)
		WOW.Advance(1)
		T.ok(not ns.ExampleQuest() and ns.F.pageFor == id, id .. ": on the page")
		ns.F.options:Hide()
		WOW.Advance(1)
		T.eq(ns.SwapView() .. " " .. ns.S.sel, "page " .. id, "still on it")
	end
	local ns = open({ want = true })
	page(ns, "Quest chain")
	local was = saved(ns)
	ns.F.chainRows[1]:Click()
	ns.F.swapBack:Click()
	T.ok(ns.ExampleQuest() and ns.S.panel.pick == nil, "Back on another step: your step first")
	ns.F.swapBack:Click()
	WOW.Advance(1)
	T.ok(not ns.ExampleQuest() and not ns.DrawerIsOpen())
	T.eq(ns.SwapView(), "list")
	T.same(saved(ns), was)
	ns.F.options:Hide()
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. ns.S.sel, "list 6184")
	T.eq(#ns.errors, 0)
end)
-- the player's quest picked while the example shows does nothing
T.catches(' or ns.Lent("example") ~= nil', "")
-- another one picked leaves the example where it is
T.catches("\tif other then\n\t\tns.TakeView()\n\tend\n", "")

T.test("the selected quest gone from the log while an example shows (turned in, abandoned): the next one's page comes back, not the example's", function()
	for _, name in ipairs({ "Quest chain", "Quest page" }) do
		for _, from in ipairs({ "page", "list" }) do
			local ns = open()
			if from == "page" then
				ns.PickQuest(6184)
				WOW.Advance(1)
			end
			page(ns, name)
			WOW.RemoveQuest(6184)
			WOW.Advance(1)
			local what = name .. " from the " .. from
			T.ok(ns.ExampleQuest() and ns.S.sel ~= 6184, what .. ": still there, another quest selected")
			ns.F.options:Hide()
			WOW.Advance(1)
			T.ok(not ns.ExampleQuest(), what .. ": gone")
			T.eq(ns.SwapView(), from, what)
			T.eq(ns.F.list:IsVisible(), from == "list", what)
			if from == "page" then
				T.eq(ns.F.pageFor, ns.S.sel, what .. ": its page")
				T.eq(ns.F.pageBlocks.title:GetText(), ns.M.byId[ns.S.sel].title)
			end
			T.eq(#ns.errors, 0)
		end
	end
end)
-- the example's page left once the quest under it is gone
T.catches("\t\town.sel = S.sel\n", "")

----------------------------------------
-- Smooth
----------------------------------------
T.test("switching pages quickly: never the example's page with the player's chain, or the other way round; one draw of each a switch", function()
	for _, auto in ipairs({ true, false }) do
		local ns = mine("step", { db = { autoChain = auto } })
		page(ns, "Quest page")
		local F, bad, draws = ns.F, nil, 0
		local render = ns.RenderPage
		ns.RenderPage = function(...)
			draws = draws + 1
			return render(...)
		end
		local function check()
			local made = ns.ExampleChain()
			local rows = F.drawer:IsVisible() and F.drawerChain or nil
			if rows and (rows == made) ~= (made ~= nil) then
				bad = "the chain of one beside the page of the other"
			elseif made and F.pageBlocks.title:GetText() ~= made.rows[made.current].title then
				bad = "the example's page not drawn"
			elseif ns.SwapView() == "page" and not made and F.pageFor and F.pageFor ~= 0 and F.pageFor ~= 6184 and F.pageFor ~= "step " .. (F.pageStep or "") then
				bad = "the example's page left behind"
			end
		end
		for _, name in ipairs({ "Quest chain", "Quest page", "Quest chain", "Map", "Quest chain", "Quest list", "Quest chain", "Theme" }) do
			draws = 0
			for i, P in ipairs(ns.OPTION_PAGES) do
				if P.name == name then
					F.options.nav[i]:Click()
				end
			end
			check()
			for _ = 1, 3 do -- a few frames, then the next click while it is still moving
				WOW.Advance(0.016)
				check()
			end
			T.eq(bad, nil, name)
			T.ok(draws <= 2, name .. ": " .. draws .. " draws of the page")
		end
		WOW.Advance(1)
		T.eq(#ns.errors, 0)
	end
end)
-- one example's page left under the other's name
T.catches(" or was.example ~= to.example -- another", " -- another")

----------------------------------------
-- Without Questie, with it loading, with no quests; Edit mode
----------------------------------------
T.test("without Questie: no example, the choices greyed; Questie loading: the example once it is ready", function()
	local ns = open({ questie = false })
	page(ns, "Quest chain")
	T.ok(not ns.ExampleQuest() and not ns.DrawerIsOpen(), "none")
	T.eq(ns.S.sel .. " " .. ns.SwapView(), "6184 page", "the player's own quest")
	for _, r in ipairs(ns.Opt.controls) do
		if r.spec and r.spec.label ~= nil and r:IsVisible() and r.spec.needs then
			T.eq(r.spec.gate(), false, r.spec.label .. ": greyed")
		end
	end
	T.eq(#ns.errors, 0)
	ns = open({ ready = false })
	page(ns, "Quest chain")
	T.ok(ns.ExampleQuest() and not ns.DrawerIsOpen(), "loading")
	T.QuestieReady()
	WOW.Advance(1)
	T.ok(example(ns), "ready: there, unasked")
	T.ok(ns.F.chainBar:IsVisible(), "with its header")
	ns.F.options:Hide()
	T.eq(#ns.errors, 0)
end)
-- an example chain that can't show without Questie
T.catches("= ns.Questie.Loaded()", "= true")

T.test("an empty log, a log with no chain in it, nothing selected: the example all the same", function()
	for name, filter in pairs({ empty = function()
		return false
	end, single = function(q)
		return q.id == 92069
	end }) do
		local ns = open({ filter = filter, sel = 1 })
		local own = state(ns)
		page(ns, "Quest chain")
		T.ok(example(ns), name)
		T.eq(#select(1, steps(ns)), 4)
		ns.F.chainRows[4]:Click()
		WOW.Advance(1)
		T.eq(ns.F.pageBlocks.title:GetText(), ns.ExampleChain().rows[4].title)
		ns.F.options:Hide()
		WOW.Advance(1)
		T.same(state(ns), own, name)
		T.eq(#ns.errors, 0)
	end
end)
-- no example with no quest selected
T.catches("(ns.S.sel or ns.ExampleChain())", "ns.S.sel")

T.test("Edit mode's Quest chain: the player's own if they have one, else the example; its parts open their boxes; off: as it was", function()
	local ns = open()
	ns.F.editSwitch:Click()
	ns.Edit.Show("steps")
	WOW.Advance(1)
	T.ok(ns.DrawerIsOpen() and not ns.ExampleChain() and ns.F.drawerChain == ns.SelectedChain(), "their own")
	ns = open({ db = { autoChain = false } })
	ns.F.editSwitch:Click()
	ns.Edit.Show("steps")
	WOW.Advance(1)
	T.ok(ns.DrawerIsOpen() and not ns.ExampleChain(), "their own, Auto-open off too")
	for name, filter in pairs({ empty = function()
		return false
	end, single = function(q)
		return q.id == 92069
	end }) do
		ns = open({ filter = filter, sel = 1, db = { autoChain = false } })
		local own = state(ns)
		ns.F.editSwitch:Click()
		WOW.Advance(0.1)
		local part = ns.Edit.card.parts[3]
		T.eq(part.why, nil, name .. ": there to click")
		part:Click()
		WOW.Advance(1)
		T.ok(example(ns), name .. ": the example, Auto-open off too")
		local items, n = ns.Edit.Read()
		local keys = {}
		for i = 1, n do
			keys[items[i].key] = items[i]
		end
		T.ok(keys.stepDone and keys.stepNow and keys.stepNext, "its steps have their colours")
		ns.Edit.Open(keys.stepNow)
		WOW.Advance(1)
		WOW.EnterCombat() -- a fight: Edit mode goes
		WOW.Advance(1)
		T.ok(not ns.Editing() and not ns.ExampleQuest(), name .. ": gone")
		T.same(state(ns), own, name)
		WOW.LeaveCombat()
		T.eq(#ns.errors, 0)
	end
end)
-- Edit mode's chain shut while Auto-open is off
T.catches("page = true, want = true", 'page = true, want = ns.Setting("autoChain")')
