-- gives: what a quest gives in the game's own words (Data/QuestGives.lua): what it says now, filled up from an older word, kept in the settings or
-- in our own list (Data/QuestChoices.lua); and whose word the chain's panel goes by, Questie's or that. WOW.gives[id] is what the game lists,
-- WOW.rewardData[id] whether it has the quest's data; an amount is { item, 5 }. The quest's own page: tests/test_details.lua.

-- The add-on with our own list, a save, Questie's items ({ [item] = { quests } }; nil: no Questie) and what the game lists, its data in.
local function start(opts)
	WOW.rewardData, WOW.gives = {}, opts.gives or {}
	for id in pairs(WOW.gives) do
		WOW.rewardData[id] = true
	end
	T.MockLog()
	for item = 71, 79 do -- (one without its name: how many isn't known, WOW.items[71].cached = false)
		WOW.items[item] = { name = "Item " .. item, icon = item, cached = true }
	end
	Questie, QuestieLoader, LibQuestieDB, GetLibQuestieDB = nil, nil, nil, nil -- (the case before may have had it)
	if opts.questie then
		local items = { [1] = { questRewards = { 1 } } }
		for item, quests in pairs(opts.questie) do
			items[item] = { questRewards = quests }
		end
		T.FakeQuestie({ items = items })
	end
	local ns = T.Load({ choices = opts.list, db = opts.db })
	if opts.questie then
		ns.Questie.ItemsFor(1)
		WOW.Advance(1)
		T.ok(ns.Questie.ItemsFor(1), "fixture: Questie's items are read")
	end
	return ns
end

-- A list as text, and back: as the add-on keeps it, "!" for a whole one, "?" for an amount that isn't sure.
local function say(list)
	local t = {}
	for i, it in ipairs(list or {}) do
		t[i] = it.id .. (it.count ~= 1 and "x" .. tostring(it.count) or "") .. (it.unsure and "?" or "")
	end
	return list and list.n .. (list.whole and "!:" or ":") .. table.concat(t, ",") or "nothing"
end
local function list(text)
	local out = { n = text and tonumber(text:match("^%d+")), whole = text and text:match("^%d+!") ~= nil }
	for id, count, unsure in (text or ""):gmatch("[:,](%d+)x?(%d*)(%??)") do
		out[#out + 1] = { id = tonumber(id), count = tonumber(count) or 1, unsure = unsure ~= "" or nil }
	end
	return text and out or nil
end

local function gives(ns, id)
	return say(ns.GivesOf(id))
end

T.test("Logic.WholeGives: what the game lists is so; what it leaves out comes from an older word", function()
	local ns = start({})
	for _, c in ipairs({
		-- now ("?": not sure how many), older ("!": whole), what comes out, whether now said something new
		{ nil, "2:1,2,9", "2:1,2,9", false, "the game hasn't its data" },
		{ "1:1,9", nil, "1:1,9", true, "no older word" },
		{ nil, nil, "nothing", false, "nobody knows" },
		{ "0:9", "2!:1,2,9", "2!:1,2,9", false, "all left out" },
		{ "1:2,9", "3!:1,2,3,9", "3!:1,2,3,9", false, "some left out: each in its place" },
		{ "2:15290,15277", "3!:275993,15290,15277", "3!:275993,15290,15277", false, "one left out though asked for afresh (96982, in game)" },
		{ "2:1,2,9", "2:1,2,9", "2:1,2,9", false, "the same" },
		{ "0:8", "2!:1,2,9", "2!:1,2,8", false, "what it gives besides, as it is now" },
		{ "0:", "2!:1,2,9", "2!:1,2", false, "nothing besides any more" },
		{ "1:2x5", "2!:1,2", "2!:1,2x5", true, "an amount as it is now" },
		{ "0:9x3", "2!:1,2,9", "2!:1,2,9x3", true, "... of what it gives besides" },
		{ "2:1?,2?,9?", "2!:1x5,2,9x20", "2!:1x5,2,9x20", false, "amounts it isn't sure of: the older word's (9326, in game)" },
		{ "1:1?,9?", nil, "1:1?,9?", true, "... and nobody else's" },
		{ "2:1,4", "2!:1,2", "2:1,4", true, "a choice our list hasn't: another quest by now" },
		{ "0:1,2", "2!:1,2", "0:1,2", true, "both given to all by now" },
		{ "1:9", "2:1,2,9", "1:9", true, "one given to all to choose by now" },
		{ "2:3,1", "2:1,2,9", "3:1,2,3", true, "two halves of a choice, on two days: all of it" },
	}) do
		local got, new = ns.Logic.WholeGives(list(c[1]), list(c[2]))
		T.eq(say(got), c[3], c[5])
		T.eq(new, c[4], c[5] .. ": new")
	end
end)
-- a choice left out stays out
T.catches("out[i] = i <= older.n and it or nil", "")
-- the older word trusted over the game's of today
T.catches("if place and (place <= older.n) ~= choice or choice and not place and older.whole then", "if false then")
T.catches("choice and not place and older.whole then", "false then")
T.catches("place and (place <= older.n) ~= choice or", "")
-- half of a choice taken for all of it
T.catches("choice and not place and older.whole then", "choice and not place then")
-- an amount of an earlier day, or one it isn't sure of
T.catches("it = it.unsure and place and older[place] or it", "")
T.catches("it = it.unsure and place and older[place] or it", "it = place and older[place] or it")
T.catches("new = new or choice and not place or place ~= nil and older[place].count ~= it.count", "new = new or choice and not place")
T.catches("new = new or choice and not place or", "new = new or")

T.test("our own list: a quest is found by its whole number, wherever it stands", function()
	local ns = start({ list = "\n 9=2:71,72 114=1:73x5,74\n 14=3:75,76x20,77 2009=2:78,79\n" })
	T.eq(gives(ns, 9), "2!:71,72")
	T.eq(gives(ns, 114), "1!:73x5,74")
	T.eq(gives(ns, 14), "3!:75,76x20,77", "not 114's")
	T.eq(gives(ns, 2009), "2!:78,79")
	T.eq(gives(ns, 200), "nothing")
	T.eq(gives(ns, 71), "nothing", "an item's number is no quest's")
end)
T.catches('ns.QUEST_CHOICES:find(" " .. id .. "=", 1, true)', 'ns.QUEST_CHOICES:find(id .. "=", 1, true)')

-- What the chain's panel shows of quest 500: whose words, by who knows what.
local function shows(ns)
	local it = ns.Questie.PanelItems(500)
	if not it then
		return "not known"
	end
	local t = {}
	for i, x in ipairs(it.items) do
		t[i] = x.itemID .. ((x.count or 1) ~= 1 and "x" .. x.count or "")
	end
	local g = ns.Logic.RewardGroups({ steps = { { id = 500, step = 1 } } }, function()
		return it
	end)[1]
	return table.concat(t, " ") .. (g and " | " .. (ns.Logic.ChoiceWords(g) or "one") or "")
end

T.test("someone new to the add-on, every quest on disk from before, so no choices from the game: whose word the panel goes by", function()
	local OURS = " 500=3:71,72,73,74"
	for _, c in ipairs({
		-- our list, what the game lists, Questie's items, what the panel shows
		{ OURS, { rewards = { 74 } }, {}, "71 72 73 74 | Choose 1 of 3, plus 1", "Questie has none" },
		{ OURS, { rewards = { 74 } }, { 71 }, "71 72 73 74 | Choose 1 of 3, plus 1", "Questie has fewer" },
		{ OURS, { rewards = { 74 } }, { 71, 72, 73, 74 }, "71 72 73 74 | Choose 1 of 3, plus 1", "the same: Questie can't tell a choice" },
		{ OURS, { rewards = { 74 } }, { 71, 72, 73, 74, 75 }, "71 72 73 74 | Choose 1 of 3, plus 1", "Questie has one too many" },
		{ OURS, nil, { 71 }, "71 72 73 74 | Choose 1 of 3, plus 1", "before the game has its data" },
		{ OURS, nil, nil, "71 72 73 74 | Choose 1 of 3, plus 1", "Questie's items not read" },
		{ OURS, { choices = { 71, 72, 76 }, rewards = { 74 } }, { 71 }, "71 72 76 74 | Choose 1 of 3, plus 1", "changed since our list" },
		{ OURS, { choices = { 71, 72, 73, 76 } }, {}, "71 72 73 76 | Choose 1 of 4", "one more since our list" },
		{ " 500=1:71", { rewards = {} }, {}, "71 | one", "one to choose is one you get" },
		{ " 500=2:71x5,72", { rewards = {} }, {}, "71x5 72 | Choose 1 of 2", "five of it" },
		{ "", { choices = { 71, 72 } }, { 71, 72 }, "71 72 | Choose 1 of 2", "not on our list, the game says" },
		{ "", { choices = { { 71, 200 }, { 72, 200 } } }, { 71, 72, 73 }, "71x200 72x200 73 | Choose 1 of 3", "... and Questie one more" },
		{ "", { rewards = { 71, 72 } }, { 71, 72 }, "71 72 | All 2", "the game says both are given" },
		{ "", { rewards = { 74 } }, { 71, 72 }, "71 72 74 | One or more of 3", "left out, or got another way: Questie's, beside what all get" },
		{ "", { rewards = { 73, 74 } }, { 73, 71, 72 }, "71 72 73 74 | One or more of 4", "... whichever it has of that" },
		{ "", { rewards = { 74 } }, { 75 }, "74 | one", "another than the game says: an old one" },
		{ "", { rewards = { 74 } }, { 74, 75 }, "74 75 | One or more of 2", "one more than the game says: who knows" },
		{ "", { rewards = {} }, { 75 }, "75 | one", "one, the game none" },
		{ "", nil, { 71, 72 }, "71 72 | One or more of 2", "nothing but Questie's yet" },
		{ "", nil, nil, "not known", "nothing at all yet" },
		{ "", { rewards = { 74 } }, nil, "74 | one", "Questie's items can't be had" },
	}) do
		local items = c[3] and {}
		for _, item in ipairs(c[3] or {}) do
			items[item] = { 500 }
		end
		local ns = start({ list = c[1], gives = { [500] = c[2] }, questie = items })
		T.eq(shows(ns), c[4], c[5])
	end
end)
-- our list not asked
T.catches("Logic.WholeGives(kept(id), ours(id))", "Logic.WholeGives(kept(id), nil)")
-- Questie's items added to a whole list
T.catches("\tif game and game.whole then\n\t\treturn game, false\n\tend\n", "")
-- what the game says everyone gets offered as a choice, or left out for Questie's
T.catches("not listed[item] and { id = item, count = 1 } or nil", "{ id = item, count = 1 }")
T.catches("out[i], listed[it.id] = it, true", "listed[it.id] = true")
-- the choices it left out counted with what everyone gets; or a lone item taken for one
T.catches("local choices = game and out.n + #more > 1", "local choices = false")
T.catches("local choices = game and out.n + #more > 1", "local choices = game and #more > 0")
-- an item the quest gave once
T.catches("\tif game and not choices and #ids <= #game then\n\t\tmore = {}\n\tend\n", "")
-- a guess said as if we knew
T.catches("out.guess = #more > 0 and not choices and #out > 1", "out.guess = false")
T.catches("out.likely = #more > 0 and choices and game.n == 0", "out.likely = false")
T.catches("choices and game.n == 0", "choices")

T.test("Questie's items: read only for a quest we aren't sure of, and till then what we are sure of shows", function()
	T.MockLog()
	WOW.rewardData, WOW.gives = { [500] = true, [501] = true }, { [500] = { rewards = {} }, [501] = { rewards = { 74 } } }
	T.FakeQuestie({ items = { [75] = { questRewards = { 501 } }, [76] = { questRewards = { 501 } } } })
	local ns = T.Load({ choices = " 500=2:71,72" })
	T.eq(shows(ns), "71 72 | Choose 1 of 2")
	WOW.Advance(1)
	T.ok(ns.Questie.ItemsState() ~= "ready", "24,000 items not read for that")
	T.eq(ns.Questie.PanelItems(501), nil, "it may know more than the game lists")
	WOW.Advance(1)
	T.eq(#ns.Questie.PanelItems(501).items, 3, "it does")
end)
T.catches("\tif waits or not gives then", "\tif not gives then")
T.catches("return game, Q.ItemsPending()", "return game, false")

T.test("listening: what a quest gives is kept the first time the game says it, whoever asked, if our list hasn't it", function()
	local LIST = " 500=2:71,72 501=2:71,72 507=2:71,72 508=2:71,72"
	local ns = start({ list = LIST })
	WOW.gives = {
		[500] = { choices = { 71, 72 }, rewards = { 74 } }, [501] = { choices = { 71, 73 } }, [502] = { choices = { { 71, 5 }, 73 }, rewards = { 74 } },
		[503] = { rewards = { 74 } }, [504] = { choices = { 71 } }, [507] = { choices = { 72 } }, [508] = { choices = { { 71, 9 }, 72 } },
	}
	for id = 500, 508 do
		WOW.rewardData[id] = id ~= 505 or nil
		WOW.QuestData(id, id ~= 505)
	end
	T.same(ns.db.questGives and ns.db.questGives.lists, { [501] = "2:71,73", [502] = "2:71x5,73,74", [504] = "1:71", [508] = "2:71x9,72" },
		"the changed ones, those not on our list with a choice; no other")
	-- the next start: the same quests on disk
	local db = ns.db
	local disk = { [501] = {}, [502] = { rewards = { 74 } }, [504] = {}, [508] = {} }
	ns = start({ list = LIST, db = db, gives = disk })
	T.eq(gives(ns, 501), "2:71,73", "the newer of two older words")
	T.eq(gives(ns, 502), "2:71x5,73,74")
	T.eq(gives(ns, 504), "1:71")
	T.eq(gives(ns, 508), "2!:71x9,72", "ours, the amount put right")
	-- our list brought up to date by an update of the add-on
	ns = start({ list = " 501=2:71,73 502=3:71x5,73,75,74", db = db, gives = disk })
	T.eq(gives(ns, 501), "2!:71,73")
	T.eq(gives(ns, 502), "3!:71x5,73,75,74")
end)
-- heard, not kept
T.catches("local list, before = take(id)[1], was and was[1]", "local list, before = nil, was and was[1]")
-- a list kept for every quest
T.catches("if now and new and (now.n > 0 or older) and", "if now and")
-- our list over what the game said since
T.catches("Logic.WholeGives(kept(id), ours(id))", "Logic.WholeGives(ours(id), kept(id))")

-- A quest as the game's server brings it (seen in game, 28 Dec 2026): its event first, then its items, and the frame after them its choices.
T.test("a quest's items come after it: nothing is read before they are in, and its choices are kept with their amounts", function()
	local ns = start({ list = "" })
	local FULL = { choices = { { 71, 5 }, 72 }, rewards = { { 74, 20 } } }
	local told
	ns.OnQuestData(function(id)
		told = GetNumQuestLogChoices(id, true)
	end)
	ns.GivesOf(500)
	ns.AskQuest(500)
	WOW.items[71].cached, WOW.items[74].cached = false, false
	WOW.gives[500] = { rewards = { 74 } } -- one of it, and no choices, till they are in
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 500, true)
	WOW.Advance(0.5) -- (a slow line)
	T.eq(ns.db.questGives, nil, "nothing kept of that")
	T.eq(told, nil, "nor told")
	WOW.items[71].cached, WOW.items[74].cached = true, true
	WOW.rewardData[500], WOW.gives[500] = true, { rewards = { { 74, 20 } } }
	WOW.NextFrame()
	WOW.gives[500] = FULL
	WOW.NextFrame()
	WOW.NextFrame()
	T.eq(told, 2, "told once its choices are there")
	T.eq(gives(ns, 500), "2:71x5,72,74x20")
	T.same(ns.db.questGives.lists, { [500] = "2:71x5,72,74x20" })
	T.eq(ns.GivesNews(), true, "what is drawn of it draws again")
end)
-- read as the event says it, or as its items come
T.catches("c.frames >= FRAMES or", "c.frames >= 0 or")
T.catches("local FRAMES = 2", "local FRAMES = 1")
-- its items not waited for
T.catches("there(id) and c.frames + 1 or 0", "c.frames + 1")

T.test("whose data never all come: it counts as in after three seconds, once; no such quest: at once; one asked for meanwhile waits for its own", function()
	local ns = start({ list = "" })
	local told = {}
	ns.OnQuestData(function(id)
		told[#told + 1] = id
		if id == 500 and #told == 1 then
			WOW.Fire("QUEST_DATA_LOAD_RESULT", 502, true) -- (one on disk answers while it is asked)
		end
	end)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 500, true)
	WOW.Advance(2)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 500, true)
	T.same(told, {})
	WOW.Advance(1.1)
	T.same(told, { 500 }, "said twice, told once")
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 501, true)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 501, false)
	T.same(told, { 500, 501 })
	WOW.rewardData[502] = true
	WOW.Advance(1)
	T.same(told, { 500, 501, 502 })
	WOW.Advance(5)
	T.eq(#told, 3)
	T.eq(ns.lastError, nil)
end)
T.catches("or now >= c.ends) and id", ") and id")
T.catches("coming[id] = coming[id] or {", "coming[id] = {")
T.catches("\t\tcoming[id] = nil\n\t\ttell(id)\n", "\t\tcoming[id] = nil\n")
T.catches("\t\tcoming[id] = nil\n\t\ttell(id)\n", "\t\ttell(id)\n")

