-- overview: the chain panel's tabs, pure rules (the chain overview round, picked 13 Dec 2026: Overview O8, Route R2,
-- Rewards W1, XP & rep G1; ..\CQL-session-prompts\24-chain-overview\BUILD-PLAN.md): where a step takes you, the
-- route's legs (the mock's three chains: The Haunted Isle, The Missing Diplomat, Onyxia's attunement, their places as
-- the mock's stepz.js read them from QuestieDB), the places, the lead reward and its line, the strip's boxes (a loss,
-- a raid, one dungeon, no dungeon -> zones, at most 4) and their x, your XP line and your standing rows; then the tabs
-- drawn on the chain 6184 (Flint Shadowmore, 6 steps, you on 3): the strip and its saved pick, the Overview (the line
-- alone, the reward and Before it, a choice fanned, the number strip with its icons, gutters and hovers), Route (legs
-- on a rail, a dungeon's swirl), Rewards (a row per step, opening at your step, the wheel), XP & rep (your bar, your
-- standings) and no tabs in any other state.
local NDASH, DOT = "\226\128\147", " \194\183 "

local INST = { ["Blackrock Depths"] = 1, ["Blackrock Spire"] = 1, ["The Deadmines"] = 1, ["Molten Core"] = 2 }

-- Steps from { from, at, to } names, numbered 1..n.
local function steps(list)
	local out = {}
	for i, r in ipairs(list) do
		local s = { n = i }
		for k, key in ipairs({ "from", "at", "to" }) do
			s[key] = r[k] and { name = r[k], k = INST[r[k]] or 0 } or nil
		end
		out[i] = s
	end
	return out
end

