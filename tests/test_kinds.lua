-- kinds: a quest's colours by its kind (the user's ask, 24 Dec 2026, docs/decisions/colours.md; Core/QuestKinds.lua,
-- Core/QuestColors.lua, Core/OwnColors.lua): the six kinds, the five sets for them, a number's and a name's own colour, one choice for
-- every theme (round 82, 25 Dec 2026), and what a save from before becomes. Where they are picked: test_pagetheme.lua.
local TOL = 1e-3

local function rgb(r, g, b)
	return ("%.3f %.3f %.3f"):format(r, g, b)
end

local function open(db)
	T.MockLog()
	T.FakeQuestie()
	db = db or {}
	db.schema = 4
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
		T.ok(#k.note > 0 and #k.name > 0, k.key)
	end
	T.eq(table.concat(keys, " "), "deadly hard normal easy grey ready")
	T.eq(ns.QuestKind({ level = 60, ready = true }), "ready")
end)
-- the example of a very easy quest is no such quest
T.catches('key = "grey", up = -28', 'key = "grey", up = -5')

T.test("the five sets: the game's colours, softer, white and gold names, ones a colour-blind player can tell apart; in the list as in a chain", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local seen = {}
	for _, c in ipairs(Logic.QUEST_NAMES) do
		ns.SetColor("names", c[1])
		local alone, all = c[1] == "level" or c[1] == "gold", {}
		for i, k in ipairs(Logic.QUEST_KINDS) do
			local no, name = rgb(unpack(ns.KindsNow()[k.key][1])), rgb(unpack(ns.KindsNow()[k.key][2]))
			T.eq(no, rgb(unpack(Logic.QuestTone(c[1], k.key, 1))), c[1] .. ": " .. k.key .. "'s number")
			T.eq(name, rgb(unpack(Logic.QuestTone(c[1], k.key, 2))), c[1] .. ": " .. k.key .. "'s name")
			T.eq(name ~= no, alone and k.key ~= "ready" and not (c[1] == "gold" and k.key == "normal"), c[1] .. ": " .. k.key .. ", apart from its number")
			all[i] = no .. name
		end
		all = table.concat(all)
		T.ok(not seen[all], c[1] .. ": like no other")
		seen[all] = true
	end
	T.eq(#ns.errors, 0)
end)

T.test("a colour of the player's own for one kind's number or name: every such quest at once, nothing else; the number whole beside it", function()
	local ns = open()
	ns.KeepSettings({ openMapStrong = 0 }) -- (on an opened zone's drawing a dim name is a little brighter: openzone)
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
	ns.SetColor(k.title, "6aa9ee")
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
	ns.SetColor(k.no, "6aa9ee")
	for _, r in ipairs(now()) do
		if ns.QuestKind(r[1]) == kind then
			T.eq(r[2], blue, "the number")
			T.near(r[4], ns.Layout.quest.level.a, TOL, "beside a name of its own colour a little fainter")
		end
	end
	T.same(ns.db.questOwn, { [k.no] = "6aa9ee", [k.title] = "6aa9ee" }, "kept")
	ns.SetColor(k.no, nil)
	ns.SetColor(k.title, nil)
	for i, r in ipairs(now()) do
		T.eq(r[2] .. r[3], was[i][2] .. was[i][3], "all as it was")
	end
	T.eq(ns.db.questOwn, nil)
	T.eq(#ns.errors, 0)
end)

T.test("another set lets the quests' own colours go, not the theme's; another theme keeps them all", function()
	local ns = T.Load()
	ns.SetColor("hardNo", "6aa9ee")
	ns.SetColor("readyName", "b795ea")
	ns.SetColor("zones", "93d3ea")
	ns.SetColor("btn", "steel")
	local own = { hardNo = "6aa9ee", readyName = "b795ea" }
	T.same(ns.db.questOwn, own, "other buttons: kept")
	ns.SetLook("midnight")
	T.same(ns.LookWorn().quests, own, "another theme: the same quests")
	T.eq(ns.LookWorn().own, nil, "its own zones")
	ns.SetLook("classic")
	ns.TryLook(nil, "names", "soft")
	T.eq(rgb(unpack(ns.KindsNow().hard[1])), rgb(unpack(ns.Logic.QuestTone("soft", "hard", 1))), "tried: as the click would leave it")
	ns.TryLook()
	T.eq(rgb(unpack(ns.KindsNow().hard[1])), rgb(0x6a / 255, 0xa9 / 255, 0xee / 255))
	ns.SetColor("names", "soft")
	T.eq(ns.db.questNames .. " " .. tostring(ns.db.questOwn), "soft nil")
	T.same(ns.LookChanges(), { btn = "steel", own = { zones = "93d3ea" } }, "the theme's as they were")
end)
-- another set keeps the quests' own colours over it
T.catches("return { names = v }", "return { names = v, own = quests.own }")