T.test("a quest without a choice is waited for till what it gives has its name", function()
	local ns = start({ list = "", gives = { [500] = { rewards = { 71, 72 } } } })
	WOW.items[72].cached = false
	local told = 0
	ns.OnQuestData(function()
		told = told + 1
	end)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 500, true)
	WOW.Advance(0.5)
	T.eq(told, 0)
	WOW.items[72].cached = true
	WOW.Advance(0.2)
	T.eq(told, 1)
end)
T.catches("\n\t\tand named(ns.Public(GetNumQuestLogRewards(id)) or 0, GetQuestLogRewardInfo)", "")

T.test("a quest whose choices come from elsewhere (96414): the game never says it has its data; they count once they have names", function()
	local ns = start({ list = "" })
	local choices, name, count = {}, nil, GetNumQuestLogChoices
	local told = false
	ns.OnQuestData(function()
		told = true
	end)
	local info = GetQuestLogChoiceInfo
	GetNumQuestLogChoices = function(id)
		return id == 500 and #choices or count(id)
	end
	GetQuestLogChoiceInfo = function(i, id)
		if id == 500 then
			return name, 1, 1, 1, true, choices[i]
		end
		return info(i, id)
	end
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 500, true)
	WOW.Advance(0.1)
	choices = { 71, 72 }
	WOW.Advance(0.1)
	T.eq(told, false, "not named yet")
	name = "Arrows"
	WOW.Advance(0.2)
	T.eq(told, true)
	T.eq(gives(ns, 500), "2:71,72")
	GetNumQuestLogChoices, GetQuestLogChoiceInfo = count, info
