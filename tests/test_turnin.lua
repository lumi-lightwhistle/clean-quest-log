-- turnin: the page's "Turn in" line (.meta, renderPage 604) from Questie: its text, its key and value placed as the
-- mock's, the gaps around it and around the chain link (an inline-block in its own line box), and Questie missing or
-- not ready (no line, no chain, the drawer's gate shut) until it becomes ready, which re-renders once; an object
-- turn-in (the first NPC, else the first object) through either data path. Map mode puts the page in its panel: x is
-- measured back from the page text's left (the mock's).
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local TOL = 0.05

local function txt(s)
	return (s:gsub("u00b7", "\194\183"):gsub("u203a", "\226\128\186"))
end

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
	ns.Show()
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

-- The turn-in line is a sentence (the page review's "Sentence", 14 Dec 2026): "Turn in to" and "NPC, zone", the
-- coordinates in the link's tooltip; its gaps are the page's "Compact" margins (Layout block, link).
T.test("turn-in line (6184): text, key and value placed as the mock's, gaps around it and the chain link", function()
	local D = B.states.default.boxes
	-- Map mode's page is narrower than the mock's: Flint's line is kept to one line with a shorter name
	local ns = open(6184, { prep = function(F)
		F.npcs[12425].name = "Flint"
	end })
	local P = ns.F.pageBlocks
	local bl = blocks(ns)
	local meta = bl.meta
	T.ok(meta, "a turn-in block")
	local m = D["div#ps>div.meta:2"]
	T.eq(P.metaKey:GetText(), "Turn in to")
	T.eq(P.metaVal:GetText(), "Flint, " .. (txt(m.text):match("\194\183 (.-) %d")))
	T.eq(P.metaBtn.at, txt(m.text):match("(%d+%.?%d*, %d+%.?%d*)$"), "the coordinates in the tooltip")
	T.ok(P.metaKey:IsShown() and P.metaVal:IsShown() and not P.metaWrap:IsShown(), "key and value, no wrap")
	local kb, vb = box(ns, P.metaKey), box(ns, P.metaVal)
	local LK = ns.Layout.link
	T.near(box(ns, P.metaIcon).x, m.x, TOL, "the map icon at the line's start, as the chain link's")
	T.near(kb.x, m.x + LK.icon + LK.gap, TOL, "key in the chain link's text column")
	T.near(kb.x, box(ns, P.link.text).x, TOL)
	local c = { P.metaKey:GetTextColor() }
	T.near(c[3], ns.C.turnin[3], 0.01, "blue (the user, 14 Dec 2026)")
	T.near(vb.x, kb.x + kb.w + 5, TOL, "value 5 after the key")
	T.near(vb.y, kb.y, TOL, "one line")
	-- the key's font string half a leading under the line box's top
	local pageTop = box(ns, ns.F.pageContent).y
	local A, TY = ns.Type.adv, ns.Type -- the page's second lines are body (the type scale; the mock's 13 on 16.25)
	T.near(kb.y - pageTop - meta.top, (A.body - TY.body) / 2, TOL, "key top in its line box")
	T.near(meta.h, A.body, TOL, "one line high")
	-- gaps ("Compact"): objective -> turn-in 6, turn-in -> chain link 5, link -> Description 14 (the link's 6 collapses into it)
	local prev
	for i, b in ipairs(bl) do
		if b == meta then
			prev = bl[i - 1]
		end
	end
	T.eq(prev.kind, "objective")
	T.near(meta.top - (prev.top + prev.h), 6, TOL, "objective -> turn in")
	local link = box(ns, P.link)
	T.near(link.y - pageTop - (meta.top + meta.h), 5, TOL, "turn in -> chain link")
	T.near(link.x, D["div#ps>div.chl:3"].x, TOL, "chain link x")
	local h3 = bl.heading
	T.near(h3.top - (link.y - pageTop + A.body), 14, TOL, "chain link -> Description")
end)

T.test("turn-in after goals, no chain (92069): gaps 6 above, 14 below to the heading", function()
	local D = B.states.progress.boxes
	local ns = open(92069)
	local bl = blocks(ns)
	T.ok(bl.meta and bl.goals, "goals and turn-in")
	T.eq(ns.F.pageBlocks.metaVal:GetText(), "Ogtinc, Azshara")
	T.eq(ns.F.pageBlocks.metaBtn.at, "42.4, 42.6")
	T.eq(ns.F.pageBlocks.link:IsShown(), false, "no chain link")
	T.near(bl.meta.top - (bl.goals.top + bl.goals.h), 6, TOL, "goals -> turn in")
	T.near(bl.heading.top - (bl.meta.top + bl.meta.h), 14, TOL, "turn in -> the heading")
end)

T.test("a turn-in too long for one line wraps as one string, the icon on its left", function()
	T.MockLog()
	local F = T.FakeQuestie()
	F.npcs[12425].name = "Flint Shadowmore the Exceedingly Long-Named Contact of the Stormwind Intelligence"
	local ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	local P = ns.F.pageBlocks
	T.eq(P.metaKey:IsShown(), false)
	T.ok(P.metaWrap:IsShown(), "the wrapping string")
	T.ok(P.metaWrap:GetText():find("^Turn in to Flint Shadowmore the Exceedingly"), P.metaWrap:GetText())
	T.eq(P.metaWrap:GetText():find("|T", 1, true), nil, "no map icon inside the text")
	T.ok(P.metaIcon:IsShown(), "the icon on the left, as on one line")
	T.ok(P.metaBtn:IsShown(), "the wrapped line is the link")
end)

T.test("a quest turned in at an object: the object's name and place, through either data path", function()
	for _, api in ipairs({ "both", "internal", "public" }) do
		T.MockLog()
		local F = T.FakeQuestie({ api = api })
		F.quests[6184].finishedBy = { {}, { 141980 }, {} } -- the Spectral Lockbox in place of Flint Shadowmore
		local ns = T.Load({ cdb = { selected = 6184 } })
		ns.Show()
		local P = ns.F.pageBlocks
		T.eq(P.metaKey:GetText(), "Turn in to", api)
		T.eq(P.metaVal:GetText(), ("Spectral Lockbox, %s"):format(F.zones[8]), api)
		T.eq(P.metaBtn.at, "33.3, 66.2", api)
		T.ok(blocks(ns).meta, api .. ": a turn-in block")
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

T.test("no Questie: no turn-in line, no chain link, the drawer's gate shut", function()
	local ns = open(6184, { noQuestie = true })
	T.eq(blocks(ns).meta, nil)
	T.eq(ns.F.pageBlocks.metaKey:IsShown(), false)
	T.eq(ns.F.pageBlocks.link:IsShown(), false)
	T.eq(ns.PaneCan(), false, "the gate shut")
	T.eq(ns.DrawerIsOpen(), false)
end)

T.test("Questie not ready: nothing from it, then one re-render when it becomes ready", function()
	local ns = open(6184, { ready = false })
	T.eq(blocks(ns).meta, nil, "no turn-in while loading")
	T.eq(ns.HasChain(), false)
	T.eq(ns.PaneCan(), false, "the gate shut while loading")
	Questie.API.isReady = true
	WOW.Advance(0.1) -- the ticker sees it ready and re-renders
	T.ok(blocks(ns).meta, "turn-in after ready")
	T.ok(ns.F.pageBlocks.link:IsShown(), "chain link after ready")
	T.ok(ns.PaneCan(), "the gate open once ready")
	T.eq(ns.Questie.BecameReady(), false, "only once")
end)
