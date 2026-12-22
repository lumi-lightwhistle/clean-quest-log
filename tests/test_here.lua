-- here (round 41, the user's picks 21 Dec 2026; docs/decisions/zone-first.md): the zone the player stands
-- in, as the game names it (never the docked map's), goes first, town before zone, held as a panel at the list's top
-- while the rest scrolls under it; a place with no quests says so; search and Ready drop it like any zone; the list
-- moves at once on a zone change while the window shows; the settings start off (21 Dec), off gives the log's own order.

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

T.test("no quests where you stand: its heading says so, not while searching or on Ready", function()
	T.MockLog()
	local ns = T.Load()
	local M = ns.Snapshot.Build()
	local here = { names = { "", "Moonglade" }, empty = "Moonglade" }
	local rows, _, held = ns.Logic.Rows(M, S(), {}, here)
	T.eq(rows[1].zone, "Moonglade")
	T.ok(rows[1].empty and rows[1].count == nil, "no count")
	T.eq(rows[2].kind, "none")
	T.eq(rows[2].text, "No quests here")
	T.eq(held, 2)
	rows, _, held = ns.Logic.Rows(M, S(), { Moonglade = true }, here)
	T.eq(held, 1, "folded: the heading alone")
	rows, _, held = ns.Logic.Rows(M, S("azsh"), {}, here)
	T.eq(heads(rows), "Azshara", "searching: not shown")
	T.eq(held, 0)
	rows = ns.Logic.Rows(M, S("", "ready"), {}, here)
	T.ok(rows[1].zone ~= "Moonglade", "Ready: not shown")
	rows, _, held = ns.Logic.Rows(M, S("azsh"), {}, { names = { "Un'Goro Crater" } })
	T.eq(heads(rows), "Azshara", "your zone with no match drops out like any zone")
	T.eq(held, 0)
end)

T.test("in the window: your zone held at the top, its name gold, 'You are here'; the rest scrolls under it", function()
	local ns = open(UNGORO)
	local F, C, K = ns.F, ns.C, ns.ListKit
	T.ok(F.listHeld and F.listHeld:IsShown(), "the panel shows")
	local head = F.listHeld.rows[1]
	T.eq(head.data.zone, "The Shaper's Terrace")
	T.ok(head.hereNote:IsShown(), "You are here")
	T.eq(head.hereNote:GetText(), "You are here")
	local note, arrow, count, rule = T.box(ns, head.hereNote, head), T.box(ns, head.hereArrow, head),
		T.box(ns, head.count, head), T.box(ns, head.rule, head)
	T.near(count.x - (note.x + note.w), ns.Layout.here.count, 0.01, "just before the count")
	T.ok(arrow.x + arrow.w < note.x, "its arrow before it")
	T.near(arrow.x - (rule.x + rule.w), ns.Layout.zone.line.gap, 0.01, "and the line ends before that")
	local r, g, b = head.name:GetTextColor()
	T.near(r, C.hereName[1], 0.01)
	T.near(b, C.hereName[3], 0.01)
	local L, H = ns.Layout, ns.Layout.here
	-- its two headings, the second with room over it, and its quests
	local h = L.listPad.top + 2 * L.zone.h + L.zone.above + (K.held - 2) * L.row.h
	T.near(K.heldH, h + H.padB + H.line + H.padA, 1e-9, "its rows, then room above and below its line")
	local p = T.box(ns, F.listHeld, F.list)
	T.near(p.y, 0, 0.01, "flush with the list's top (the user: \"It should be flush\")")
	T.near(p.w, L.list.w, 0.01, "and its right")
	local wash = T.box(ns, F.listHeld.look.wash, F.list)
	T.near(wash.y, 0, 0.01, "the wash from the list's very top")
	T.near(wash.x + wash.w, L.list.w, 0.01, "to its right edge")
	local line = T.box(ns, F.listHeld.look.line[2], F.list)
	local last = T.box(ns, F.listHeld.rows[K.held], F.list)
	T.near(line.y - (last.y + last.h), H.padB, 0.01, "padded above the line")
	T.near(p.h - (line.y + line.h), H.padA, 0.01, "and below it")
	T.eq(F.rows[1].data, K.scroll[1], "the pool draws from after the panel")
	T.ok(not F.rows[1].data.here, "no row of yours in the scrolled part")
	local top = T.box(ns, F.rows[1], F.listArea).y
	T.near(top, K.heldH, 0.01, "the first scrolled row starts under the panel")
	F.listHeld.rows[1]:Click()
	T.ok(ns.cdb.closed["The Shaper's Terrace"], "its heading folds like any zone")
	T.eq(K.held, 2 + #ns.M.byZone["Un'Goro Crater"], "folded: its heading alone, then Un'Goro's block")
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
	T.ok(ns.F.hereFlow.wash:IsShown(), "its wash with it")
	-- alone in the list, the block still has the room its line needs
	local rows = {}
	for i = 1, n do
		rows[i] = ns.rows[i]
	end
	K.Hold(rows, n)
	T.near(K.foot, K.blockH + L.here.padB + L.here.line + L.here.padA, 1e-9, "the list ends after its line")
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
	T.near(at(head.hereNote).x + at(head.hereNote).w, L.row.wScroll - L.zone.padR, 0.01, "at the row's end")
	T.eq(under.data.text, "No quests here")
	T.near(T.box(ns, under.none, under).x, L.zone.x, 0.01, "from where the names start")
	WOW.place = UNGORO
	WOW.Fire("ZONE_CHANGED_NEW_AREA")
	T.eq(head.data.zone, "The Shaper's Terrace", "the same row")
	T.near(at(head.count).x - (at(head.hereNote).x + at(head.hereNote).w), L.here.count, 0.01, "before the count")
	T.near(at(head.hereArrow).x - (at(head.rule).x + at(head.rule).w), L.zone.line.gap, 0.01, "the line up to it")
	-- the same row with a heading that isn't yours
	local r = {}
	for k, v in pairs(head.data) do
		r[k] = v
	end
	r.here = nil
	ns.ListKit.FillHere(head, r)
	T.eq(head.hereNote:IsShown(), false)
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
	T.ok(not ns.F.rows[1].hereNote or not ns.F.rows[1].hereNote:IsShown(), "no mark left on a reused row")
	r:Click()
	T.eq(ns.rows[1].zone, "The Shaper's Terrace")
end)

T.test("stickied at top, off: no panel; your zone is the list's first block, its wash and line scroll with it", function()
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
	local lk = F.hereFlow
	T.ok(lk and lk.wash:IsShown() and lk.line[1]:IsShown(), "its gold wash and line")
	local wash = T.box(ns, lk.wash, F.list)
	T.near(wash.y, 0, 0.01, "the wash flush with the list's top")
	T.near(wash.x + wash.w, L.list.w, 0.01, "and its right")
	local line = T.box(ns, lk.line[1], F.list)
	local last, after = T.box(ns, F.rows[n], F.list), T.box(ns, F.rows[n + 1], F.list)
	T.near(line.y - (last.y + last.h), H.padB, 0.01, "padded above the line")
	T.near(after.y - (line.y + line.h), H.padA, 0.01, "and below it: the next zone that much lower")
	ns.S.listPos = K.tops[n + 1] -- scrolled one block down: it goes like any zone
	ns.DrawRows()
	T.near(T.box(ns, lk.wash, F.list).y, -K.tops[n + 1], 0.01, "the wash scrolls with it")
	for _, row in ipairs(F.rows) do
		if row:IsShown() and T.box(ns, row, F.listArea).y >= 0 then
			T.ok(not row.data.here, "scrolled out of sight: " .. tostring(row.data.zone or row.data.q and row.data.q.title))
		end
	end
	r:Click()
	T.eq(ns.ZoneHold(), true)
	T.ok(F.listHeld:IsShown(), "held again")
	T.ok(F.listHeld.look.line[1]:IsShown(), "the line under the panel")
	T.ok(not lk.wash:IsShown(), "the scrolling look gone")
	local s = T.Setting(ns, "Show my current zone first")
	s:Click()
	T.ok(T.SettingRow(ns, "Stickied at top").spec.gate() == false, "greyed while your zone isn't first")
end)

T.test("the header's switch: the map's arrow between Ready and the fold button; a click turns your zone first off and on",
	function()
	local ns = open(UNGORO)
	local F = ns.F
	local b = F.hereSwitch
	T.ok(b and b:IsShown(), "shown")
	local sw, rd, fold = T.box(ns, b), T.box(ns, F.ready), T.box(ns, F.fold)
	T.near(sw.x - (rd.x + rd.w), ns.Layout.here.switchGap, 0.01, "right of the Ready tab")
	T.near(fold.x - (sw.x + sw.w), ns.Layout.listHead.foldGap, 0.01, "left of the fold button")
	T.ok(b.fill:IsShown(), "lit while on")
	b:Click()
	T.eq(ns.ZoneFirst(), false)
	T.ok(not b.fill:IsShown(), "dim while off")
	T.eq(ns.rows[1].zone, ns.M.zones[1], "the log's order at once")
	b:Click()
	T.eq(ns.ZoneFirst(), true)
	T.eq(ns.rows[1].zone, "The Shaper's Terrace")
end)