end)
T.catches('or "") == "" then -- (asking', 'or "") == nil then -- (asking')
T.catches("(n > 0 or HaveQuestRewardData(id)) and named(n", "HaveQuestRewardData(id) and named(n")
T.catches("return (#out > 0 or HaveQuestRewardData(id)) and out or nil", "return HaveQuestRewardData(id) and out or nil")

T.test("the game lets go of a quest's items and says one of each: older amounts stand, else it is asked and drawn again", function()
	local ns = start({ list = " 500=2:71x5,72,74x20", gives = { [500] = { choices = { 71, 72 }, rewards = { 74 } }, [501] = { choices = { 71, 72 } } } })
	for item = 71, 74 do
		WOW.items[item].cached = false
	end
	T.eq(gives(ns, 500), "2!:71x5,72,74x20")
	T.eq(WOW.loadRequests[500], nil, "nothing to ask")
	T.eq(gives(ns, 501), "2:71?,72?")
	gives(ns, 501)
	T.eq(WOW.loadRequests[501], 1, "asked for once")
	WOW.Fire("QUEST_DATA_LOAD_RESULT", 501, true)
	WOW.Advance(0.2)
	T.eq(ns.db.questGives, nil, "no names yet: nothing kept")
	T.eq(ns.GivesNews(), false)
	WOW.gives[501] = { choices = { { 71, 5 }, 72 } }
	for item = 71, 74 do
		WOW.items[item].cached = true
	end
	WOW.Advance(0.2)
	T.eq(ns.GivesNews(), true)
	T.eq(gives(ns, 501), "2:71x5,72")
	T.same(ns.db.questGives.lists, { [501] = "2:71x5,72" })
	WOW.rewardData[501] = nil -- it lets go of them all
	WOW.items[71].cached, WOW.gives[501] = false, { choices = { 71, 72 } }
	WOW.Fire("QUEST_ACCEPTED", 1)
	T.eq(gives(ns, 501), "2:71x5,72", "what it said before")
	T.same(ns.db.questGives.lists, { [501] = "2:71x5,72" })
end)
T.catches("\t\tns.AskQuest(id) -- (its names", "\t\t-- (its names")
T.catches("(now.n > 0 or older) and sure(list) then", "(now.n > 0 or older) then")
T.catches("unsure = not named or nil", "unsure = nil")

