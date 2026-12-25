-- turnin: the turn-in in the objective's words (round 42, the user's "In the words", 21 Dec 2026) from Questie: the
-- NPC's name in the objective is the link, else "Turn in to <name>." has a line of its own under it (or is the objective);
-- the link laid where the words put it (button, underline), never broken, never alone on a line (round 65); Questie missing or not ready (no link, no chain, the
-- drawer's gate shut) until it becomes ready, which re-renders once; an object turn-in (the first NPC, else the first
-- object) through either data path.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local TOL = 0.05

local MOCK_TEXT_X = B.states.default.boxes["div#ps>div.ph:0"].x

local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	local P = ns.Layout.ps
	return { x = l - wl - (P.x + P.padL - MOCK_TEXT_X), y = wt - t, w = r - l, h = t - b }
end

-- Ogtinc, 92069's turn-in NPC in the mock (not in the chain fixture: 92069 has no chain).
local function addOgtinc(F)
	F.npcs[99001] = { name = "Ogtinc", zoneID = 16, spawns = { [16] = { { 42.4, 42.6 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = 16,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
end

local function open(sel, opts)
	T.MockLog()
	if not (opts and opts.noQuestie) then
		local F = T.FakeQuestie(opts)
		addOgtinc(F)
		if opts and opts.prep then
			opts.prep(F)
		end
	end
	local ns = T.Load({ cdb = { selected = sel } })
	T.ShowPage(ns)
	return ns
end

-- The page's blocks by kind, in order.
local function blocks(ns)
	local out = {}
	for _, b in ipairs(ns.F.pageStack) do
		out[#out + 1] = b
		out[b.kind] = out[b.kind] or b
	end
	return out
end

-- What the page reads: the objective's strings in order, then the turn-in's own line after a "/", without colours, line
-- breaks or the icon's room (spaces).
local function plain(t)
	return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " "):gsub("  +", " "):gsub(" ([%.,;:!?])", "%1"))
end

local function read(ns)
	local P = ns.F.pageBlocks
	local own = P.turnin:IsShown() and " / " .. plain(P.turnin:GetText()) or ""
	if not P.cap:IsShown() then
		return plain(P.objective:GetText()) .. own
	end
	local t = P.cap:GetText() .. P.capLines[1]:GetText()
	for _, fs in ipairs({ P.capLines[2], P.capRest }) do
		if fs:IsShown() then
			t = t .. " " .. fs:GetText()
		end
	end
	return (plain(t):gsub("^(%S) ", "%1")) .. own
end

-- The link's button over its name: where the stub's words put it (7 units a character), on its line.
local function placed(ns)
	local P, Ty = ns.F.pageBlocks, ns.Type
	local btn = P.metaBtn
	local n, pre = 0, nil
	for line in (btn.raw .. "\n"):gmatch("(.-)\n") do
		n = n + 1
		pre = line:match("^(.-)\1")
		if pre then
			break
		end
	end
	local fb, bb, lb = box(ns, btn.fs), box(ns, btn), box(ns, P.metaLine)
	local lh, size = Ty.adv.reading, Ty.reading
	T.near(bb.x, fb.x + #pre * size * 0.5, TOL, "the button at the name's left")
	T.near(bb.y, fb.y - (lh - size) / 2 + (n - 1) * lh, TOL, "on the name's line")
	T.near(bb.h, lh, TOL, "a line high")
	T.near(lb.x, bb.x, TOL, "the underline from the name's left")
	local M, DF = ns.Layout.meta, ns.Layout.dropcap.friz
	local ib = box(ns, P.metaIcon)
	T.ok(P.metaIcon:IsShown(), "the icon")
	T.near(ib.w, M.icon, TOL)
	T.ok(ib.x >= lb.x + lb.w + M.gap - TOL, "a gap after the name")
	T.ok(ib.x + ib.w <= bb.x + bb.w - M.gap + TOL, "and after the icon, in the link's room")
	T.near(ib.x - (lb.x + lb.w), bb.x + bb.w - (ib.x + ib.w), TOL, "in the middle of its room")
	local base = fb.y - (lh - size) / 2 + (n - 1) * lh + (lh - size) / 2 + (DF.top + DF.cap) * size
	T.near(ib.y + ib.h / 2, base - DF.cap * size / 2, TOL, "on the capitals' middle")
	T.near(lb.y, base + M.under, TOL, "the underline under the baseline")
	local gb = box(ns, P.metaLit)
	T.ok(gb.x == ib.x and gb.y == ib.y, "the glow on the icon")
	return n
end

-- The objective names the turn-in (the page review's sentence, 14 Dec 2026, now in the words): the name is the link.
T.test("the turn-in in the objective's words (6184): the NPC's name the link, blue, the map icon after it", function()
	local ns = open(6184)
	local P = ns.F.pageBlocks
	local bl = blocks(ns)
	T.eq(bl.meta, nil, "no turn-in line of its own")
	T.eq(read(ns), WOW.quests[6184].obj, "the objective as written")
	T.ok(P.metaBtn:IsShown() and P.metaLine:IsShown(), "the link and its underline")
	T.ok(P.metaBtn.fs:GetText():find("|cff1d4378Flint Shadowmore  ", 1, true), "the name in blue, room for the icon after it")
	T.ok(P.metaBtn.at:match("^%d+%.?%d*, %d+%.?%d*$"), "the coordinates in the tooltip")
	placed(ns)
	T.eq(P.metaLit:IsShown(), false, "the icon unlit")
	T.eq(bl.chain, nil, "no chain line in the text: its header is over the page (test_chainpage)")
end)

T.test("the turn-in in the words after goals, no chain (92069): Ogtinc the link", function()
	local ns = open(92069)
	local P = ns.F.pageBlocks
	T.eq(read(ns), WOW.quests[92069].obj)
	T.ok(P.metaBtn.fs:GetText():find("Ogtinc  ", 1, true))
	T.eq(P.metaBtn.at, "42.4, 42.6")
	T.eq(ns.F.chainBar:IsShown(), false, "no chain header")
	placed(ns)
end)

T.test("where the words name the turn-in: the whole name, any case; else a line under, or is, the objective", function()
	local W = T.Load().Logic.TurninWords
	local function w(o, n)
		return table.concat({ W(o, n) }, "|")
	end
	T.eq(w("Speak with Flint Shadowmore.", "Flint Shadowmore"), "Speak with |Flint Shadowmore|.")
	T.eq(w("Return to MAGISTRATE solomon in Lakeshire.", "Magistrate Solomon"), "Return to |MAGISTRATE solomon| in Lakeshire.")
	T.eq(w("Find Flintlock, then Flint.", "Flint"), "Find Flintlock, then |Flint|.", "whole words only")
	T.eq(w("Bring 8 pelts.", "Flint"), "Turn in to |Flint|.|Bring 8 pelts.")
	T.eq(w("Bring 8 pelts", "Flint"), "Turn in to |Flint|.|Bring 8 pelts.", "a full stop of its own")
	T.eq(w("Hurry!  ", "Flint"), "Turn in to |Flint|.|Hurry!")
	T.eq(w("", "Flint"), "Turn in to |Flint|.")
	T.eq(w(nil, "Flint"), "Turn in to |Flint|.")
end)
-- the turn-in found in the objective's words inside another word
T.catches('not lo:sub(s - 1, s - 1):match("%w") and', "true or")

T.test("a turn-in the words don't name: a line of its own under them, a paragraph's gap down, from the left edge", function()
	local ns = open(6184, { prep = function(F)
		F.npcs[12425].name = "Rhylin Stonethorn"
	end })
	local P, L, lh = ns.F.pageBlocks, ns.Layout, ns.Type.adv.reading
	T.eq(read(ns), WOW.quests[6184].obj .. " / Turn in to Rhylin Stonethorn.")
	local b = blocks(ns).objective
	T.near(b.h, (2 + P.capRest:GetNumLines()) * lh + L.block.para.mb + lh, TOL, "the words' lines, the gap, one line")
	local wt = select(2, WOW.AbsRect(ns.F.pageContent))
	local l, t = WOW.AbsRect(P.turnin)
	T.near(wt - t, b.top + b.h - lh + (lh - ns.Type.reading) / 2, TOL, "its line the block's last")
	T.near(l, (WOW.AbsRect(P.title)), TOL, "from the page's left edge")
	T.eq(P.metaBtn.fs, P.turnin, "the link on it")
	T.eq(placed(ns), 1)
	WOW.quests[6184].obj = "Speak with Rhylin Stonethorn."
	ns.RenderPage(true)
	T.eq(P.turnin:IsShown(), false, "none where the words name them")
end)
-- the turn-in's own line close under the objective
T.catches("above) + L.block.para.mb", "above)")

T.test("the name whole on one line, however long", function()
	local long = "Flint Shadowmore the Contact of the Stormwind Intelligence"
	local ns = open(6184, { prep = function(F)
		F.npcs[12425].name = long
		WOW.quests[6184].obj = "Travel to Chillwind Camp and meet up with your contact, " .. long .. ", there."
	end })
	local P = ns.F.pageBlocks
	T.eq(read(ns), WOW.quests[6184].obj)
	local whole
	for line in (P.metaBtn.raw:gsub("\1", ""):gsub("  +", " ") .. "\n"):gmatch("(.-)\n") do
		whole = whole or line:find(long, 1, true)
	end
	T.ok(whole, "the name on one line")
	placed(ns)
end)

T.test("a name that doesn't fit beside its words takes the word before it along: never alone on a line", function()
	local ns = open(6184, { prep = function()
		WOW.quests[6184].obj = "Take every last one of the sealed letters to Flint Shadowmore."
	end })
	T.eq(read(ns), WOW.quests[6184].obj)
	T.ok(ns.F.pageBlocks.metaBtn.raw:find("%S \1Flint Shadowmore"), "words before it on its line")
	T.eq(placed(ns), 1)
end)

-- Logic.EvenLines on words given by their widths, a space 1 wide.
local function even(widths, at, w2, n1, w1)
	local ends = { [0] = -1 }
	for i, w in ipairs(widths) do
		ends[i] = ends[i - 1] + 1 + w
	end
	return table.concat(T.Load().Logic.EvenLines(ends, 1, n1 or 0, w1 or w2, w2, at), " ")
end

T.test("even lines: no more than filling gives, the name never alone, a short last line helped", function()
	T.eq(even({ 3 }, 1, 10), "1", "the name is all there is")
	T.eq(even({ 3, 3 }, 2, 10), "2", "all on one line")
	T.eq(even({ 3, 2, 8 }, 3, 10), "2 3", "alone where nothing goes with it")
	T.eq(even({ 3, 3, 1, 8 }, 4, 10), "2 4", "its \"to\" comes along")
	T.eq(even({ 4, 4, 4, 2 }, 1, 14), "2 4", "a last word not left behind")
	T.eq(even({ 4, 4, 4, 4, 4, 4 }, 1, 14), "3 6", "full lines stay full")
	T.eq(even({ 4, 4, 4, 4, 4 }, 1, 14, 2, 9), "2 4 5", "less room beside the letter")
	T.eq(even({ 12, 3, 12 }, 2, 10), "1 2 3", "a word wider than the line has one of its own")
end)
-- each line filled without a look at the name
T.catches("alone = 1, first = 0.06", "alone = 0, first = 0")

T.test("no objective: \"Turn in to <name>.\" is the paragraph", function()
	local ns = open(6184, { prep = function()
		WOW.quests[6184].obj = nil
	end })
	T.ok(blocks(ns).objective, "the objective's place")
	T.eq(read(ns), "Turn in to Flint Shadowmore.")
	placed(ns)
end)

T.test("a quest turned in at an object: the object's name and place, through either data path", function()
	for _, api in ipairs({ "both", "internal", "public" }) do
		T.MockLog()
		local F = T.FakeQuestie({ api = api })
		F.quests[6184].finishedBy = { {}, { 141980 }, {} } -- the Spectral Lockbox in place of Flint Shadowmore
		local ns = T.Load({ cdb = { selected = 6184 } })
		T.ShowPage(ns)
		local P = ns.F.pageBlocks
		T.eq(read(ns), WOW.quests[6184].obj .. " / Turn in to Spectral Lockbox.", api)
		T.eq(P.metaBtn.turnin.zone, F.zones[8], api)
		T.eq(P.metaBtn.at, "33.3, 66.2", api)
		T.ok(P.metaBtn:IsShown(), api .. ": the link")
	end
end)

T.test("an NPC turn-in wins over an object; an NPC the database doesn't know falls back to the object", function()
	T.MockLog()
	local F = T.FakeQuestie()
	local ns = T.Load()
	local Q = ns.Questie
	F.quests[6184].finishedBy = { { 12425 }, { 141980 }, {} }
	Q.Reset(true)
	T.eq(Q.Turnin(6184).name, "Flint Shadowmore")
	F.quests[6184].finishedBy = { { 99999 }, { 141980 }, {} }
	Q.Reset(true)
	T.eq(Q.Turnin(6184).name, "Spectral Lockbox")
	F.quests[6184].finishedBy = { {}, {}, { 5000 } } -- items have no place
	Q.Reset(true)
	T.eq(Q.Turnin(6184), nil)
end)

T.test("Questie's module without GetObject: an object turn-in has no place, never the NPC with that ID", function()
	T.MockLog()
	local F = T.FakeQuestie({ api = "internal" })
	QuestieLoader:ImportModule("QuestieDB").GetObject = nil
	F.npcs[141980] = { name = "Not The Lockbox", zoneID = 8, spawns = { [8] = { { 10, 10 } } } }
	F.quests[6184].finishedBy = { {}, { 141980 }, {} }
	local ns = T.Load()
	local Q = ns.Questie
	Q.Reset(true)
	T.eq(Q.Turnin(6184), nil)
	T.eq(Q.Place(141980, "object"), nil, "no object accessor: no place")
	T.eq(Q.Place(141980).name, "Not The Lockbox", "the NPC lookup still works")
end)

T.test("no Questie: no turn-in link, no chain header, the drawer's gate shut", function()
	local ns = open(6184, { noQuestie = true })
	T.eq(read(ns), WOW.quests[6184].obj, "the objective alone")
	T.eq(ns.F.pageBlocks.metaBtn:IsShown(), false)
	T.eq(ns.F.pageBlocks.metaLine:IsShown(), false)
	T.eq(ns.F.chainBar:IsShown(), false)
	T.eq(ns.PaneCan(), false, "the gate shut")
	T.eq(ns.DrawerIsOpen(), false)
end)

T.test("Questie not ready: nothing from it, then one re-render when it says it is; one that can't say is asked", function()
	for _, mute in ipairs({ false, true }) do
		local ns = open(6184, { ready = false, mute = mute })
		T.eq(ns.F.pageBlocks.metaBtn:IsShown(), false, "no turn-in while loading")
		T.eq(ns.HasChain(), false)
		T.eq(ns.PaneCan(), false, "the gate shut while loading")
		local draws, real = 0, ns.RenderAll
		ns.RenderAll = function()
			draws = draws + 1
			real()
		end
		WOW.Advance(3)
		T.eq(draws, 0, "nothing to draw yet")
		T.QuestieReady()
		WOW.Advance(mute and 1.1 or 0)
		T.ok(ns.F.pageBlocks.metaBtn:IsShown(), "turn-in after ready")
		T.ok(ns.F.chainBar:IsShown(), "the chain header after ready")
		T.ok(ns.PaneCan(), "the gate open once ready")
		T.eq(draws, 1, "drawn once")
		WOW.Advance(3)
		T.eq(draws, 1, "and never again for it")
	end
end)
-- nobody asks Questie to say when it is ready
T.catches("ns.Questie.WhenReady(ns.Questie.BecameReady)", "")
-- a Questie that can't say is never asked
T.catches("\telseif Q.Loaded() then\n\t\tlocal clock", "\telseif false then\n\t\tlocal clock")
-- it is asked for ever
T.catches("clock:Cancel()", "")

T.test("a Questie that no longer says whether it is ready: its data is taken as it is, the chain's panel too", function()
	local ns = open(6184, { ready = false })
	Questie.API.isReady = nil
	T.ok(ns.Questie.Ready() and ns.Questie.QuestieReady())
end)
-- the panel and the page can disagree about it
T.catches("return Q.Loaded() and Q.Ready()", 'return Q.Loaded() and rawget(_G, "Questie").API.isReady == true')

T.test("experience only Questie knows is there once it is ready", function()
	local xp = GetQuestLogRewardXP
	GetQuestLogRewardXP = function(id)
		return id ~= 6184 and xp(id) or 0
	end
	local ok, err = pcall(function()
		local ns = open(6184, { ready = false })
		local real, known = ns.Questie.QuestXP, false
		ns.Questie.QuestXP = function(id)
			return known and real(id) or nil
		end
		ns.M = nil
		ns.Snapshot.Refresh()
		T.eq(ns.M.byId[6184].xp, nil)
		known = true
		T.QuestieReady()
		T.ok((ns.M.byId[6184].xp or 0) > 0, "read again")
	end)
	GetQuestLogRewardXP = xp
	assert(ok, err)
end)
-- the log isn't read again as Questie becomes ready
T.catches("\tQ.Reset(true)\n\tns.Snapshot.Request()\n", "\tQ.Reset(true)\n")
