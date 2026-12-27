-- needs (27 Dec 2026, docs/decisions/chain.md): what a quest still to come asks of you that you haven't got, in Questie's word; the chain
-- kept says it anew once it is another.
local SKILL, SPEC, REP = "requiredSkill", "requiredSpecialization", "requiredMinRep"

T.test("the line for what you haven't got: a level, a profession, a standing, a quest; what no longer lets you have it", function()
	local ns = T.Load()
	local say = { skill = function(id)
		return ({ [202] = "Engineering", [356] = "Fishing" })[id]
	end, spec = function(id)
		return id == 20219 and "Gnomish Engineer" or nil
	end, spell = function(id)
		return id == 33388 and "Apprentice Riding" or nil
	end, faction = function()
		return "Timbermaw Hold"
	end }
	for _, c in ipairs({
		{ {} },
		{ { requiredLevel = 57 }, nil, "Needs level 57" },
		{ { [SKILL] = { 202, 250 } }, nil, "Needs Engineering 250" },
		{ { [SKILL] = { 356, 1 } }, nil, "Needs Fishing" },
		{ { [SKILL] = { 202, 250 }, requiredLevel = 55 }, nil, "Needs level 55 and Engineering 250" },
		{ { [SKILL] = { 1, 250 } } },
		{ { [SPEC] = 20219 }, nil, "Needs Gnomish Engineer" },
		{ { [SPEC] = 202 } },
		{ { requiredSpell = 33388 }, nil, "Needs Apprentice Riding" },
		{ { requiredSpell = -33388 }, nil, "Already learned" },
		{ { [REP] = { 576, 9000 } }, nil, "Needs Honored with Timbermaw Hold" },
		{ { [REP] = { 576, 4500 } }, nil, "Needs Friendly +1,500 with Timbermaw Hold" },
		{ { [REP] = { 576, -9000 } }, nil, "Needs Hated with Timbermaw Hold" },
		{ { requiredMaxRep = { 576, 9000 } }, nil, "Only below Honored with Timbermaw Hold" },
		{ { requiredMaxRep = { 576, 2999 } }, nil, "Only below Friendly with Timbermaw Hold" },
		{ { requiredMaxLevel = 40, requiredLevel = 50 }, nil, "Only up to level 40" },
		{ {}, { "Blackrock Blockade" }, "Needs Blackrock Blockade" },
		{ { requiredLevel = 20 }, { "One", "Two" }, "Needs level 20 and 2 other quests" },
	}) do
		local need, have = ns.Logic.NeedLine(c[1], {}, c[2], say)
		T.eq(need or have, c[3])
		T.eq(have, c[3] == "Already learned" and c[3] or nil, "had already: not something you lack")
	end
	-- what you have (the user, 27 Dec 2026: "it should be green text"): said beside what you haven't, or alone
	for _, c in ipairs({
		{ {}, { [SKILL] = { 202, 250 } }, nil, "Needs Engineering 250" },
		{ { requiredLevel = 57 }, { [SKILL] = { 202, 250 }, [SPEC] = 20219 }, "Needs level 57", "and Engineering 250 and Gnomish Engineer" },
		{ { [SKILL] = { 356, 1 } }, { requiredLevel = 5 }, "Needs Fishing" },
		{ {}, { requiredLevel = 5, requiredMaxLevel = 60, requiredMaxRep = { 576, 9000 }, requiredSpell = -33388 } },
		{ {}, { [REP] = { 576, 9000 } }, nil, "Needs Honored with Timbermaw Hold" },
		{ {}, { [REP] = { 576, 0 } } }, -- (Neutral: nearly everyone is)
		{ {}, { requiredSpell = 33388 }, nil, "Needs Apprentice Riding" },
		{ { requiredMaxLevel = 40 }, { [SKILL] = { 202, 250 } }, "Only up to level 40" },
	}) do
		local need, have = ns.Logic.NeedLine(c[1], c[2], nil, say)
		T.eq(need, c[3])
		T.eq(have, c[4])
	end
	T.eq(ns.Logic.NeedText({ need = "Needs level 57", have = "and Fishing" }, "|cff00ff00"), "Needs level 57 |cff00ff00and Fishing|r")
	T.eq(ns.Logic.NeedText({ have = "Needs Fishing" }, "|cff00ff00"), "|cff00ff00Needs Fishing|r")
	T.eq(ns.Logic.NeedText({}, "|cff00ff00"), nil)
end)
T.catches('return v[2] > 0', 'return true')
T.catches('elseif got and s[3] and s[3](got) then', 'elseif false then')
T.catches('return nil, nil, "Already learned"', 'return nil, "Already learned"')
T.catches("(v[2] or 0) > 1", "true")
T.catches('also[2] and #also .. " other quests" or also[1]', "also[1]")