T.test("accepting a quest brings back the choices of those in your log: all are kept, seen or not", function()
	local ns = start({ list = "" })
	local a, b = WOW.quests[6184], WOW.quests[7261]
	WOW.rewardData[6184], WOW.rewardData[7261] = true, true
	a.choices, a.rewards, b.choices = {}, { 74 }, { 71 }
	T.eq(gives(ns, 6184), "0:74", "left out after the start")
	WOW.QuestData(7261)
	T.eq(gives(ns, 7261), "1:71", "one of two")
	a.choices, b.choices = { 71, 72 }, { 71, 73 }
	T.eq(gives(ns, 6184), "0:74", "asked once")
	WOW.Fire("QUEST_ACCEPTED", 1)
	T.eq(gives(ns, 6184), "2:71,72,74")
	T.same(ns.db.questGives.lists, { [6184] = "2:71,72,74", [7261] = "2:71,73" })
end)
T.catches("if take(q.questID).unsure then", "if false then")

T.test("settings that can't be read: listening goes on without them", function()
	local ns = start({ list = "", gives = { [500] = { choices = { 71, 72 } } } })
	ns.db = nil
	WOW.QuestData(500)
	T.eq(ns.lastError, nil)
	T.eq(gives(ns, 500), "2:71,72")
end)
T.catches("\tif ns.db then\n\t\tlocal gives = ns.db.questGives or", "\tif true then\n\t\tlocal gives = ns.db.questGives or")