local function legText(legs)
	local out = {}
	for _, l in ipairs(legs) do
		out[#out + 1] = l.name .. " " .. l.range .. " " .. l.state .. (l.only and (" (" .. l.only .. ")") or "")
	end
	return table.concat(out, " | ")
end

local STV, AM = "Stranglethorn Vale", "Alterac Mountains"
local HAUNT = { { STV, STV, STV }, { STV, STV, STV }, { STV, STV, STV }, { STV, AM, AM }, { AM, STV, STV },
	{ STV, STV, STV }, { STV, STV, STV } }
local SW, DW, WL, DM = "Stormwind City", "Duskwood", "Wetlands", "Dustwallow Marsh"
local DIP = { { SW, SW, SW }, { SW, SW, SW }, { SW, SW, SW }, { SW, DW, DW }, { DW, DW, DW }, { DW, SW, SW },
	{ SW, SW, SW }, { SW, SW, SW }, { SW, SW, SW }, { SW, WL, WL }, { WL, WL, WL }, { WL, WL, WL }, { WL, DM, DM },
	{ DM, DM, DM }, { DM, DM, DM }, { DM, DM, DM }, { DM, DM, DM } }
local BS, RR, BRD, WS, BRS = "Burning Steppes", "Redridge Mountains", "Blackrock Depths", "Winterspring", "Blackrock Spire"
local ONY = { { BS, BS, BS }, { BS, RR, RR }, { RR, SW, SW }, { SW, SW, SW }, { SW, RR, RR }, { RR, BS, BS },
	{ BS, BS, BS }, { BS, BRD, BRD }, { BRD, BRD, BS }, { BRD, BRD, BRD }, { BRD, BRD, BRD }, { BRD, BRD, BS },
	{ BS, SW, SW }, { SW, SW, SW }, { SW, WS, WS }, { WS, BRS, WS } }

T.test("Logic.Legs: a leg each time the chain moves you; a step that moves you joins both (the mock's three chains)", function()
	local Logic = T.Load().Logic
	local d = function(s)
		return (s:gsub("%-", NDASH))
	end
	T.eq(legText(Logic.Legs(steps(HAUNT), 5)),
		d(STV .. " 1-4 done | " .. AM .. " 4-5 done | " .. STV .. " 5-7 cur"), "The Haunted Isle: three legs, not one")
	T.eq(legText(Logic.Legs(steps(DIP), 10)), d("Stormwind City 1-4 done | Duskwood 4-6 done | Stormwind City 6-10 done"
		.. " | Wetlands 10-13 cur | Dustwallow Marsh 13-17 ahead"), "The Missing Diplomat: filed under Stormwind, travels")
	T.eq(legText(Logic.Legs(steps(ONY), 10)), d("Burning Steppes 1-2 done | Redridge Mountains 2-3 done | Stormwind City"
		.. " 3-5 done | Redridge Mountains 5-6 done | Burning Steppes 6-8 done | Blackrock Depths 8-9 done | Burning"
		.. " Steppes 9 done (hand in) | Blackrock Depths 10-12 cur | Burning Steppes 12-13 ahead (hand in, pick up) |"
		.. " Stormwind City 13-15 ahead | Winterspring 15-16 ahead | Blackrock Spire 16 ahead | Winterspring 16 ahead"
		.. " (hand in)"), "Onyxia's attunement: a stop where you only hand in or pick up says so")
	local legs = Logic.Legs(steps(ONY), 10)
	T.eq(legs[8].k, 1, "a dungeon's leg knows it")
	T.eq(legs[8].line, "Steps 10" .. NDASH .. "12")
	T.eq(legs[7].line, "Step 9" .. DOT .. "hand in")
	T.same(legs[8].does, { 10, 11, 12 })
	T.eq(Logic.Legs({ { n = 1 }, { n = 2 } }, 1), nil, "no places: no legs")
end)

T.test("Logic.ChainPlaces: every place once, in the order you first go there, with the steps that touch it", function()
	local Logic = T.Load().Logic
	local ps = Logic.ChainPlaces(steps(ONY))
	local names = {}
	for _, p in ipairs(ps) do
		names[#names + 1] = p.name
	end
	T.eq(table.concat(names, ", "), "Burning Steppes, Redridge Mountains, Stormwind City, Blackrock Depths, Winterspring,"
		.. " Blackrock Spire", "Route's count: 6")
	T.same(ps[4].steps, { 8, 9, 10, 11, 12 })
	T.eq(ps[6].k, 1)
	T.eq(Logic.StepRange({ 3 }), "Step 3")
	T.eq(Logic.StepRange({ 3, 4, 5 }), "Steps 3" .. NDASH .. "5")
	T.eq(Logic.StepRange({ 3, 5, 9 }), "Steps 3, 5, 9")
end)

T.test("Logic.StepAt / TopZone: objectives' zone, then the dungeon it's filed under, the hand-in, the pick-up, the filed zone", function()
	local Logic = T.Load().Logic
	T.eq(Logic.StepAt({ obj = "A", inst = "B", to = "C", from = "D", filed = "E" }), "A")
	T.eq(Logic.StepAt({ inst = "B", to = "C", from = "D", filed = "E" }), "B")
	T.eq(Logic.StepAt({ to = "C", from = "D", filed = "E" }), "C", "a speak-to step goes where you hand it in")
	T.eq(Logic.StepAt({ from = "D", filed = "E" }), "D")
	T.eq(Logic.StepAt({ filed = "E" }), "E", "the filed zone only as a fallback")
	T.eq(Logic.TopZone({ [10] = 2, [40] = 3 }, { 10, 40 }), 40, "most weight")
	T.eq(Logic.TopZone({ [10] = 2, [40] = 2 }, { 40, 10 }), 40, "a tie: the first seen")
	T.eq(Logic.TopZone({}, {}), nil)
end)

T.test("Logic.GiveSplit / KindWords: one of, one of N plus the rest, one or more of (the index can't tell)", function()
	local Logic = T.Load().Logic
	local a, b, c = { itemID = 1 }, { itemID = 2 }, { itemID = 3 }
	local ch, fx, also = Logic.GiveSplit({ items = { a, b, c }, choose = true, nChoice = 2 })
	T.eq(#ch, 2)
	T.eq(#fx, 1)
	T.eq(fx[1], c, "what it gives besides, after the choices")
	T.eq(also, " one of 2, plus 1")
	ch, fx, also = Logic.GiveSplit({ items = { a, b }, choose = true, nChoice = 2 })
	T.eq(also, " one of")
	ch, fx, also = Logic.GiveSplit({ items = { a }, choose = true, nChoice = 1 })
	T.eq(#ch, 0, "a lone choice is simply given")
	T.eq(also, "")
	ch, fx, also = Logic.GiveSplit({ items = { a, b }, choose = false, nChoice = 0, guess = true })
	T.eq(#ch + #fx, 2)
	T.eq(#ch, 0)
	T.eq(also, " one or more of")
	ch, fx, also = Logic.GiveSplit({ items = { a, b } })
	T.eq(also, "", "all given")
	ch, fx, also = Logic.GiveSplit(nil)
	T.eq(#ch + #fx, 0)
	local gs = Logic.RewardGroups({ rows = { { id = 1, step = 1 }, { id = 2, step = 2 } } }, function(id)
		return id == 1 and { items = { a, b, c }, choose = true, nChoice = 2 } or { items = { a, b }, guess = true }
	end, 1)
	T.eq(gs[1].kind, "split")
	T.eq(gs[1].nChoice, 2)
	T.eq(Logic.KindWords(gs[1]), "One of 2, plus 1")
	T.eq(gs[2].kind, "some")
	T.eq(Logic.KindWords(gs[2]), "One or more")
end)

T.test("Logic.ChoiceWords / ItemKind: the words beside a reward (Just the choice), one item's type line", function()
	local Logic = T.Load().Logic
	local a, b, c = { itemID = 1 }, { itemID = 2 }, { itemID = 3 }
	T.eq(Logic.ChoiceWords({ items = { a } }), nil, "one item: its name and type instead")
	T.eq(Logic.ChoiceWords({ items = { a, b, c }, kind = "one", nChoice = 3 }), "Choose 1 of 3")
	T.eq(Logic.ChoiceWords({ items = { a, b, c }, kind = "split", nChoice = 2 }), "Choose 1 of 2, plus 1")
	T.eq(Logic.ChoiceWords({ items = { a, b }, kind = "some" }), "One or more of 2", "the database can't tell")
	T.eq(Logic.ChoiceWords({ items = { a, b } }), "All 2")
	T.eq(Logic.ItemKind("Armor", "Leather", "INVTYPE_LEGS"), "Leather legs")
	T.eq(Logic.ItemKind("Armor", "Cloth", "INVTYPE_ROBE"), "Cloth chest")
	T.eq(Logic.ItemKind("Armor", "Miscellaneous", "INVTYPE_FINGER"), "Ring")
	T.eq(Logic.ItemKind("Armor", "Cloth", "INVTYPE_CLOAK"), "Cloak")
	T.eq(Logic.ItemKind("Weapon", "One-Handed Swords", "INVTYPE_WEAPON"), "One-handed sword")
	T.eq(Logic.ItemKind("Weapon", "Daggers", "INVTYPE_WEAPON"), "Dagger")
	T.eq(Logic.ItemKind("Weapon", "Staves", "INVTYPE_2HWEAPON"), "Staff")
	T.eq(Logic.ItemKind("Container", "Bag", "INVTYPE_BAG"), "Bag")
	T.eq(Logic.ItemKind("Quiver", "Ammo Pouch", "INVTYPE_BAG"), "Ammo pouch")
	T.eq(Logic.ItemKind("Quest", "Quest", ""), "Quest item")
	T.eq(Logic.ItemKind(nil, nil, nil), nil, "unknown: no line")
end)

T.test("Logic.RewardGroups / LeadReward / LeadLine: the end's reward leads, else the last; the others before it", function()
	local Logic = T.Load().Logic
	local chain = { total = 5, current = 3, rows = {
		{ id = 1, step = 1 }, { id = 2, step = 2 }, { id = 3, step = 3 }, { id = 4, step = 4 }, { id = 5, step = 5 } } }
	local items = { [2] = { items = { { itemID = 20 } } }, [4] = { items = { { itemID = 40 }, { itemID = 41 } } },
		[5] = { items = { { itemID = 50 }, { itemID = 51 } }, choose = true, nChoice = 2 }, [1] = { items = {} } }
	local gs, count, pending = Logic.RewardGroups(chain, function(id)
		if id == 3 then
			return nil
		end
		return items[id] or { items = {} }
	end, 3)
	T.eq(#gs, 3)
	T.eq(count, 5, "every step's items")
	T.eq(pending, true, "step 3 still unknown")
	T.eq(gs[1].state, "done")
	T.eq(gs[2].choice, false, "two items the source gives both of: not a choice (itemsOf says)")
	T.eq(gs[3].choice, true, "the log says choose")
	T.eq(gs[3].kind, "one")
	T.eq(Logic.KindWords(gs[3]), "One of")
	T.eq(Logic.KindWords(gs[2]), nil, "all given: no words")
	T.eq(gs[2].state, "ahead")
	local lead, before = Logic.LeadReward(gs, 5)
	T.eq(lead.n, 5, "the end's reward")
	T.eq(#before, 2)
	T.eq(Logic.LeadLine(lead, 5, 3), "Final reward", "the end's: its heading (round 42, the user's pick, 17 Dec 2026)")
	lead, before = Logic.LeadReward({ gs[1], gs[2] }, 5)
	T.eq(lead.n, 4, "no reward at the end: the last one leads")
	T.eq(#before, 1)
	T.eq(Logic.LeadLine(lead, 5, 3), "Step 4 reward")
	lead, before = Logic.LeadReward({}, 5)
	T.eq(lead, nil)
	T.eq(#before, 0)
	T.eq(Logic.LeadLine(nil, 5, 3), "5 steps" .. DOT .. "you're on 3")
end)

T.test("Logic.OverviewStrip: XP, Rep, Loss, the dungeons (Instances with a raid) else zones, Levels; at most 4", function()
	local Logic = T.Load().Logic
	local function labels(boxes)
		local out = {}
		for _, b in ipairs(boxes) do
			out[#out + 1] = b.label .. "=" .. b.text
		end
		return table.concat(out, " ")
	end
	local zone = function(n)
		return { name = n, k = 0 }
	end
	local rep = { { name = "A", amount = 150 }, { name = "B", amount = 350 }, { name = "C", amount = -25 },
		{ name = "D", amount = -100 } }
	T.eq(labels(Logic.OverviewStrip({ xp = 87250, rep = rep, places = { zone("X"), { name = "BRD", k = 1 } },
		levels = { 54, 60 } })), "XP=87,250 Rep=+500 Loss=-125 Dungeon=1",
		"every gain summed, every loss summed, never netted off (the user, 21 Dec 2026); four boxes, levels cut")
	local b = Logic.OverviewStrip({ xp = 10, rep = rep })
	T.eq(b[3].red, true, "the loss in red")
	T.eq(b[3].icon, "rep")
	T.eq(labels(Logic.OverviewStrip({ xp = 500, places = { { name = "MC", k = 2 }, { name = "BRD", k = 1 } },
		levels = { 58, 60 } })), "XP=500 Instances=2 Levels=58" .. NDASH .. "60", "a raid among them: Instances")
	T.eq(labels(Logic.OverviewStrip({ places = { { name = "BRD", k = 1 }, { name = "BRS", k = 1 } } })), "Dungeons=2")
	T.eq(labels(Logic.OverviewStrip({ xp = 500, places = { zone("X"), zone("Y"), zone("Z") }, levels = { 28, 38 } })),
		"XP=500 Zones=3 Levels=28" .. NDASH .. "38", "no dungeon: the zones")
	T.eq(labels(Logic.OverviewStrip({ places = { zone("X") }, levels = { 5, 5 } })), "Zone=1 Levels=5")
	T.eq(#Logic.OverviewStrip({}), 0)
	T.same(Logic.ChainLevels({ rows = { { level = 30 }, {}, { level = 28 }, { level = 38 } } }), { 28, 38 })
end)

T.test("Logic.StripX: boxes as wide as their words, a 12 gutter, the room left over shared to the boxes", function()
	local Logic = T.Load().Logic
	local xs = Logic.StripX({ 30, 20, 40 }, 234.6, 12, 10)
	local extra = (234.6 - 90 - 24) / 3
	T.near(xs[1], 10, 1e-9)
	T.near(xs[2], 10 + 30 + extra + 12, 1e-9)
	T.near(xs[3], xs[2] + 20 + extra + 12, 1e-9)
	T.near(xs[3] + 40 + extra, 244.6, 1e-9, "the last box ends at the right edge")
	local tight, g = Logic.StripX({ 60, 60, 60 }, 200, 12, 10)
	T.near(g, 10, 1e-9, "too little room for 12: the gutters share what is left")
	T.same(tight, { 10, 80, 150 }, "no box over the next one's rule")
	T.eq(Logic.StripTight({ 60, 60, 60 }, 200, 8), false)
	T.eq(Logic.StripTight({ 60, 60, 65 }, 200, 8), true, "under 8 between boxes")
end)

T.test("Logic.XPLine / XPLeft: P% -> Q%, or up a level and how far in; the XP from your step on", function()
	local Logic = T.Load().Logic
	local function me(level, xp, max, atMax)
		return { level = level, xp = xp, max = max, atMax = atMax }
	end
	local x = Logic.XPLine(me(33, 20100, 55800), 10950)
	T.eq(x.up, nil)
	T.eq(x.from, 36)
	T.eq(x.to, 56)
	T.near(x.frac, 20100 / 55800, 1e-9)
	T.near(x.ghost, 10950 / 55800, 1e-9)
	x = Logic.XPLine(me(20, 20000, 25200), 8000)
	T.eq(x.up, true)
	T.eq(x.to, math.floor(100 * 2800 / (25200 * 1.1) + 0.5))
	T.same(Logic.XPLine(me(60, 5000, 197800, true), 500), { level = 60, capped = true },
		"the maximum level: no percentages, nothing to come (the user, 21 Dec 2026)")
	T.same(Logic.XPLine(me(60, 0, 0), 500), { level = 60, capped = true }, "no bar: the same")
	T.eq(Logic.XPLine(me(20, 10, 100), 0), nil, "no XP to come")
	T.eq(Logic.XPLine(me(60, 0, 0, true), 0), nil, "a chain with no XP: no row")
	T.eq(Logic.XPLeft({ current = 2, rows = { { step = 1, xp = 100 }, { step = 2, xp = 50 }, { step = 3 },
		{ step = 4, xp = 7 } } }), 57)
end)

T.test("Logic.StandAfter / RepLeft / StandRows: a new standing first, then the biggest; the rest on one line", function()
	local Logic = T.Load().Logic
	T.same({ Logic.StandAfter(5, 5900, 200) }, { 6, 100 }, "Friendly 5900 + 200: Honored 100")
	T.same({ Logic.StandAfter(4, 100, -300) }, { 3, 2800 }, "a loss can drop you")
	T.same({ Logic.StandAfter(8, 990, 50) }, { 8, 1000 }, "Exalted stays")
	local chain = { current = 2, rows = { { id = 1, step = 1 }, { id = 2, step = 2 }, { id = 3, step = 3 } } }
	local rep = { [1] = { { id = 9, amount = 500, name = "Old" } }, [2] = { { id = 7, amount = 75, name = "A" } },
		[3] = { { id = 7, amount = 25, name = "A" }, { id = 8, amount = -10, name = "B" } } }
	local left = Logic.RepLeft(chain, function(id)
		return rep[id]
	end)
	T.eq(#left, 2, "step 1's reputation is already yours")
	T.eq(left[1].amount, 100)
	local facs = { { id = 1, name = "Big", i = 4, v = 0, gain = 300 }, { id = 2, name = "Up", i = 5, v = 5950, gain = 100 },
		{ id = 3, name = "C", i = 4, v = 0, gain = 250 }, { id = 4, name = "D", i = 4, v = 0, gain = 250 },
		{ id = 5, name = "E", i = 4, v = 0, gain = 250 } }
	local rows, rest = Logic.StandRows(facs, 3)
	T.eq(rows[1].name, "Up", "a faction this takes up a standing comes first")
	T.eq(rows[1].after, 6)
	T.eq(rows[2].name, "Big")
	T.eq(rows[3].name, "C")
	T.eq(rest, "+250 each with 2 more factions")
	facs[5].gain = 25
	rows, rest = Logic.StandRows(facs, 3)
	T.eq(rest, "2 more factions, from +25")
	rows, rest = Logic.StandRows({ facs[1] }, 3)
	T.eq(#rows, 1)
	T.eq(rest, nil)
end)

----------------------------------------
-- The tabs, drawn
----------------------------------------
local REP = {
	[6182] = { reputationReward = { { 72, 50 } } },
	[6186] = { reputationReward = { { 72, 25 }, { 47, 10 }, { 469, 12 } } },
	[6187] = { reputationReward = { { 47, 100 } } },
}
local FACTIONS = { [72] = "Stormwind", [47] = "Ironforge", [469] = "Alliance" }

-- Forever's reputation API (it has no GetFactionInfoByID): Neutral 100 / 3000 unless a test says; 469 is a header
-- with no standing of its own, as the game's "Alliance" is.
local STAND = {}
local function stubRep()
	GetFactionInfoByID = nil
	C_Reputation = { GetFactionDataByID = function(id)
		if not FACTIONS[id] then
			return nil
		end
		local d = { factionID = id, name = FACTIONS[id], reaction = 4, currentReactionThreshold = 0,
			nextReactionThreshold = 3000, currentStanding = 100, isHeader = id == 469, isHeaderWithRep = false }
		for k, v in pairs(STAND[id] or {}) do
			d[k] = v
		end
		return d
	end }
end

local function open(opts)
	T.MockLog()
	opts = opts or {}
	opts.extra = REP
	T.FakeQuestie(opts)
	stubRep()
	local ns = T.Load({ db = opts.db, cdb = { selected = opts.sel or 6184, drawerWant = true } })
	ns.Show()
	return ns
end

local function box(region, of)
	local wl, wt = WOW.AbsRect(of)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

-- What a pool shows: its text strings (in draw order), and its regions of a kind.
local function texts(pool)
	local out = {}
	for i = 1, pool.n.text or 0 do
		out[#out + 1] = pool.list.text[i]:GetText()
	end
	return out
end

local function used(pool, kind)
	local out = {}
	for i = 1, pool.n[kind] or 0 do
		out[#out + 1] = pool.list[kind][i]
	end
	return out
end

local function textFs(pool, s)
	for _, fs in ipairs(used(pool, "text")) do
		if fs:GetText() == s then
			return fs
		end
	end
end

local function rgb(fs, want, what)
	local r, g, b = fs:GetTextColor()
	T.near(r, want[1], 1e-6, what)
	T.near(g, want[2], 1e-6, what)
	T.near(b, want[3], 1e-6, what)
end

-- The stub records SetDesaturated's last call.
local function desat(tex)
	local c = tex._calls and tex._calls.SetDesaturated
	return c and c[1] or false
end

local function final(ns, id, rewards, choices)
	ns.Snapshot.Details.cache[id] = { id = id, final = true, money = 0, rewards = rewards or {}, choices = choices or {} }
end

local function it(id, name, q)
	return { itemID = id, name = name, texture = id, quality = q or 2 }
end

T.test("the tabs: a chain with nothing picked is Overview · Route · Rewards · XP & Rep, no counts; the pick saved", function()
	local ns = open()
	local F, C = ns.F, ns.C
	T.eq(F.trayState, "chain")
	T.ok(F.trayTabs:IsShown())
	T.eq(F.trayText.badge:IsShown(), false, "the card's own lines hidden")
	T.eq(F.trayText.title:IsShown(), false)
	T.eq(F.trayRule.m:IsShown(), false)
	T.near(box(F.tray, ns.frame).h, F.tabsH, 0.01, "fitted to the Overview on the footer's foot")
	local b = F.tabButtons
	T.eq(b[1].fs:GetText(), "Overview")
	T.eq(b[2].fs:GetText(), "Route", "no count (the user, 14 Dec 2026)")
	T.eq(b[3].fs:GetText(), "Rewards")
	T.eq(b[4].fs:GetText(), "XP & Rep", "a capital R (the user, 13 Dec 2026)")
	rgb(b[1].fs, C.gold, "the picked tab gold")
	rgb(b[2].fs, C.trayLabel, "the others the label colour")
	local t1, t2 = box(b[1].fs, F.trayCard), box(b[2].fs, F.trayCard)
	T.near(t1.x, 14, 0.01, "the rule's start plus the gold's 4 out")
	T.near(t1.y, 6, 0.01)
	local t4 = box(b[4].fs, F.trayCard)
	local T0 = ns.Layout.tray
	T.near(t4.x + t4.w, T0.w - T0.padR - 4, 0.01, "the last tab 4 in from the rule's end, as the first is from its start")
	local gap = t2.x - (t1.x + t1.w)
	T.near(box(b[3].fs, F.trayCard).x - (t2.x + t2.w), gap, 0.01, "even gaps")
	T.near(t4.x - (box(b[3].fs, F.trayCard).x + box(b[3].fs, F.trayCard).w), gap, 0.01)
	local line = box(F.tabLine, F.trayCard)
	T.near(line.x, 10, 0.01, "4 left of the tab: starts with the rule")
	T.near(line.x, box(F.tabRule.l, F.trayCard).x, 0.01)
	T.near(line.y, 21, 0.01, "the picked tab's part of the rule, gold: one line, not a line and a rule")
	T.near(line.w, t1.w + 8, 0.01, "4 past the tab each side (the user, 13 Dec 2026: breathing room)")
	T.near(line.h, 1.111, 0.01, "as thick as the rule")
	T.near(box(F.tabRule.m, F.trayCard).y, 21, 0.01, "the rule at 21")
	T.ok(F.tabLine:GetDrawLayer() == "ARTWORK" and select(2, F.tabLine:GetDrawLayer()) > select(2, F.tabRule.m:GetDrawLayer()),
		"over the rule")
	T.near(box(F.tabOver, F.trayCard).y, 27, 0.01, "the body at 27")
	T.near(box(F.tabArea, F.trayCard).h, 100, 0.01, "100 high")
	T.ok(F.tabOver:IsShown())
	T.eq(F.tabArea:IsShown(), false)
	local edge = 0
	for i = 1, 4 do -- the whole tab is its button (the user, 21 Dec 2026: "not just the text")
		local c, w = box(b[i], F.trayCard), box(b[i].fs, F.trayCard)
		T.near(c.x, edge, 0.01, "tab " .. i .. " starts where the last one ends: no dead gap")
		T.near(c.y, 0, 0.01, "from the panel's top")
		T.near(c.h, 21 + 1.111, 0.01, "to the rule's foot")
		T.ok(c.x < w.x and c.x + c.w > w.x + w.w, "room both sides of its words")
		edge = c.x + c.w
	end
	T.near(edge, T0.w, 0.01, "the last tab out to the panel's right edge")
	T.near(box(b[2], F.trayCard).x, (t1.x + t1.w + t2.x) / 2, 0.01, "neighbours meet in the middle of the gap")
	T.ok(box(F.tabArea, F.trayCard).y >= 22.111, "the lists' body, its thumb and hovers are under the tabs")
	WOW.RunScript(b[2], "OnEnter")
	rgb(b[2].fs, { 1, 1, 1 }, "hover: white")
	WOW.RunScript(b[2], "OnLeave")
	rgb(b[2].fs, C.trayLabel)
	WOW.RunScript(b[2], "OnClick")
	T.eq(ns.db.chainTab, "route", "saved")
	T.eq(F.tabState, "route")
	T.eq(F.tabOver:IsShown(), false)
	T.ok(F.tabArea:IsShown())
	T.eq(b[2].fs:GetText(), "Route", "picked: still no count")
	T.near(box(F.tabLine, F.trayCard).x, t2.x - 4, 0.01, "the line under the picked tab, 4 out")
	ns = open({ db = { chainTab = "gain" } })
	T.eq(ns.F.tabState, "gain", "remembered across sessions")
	ns = open({ db = { chainTab = "nonsense" } })
	T.eq(ns.F.tabState, "over", "an unknown tab: Overview")
end)

T.test("Overview, no reward known: the line alone; the strip on the foot (icons, gutters, the room shared, hovers)", function()
	local ns = open()
	local F, C, Logic = ns.F, ns.C, ns.Logic
	T.same(texts(F.tabOverPool), { "6 steps" .. DOT .. "you're on 3" }, "the line")
	local first = textFs(F.tabOverPool, "6 steps" .. DOT .. "you're on 3")
	local p = F.tabStripPool -- the strip: its own frame over the foot you see
	T.same(texts(p), { "XP", "31,120", "REP", "+185", "ZONES", "2", "LEVELS", "60" },
		"XP, every faction's gain in one total (the user, 21 Dec 2026), the zones (no dungeon), levels")
	T.near(box(first, F.tabOver).y, 2, 0.01)
	T.near(box(first, F.tabOver).x, 10, 0.01)
	rgb(first, C.trayText)
	local labels, nums = {}, {}
	for _, s in ipairs({ "XP", "REP", "ZONES", "LEVELS" }) do
		labels[#labels + 1] = box(textFs(p, s), F.tabOver)
	end
	for _, s in ipairs({ "31,120", "+185", "2", "60" }) do
		nums[#nums + 1] = box(textFs(p, s), F.tabOver)
	end
	for i = 1, 4 do
		local seen = F.tabsH - 27 - (ns.MapChainShort() and 1.33 or 0) -- the foot you see: a short drawer's foot line
		local ink = seen - 9.5 - 19.3 -- the words' ink 9.5 over it (the user, 14 Dec 2026: centred)
		T.near(labels[i].y, ink - 1.6, 0.01, "labels: their ink 9.5 under the rule, 9.5 over the foot")
		T.near(nums[i].y, ink - 1.6 + 11, 0.01, "numbers 11 under")
	end
	rgb(textFs(p, "XP"), C.trayLabel, "labels in the label colour")
	rgb(textFs(p, "31,120"), { 1, 1, 1 }, "numbers white")
	local icons = used(p, "icon")
	T.eq(#icons, 2)
	T.eq(icons[1]:GetTexture(), "Interface\\Icons\\XP_Icon")
	T.eq(icons[2]:GetTexture(), "Interface\\Icons\\Achievement_Reputation_01", "the game's handshake")
	local i1 = box(icons[1], F.tabOver)
	T.near(i1.x, 10, 0.01)
	T.near(i1.y, nums[1].y, 0.01, "on the numbers' line")
	T.near(i1.w, 10.5, 0.01)
	T.near(nums[1].x, 10 + 10.5 + 3, 0.01, "3 between the icon and the digits")
	local widths = {}
	widths[1] = math.max(labels[1].w, 13.5 + nums[1].w)
	widths[2] = math.max(labels[2].w, 13.5 + nums[2].w)
	widths[3] = math.max(labels[3].w, nums[3].w)
	widths[4] = math.max(labels[4].w, nums[4].w)
	local xs = Logic.StripX(widths, (ns.Layout.wing.w - 20), 12, 10)
	for i = 1, 4 do
		T.near(labels[i].x, xs[i], 0.01, "box " .. i .. " reads from its left edge")
	end
	local rules = used(p, "solid")
	T.eq(#rules, 3, "a rule in each gutter")
	local r2 = box(rules[1], F.tabOver)
	T.near(r2.x + r2.w / 2, xs[2] - 6, 0.01, "in the gutter's middle")
	T.near(r2.w, 0.9, 0.01)
	T.near(r2.y, labels[1].y + 0.5, 0.01)
	T.near(r2.h, 22, 0.01)
	local top = used(p, "rule")[1]
	local rb = box(top.m, F.tabOver)
	T.near(labels[1].y + 1.6 - (rb.y + rb.h), 9.5, 0.01, "the full-width rule 9.5 over the labels' ink")
	T.ok(ns.MapChainShort(), "a short drawer: its foot line inside it")
	T.near(F.tabsH - 27 - 1.33 - (labels[1].y + 1.6 + 19.3), 9.5, 0.01, "as the numbers' ink is over that line: centred")
	local hits = used(p, "hit")
	T.eq(#hits, 3, "XP, Rep, Zones hover; Levels doesn't")
	WOW.RunScript(hits[1], "OnEnter")
	T.ok(GameTooltip:IsOwned(hits[1]))
	T.eq(WOW.tooltip.lines[1].text, "Experience")
	WOW.RunScript(hits[1], "OnLeave")
	WOW.RunScript(hits[2], "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Reputation from the whole chain")
	T.eq(#WOW.tooltip.lines, 3, "the total's breakdown: every faction (Alliance, a header, in neither)")
	T.ok(WOW.tooltip.lines[2].text:find("^Ironforge"))
	T.eq(WOW.tooltip.lines[2].right, "+110")
	T.ok(WOW.tooltip.lines[3].text:find("^Stormwind"))
	T.eq(WOW.tooltip.lines[3].right, "+75")
	WOW.RunScript(hits[2], "OnLeave")
	WOW.RunScript(hits[3], "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Zones")
	T.eq(WOW.tooltip.lines[2].text, "Stormwind City")
	T.eq(WOW.tooltip.lines[2].right, "Steps 1, 2, 3, 5, 6", "every step that touches it")
end)

-- The game's own letter widths (em), measured on the user's screenshot of the strip (21 Dec 2026): the stub's flat half
-- an em is too narrow to show a row that doesn't fit.
local EM = { ["1"] = 0.5, [","] = 0.28, ["+"] = 0.75, ["-"] = 0.5, E = 0.58, I = 0.35, L = 0.52, S = 0.58, X = 0.7,
	R = 0.7, P = 0.65 }
local function gameWidth(fs)
	local w = 0
	for ch in (fs:GetText() or ""):gsub(NDASH, "="):gmatch(".") do
		w = w + (EM[ch] or (ch:find("%u") and 0.79) or 0.69)
	end
	return w * select(2, fs:GetFont())
end

T.test("Overview's strip fits: clear room each side of every rule in the widest rows (the user, 21 Dec 2026)", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	local p = F.tabStripPool
	local function rows(d)
		d.groups, d.total, d.cur, d.xpLeft = {}, 5, 3, d.xp
		-- a first draw makes the strings, then they measure as the game does
		ns.DrawerKit.DrawOverview(d)
		for _, fs in ipairs(p.list.text) do
			fs.GetStringWidth, fs.textMemo = gameWidth, nil
		end
		ns.DrawerKit.DrawOverview(d)
		local t, r = used(p, "text"), used(p, "solid")
		local n = #t / 2
		T.eq(#r, n - 1, "a rule between boxes")
		local least = 99
		for i = 1, n do
			local a, v = box(t[2 * i - 1], F.tabOver), box(t[2 * i], F.tabOver)
			local right = math.max(a.x + a.w, v.x + v.w)
			if i > 1 then
				local rb = box(r[i - 1], F.tabOver)
				least = math.min(least, a.x - (rb.x + rb.w))
			end
			if i < n then
				least = math.min(least, box(r[i], F.tabOver).x - right)
			else
				T.ok(right <= L.tray.w - L.tray.padR + 0.01, "the last box inside the row: " .. right)
			end
		end
		return least, #used(p, "icon") + #used(p, "swirl")
	end
	local function rep(...)
		local out = {}
		for i, n in ipairs({ ... }) do
			out[i] = { id = 1000 + i, name = "F" .. i, amount = n }
		end
		return out
	end
	local dun = { { name = "BRD", k = 1, steps = { 1 } }, { name = "BRS", k = 1, steps = { 2 } } }
	local zones = { { name = "Desolace", k = 0, steps = { 1 } }, { name = "Feralas", k = 0, steps = { 2 } } }
	-- the user's chain, The Drakefire Amulet: four boxes, 80,890 beside DUNGEONS and 54-60
	local room, icons = rows({ xp = 80890, rep = rep(1169, 200, 200, 200), places = dun, levels = { 54, 60 } })
	T.eq(texts(p)[4], "+1,769")
	T.ok(room >= 3, "the user's chain: " .. room)
	T.eq(icons, 3, "it keeps its icons")
	-- a six-figure total, a loss, a level range (QuestieDB, 21 Dec 2026: at most +13,375 and -33,750; 323,310 XP)
	room, icons = rows({ xp = 323310, rep = rep(13375, -33750), places = {}, levels = { 54, 60 } })
	T.eq(table.concat(texts(p), " "), "XP 323,310 REP +13,375 LOSS -33,750 LEVELS 54" .. NDASH .. "60")
	T.ok(room >= 3, "a loss, six figures and a level range: " .. room)
	T.eq(icons, 0, "too full for the icons: the labels say the same")
	room, icons = rows({ xp = 323310, rep = rep(13375, -33750), places = dun, levels = { 54, 60 } })
	T.ok(room >= 3, "with DUNGEONS, the widest label: " .. room)
	room, icons = rows({ xp = 80890, rep = rep(12375, -19375), places = zones, levels = { 32, 43 } })
	T.ok(room >= 3, "the centaur chains (Desolace), the widest there are: " .. room)
	room, icons = rows({ xp = 323310, rep = rep(400), places = dun, levels = { 54, 60 } })
	T.ok(room >= 3, "six figures and a level range: " .. room)
	room, icons = rows({ xp = 500, rep = rep(50), places = zones, levels = { 5, 5 } })
	T.eq(icons, 2, "a short row keeps its icons")
end)

T.test("Overview (Showcase, round 42): Final reward over its icons; one item's name and type; a choice's words alone; Earlier rewards (none, four, then +N)", function()
	local ns = open()
	local F, C = ns.F, ns.C
	local p = F.tabOverPool
	WOW.LoadItem(9001)
	final(ns, 6187, { it(9001, "Shadowmore's Ring", 3) })
	ns.RenderTray()
	local head = textFs(p, "FINAL REWARD")
	T.ok(head, "the end's reward: Final reward (the user, 17 Dec 2026)")
	T.near(box(head, F.tabOver).x, 10, 0.01)
	T.near(box(head, F.tabOver).y, 2, 0.01)
	rgb(head, C.trayLabel)
	T.eq(textFs(p, "Reward for step 6"), nil, "no step line under it")
	local items = used(p, "item")
	T.eq(#items, 1)
	local ib = box(items[1], F.tabOver)
	T.near(ib.x, 10, 0.01)
	T.near(ib.y, 14, 0.01, "26 square, 12 under the heading")
	T.near(ib.w, 26, 0.01)
	T.eq(items[1].item.itemID, 9001, "the game's tooltip")
	local name = textFs(p, "Shadowmore's Ring")
	T.near(box(name, F.tabOver).x, 10 + 26 + 5, 0.01)
	T.near(box(name, F.tabOver).y, 14 + 1, 0.01)
	rgb(name, C.itemName[3], "its quality colour, readable on the plate")
	local kind = textFs(p, "Mail chest")
	T.ok(kind, "its type under it, from the game's item info")
	T.near(box(kind, F.tabOver).x, 10 + 26 + 5, 0.01)
	T.near(box(kind, F.tabOver).y, 14 + 14.5, 0.01)
	rgb(kind, C.traySub)
	T.eq(textFs(p, "EARLIER REWARDS"), nil, "the reward is the only one: no row (the chain panel round, 14 Dec 2026)")
	WOW.Advance(1)
	T.near(box(F.tray, ns.frame).h, 27 + 2 + 12 + 26 + 1 + 13.5 + 1.111 + 2 * 9.5 + 19.3 + 1.33, 0.01,
		"the panel fitted to the reward's block and the strip")
	T.near(ns.DrawerKit.BodyH(), 100 - (133 - F.tabsH), 0.01, "the list tabs' body as much shorter")
	final(ns, 6182, { it(9101, "Old Boots") })
	final(ns, 6185, {}, { it(9201, "A"), it(9202, "B", 3), it(9203, "C", 4) })
	ns.RenderTray()
	local lab = textFs(p, "EARLIER REWARDS")
	T.ok(lab, "earlier items: the row (the user, 17 Dec 2026: Earlier rewards)")
	T.near(box(lab, F.tabOver).y, 48 + 5.5, 0.01, "7 under the reward's block, centred on the 20 icons")
	WOW.Advance(1)
	T.near(box(F.tray, ns.frame).h, 27 + 68 + 13.5 + 1.111 + 2 * 9.5 + 19.3 + 1.33, 0.01,
		"with Earlier rewards: taller than 133, the steps list above giving the room (the playground's Showcase)")
	T.near(ns.DrawerKit.BodyH(), 100 + (F.tabsH - 133), 0.01, "the list tabs' body as much taller")
	T.eq(F.tabButtons[3].fs:GetText(), "Rewards", "no count, even with items")
	items = used(p, "item")
	T.eq(#items, 5, "the reward, then step 1's and step 4's three: an icon per item, none overlapping")
	for k = 2, 5 do
		local b = box(items[k], F.tabOver)
		T.near(b.x, 102 + (k - 2) * 24, 0.01, "20 square (the type and size review, 13 Dec 2026), 4 apart, side by side")
		T.near(b.y, 48, 0.01)
		T.near(b.w, 20, 0.01)
		T.eq(items[k].item ~= nil, true, "each its own game tooltip")
	end
	T.ok(desat(items[2].icon), "step 1 is earned: dim")
	T.eq(desat(items[3].icon), false)
	for _, fs in ipairs(used(p, "text")) do
		T.ok(not (fs:GetText():find("^%+") and box(fs, F.tabOver).y < 75), "four fit: no +N")
	end
	final(ns, 6183, { it(9301, "D"), it(9302, "E") })
	ns.RenderTray()
	items = used(p, "item")
	T.eq(#items, 5, "four at most before it")
	T.eq(items[5].item.itemID, 9201, "in step order")
	local more = textFs(p, "+2")
	T.ok(more, "then +N, the rest")
	T.near(box(more, F.tabOver).x, 102 + 4 * 24, 0.01)
	T.near(box(more, F.tabOver).y, 48 + (20 - 10.5) / 2, 0.01, "centred on the icons")
	rgb(more, C.trayLabel)
	local function moreHit()
		for _, h in ipairs(used(p, "hit")) do
			local hb = box(h, F.tabOver)
			if hb.x > 140 and hb.y > 40 and hb.y < 75 then
				return h
			end
		end
	end
	local mh = moreHit()
	WOW.RunScript(mh, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "2 more in the Rewards tab")
	T.eq(WOW.tooltip.lines[2].text, "B")
	T.eq(WOW.tooltip.lines[2].right, "Step 4")
	WOW.RunScript(mh, "OnLeave")
	final(ns, 6185, {}, { it(9201, "A"), { itemID = 9202, texture = 9202, quality = 3 }, it(9203, "C", 4) })
	ns.RenderTray()
	local draws, render = 0, ns.RenderTray
	ns.RenderTray = function()
		draws = draws + 1
		render()
	end
	WOW.LoadItem(5555)
	local base = draws -- any item loading may redraw the panel through the log's details (Data/Details.lua)
	WOW.LoadItem(9202)
	T.eq(draws - base, base + 1, "an item drawn without its name loads: the tabs are drawn again")
	final(ns, 6185, {}, { it(9201, "A"), it(9202, "Item 9202", 3), it(9203, "C", 4) }) -- the details read again
	ns.RenderTray()
	local b2 = draws
	WOW.LoadItem(9202)
	T.eq(draws - b2, base, "every name drawn: no draw of ours")
	ns.RenderTray = render
	mh = moreHit()
	WOW.RunScript(mh, "OnEnter")
	T.eq(WOW.tooltip.lines[2].text, "Item 9202", "a hover reads the name the client has now")
	WOW.RunScript(mh, "OnLeave")
	-- a choice: every icon, then its words alone (the user's pick, 17 Dec 2026: "Just the choice")
	final(ns, 6187, {}, { it(9001, "A"), it(9002, "B") })
	ns.RenderTray()
	items = used(p, "item")
	T.eq(items[1].item.itemID, 9001)
	T.eq(items[2].item.itemID, 9002, "every item of the choice")
	T.near(box(items[2], F.tabOver).x, 10 + 30, 0.01, "4 apart")
	local w = textFs(p, "Choose 1 of 2")
	T.ok(w, "the choice's words")
	T.near(box(w, F.tabOver).x, 10 + 30 + 26 + 5, 0.01)
	T.near(box(w, F.tabOver).y, 14 + 7.75, 0.01, "centred on the icons")
	rgb(w, C.white)
	T.eq(textFs(p, "A"), nil, "no item's name: nothing presumed")
	-- a choice and an item besides: a faint line in a wider gap
	final(ns, 6187, { it(9003, "C") }, { it(9001, "A"), it(9002, "B") })
	ns.RenderTray()
	items = used(p, "item")
	T.eq(items[3].item.itemID, 9003, "the choices, then what comes besides")
	T.near(box(items[3], F.tabOver).x, 10 + 30 + 26 + 12, 0.01, "12 apart")
	local div
	for _, sl in ipairs(used(p, "solid")) do
		local sb = box(sl, F.tabOver)
		if sb.y > 10 and sb.y < 40 then
			div = sb
		end
	end
	T.ok(div, "the faint line")
	T.near(div.x + div.w / 2, 10 + 30 + 26 + 6, 0.01, "centred in the gap")
	T.near(div.y, 14 + 4.5, 0.01)
	T.near(div.h, 17, 0.01)
	T.ok(textFs(p, "Choose 1 of 2, plus 1"), "one line when it fits")
	-- six at most, then +N; words too long for the room break onto two lines
	local six = {}
	for k = 1, 8 do
		six[k] = it(9400 + k, "S" .. k)
	end
	final(ns, 6187, {}, six)
	ns.RenderTray()
	items = used(p, "item")
	T.eq(items[6].item.itemID, 9406)
	T.eq(items[7].item.itemID, 9101, "six of the reward's, then Earlier rewards'")
	local m = textFs(p, "+2")
	T.ok(m, "+N after six")
	T.near(box(m, F.tabOver).x, 10 + 6 * 30, 0.01)
	T.near(box(m, F.tabOver).y, 14 + 7.75, 0.01)
	for _, h in ipairs(used(p, "hit")) do
		local hb = box(h, F.tabOver)
		if math.abs(hb.x - 190) < 0.01 and math.abs(hb.y - 14) < 0.01 then
			WOW.RunScript(h, "OnEnter")
			T.eq(WOW.tooltip.lines[1].text, "2 more in the Rewards tab", "the lead's +N lists the rest")
			T.eq(WOW.tooltip.lines[2].text, "S7")
			WOW.RunScript(h, "OnLeave")
			m = nil
		end
	end
	T.eq(m, nil, "the lead's +N hovers")
	local top = used(F.tabStripPool, "rule")[1]
	T.near(box(top.m, F.tabOver).y, 68 + 13.5, 0.01, "the strip's rule 13.5 under Earlier rewards, on the taller panel")
	local right = ns.Layout.tray.w - ns.Layout.tray.padR
	for _, fs in ipairs(used(p, "text")) do
		local fb = box(fs, F.tabOver)
		T.ok(fb.x + fb.w <= right + 0.01, "no room left: the words cut, inside")
	end
	final(ns, 6187, {}, { unpack(six, 1, 5) })
	ns.RenderTray()
	local l1, l2 = textFs(p, "Choose 1 of"), textFs(p, "5")
	T.ok(l1 and l2, "too long for the room: broken at a space onto two lines")
	T.near(box(l1, F.tabOver).x, 10 + 5 * 30 - 4 + 5, 0.01)
	T.near(box(l1, F.tabOver).y, 14 + 1, 0.01)
	T.near(box(l2, F.tabOver).y, 14 + 14.5, 0.01)
	T.ok(box(l2, F.tabOver).x + box(l2, F.tabOver).w <= ns.Layout.tray.w - ns.Layout.tray.padR + 0.01, "inside")
	final(ns, 6187, { it(9001, string.rep("Long Name ", 12)) })
	ns.RenderTray()
	local long = used(p, "text")
	local cut = false
	for _, fs in ipairs(long) do
		if fs:GetText():find("^Long Name") then
			cut = box(fs, F.tabOver).x + box(fs, F.tabOver).w <= ns.Layout.tray.w - ns.Layout.tray.padR + 0.01
		end
	end
	T.ok(cut, "a long name is cut")
end)

T.test("Overview reward icons: the game's modified click (Shift links, Ctrl tries on); an item not loaded yet is asked for", function()
	local got, held = {}, true
	HandleModifiedItemClick = function(link)
		got[#got + 1] = link
		return true
	end
	IsModifierKeyDown = function()
		return held
	end
	local ok, err = pcall(function()
		local ns = open()
		local p = ns.F.tabOverPool
		WOW.LoadItem(9001)
		final(ns, 6187, {}, { it(9001, "A"), { itemID = 9002, texture = 9002, quality = 2 } })
		final(ns, 6185, { it(9201, "B") })
		WOW.LoadItem(9201)
		ns.RenderTray()
		local items = used(p, "item")
		WOW.RunScript(items[1], "OnClick", "LeftButton")
		T.same(got, { "item:9001" }, "the game's own handler, with the item's link")
		WOW.RunScript(items[3], "OnClick", "LeftButton")
		T.same(got, { "item:9001", "item:9201" }, "Earlier rewards' icons too")
		WOW.RunScript(items[2], "OnClick", "LeftButton")
		WOW.RunScript(items[2], "OnClick", "LeftButton")
		T.eq(#got, 2, "no link yet: nothing")
		WOW.LoadItem(9002)
		T.same(got, { "item:9001", "item:9201", "item:9002" }, "asked for once: the click finished when it loads")
		final(ns, 6187, {}, { it(9001, "A"), { itemID = 9003, texture = 9003, quality = 2 },
			{ itemID = 9004, texture = 9004, quality = 2 } })
		ns.RenderTray()
		items = used(p, "item")
		WOW.RunScript(items[3], "OnClick", "LeftButton")
		WOW.Advance(3)
		WOW.LoadItem(9004)
		T.eq(#got, 3, "it arrives too late: nothing")
		held = false
		WOW.RunScript(items[2], "OnClick", "LeftButton")
		WOW.LoadItem(9003)
		T.eq(#got, 3, "a plain click on an unloaded item asks for nothing")
		held = true
		final(ns, 6187, {}, { { itemID = 9005, texture = 9005, quality = 2 } })
		ns.RenderTray()
		local late = used(p, "item")[1]
		WOW.RunScript(late, "OnClick", "LeftButton")
		WOW.Advance(1.5)
		WOW.RunScript(late, "OnClick", "LeftButton")
		WOW.Advance(1.5)
		WOW.LoadItem(9005)
		T.eq(got[4], "item:9005", "clicked again while it loads: the wait starts again")
	end)
	HandleModifiedItemClick, IsModifierKeyDown = nil, nil
	assert(ok, err)
end)

T.test("Rewards tab icons take the game's modified click too", function()
	local got = {}
	HandleModifiedItemClick = function(link)
		got[#got + 1] = link
	end
	local ok, err = pcall(function()
		local ns = open({ db = { chainTab = "rw" } })
		WOW.LoadItem(9201)
		final(ns, 6185, { it(9201, "B") })
		ns.RenderTray()
		local b = used(ns.F.tabListPool, "item")[1]
		T.eq(b.item.itemID, 9201)
		WOW.RunScript(b, "OnClick", "LeftButton")
		T.same(got, { "item:9201" })
	end)
	HandleModifiedItemClick = nil
	assert(ok, err)
end)

T.test("Overview: the database can't tell (One or more, its hover); a lead before the end; the game's instant type", function()
	local ns = open({ items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } })
	local F, C = ns.F, ns.C
	local p = F.tabOverPool
	WOW.NextFrame() -- the item index is built a frame later
	ns.RenderTray()
	local w = textFs(p, "One or more of 2")
	T.ok(w, "no quest in the log: one or more")
	rgb(w, C.trayLabel, "in the label colour")
	local hit
	for _, h in ipairs(used(p, "hit")) do
		if math.abs(box(h, F.tabOver).x - box(w, F.tabOver).x) < 0.01 then
			hit = h
		end
	end
	WOW.RunScript(hit, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "One or more of these")
	T.eq(WOW.tooltip.lines[2].text, "The game tells choose-one from get-all")
	WOW.RunScript(hit, "OnLeave")
	for _, it2 in ipairs(used(p, "item")) do
		T.ok(box(it2, F.tabOver).x + box(it2, F.tabOver).w <= box(hit, F.tabOver).x, "the hover beside the icons")
	end
	local ok, err = pcall(function()
		GetItemInfoInstant = function(id)
			return id, "Weapon", "Daggers", "INVTYPE_WEAPON", 135641, 2, 15
		end
		final(ns, 6187, {})
		final(ns, 6185, { { itemID = 9500, texture = 9500, quality = 3 } })
		ns.RenderTray()
		T.ok(textFs(p, "STEP 4 REWARD"), "no reward at the end: the last one leads, its step said")
		T.ok(textFs(p, "Dagger"), "a type from the game's instant info, before the item loads")
	end)
	GetItemInfoInstant = nil
	assert(ok, err)
end)

T.test("Route: a leg each time the chain moves you, beads on a rail; a dungeon's leg is the swirl; hovers", function()
	local ns = open({ db = { chainTab = "route", chainBeads = "num" } })
	local F, C = ns.F, ns.C
	local p = F.tabListPool
	T.same(texts(p), { "Done", "Stormwind City", "Steps 1" .. NDASH .. "3", "You're here", "Western Plaguelands",
		"Steps 3" .. NDASH .. "5", "Stormwind City", "Steps 5" .. NDASH .. "6" })
	-- the list's beads and rail (the beads round, 13 Dec 2026): numbered (picked here), the leg's first step in it
	local beads = used(p, "icon")
	T.eq(beads[1]:GetTexture(), ns.MEDIA .. "BeadNumDone")
	T.eq(beads[2]:GetTexture(), ns.MEDIA .. "BeadNumCurrent")
	T.eq(beads[3]:GetTexture(), ns.MEDIA .. "BeadNumLater")
	local digits = used(p, "digit")
	T.eq(#digits, 3)
	T.eq(digits[1]:GetText(), "1", "Steps 1-3: 1")
	T.eq(digits[2]:GetText(), "3", "Steps 3-5: 3 (a step's number, as the list's; not the leg's)")
	T.eq(digits[3]:GetText(), "5")
	local bb = box(beads[2], F.tabContent)
	T.near(bb.x + bb.w / 2, 14.5, 0.01, "centred on the rail")
	T.near(bb.y + bb.h / 2, 2 + 28.5 + 6, 0.01, "legs 28.5 apart (the type and size review, 13 Dec 2026)")
	T.near(bb.w, 19.2, 0.01, "yours: room for the halo")
	local rails = used(p, "rail")
	T.eq(#rails, 2, "a rail per gap")
	local r1, r2 = box(rails[1], F.tabContent), box(rails[2], F.tabContent)
	T.near(r1.x, 14.5 - 0.75, 0.01)
	T.near(r1.w, 1.5, 0.01)
	T.near(r1.y, 8 + 6, 0.01, "from the done bead (the beads meet it)")
	T.near(r1.h, 28.5 - 6 - 8.5, 0.01, "to yours and its halo")
	T.eq(rails[1]:GetTexture(), "Interface\\Buttons\\WHITE8X8", "behind you: solid")
	T.eq(rails[2]:GetTexture(), ns.MEDIA .. "PathDash", "from yours on: dashes")
	T.near(r2.y, 8 + 28.5 + 8.5, 0.01)
	ns.SetChainBeads("flat")
	beads, rails = used(p, "icon"), used(p, "rail")
	T.eq(beads[1]:GetTexture(), ns.MEDIA .. "BeadDoneTick", "plain: the list's at 3 / 4")
	T.eq(beads[2]:GetTexture(), ns.MEDIA .. "BeadCurrentHalo")
	T.near(box(beads[1], F.tabContent).w, 9.6 * 0.75, 0.01)
	T.eq(#used(p, "digit"), 0, "no numbers")
	r1 = box(rails[1], F.tabContent)
	T.near(r1.w, 1.5, 0.01)
	T.near(r1.y, 8 + 3 + 1.5, 0.01, "1.5 short of the bead")
	T.near(r1.h, 28.5 - 4.5 - 6.3, 0.01)
	ns.SetChainBeads("num")
	local name = used(p, "text")[5]
	T.near(box(name, F.tabContent).x, 25, 0.01)
	rgb(name, { 1, 1, 1 }, "your leg white")
	rgb(used(p, "text")[2], C.trayTitle.done, "a done leg green")
	rgb(used(p, "text")[7], C.trayText, "ahead: the text colour")
	rgb(used(p, "text")[4], C.gold, "You're here gold")
	T.near(box(used(p, "text")[6], F.tabContent).y, 2 + 28.5 + 12.5, 0.01, "the steps 12.5 under")
	T.eq(select(2, used(p, "text")[6]:GetFont()), 10.5, "10.5, as the chain rows' second line (was 9)")
	T.eq(select(2, used(p, "text")[4]:GetFont()), 10.5, "You're here 10.5, as the panel's status")
	T.near(box(used(p, "text")[4], F.tabContent).y, box(name, F.tabContent).y, 0.01, "on the place's line")
	local hit = used(p, "hit")[2]
	WOW.RunScript(hit, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Western Plaguelands")
	T.eq(WOW.tooltip.lines[3].text, "3. Flint Shadowmore")
	WOW.RunScript(hit, "OnLeave")
	T.eq(F.tabTotal, 2 + 57 + 25)
	T.eq(ns.S.tabOff, 0, "it all fits: no scroll")
	ns = open({ db = { chainTab = "route" }, zones = { dungeons = { [28] = { "Western Plaguelands", { { 28, 50, 50 } } } } } })
	F, p = ns.F, ns.F.tabListPool
	local sw = used(p, "swirl")
	T.eq(#sw, 1)
	T.eq(sw[1]:GetAtlas(), "Dungeon", "the game's swirl")
	local s = box(sw[1], F.tabContent)
	T.near(s.w, 10.8 * 1.4, 0.01, "drawn 1.4 x its box")
	T.near(s.x + s.w / 2, 14.5, 0.01, "centred on the rail")
	T.near(s.y + s.h / 2, 2 + 28.5 + 0.6 + 5.4, 0.01)
	T.eq(#used(p, "icon"), 2, "the other legs keep their beads")
	ns.SetChainTab("over")
	local pool = ns.F.tabStripPool
	T.ok(textFs(pool, "DUNGEON"), "the strip: Dungeon, not zones")
	T.eq(used(pool, "swirl")[1]:GetAtlas(), "Dungeon")
end)

T.test("Rewards: a row per step that gives items; opens at your step; the wheel and the tab keep or reset the scroll", function()
	local ns = open({ db = { chainTab = "rw" } })
	local F, C = ns.F, ns.C
	local p = F.tabListPool
	T.same(texts(p), { "Questie knows no item rewards for this chain." })
	for id = 6182, 6186 do
		final(ns, id, { it(id * 10, "Item " .. id) })
	end
	final(ns, 6187, {}, { it(1, "A"), it(2, "B"), it(3, "C") })
	F.tabFor = nil -- a new quest: opens at your step
	ns.RenderTray()
	local t = texts(p)
	T.eq(t[1], "STEP 1")
	T.eq(t[2], "Yours")
	T.eq(t[3], "Item 6182", "a lone item's name")
	T.eq(t[#t - 2], "STEP 6")
	T.eq(t[#t - 1], "The end", "the column says where (the user, 13 Dec 2026)")
	T.eq(t[#t], "One of", "the words right of the icons")
	rgb(used(p, "text")[1], C.trayTitle.done, "a done step green")
	rgb(textFs(p, "STEP 3"), { 1, 1, 1 }, "yours white")
	rgb(textFs(p, "STEP 4"), C.trayLabel)
	local items = used(p, "item")
	T.eq(#items, 8)
	T.ok(desat(items[1].icon), "earned: dim")
	T.eq(desat(items[3].icon), false)
	local b = box(items[6], F.tabContent)
	T.near(b.x, 58, 0.01)
	T.near(b.y, 2 + 5 * 32, 0.01, "32 apart (the type and size review, 13 Dec 2026: were 22)")
	T.near(b.w, 26, 0.01, "the Overview's 26 (were 18)")
	T.near(box(items[7], F.tabContent).x, 58 + 30, 0.01, "the panel's 4 apart")
	T.near(box(textFs(p, "One of"), F.tabContent).x, 58 + 3 * 26 + 2 * 4 + 5, 0.01, "the words 5 right of the last icon")
	T.near(box(textFs(p, "One of"), F.tabContent).y, 2 + 5 * 32 + 7.75, 0.01, "centred on the icons")
	T.eq(select(2, textFs(p, "The end"):GetFont()), 10.5, "Yours / The end 10.5 (were 9)")
	T.near(box(textFs(p, "The end"), F.tabContent).y, 2 + 5 * 32 + 13, 0.01)
	T.near(box(textFs(p, "STEP 6"), F.tabContent).y, 2 + 5 * 32 + 3, 0.01)
	T.eq(F.tabTotal, 2 + 6 * 32)
	T.near(ns.S.tabOff, 64, 0.01, "opens at your step")
	T.near(box(F.tabContent, F.tabArea).y, -ns.S.tabOff, 0.01)
	ns.S.tabOff = 10
	ns.RenderTray()
	T.near(ns.S.tabOff, 10, 0.01, "an ordinary redraw keeps the scroll")
	WOW.RunScript(F.tabArea, "OnMouseWheel", 1)
	WOW.Advance(1)
	T.near(ns.S.tabOff, 0, 0.01, "the wheel glides it")
	T.ok(F.tabThumb:IsShown(), "a thumb")
	do -- slim as the chain's and in line with it (lbar.r in), shown only with the pointer on the lists
		local L = ns.Layout
		local tb, ab = box(F.tabThumb, F.tabArea), box(F.tabArea, F.tabArea)
		T.near(tb.w, L.lbar.w, 0.01, "slim")
		T.near(ab.w - (tb.x + tb.w), L.lbar.r, 0.01, "lbar.r in from the edge")
		T.ok(tb.x - (L.tray.w - L.tray.padR) >= L.lbar.gap, "the lists' words clear of it")
		WOW.Advance(0.1)
		T.eq(F.tabThumb:GetAlpha(), 0, "hidden at rest")
		WOW.mouseOver[F.tabArea] = true
		WOW.Advance(1)
		T.eq(F.tabThumb:GetAlpha(), 1, "shown with the pointer on the lists")
		WOW.mouseOver[F.tabArea] = nil
		WOW.Advance(1)
		T.eq(F.tabThumb:GetAlpha(), 0, "gone when it leaves")
	end
	ns.SetChainTab("over")
	ns.SetChainTab("rw")
	T.near(ns.S.tabOff, 64, 0.01, "back on the tab: at your step again")
end)

T.test("XP & rep: your level and XP bar with the chain's XP to come; your standings, a new one first", function()
	local ns = open({ db = { chainTab = "gain" } })
	WOW.player.level, WOW.player.xp, WOW.player.max = 58, 100000, 197800
	ns.Snapshot.Refresh()
	STAND[47] = { reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 8950 }
	ns.RenderTray()
	local F, C = ns.F, ns.C
	local p = F.tabListPool
	local t = texts(p)
	T.eq(t[1], "Level 58|cff8b877f, 51% to |r|cffffffff66%|r", "P% to Q% (the game's fonts have no arrow)")
	T.eq(t[2], "29,800", "the XP from your step on")
	T.eq(t[3], "Ironforge |cff00991aFriendly|r", "a faction this takes up a standing first")
	T.eq(t[4], "+110|cff8b877f to |r|cff00991aHonored|r")
	T.eq(t[5], "Stormwind |cffe6b300Neutral|r", "every faction the chain gives reputation (Alliance, a header, left out)")
	T.eq(t[6], "+75", "the whole chain's, as the Overview's strip; 25 of it still to come")
	T.eq(#t, 6)
	rgb(textFs(p, "+75"), C.trayRep, "some still to come: the rep colour")
	rgb(textFs(p, t[4]), C.trayRep)
	local n = box(textFs(p, "29,800"), F.tabContent)
	T.near(n.x + n.w, (ns.Layout.wing.w - 10), 0.01)
	local icon = box(used(p, "icon")[1], F.tabContent)
	T.near(icon.x + icon.w + 2, n.x, 0.01)
	T.near(icon.w, 11.5, 0.01)
	local solids = used(p, "solid")
	local back = box(solids[2], F.tabContent)
	T.near(back.y, 2 + 14.5, 0.01)
	T.near(back.w, (ns.Layout.wing.w - 20), 0.01)
	T.near(back.h, 4, 0.01)
	T.near(box(solids[3], F.tabContent).w, (ns.Layout.wing.w - 20) * 100000 / 197800, 0.01, "your fill")
	T.near(box(solids[4], F.tabContent).w, (ns.Layout.wing.w - 20) * 29800 / 197800, 0.01, "the chain's part on it")
	T.near(box(solids[#solids], F.tabContent).w, (ns.Layout.wing.w - 20) * 25 / 3000, 0.01, "Stormwind's ghost: only the part to come")
	T.eq(#solids, 4 + 14 + 4 + 4, "15 segments; two standing bars (edge, back, fill, the chain's part)")
	T.near(box(textFs(p, t[3]), F.tabContent).y, 2 + 22.5, 0.01)
	T.near(box(textFs(p, t[5]), F.tabContent).y, 2 + 22.5 + 20.5, 0.01)
	local hits = used(p, "hit")
	WOW.RunScript(hits[2], "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Ironforge")
	T.eq(WOW.tooltip.lines[2].right, "+110", "the whole chain")
	T.eq(WOW.tooltip.lines[3].right, "Friendly 5,950 / 6,000", "nothing earned yet: no Earned line")
	T.eq(WOW.tooltip.lines[4].right, "+110", "still to come")
	WOW.RunScript(hits[2], "OnLeave")
	WOW.RunScript(hits[3], "OnEnter")
	T.eq(WOW.tooltip.lines[3].text, "Earned so far")
	T.eq(WOW.tooltip.lines[3].right, "+50")
	WOW.RunScript(hits[3], "OnLeave")
	STAND[47] = nil
end)

T.test("XP & rep at the maximum level: the window's bar's grey stone, full; Maximum level; no percentage, no XP to come", function()
	local ns = open({ db = { chainTab = "gain" } })
	local F, C, L = ns.F, ns.C, ns.Layout
	local p = F.tabListPool
	for _, max in ipairs({ 197800, 0 }) do -- the game may still give a bar at the maximum level
		WOW.player.level, WOW.player.xp, WOW.player.max = 60, max / 2, max
		ns.Snapshot.Refresh()
		ns.RenderTray()
		T.eq(ns.M.player.atMax, true)
		local t = texts(p)
		T.eq(t[1], "|cffe4ded2Maximum level|r", "the window's bar's words and colour")
		T.eq(t[2], "31,120", "the chain's total, as the Overview's")
		rgb(textFs(p, "31,120"), C.traySub, "dim: none of it is to come")
		for _, s in ipairs(t) do
			T.eq(s:find("%%"), nil, "no percentage")
		end
		local stone = used(p, "stone")
		T.eq(#stone, 1)
		T.eq(stone[1]:GetTexture(), F.xpf.stone:GetTexture(), "the window's stone")
		local sb, back = box(stone[1], F.tabContent), box(used(p, "solid")[2], F.tabContent)
		for _, k in ipairs({ "x", "y", "w", "h" }) do
			T.near(sb[k], back[k], 0.01, "full: over the whole bar")
		end
		T.near(sb.w, L.tray.w - 20, 0.01)
		for i = 3, 16 do
			T.near(box(used(p, "solid")[i], F.tabContent).w, 0.6, 0.01, "nothing on the stone but the dividers")
		end
		WOW.RunScript(used(p, "hit")[1], "OnEnter")
		local tip = WOW.tooltip.lines
		T.eq(#tip, 3, "the total and the level alone")
		T.eq(tip[2].right, "31,120")
		T.eq(tip[3].text, "Your level 60")
		T.eq(tip[3].right, "Maximum level")
		WOW.RunScript(used(p, "hit")[1], "OnLeave")
	end
	ns.SetChainTab("over")
	WOW.RunScript(used(F.tabStripPool, "hit")[1], "OnEnter")
	T.eq(WOW.tooltip.lines[3].right, "Maximum level", "the Overview's XP hover says the same")
	WOW.RunScript(used(F.tabStripPool, "hit")[1], "OnLeave")
	ns.SetChainTab("gain")
	WOW.player.level, WOW.player.xp, WOW.player.max = 59, 100000, 197800
	ns.Snapshot.Refresh()
	ns.RenderTray()
	T.eq(#used(p, "stone"), 0, "a level under it: no stone")
	T.eq(p.list.stone[1]:IsShown(), false)
end)

T.test("no tabs in any other state: a picked step, the turn-in, a quest with no chain; the tabs fade with the card", function()
	local ns = open()
	local F = ns.F
	ns.SetChainTab("route")
	ns.S.pick = 4
	ns.RenderDrawer()
	WOW.Advance(0.1)
	T.near(F.tabArea:GetAlpha(), F.trayCard:GetAlpha(), 1e-9, "the lists fade with the card")
	WOW.Advance(1)
	T.eq(F.trayState, "step")
	T.eq(F.trayTabs:IsShown(), false)
	T.eq(F.tabArea:IsShown(), false)
	T.ok(F.trayText.badge:IsShown(), "the card is back")
	ns.S.pick, ns.S.obj = nil, "end" -- the turn-in picked (ns.PickTurnin's S.obj), the chain kept open
	ns.RenderDrawer()
	WOW.Advance(1)
	T.eq(F.trayState, "turnin")
	T.eq(F.trayTabs:IsShown(), false)
	F.trayClose:Click() -- its X lets it go
	WOW.Advance(1)
	T.eq(F.trayState, "chain")
	T.ok(F.tabArea:IsShown(), "back on the chain: the tab it was on")
	ns = open({ sel = 2741 })
	T.eq(ns.DrawerIsOpen(), false, "no chain: the drawer shut")
	T.eq(ns.F.trayTabs:IsShown(), false)
end)

T.test("the dungeon swirl everywhere: the panel's chip and the page's tag draw the game's atlas, 1.4 x their box", function()
	local ns = open()
	local chips = ns.PageChips({ tag = "Dungeon" })
	T.eq(chips[1].icon, "Dungeon")
	local t = { tag = "Raid", zone = "Molten Core" }
	T.eq(ns.Logic.Tray(t, nil, nil, {}).chips[1].icon, "Raid")
	T.eq(ns.Logic.Tray({ tag = "Dungeon" }, nil, nil, {}).chips[1].icon, "Dungeon")
	local tex = ns.frame:CreateTexture()
	T.eq(ns.SetIcon(tex, "Raid"), true)
	T.eq(tex:GetAtlas(), "Raid")
	T.eq(ns.SetIcon(tex, "EliteIcon"), false, "the group icon: no swirl")
	T.eq(tex:GetAtlas(), "questlog-questtypeicon-group", "the game's group icon")
	WOW.missingAtlas["questlog-questtypeicon-group"] = true
	ns.SetIcon(ns.frame:CreateTexture(), "EliteIcon")
	local tex2 = ns.frame:CreateTexture()
	ns.SetIcon(tex2, "EliteIcon")
	T.eq(tex2:GetTexture(), nil, "no atlas: no icon (no file of our own)")
	WOW.missingAtlas["questlog-questtypeicon-group"] = nil
	WOW.missingAtlas.Raid = true
	ns.SetIcon(tex, "Raid")
	T.eq(tex:GetTexture(), "Interface\\Minimap\\Raid", "no atlas: the minimap's file")
	WOW.missingAtlas.Raid = nil
end)
