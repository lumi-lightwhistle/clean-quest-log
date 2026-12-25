-- kinds: a quest's colours by its kind, and a step's (the user's ask, 24 Dec 2026, docs/decisions/colours.md; Core/QuestKinds.lua,
-- Core/QuestColors.lua, Core/OwnColors.lua): the six kinds, the four looks for them, a number's and a name's own colour, what a save
-- from before them becomes; one kind lit in the list, the others back (UI/List/KindLight.lua). Where they are picked:
-- test_pagetheme.lua, test_edit.lua.
local TOL = 1e-3

local function rgb(r, g, b)
	return ("%.3f %.3f %.3f"):format(r, g, b)
end

local function open(db)
	T.MockLog()
	T.FakeQuestie()
	db = db or {}
	db.schema = 3
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

-- The list's quest rows on show: { row, its quest }.
local function rows(ns)
	local out = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" then
			out[#out + 1] = { row, row.data.q }
		end
	end
	return out
end

T.test("six kinds: how far over or under your level, or ready; a player's level gives each an example of it", function()
	local ns = T.Load()
	local Logic, keys = ns.Logic, {}
	for i, k in ipairs(Logic.QUEST_KINDS) do
		keys[i] = k.key
		if k.key ~= "ready" then
			local mine = 60
			local r, g, b = Logic.DifficultyRGB(Logic.KindLevel(k, mine), mine)
			T.eq(Logic.DifficultyTone(r, g, b), k.key, "a level " .. Logic.KindLevel(k, mine) .. " quest at 60")
			T.eq(rgb(r, g, b), rgb(unpack(k.rgb)), k.key .. ": the game's own colour of it")
		end
		T.ok(Logic.KindLevel(k, 1) >= 1, "never under 1")
		T.ok(#k.note > 0 and #k.short > 0, k.key)
	end
	T.eq(table.concat(keys, " "), "deadly hard normal easy grey ready")
	T.eq(ns.QuestKind({ level = 60, ready = true }), "ready")
end)
-- the example of a very easy quest is no such quest
T.catches('key = "grey", up = -28', 'key = "grey", up = -5')

T.test("the four looks: full, soft, white and gold names; a ready quest in the finished colour in each", function()
	local ns = T.Load()
	local Logic, C = ns.Logic, ns.C
	for _, c in ipairs(Logic.LookChoices("names")) do
		ns.SetLookPick("names", c[1])
		local alone = c[1] == "level" or c[1] == "gold"
		for _, k in ipairs(Logic.QUEST_KINDS) do
			local no, name = rgb(ns.KindRGB(k.key, 1)), rgb(ns.KindRGB(k.key, 2))
			if k.key == "ready" then
				T.eq(no .. " " .. name, rgb(unpack(C.done)) .. " " .. rgb(unpack(C.done)), c[1])
			else
				T.eq(no, rgb(Logic.QuestTone(c[1], unpack(k.rgb))), c[1] .. ": " .. k.key .. "'s number")
				T.eq(name, alone and rgb(unpack(c[1] == "gold" and C.gold or Logic.NAME_CREAM)) or no, c[1] .. ": " .. k.key .. "'s name")
			end
		end
	end
	T.eq(#ns.errors, 0)
end)

T.test("a colour of the player's own for one kind's number or name: every such quest at once, nothing else; the number whole beside it", function()
	local ns = open()
	ns.KeepSettings({ openMaps = false }) -- (on an opened zone's drawing a dim name is a little brighter: openzone)
	local all = rows(ns)
	local kind
	for _, r in ipairs(all) do
		kind = kind or r[2].id ~= ns.S.sel and not r[2].ready and ns.QuestKind(r[2]) or nil
	end
	T.ok(kind, "fixture")
	local k = ns.Logic.QuestKind(kind)
	local function now()
		local out = {}
		for i, r in ipairs(rows(ns)) do
			out[i] = { r[2], rgb(r[1].level:GetTextColor()), rgb(r[1].title:GetTextColor()), select(4, r[1].level:GetTextColor()) }
		end
		return out
	end
	local was = now()
	ns.SetOwnColor(k.title, "6aa9ee")
	local blue, seen = rgb(0x6a / 255, 0xa9 / 255, 0xee / 255), 0
	for i, r in ipairs(now()) do
		if ns.QuestKind(r[1]) == kind then
			seen = seen + 1
			T.eq(r[3], blue, r[1].title .. ": the name")
			T.eq(r[2], was[i][2], "its number as it was")
			T.near(r[4], 1, TOL, "and at full strength, no longer the name's own colour")
		else
			T.eq(r[2] .. r[3], was[i][2] .. was[i][3], r[1].title .. ": another kind, as it was")
		end
	end
	T.ok(seen > 0)
	ns.SetOwnColor(k.no, "6aa9ee")
	for _, r in ipairs(now()) do
		if ns.QuestKind(r[1]) == kind then
			T.eq(r[2], blue, "the number")
			T.near(r[4], ns.Layout.quest.level.a, TOL, "beside a name of its own colour a little fainter")
		end
	end
	T.eq(rgb(ns.KindPlain(kind, 2)), rgb(unpack(k.rgb)), "the theme's own is still known")
	T.ok(ns.LookUnsaved(), "waits to be saved")
	ns.SetOwnColor(k.no, nil)
	ns.SetOwnColor(k.title, nil)
	for i, r in ipairs(now()) do
		T.eq(r[2] .. r[3], was[i][2] .. was[i][3], "all as it was")
	end
	T.eq(ns.db.lookDraft, nil)
	T.eq(#ns.errors, 0)
end)

T.test("another look for the names lets the player's own of them go, not their other colours", function()
	local ns = T.Load()
	ns.SetOwnColor("hardNo", "6aa9ee")
	ns.SetOwnColor("readyName", "b795ea")
	ns.SetOwnColor("stepNow", "ffffff")
	ns.SetOwnColor("zones", "9fd0ea")
	ns.SetLookPick("btn", "steel")
	T.same(ns.LookChanges().own, { hardNo = "6aa9ee", readyName = "b795ea", stepNow = "ffffff", zones = "9fd0ea" }, "other buttons: kept")
	ns.TryLook(nil, "names", "soft")
	T.eq(next(ns.C.kinds), nil, "tried: as the click would leave it")
	ns.TryLook()
	T.ok(ns.C.kinds.hard and ns.C.kinds.ready)
	ns.SetLookPick("names", "soft")
	T.same(ns.LookChanges(), { names = "soft", btn = "steel", own = { stepNow = "ffffff", zones = "9fd0ea" } })
end)
-- another look keeps the names' own colours over it
T.catches("\t\town[k.no], own[k.title] = nil, nil\n", "")

T.test("a chain's steps: finished, yours and later ones, each its name, the number before it a little darker, its piece of the bar", function()
	local ns = T.Load()
	local C = ns.C
	local was = { zone = rgb(unpack(C.zone)), pin = rgb(unpack(C.hereName)) }
	for key, state in pairs({ stepDone = "done", stepNow = "current", stepNext = "ahead" }) do
		local plain = rgb(unpack(C.rowTitle[state]))
		ns.SetOwnColor(key, "6aa9ee")
		local c = C.rowTitle[state]
		T.eq(rgb(unpack(c)), rgb(0x6a / 255, 0xa9 / 255, 0xee / 255), key)
		T.near(C.rowLevel[state][3], c[3] * 0.74, TOL, key .. ": the number before it")
		ns.SetOwnColor(key, nil)
		T.eq(rgb(unpack(C.rowTitle[state])), plain, key .. ": the theme's own again")
	end
	ns.SetOwnColor("mark", "93d3ea")
	ns.SetOwnColor("stepNow", "ff4d3d")
	T.eq(rgb(unpack(C.chainYou)), rgb(unpack(C.rowTitle.current)), "your piece of the bar is your step's, over Highlight and icons")
	T.ok(rgb(unpack(C.hereName)) ~= was.pin, "which has the rest")
	T.eq(rgb(unpack(C.zone)), was.zone)
end)

----------------------------------------
-- A save from before them
----------------------------------------
T.test("saved quest colours from before: the one name colour is every unfinished kind's and your step's; Completed a ready quest's and a finished step's", function()
	local names = {}
	for _, kind in ipairs({ "deadly", "hard", "normal", "easy", "grey" }) do
		names[kind .. "Name"] = "ff9ad0"
	end
	local both = { readyNo = "9ad0ff", readyName = "9ad0ff", stepDone = "9ad0ff", stepNow = "ff9ad0", zones = "bfe0b4" }
	for key, v in pairs(names) do
		both[key] = v
	end
	names.stepNow = "ff9ad0"
	for i, case in ipairs({ { { own = { quests = "ff9ad0", done = "9ad0ff", zones = "bfe0b4" } }, { names = "gold", own = both } },
		{ { own = { quests = "ff9ad0" }, btn = "steel" }, { names = "gold", btn = "steel", own = names } },
		{ { green = "jade", names = "soft" }, { own = { readyNo = "58e3a6", readyName = "58e3a6", stepDone = "4f9f80" } } },
		{ { green = "jade", own = { done = "9ad0ff" } }, { own = { readyNo = "9ad0ff", readyName = "9ad0ff", stepDone = "9ad0ff" } } },
		{ { own = { zones = "bfe0b4" } }, { own = { zones = "bfe0b4" } } } }) do
		local ns = T.Load({ db = { schema = 3, look = "wine", lookTweaks = { wine = case[1] } } })
		T.same(ns.db.lookTweaks, { wine = case[2] }, "case " .. i)
		T.ok(not ns.LookUnsaved(), "saved already")
		local again = T.Load({ db = ns.db })
		T.same(again.db.lookTweaks, { wine = case[2] }, "case " .. i .. ": loaded again, the same")
		T.eq(#again.errors, 0)
	end
	local ns = T.Load({ db = { schema = 3, look = "wine", lookDraft = { own = { done = "9ad0ff" } } } })
	T.same(ns.db.lookDraft, { own = { readyNo = "9ad0ff", readyName = "9ad0ff", stepDone = "9ad0ff" } }, "what waited to be saved too")
end)

----------------------------------------
-- One kind lit in the list
----------------------------------------
T.test("one kind lit: the other quests stand back, softly, headings never; another at once from where they are; then all whole again", function()
	local ns = open()
	local all = rows(ns)
	local count = {}
	for _, r in ipairs(all) do
		local kind = ns.QuestKind(r[2])
		count[kind] = (count[kind] or 0) + 1
	end
	local a, b = next(count)
	b = next(count, a)
	T.ok(a and b, "fixture: two kinds")
	local function check(kind, back, say)
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() then
				local q = row.data.kind == "quest" and row.data.q
				local want = q and kind and ns.QuestKind(q) ~= kind and back or 1
				T.near(row:GetAlpha(), want, TOL, say .. ": " .. (q and q.title or row.data.zone))
			end
		end
	end
	ns.LightKind(a)
	check(nil, 1, "not at once")
	WOW.Advance(0.5)
	check(a, 0.42, "lit")
	ns.RenderList()
	check(a, 0.42, "drawn again: still")
	ns.LightKind(b)
	WOW.Advance(0.5)
	check(b, 0.42, "another")
	ns.LightKind(nil)
	WOW.Advance(0.5)
	check(nil, 1, "none")
	T.eq(#ns.errors, 0)
end)
-- a kind lit at once, not softly
T.catches("far:Go(0, true)\n\tfar:Go(1)", "far:Go(1, true)")