T.test("/cql check <quest>: each one's word on what it gives", function()
	local ns = start({ list = " 500=2:71,72", gives = { [500] = { rewards = { 74 } } }, questie = { [71] = { 500 } } })
	local line = table.concat(ns.CheckLines(500), "\n"):match("quest 500 gives[^\n]*")
	T.eq(line, "quest 500 gives: the game now 0:74, kept nothing, our list 2:71,72, Questie 71; so 2:71,72,74")
end)
T.catches("line(nil, ns.GivesReport(questID))", "local _ = ns.GivesReport")

T.test("the real list (tools/quest_choices.py): every quest once, in order, with one to six choices, no item twice; all of them found", function()
	local ns = start({ list = true })
	local head = T.readFile("Data/QuestChoices.lua"):match("%-%- (%d+) quests, game build %d+")
	local n, before, wrong = 0, 0, {}
	for id, what in ns.QUEST_CHOICES:gmatch("(%d+)=(%S+)") do
		id, n = tonumber(id), n + 1
		local got = ns.GivesOf(id)
		local seen, fine = {}, id > before and got.whole and got.n >= 1 and got.n <= 6 and #got - got.n <= 4 and say(got):gsub("!", "") == what
		for _, it in ipairs(got) do
			fine, seen[it.id] = fine and not seen[it.id] and it.id > 0 and it.count > 0, true
		end
		before, wrong[#wrong + 1] = id, not fine and id .. "=" .. what or nil
	end
	T.same(wrong, {})
	T.eq(tostring(n), head, "as many as it says")
	T.ok(n > 200, "fixture: the list is there")
	T.eq(ns.QUEST_CHOICES:gsub("%s%d+=%d:[%dx,]+", ""):gsub("%s", ""), "", "nothing else in it")
end)
T.catches("local list = at and fromText(", "local list = at and at > 99 and fromText(")

T.test("accepting a quest brings back choices whose names come later: kept then, though no quest's data come", function()
	local ns = start({ list = "", gives = { [6184] = { choices = {} } } })
	T.eq(gives(ns, 6184), "0:")
	WOW.items[71].cached = false
	WOW.gives[6184] = { choices = { 71, 72 } }
	WOW.Fire("QUEST_ACCEPTED", 1)
	WOW.Advance(0.1)
	T.eq(ns.db.questGives, nil, "how many isn't known yet")
	WOW.items[71].cached, WOW.gives[6184] = true, { choices = { { 71, 10 }, 72 } }
	WOW.Advance(0.2)
	T.same(ns.db.questGives.lists, { [6184] = "2:71x10,72" })
	T.eq(WOW.loadRequests[6184], nil, "nothing asked for")
end)
T.catches("\t\t\t\tns.AwaitQuest(q.questID) -- (no", "\t\t\t\t-- (no")

T.test("another add-on asks for thousands of quests: nothing is looked up for them, and nothing drawn again for one that says the same", function()
	local ns = start({ list = "", gives = { [500] = { choices = { 71, 72 } }, [501] = { rewards = { 73 } } } })
	gives(ns, 500)
	WOW.QuestData(500)
	local looked, drawn, was, changed = 0, 0, ns.KeptGives, ns.DataChanged
	ns.KeptGives = function(id)
		looked = looked + 1
		return was(id)
	end
	ns.DataChanged = function(what, id)
		drawn = drawn + (what == "gold" and 1 or 0)
		return changed(what, id)
	end
	WOW.QuestData(501)
	T.eq(looked, 0, "no choice, and nobody here asked")
	WOW.QuestData(500)
	T.eq(looked, 1)
	T.eq(drawn, 0, "the same again")
	WOW.gives[500].rewards = { 73 }
	WOW.QuestData(500)
	T.eq(drawn, 1, "something new, though nothing had read it since")
end)
T.catches("if was or (ns.Public(GetNumQuestLogChoices(id, true)) or 0) > 0 then", "if true then")
T.catches("if was and list and toText(list) ~= (before and toText(before) or \"0:\") then", "if was and list then")