T.test("asked of Questie for the quests to come alone; only the level without its word; another one: the chain is made anew", function()
	local quests = {}
	for id = 1, 3 do
		quests[id] = { name = "Quest " .. id, questLevel = 10, requiredLevel = id == 3 and 99 or 1, zoneOrSort = 12, xp = 100, nextQuestInChain = id < 3 and id + 1 or nil }
	end
	local met = false
	local needs = setmetatable({}, { __index = function(_, id)
		return { { field = "requiredLevel", value = 1, isMet = true }, { field = SKILL, value = { 202, 250 }, isMet = met or id == 2 } }
	end })
	local function lines(given)
		T.FakeQuestie({ quests = quests, done = {}, needs = given })
		local ns = T.Load()
		local function now()
			local t = {}
			for i, r in ipairs(ns.Questie.Chain(1).rows) do
				t[i] = tostring(r.need or r.have)
			end
			return table.concat(t, ", ")
		end
		return now(), ns, now
	end
	T.eq((lines()), "nil, nil, Needs level 99", "an older Questie")
	local got, ns, now = lines(needs)
	T.eq(got, "nil, Needs Engineering 250, Needs Engineering 250", "not yours")
	local r = ns.Questie.Chain(1).rows
	T.eq(tostring(r[2].need) .. " " .. tostring(r[3].have), "nil nil", "one you can take, one you can't")
	T.eq(ns.Questie.Recheck(1), false, "the same: kept")
	met = true
	T.eq(ns.Questie.Recheck(1), true, "learned since")
	T.eq(now(), "nil, Needs Engineering 250, Needs Engineering 250")
	T.eq(ns.Questie.Chain(1).rows[3].need, nil)
end)
T.catches("(a.isMet == false and out or met)", "out")
T.catches("r.req > you and r.req or nil", "r.req or nil")
T.catches("local same = not Q.AddNeeds(c)", "local same = true")

T.test("a skill or a standing reached with the window open: said once Questie has it, the panel drawn when a line is another", function()
	local met = false
	T.MockLog()
	T.FakeQuestie({ needs = setmetatable({}, { __index = function()
		return { { field = SKILL, value = { 202, 250 }, isMet = met } }
	end }) })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	WOW.Advance(5)
	local function last()
		local rows = ns.SelectedChain().rows
		return rows[#rows]
	end
	T.eq(last().need, "Needs Engineering 250", "fixture")
	local drawn, fill = 0, ns.DrawerKit.FillRow
	ns.DrawerKit.FillRow = function(...)
		drawn = drawn + 1
		return fill(...)
	end
	WOW.Say("SKILL_LINES_CHANGED")
	WOW.Advance(4)
	T.eq(drawn, 0, "nothing another: nothing drawn")
	met = true
	WOW.Say("SKILL_LINES_CHANGED")
	WOW.Say("UPDATE_FACTION")
	WOW.Advance(1)
	T.eq(last().need, "Needs Engineering 250", "Questie hasn't looked yet")
	WOW.Advance(3)
	T.eq(tostring(last().need) .. ", " .. last().have, "nil, Needs Engineering 250")
	T.ok(drawn > 0, "drawn")
end)
T.catches('ns.DataChanged("needs")', "")
T.catches("local SETTLED, soon = 3, false", "local SETTLED, soon = 0, false")
T.catches("return ns.Questie.AddNeeds(ns.SelectedChain()) and {", "return {")
