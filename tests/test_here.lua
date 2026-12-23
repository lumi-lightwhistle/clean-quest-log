-- here (round 41, the user's picks 21 Dec 2026; docs/decisions/zone-first.md): the zone the player stands
-- in, as the game names it (never the docked map's), goes first, town before zone, held as a panel at the list's top
-- while the rest scrolls under it; a place with nothing to list says so, on Ready too (the user, 23 Dec: "an empty
-- state"); a search drops it like any zone; the list moves at once on a zone change while the window shows; the settings start off (21 Dec), off gives the log's own order.
-- Round 47 (22 Dec): its block lies on a raised card, held or scrolling; the numbers are the approved picture's.

local function S(q, flt)
	q = q or ""
	return { q = q:lower(), qRaw = q, qShut = {}, flt = flt }
end

local function heads(rows)
	local out = {}
	for _, r in ipairs(rows) do
		if r.kind == "zone" then
			out[#out + 1] = r.zone .. (r.here and "*" or "")
		end
	end
	return table.concat(out, ",")
end

local function open(place, db)
	T.MockLog()
	T.FakeQuestie()
	WOW.place = place
	local ns = T.Load({ db = db or { zoneFirst = true, zoneHold = true }, cdb = { selected = 6184 } })
	ns.Show()
	return ns
end

-- The card's own box in the list's pane: its light's, from corner to corner.
local function cardBox(ns, on)
	local a, z = T.box(ns, on.card.fill[1], ns.F.list), T.box(ns, on.card.fill[9], ns.F.list)
	return { x = a.x, y = a.y, w = z.x + z.w - a.x, h = z.y + z.h - a.y }
end

-- From a heading's or a quest's box to its capitals, in the picture's pixels: 16 px high in a 36 or a 32.4 px row.
local HEAD_INK, ROW_INK = 10, 8.2

local UNGORO = { sub = "The Shaper's Terrace", real = "Un'Goro Crater" }

----------------------------------------
T.test("the order: the headings where you stand first, town before zone, the rest in the log's order", function()
	T.MockLog()
	local ns = T.Load()
	local M = ns.Snapshot.Build()
	local order, pins = ns.Logic.HereOrder(M.zones, { "The Shaper's Terrace", "Un'Goro Crater", "Un'Goro Crater", "" })
	T.eq(order[1], "The Shaper's Terrace")
	T.eq(order[2], "Un'Goro Crater")
	T.eq(#order, #M.zones, "every zone once")
	T.ok(pins["Un'Goro Crater"] and not pins[""], "only headings pinned")
	local rest = {}
	for _, z in ipairs(M.zones) do
		if not pins[z] then
			rest[#rest + 1] = z
		end
	end
	T.same({ unpack(order, 3) }, rest, "the rest keep the log's order")
	local rows, _, held = ns.Logic.Rows(M, S(), {}, { names = { "The Shaper's Terrace", "Un'Goro Crater" } })
	T.eq(heads(rows):match("^[^,]*,[^,]*,[^,]*"), "The Shaper's Terrace*,Un'Goro Crater*,Alterac Valley")
	local n = 0
	for _, r in ipairs(rows) do
		if r.here then
			n = n + 1
		end
	end
	T.eq(held, n, "held: the leading rows of your zones")
	T.eq(held, 2 + #M.byZone["The Shaper's Terrace"] + #M.byZone["Un'Goro Crater"])
	local plain = ns.Logic.Rows(M, S(), {})
	T.eq(heads(plain):match("^[^,]*"), "Alterac Valley", "no `here`: the log's order, as before")
end)

T.test("no quests where you stand: its heading says so, on Ready too, not while searching", function()
	T.MockLog()
	local ns = T.Load()
	local M = ns.Snapshot.Build()
	local here = { names = { "", "Moonglade" }, empty = "Moonglade" }
	local rows, _, held = ns.Logic.Rows(M, S(), {}, here)
	T.eq(rows[1].zone, "Moonglade")
	T.ok(rows[1].empty and rows[1].count == nil, "no count")
	T.eq(rows[2].kind, "none")
	T.eq(rows[2].text, "No quests here right now")
	T.eq(held, 2)
	T.eq(rows[3].zone, M.zones[1], "then the log's own")
	rows, _, held = ns.Logic.Rows(M, S(), { Moonglade = true }, here)
	T.eq(held, 1, "folded: the heading alone")
	rows, _, held = ns.Logic.Rows(M, S("azsh"), {}, here)
	T.eq(heads(rows), "Azshara", "searching: not shown")
	T.eq(held, 0)
	rows, _, held = ns.Logic.Rows(M, S("", "ready"), {}, here)
	T.eq(rows[1].zone, "Moonglade", "Ready: the same")
	T.eq(rows[2].text, "No quests here right now")
	T.eq(held, 2)
	T.eq(rows[3].zone, "Alterac Valley", "then what is ready")
	rows, _, held = ns.Logic.Rows(M, S("azsh"), {}, { names = { "Un'Goro Crater" } })
	T.eq(heads(rows), "Azshara", "your zone with no match drops out like any zone")
	T.eq(held, 0)
end)

T.test("on Ready, none of yours ready: the card stays, with how many are in progress; nothing ready at all says that",
	function()
	T.MockLog()
	local ns = T.Load()
	local M = ns.Snapshot.Build()
	local function ready(names, zone, closed)
		return ns.Logic.Rows(M, S("", "ready"), closed or {}, { names = names, empty = zone })
	end
	local rows, _, held = ready({ "", "Blackrock Spire" }, "Blackrock Spire")
	T.eq(rows[1].zone, "Blackrock Spire")
	T.eq(rows[1].count, nil, "no count")
	T.eq(rows[2].text, ("Nothing ready yet, %d in progress"):format(#M.byZone["Blackrock Spire"]))
	T.eq(held, 2)
	for i = 3, #rows do
		T.ok(not rows[i].here and rows[i].kind ~= "none", "the rest as ever")
	end
	rows, _, held = ready({ "", "Blackrock Spire" }, "Blackrock Spire", { ["Blackrock Spire"] = true })
	T.eq(held, 1, "folded: the heading alone")
	-- a town with none ready in a zone with some: the zone's, with no empty town over it
	rows = ready({ "The Shaper's Terrace", "Un'Goro Crater" }, "Un'Goro Crater")
	T.eq(heads(rows):match("^[^,]*,[^,]*"), "Un'Goro Crater*,Alterac Valley")
	T.eq(rows[2].kind, "quest")
	-- a town's heading alone counts for the zone it is in
	rows = ready({ "The Shaper's Terrace", "Moonglade" }, "Moonglade")
	T.eq(rows[1].zone, "Moonglade")
	T.eq(rows[2].text, "Nothing ready yet, 1 in progress")
	for _, z in ipairs(M.zones) do
		for _, q in ipairs(M.byZone[z]) do
			q.ready = false
		end
	end
	rows = ready({ "", "Azshara" }, "Azshara")
	T.eq(#rows, 2, "the card alone")
	T.eq(rows[2].text, "Nothing is ready to turn in")
	rows, _, held = ns.Logic.Rows({ zones = {}, byZone = {} }, S(), {}, { names = { "", "Azshara" }, empty = "Azshara" })
	T.eq(#rows, 1)
	T.eq(rows[1].text, "Your quest log is empty", "an empty log: no card")
	T.eq(held, 0)
end)

T.test("in the window, on Ready with nothing ready here: the card held or scrolling, its line whole; the pin takes it away",
	function()
	local ns = open({ real = "Moonglade" })
	local F, K, L = ns.F, ns.ListKit, ns.Layout
	F.ready:Click()
	T.eq(ns.S.flt, "ready")
	T.ok(F.listHeld:IsShown(), "held")
	local head, under = F.listHeld.rows[1], F.listHeld.rows[2]
	T.eq(head.data.zone, "Moonglade")
	T.ok(head.hereTag:IsShown(), "You are here")
	T.eq(under.none:GetText(), "No quests here right now")
	local card = cardBox(ns, F.listHeld)
	T.near(card.h, L.here.padT + L.zone.h + L.zone.below + L.row.h + L.here.padB, 0.01, "its name and one line")
	ns.SetZoneHold(false)
	T.ok(not F.listHeld:IsShown() and F.hereFlow:IsShown(), "scrolling: the same card")
	ns.S.listPos = 0 -- the list had gone down to the picked quest
	ns.DrawRows()
	T.eq(F.rows[2].none:GetText(), "No quests here right now")
	ns.SetZoneFirst(false)
	T.ok(not F.hereFlow:IsShown(), "the pin off: no card")
	for _, row in ipairs(F.rows) do
		T.ok(not (row:IsShown() and row.none:IsShown()), "and no line")
	end
end)

T.test("in the window: your zone held at the top, its name gold, 'You are here'; the rest scrolls under it", function()
	local ns = open(UNGORO)
	local F, C, K = ns.F, ns.C, ns.ListKit
	T.ok(F.listHeld and F.listHeld:IsShown(), "the panel shows")
	local head = F.listHeld.rows[1]
	T.eq(head.data.zone, "The Shaper's Terrace")
	local tag = head.hereTag
	T.ok(tag:IsShown(), "You are here")
	T.eq(tag.note:GetText(), "You are here")
	T.eq(tag.pin:GetAtlas(), "Waypoint-MapPin-Tracked", "with the game's own map pin")
	local at, note, pin, count, rule = T.box(ns, tag, head), T.box(ns, tag.note, head), T.box(ns, tag.pin, head),
		T.box(ns, head.count, head), T.box(ns, head.rule, head)
	T.near(count.x - (at.x + at.w), ns.Layout.here.count, 0.01, "just before the count")
	T.ok(at.x < pin.x and pin.x + pin.w / 2 < note.x and note.x + note.w < at.x + at.w, "pin and words inside the tag")
	T.near(at.x - (rule.x + rule.w), ns.Layout.zone.line.gap, 0.01, "and the line ends before that")
	local r, g, b = head.name:GetTextColor()
	T.near(r, C.hereName[1], 0.01)
	T.near(b, C.hereName[3], 0.01)
	local L, H = ns.Layout, ns.Layout.here
	-- its two headings, the second with room over it, both with room under them, and its quests
	local h = 2 * (L.zone.h + L.zone.below) + L.zone.above + (K.held - 2) * L.row.h
	local card, px = cardBox(ns, F.listHeld), ns.Px
	T.near(card.x, px(10), 0.01, "the card 10 px clear of the list's side")
	T.near(card.y, px(10), 0.01, "and top")
	T.near(card.x + card.w, L.list.w - px(10), 0.01, "and its other side")
	T.near(card.h, H.padT + h + H.padB, 0.01, "down to its last row and the room under it")
	local first, last = T.box(ns, head, F.list), T.box(ns, F.listHeld.rows[K.held], F.list)
	T.near(first.y - L.headMap.over, card.y, 0.01, "its first heading's map up to the card's own top line")
	local quest = T.box(ns, F.listHeld.rows[2], F.list)
	T.near(quest.y - (first.y + first.h), px(8), 0.01, "room between the heading and its first quest")
	T.near(card.y + card.h - (last.y + last.h), px(18 - ROW_INK), px(0.3), "and from its last quest to its foot")
	local p = T.box(ns, F.listHeld, F.list)
	T.near(p.y + p.h, card.y + card.h, 0.01, "nothing between the card's foot and the rows that go up behind it")
	T.near(T.box(ns, F.listHeld.shadow, F.list).y, card.y + card.h, 0.01, "its shadow from there too")
	T.eq(F.listHeld.shadow:GetAlpha(), 0, "none while nothing is behind it")
	local sel = T.box(ns, head.hover, F.list)
	T.near(sel.x, card.x, 0.01, "a row's light from the card's side")
	T.near(sel.x + sel.w, card.x + card.w, 0.01, "to the other")
	T.eq(F.rows[1].data, K.scroll[1], "the pool draws from after the panel")
	T.ok(not F.rows[1].data.here, "no row of yours in the scrolled part")
	local top = T.box(ns, F.rows[1], F.listArea).y
	T.near(top, K.heldH + H.below, 0.01, "the first scrolled row under the panel")
	T.near(px(HEAD_INK) + H.below, px(32), 0.01, "32 px from the card to the next zone's name")
	T.near(T.box(ns, F.rows[1].hover, F.list).x, 0, 0.01, "its light edge to edge, as every row's")
	K.SetListPos(L.row.h / 2)
	T.near(F.listHeld.shadow:GetAlpha(), L.here.shadow.a / 2, 0.001, "half a row up behind it: half its shadow")
	local _, sh = F.listHeld.shadow:GetDrawLayer()
	local _, ln = F.listHeld.card.edge[1]:GetDrawLayer()
	T.ok(sh < ln, "the shadow under the card's gold line, which lies just outside its box")
	T.ok(F.listHeld:GetFrameLevel() > F.listFadeTop:GetFrameLevel(), "the card's shadow over the fade")
	F.listHeld.rows[1]:Click()
	T.ok(ns.cdb.closed["The Shaper's Terrace"], "its heading folds like any zone")
	T.eq(K.held, 2 + #ns.M.byZone["Un'Goro Crater"], "folded: its heading alone, then Un'Goro's block")
	F.listHeld.rows[2]:Click()
	card, last = cardBox(ns, F.listHeld), T.box(ns, F.listHeld.rows[2], F.list)
	T.near(card.y + card.h - (last.y + last.h), L.headMap.over, 0.01, "both folded: the last one's map down to the card's foot")
end)

-- The user, 23 Dec: the heading flush with "the top border of it", the card's round bubble kept.
T.test("your card's first heading and its folded last fill it: their maps cut to its round corners, no lines of their own",
	function()
	T.MockLog()
	T.FakeQuestie()
	T.FakeMap()
	WOW.mapInfo = WOW.mapInfo or {}
	WOW.mapInfo[1449] = WOW.mapInfo[1449] or { name = "Un'Goro Crater", mapID = 1449, mapType = 3 }
	WOW.mapArt[1449] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { 1449 } }
	WOW.place = UNGORO
	local ns = T.Load({ db = { zoneFirst = true, zoneHold = true }, cdb = { selected = 6184 } })
	ns.Show()
	local L, K = ns.Layout, ns.ListKit
	local M = L.headMap
	local r = { kind = "zone", zone = "Un'Goro Crater", open = false, count = 2, here = true }
	local row = K.MakeRow(ns.F.list)
	row:SetPoint("TOPLEFT", ns.F.list, "TOPLEFT", 0, -50)
	local function fill(cap, foot)
		r = { kind = "zone", zone = r.zone, open = false, count = 2, here = true, cap = cap, foot = foot }
		K.FillRow(row, r, L.row.wScroll)
		local lines, masks = {}, {}
		for _, t in ipairs(row.map.pool) do
			local _, sub = t:GetDrawLayer()
			if t:IsShown() and sub == -4 then
				lines[T.box(ns, t, row).y < 1 and "top" or "foot"] = true
			end
			masks[t] = t._masks
		end
		return lines, masks
	end
	local lines, masks = fill(nil, nil)
	T.ok(lines.top and lines.foot, "any other: a line over it and one under it")
	T.eq(next(masks), nil, "nothing cut")
	lines, masks = fill(true, true)
	T.ok(not lines.top and not lines.foot, "alone in its card: the card's own line, not two")
	local cap, foot = row.map.cuts.cap, row.map.cuts.foot
	T.ok(cap._texture:find("CardCornerTop", 1, true) and foot._texture:find("CardCornerFoot", 1, true), "both corners cut")
	for _, t in ipairs(row.map.pool) do
		T.ok(masks[t] and masks[t][1] == cap and masks[t][2] == foot, "out of every piece of it")
	end
	local a, b, w = T.box(ns, cap, row), T.box(ns, foot, row), L.list.w - 2 * L.here.card.pad
	T.near(a.y, -M.over, 0.01, "at its top")
	T.near(b.y + b.h, L.zone.h + M.over, 0.01, "and its foot")
	T.near(a.x + a.w, L.here.card.pad - (L.ls.x - L.list.x) + w, 0.01, "at the card's side")
	lines = fill(true, nil)
	T.ok(not lines.top and lines.foot, "with quests under it: its foot line back")
	T.ok(not foot._texture:find("CardCorner", 1, true), "and its foot square")
	local rows, _, held = ns.Logic.Rows(ns.M, S(), { ["Un'Goro Crater"] = true }, { names = { "The Shaper's Terrace", "Un'Goro Crater" } })
	T.ok(rows[1].cap and not rows[1].foot, "the card's first heading")
	T.ok(rows[held].foot and not rows[held].cap, "and its last, folded")
	rows, _, held = ns.Logic.Rows(ns.M, S(), {}, { names = { "Un'Goro Crater" } })
	T.eq(rows[held].foot, nil, "a quest last: none")
end)

T.test("crossing into another zone with the window open: the list moves at once; shut, at the next opening", function()
	local ns = open(UNGORO)
	T.eq(ns.F.listHeld.rows[1].data.zone, "The Shaper's Terrace")
	WOW.place = { real = "Azshara" }
	WOW.Fire("ZONE_CHANGED_NEW_AREA")
	T.eq(ns.F.listHeld.rows[1].data.zone, "Azshara", "redrawn at once")
	ns.Hide()
	WOW.place = { real = "Felwood" }
	WOW.Fire("ZONE_CHANGED_NEW_AREA")
	ns.Show()
	T.eq(ns.F.listHeld.rows[1].data.zone, "Felwood", "the next opening")
end)

T.test("too tall to hold: your zone goes first and scrolls with the rest", function()
	local ns = open({ real = "Burning Steppes" })
	local K, L = ns.ListKit, ns.Layout
	local n = 1 + #ns.M.byZone["Burning Steppes"]
	T.eq(K.held, n, "held")
	local share = L.here.share
	L.here.share = K.heldH / L.ls.h -- just fits
	ns.RenderList()
	T.eq(K.held, n, "still")
	L.here.share = share * 0.999 * (K.heldH / L.ls.h) / share -- a hair too tall
	ns.RenderList()
	T.eq(K.held, 0, "not held")
	T.ok(not ns.F.listHeld:IsShown(), "no panel")
	T.eq(ns.F.rows[1].data.zone, "Burning Steppes", "first in the scrolled list")
	T.ok(ns.F.hereFlow:IsShown(), "its card with it")
	ns.S.listPos = 0
	ns.DrawRows()
	local card, px = cardBox(ns, ns.F.hereFlow), ns.Px
	T.near(card.y, px(10), 0.01, "scrolling: the card 10 px clear of the top")
	T.near(T.box(ns, ns.F.rows[1], ns.F.list).y - card.y, L.headMap.over, 0.01, "its heading's map up to its top line too")
	-- alone in the list, its card still shows whole
	local rows = {}
	for i = 1, n do
		rows[i] = ns.rows[i]
	end
	K.Hold(rows, n)
	T.near(K.foot, K.blockH, 1e-9, "the list ends with its card")
	T.near(K.blockH, K.tops[n] + L.row.h + L.here.padB, 1e-9, "the room under its last quest in it")
end)

T.test("a heading's end, as rows are reused: 'You are here' before the count or in its place, the line up to it", function()
	local ns = open({ real = "Moonglade" })
	local L = ns.Layout
	local head, under = ns.F.listHeld.rows[1], ns.F.listHeld.rows[2]
	T.eq(head.data.zone, "Moonglade")
	local function at(t)
		return T.box(ns, t, head)
	end
	T.eq(head.count:IsShown() and head.count:GetText() or "", "", "no quests, no count")
	T.near(at(head.hereTag).x + at(head.hereTag).w, L.row.wScroll - L.zone.padR, 0.01, "at the row's end")
	T.eq(under.data.text, "No quests here right now")
	T.near(T.box(ns, under.none, under).x, L.zone.x, 0.01, "from where the names start")
	WOW.place = UNGORO
	WOW.Fire("ZONE_CHANGED_NEW_AREA")
	T.eq(head.data.zone, "The Shaper's Terrace", "the same row")
	T.near(at(head.count).x - (at(head.hereTag).x + at(head.hereTag).w), L.here.count, 0.01, "before the count")
	T.near(at(head.hereTag).x - (at(head.rule).x + at(head.rule).w), L.zone.line.gap, 0.01, "the line up to it")
	-- the same row with a heading that isn't yours
	local r = {}
	for k, v in pairs(head.data) do
		r[k] = v
	end
	r.here = nil
	ns.ListKit.FillHere(head, r)
	T.eq(head.hereTag:IsShown(), false)
	T.near(at(head.hover).x, 0, 0.01, "its light edge to edge again")
	T.near(at(head.count).x - (at(head.rule).x + at(head.rule).w), L.zone.line.gap, 0.01, "the line back to the count")
end)

T.test("the settings: both off by default (the log's order, nothing held); on, your zone first; off again, at once", function()
	local fresh = open(UNGORO, {})
	T.eq(fresh.ZoneFirst(), false)
	T.eq(fresh.ZoneHold(), false)
	T.eq(fresh.rows[1].zone, fresh.M.zones[1], "a fresh install: the log's order")
	T.ok(not fresh.F.listHeld or not fresh.F.listHeld:IsShown(), "no panel")
	local ns = open(UNGORO)
	T.eq(ns.ZoneFirst(), true)
	local r = T.Setting(ns, "Show my current zone first")
	r:Click()
	T.eq(ns.ZoneFirst(), false)
	T.eq(ns.rows[1].zone, ns.M.zones[1], "the log's order")
	T.ok(not ns.F.listHeld:IsShown(), "no panel")
	T.ok(not ns.F.rows[1].hereTag or not ns.F.rows[1].hereTag:IsShown(), "no mark left on a reused row")
	r:Click()
	T.eq(ns.rows[1].zone, "The Shaper's Terrace")
end)

T.test("stickied at top, off: no panel; your zone is the list's first block, its card scrolls with it", function()
	local ns = open(UNGORO)
	local F, K = ns.F, ns.ListKit
	local r = T.Setting(ns, "Stickied at top")
	r:Click()
	T.eq(ns.ZoneHold(), false)
	T.eq(K.held, 0, "nothing held")
	T.ok(not F.listHeld:IsShown(), "no panel")
	T.eq(F.rows[1].data.zone, "The Shaper's Terrace", "first in the scrolled list")
	local L, H = ns.Layout, ns.Layout.here
	local n = 0 -- your zone's rows
	while ns.rows[n + 1].here do
		n = n + 1
	end
	local fl = F.hereFlow
	T.ok(fl and fl:IsShown(), "its card")
	local card = cardBox(ns, fl)
	T.near(card.x, H.card.pad, 0.01, "where the held one lies")
	T.near(card.y, H.card.pad, 0.01)
	local last, after = T.box(ns, F.rows[n], F.list), T.box(ns, F.rows[n + 1], F.list)
	T.near(card.y + card.h - (last.y + last.h), H.padB, 0.01, "the room under its last quest")
	T.near(after.y - (card.y + card.h), H.below, 0.01, "and before the next zone")
	T.ok(fl:GetFrameLevel() < F.rows[1]:GetFrameLevel(), "under its rows")
	ns.S.listPos = K.tops[n + 1] -- scrolled one block down: it goes like any zone
	ns.DrawRows()
	T.near(cardBox(ns, fl).y, H.card.pad - K.tops[n + 1], 0.01, "the card scrolls with it")
	for _, row in ipairs(F.rows) do
		if row:IsShown() and T.box(ns, row, F.listArea).y >= 0 then
			T.ok(not row.data.here, "scrolled out of sight: " .. tostring(row.data.zone or row.data.q and row.data.q.title))
		end
	end
	r:Click()
	T.eq(ns.ZoneHold(), true)
	T.ok(F.listHeld:IsShown(), "held again")
	T.ok(not fl:IsShown(), "the scrolling card gone")
	local s = T.Setting(ns, "Show my current zone first")
	s:Click()
	T.ok(T.SettingRow(ns, "Stickied at top").spec.gate() == false, "greyed while your zone isn't first")
end)

T.test("the header's button: the map pin between Ready and the fold button; a click turns your zone first off and on",
	function()
	local ns = open(UNGORO)
	local F = ns.F
	local b = F.hereSwitch
	T.ok(b and b:IsShown(), "shown")
	local sw, rd, fold = T.box(ns, b), T.box(ns, F.ready), T.box(ns, F.fold)
	T.near(sw.x - (rd.x + rd.w), ns.Layout.here.switchGap, 0.01, "right of the Ready tab")
	T.near(fold.x - (sw.x + sw.w), ns.Layout.listHead.foldGap, 0.01, "left of the fold button")
	local function lit(want, msg)
		for _, t in ipairs(b.lights) do
			T.eq(t:IsShown(), want, msg)
		end
		T.eq(b.well.fill[5]:IsShown(), not want, msg .. ": the dark well")
		T.eq(b.pin:GetAtlas(), want and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked", msg .. ": its pin")
	end
	lit(true, "lit while on")
	b:Click()
	T.eq(ns.ZoneFirst(), false)
	lit(false, "dark while off")
	local dim = b.pin:GetVertexColor()
	T.ok(dim < 1, "and its pin dimmed")
	WOW.RunScript(b, "OnEnter")
	T.eq((b.pin:GetVertexColor()), 1, "bright under the pointer")
	T.ok(b.lit:IsShown(), "with the hover's light")
	WOW.RunScript(b, "OnLeave")
	T.eq((b.pin:GetVertexColor()), dim)
	T.ok(not b.lit:IsShown(), "gone with it")
	T.eq(ns.rows[1].zone, ns.M.zones[1], "the log's order at once")
	b:Click()
	T.eq(ns.ZoneFirst(), true)
	T.eq(ns.rows[1].zone, "The Shaper's Terrace")
end)
