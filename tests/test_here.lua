-- here (round 41, the user's picks 21 Dec 2026; docs/decisions/zone-first.md): the zone the player stands
-- in, as the game names it (never the docked map's), goes first, town before zone, held as a panel at the list's top
-- while the rest scrolls under it; a place with nothing to list says so, on Ready too (the user, 23 Dec: "an empty
-- state"); a search drops it like any zone; the list moves at once on a zone change while the window shows; the settings start off (21 Dec), off gives the log's own order.
-- Round 47 (22 Dec): its block lies on a raised card, held or scrolling; the numbers are the approved picture's. Round 53
-- (23 Dec, the user's pick "5b"): the card is the game's smooth stone with a soft shadow and one thin light round its edge.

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
	db = db or { zoneFirst = true }
	db.sortGroups = "game" -- the log's order, once your zone isn't first
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	return ns
end

-- A round's or a texture's colour at its top and its foot (SetGradient: from the foot up).
local function ends(t)
	local g = t._calls.SetGradient
	return g[3], g[2]
end

-- The card: whole, of the Collections window's stone, lighter to its foot; the light round its edge thin, and no other line.
local function checkCard(ns, card)
	local L, Logic = ns.Layout, ns.Logic
	local H, tile, tones = L.here.card, L.tex.tile.coll, ns.SurfaceArt.Tones()
	local top, low = Logic.CardTint(tile, tones, H.lit[1]), Logic.CardTint(tile, tones, H.lit[2])
	local a, b = ends(card.stone[1])
	T.ok(tostring(card.stone[1]:GetTexture()):find(tile.file, 1, true), "the smooth stone")
	for i, k in ipairs({ "r", "g", "b" }) do
		T.near(a[k], top[i], 1e-6, "its colour at the top")
		T.near(b[k], low[i], 1e-6, "and at the foot")
		T.ok(b[k] > a[k], "lighter to its foot")
		T.near(select(2, ends(card.base[8]))[k], low[i] * tile.mean, 1e-6, "its round corners as light")
	end
	T.eq(a.a + b.a, 2, "nothing of the list through it")
	local x, y = ends(card.rim[2]), select(2, ends(card.rim[8]))
	T.near(x.a, H.rim[1], 0.02, "a thin light at its top")
	T.near(y.a, H.rim[2], 0.02, "fainter at its foot")
	T.eq(card.rim[2]._calls.SetBlendMode[1], "ADD", "it lights what it lies on")
	T.ok(card.rim[2]:GetParent():GetFrameLevel() > card.on:GetFrameLevel() + 1, "over the rows' maps")
	T.ok(ends(card.shade[8]).a == 1 and ends(card.shade[8]).r == 0, "its shadow black")
end

-- The card's own box in the list's pane: its stone's, from corner to corner.
local function cardBox(ns, on)
	local a, z = T.box(ns, on.card.base[1], ns.F.list), T.box(ns, on.card.base[9], ns.F.list)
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
-- your zone keeps its place in the log's order
T.catches("[n] and not pins[n] ", "[n] and not pins[n] and false ")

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
-- on Ready, a zone with nothing ready has no card
T.catches('and search == "" and ', 'and search == "" and not ready and ')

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
-- the card says no quests where some are in progress
T.catches("return n > 0 and format", "return false and format")

T.test("in the window, on Ready with nothing ready here: the card held, its line whole; the pin takes it away",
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
	ns.KeepSettings({ zoneFirst = false })
	T.ok(not F.listHeld:IsShown(), "the pin off: no card")
	for _, row in ipairs(F.rows) do
		T.ok(not (row:IsShown() and row.none:IsShown()), "and no line")
	end
end)

T.test("in the window: your zone held at the top, its name gold, 'You are here'; the rest scrolls under it", function()
	local ns = open(UNGORO, { zoneFirst = true, texHeads = "carve" }) -- (no maps here: a Simple one else)
	local F, C, K = ns.F, ns.C, ns.ListKit
	T.ok(F.listHeld and F.listHeld:IsShown(), "the panel shows")
	local head = F.listHeld.rows[1]
	T.eq(head.data.zone, "The Shaper's Terrace")
	local tag = head.hereTag
	T.ok(tag:IsShown(), "You are here")
	T.eq(tag.note:GetText(), "You are here")
	T.eq(tag.pin:GetAtlas(), "Waypoint-MapPin-Tracked", "with the game's own map pin")
	local at, note, pin, count = T.box(ns, tag, head), T.box(ns, tag.note, head), T.box(ns, tag.pin, head), T.box(ns, head.count, head)
	T.near(count.x - (at.x + at.w), ns.Layout.here.count, 0.01, "just before the count")
	T.ok(at.x < pin.x + pin.w / 2 and pin.x + pin.w / 2 < note.x, "the pin, then the words")
	local tag0, well = ns.Layout.here.tag, tag.well.fill
	T.near(pin.x + pin.w / 2 - tag0.pin / 2, at.x + tag0.padL, 0.01, "clear of the well's side")
	T.near(note.x + note.w, at.x + at.w - tag0.padR, 0.01, "and of its other")
	local l, t = WOW.AbsRect(tag)
	local _, _, r, foot = WOW.AbsRect(tag)
	local wl, wt = WOW.AbsRect(well[1])
	local _, _, wr, wf = WOW.AbsRect(well[9])
	local out = ns.U(tag0.round / 4) -- (its art's clear edge)
	T.ok(math.abs(l - wl - out) + math.abs(wt - t - out) + math.abs(wr - r - out) + math.abs(foot - wf - out) < 0.04, "in a small dark well")
	T.ok(tag.well.fill[1]:IsVisible() and tag.well.edge[1]:IsVisible() and tag.well.lip:IsVisible(), "pressed in: dark, edged, lit at its foot")
	-- the user, 23 Dec 2026: "ensure that this entire row is correctly vertically aligned"
	local up, fold = ns.Layout.here.up, T.box(ns, head.fold, head)
	local function mid(b)
		return b.y + b.h / 2
	end
	local half = ns.Layout.zone.h / 2
	T.near(mid(at), half - up, 0.01, "the tag half-way between the card's light and the heading's line")
	T.near(mid(pin), mid(at), 0.01, "its pin")
	T.near(mid(fold), mid(at), 0.01, "the arrow")
	T.near(mid(note), mid(count), 0.01, "its words level with the count")
	T.near(select(2, tag.note:GetFont()), select(2, head.count:GetFont()), 0.01, "and its size")
	T.near(at.h * 1.8 % 2, 1, 1e-6, "an odd number of pixels high, so its edges are whole ones there")
	local r, g, b = head.name:GetTextColor()
	T.near(r, C.hereName[1], 0.01)
	T.near(b, C.hereName[3], 0.01)
	local L, H = ns.Layout, ns.Layout.here
	-- its two headings, the second with room over it, both with room under them, and its quests
	local h = 2 * (L.zone.h + L.zone.below) + L.zone.after + (K.held - 2) * L.row.h
	checkCard(ns, F.listHeld.card)
	local card, px = cardBox(ns, F.listHeld), ns.Px
	T.near(card.x, px(10), 0.01, "the card 10 px clear of the list's side")
	T.near(card.y, px(10), 0.01, "and top")
	T.near(card.x + card.w, L.list.w - px(10), 0.01, "and its other side")
	T.near(card.h, H.padT + h + H.padB, 0.01, "down to its last row and the room under it")
	local first, last = T.box(ns, head, F.list), T.box(ns, F.listHeld.rows[K.held], F.list)
	T.near(first.y - L.headMap.over, card.y, 0.01, "its first heading's map up to the card's own top edge")
	local quest = T.box(ns, F.listHeld.rows[2], F.list)
	T.near(quest.y - (first.y + first.h) - L.headMap.over, px(16), 0.01, "16 px bare between the heading's map and its first quest's light")
	T.near(card.y + card.h - (last.y + last.h), px(17), 0.01, "and 17 from its last quest's to the card's foot")
	local p = T.box(ns, F.listHeld, F.list)
	T.near(p.y + p.h, card.y + card.h, 0.01, "nothing between the card's foot and the rows that go up behind it")
	local dark = T.box(ns, F.listHeld.card.shade[9], F.list)
	T.near(dark.y + dark.h - (card.y + card.h), H.card.shade.out + H.card.shade.drop, 0.01, "the card's own shadow on them")
	local sel = T.box(ns, head.hover, F.list)
	T.near(sel.x, card.x, 0.01, "a row's light from the card's side")
	T.near(sel.x + sel.w, card.x + card.w, 0.01, "to the other")
	T.eq(F.rows[1].data, K.scroll[1], "the pool draws from after the panel")
	T.ok(not F.rows[1].data.here, "no row of yours in the scrolled part")
	local top = T.box(ns, F.rows[1], F.listArea).y
	T.near(top, K.heldH + H.below, 0.01, "the first scrolled row under the panel")
	T.near(top - K.heldH - L.headMap.over, card.x, 0.01, "its map as far from the card as the card from the list's sides")
	T.ok(H.card.shade.out + H.card.shade.drop <= H.below + 0.01, "the card's shadow ends there")
	T.near(T.box(ns, F.rows[1].hover, F.list).x, 0, 0.01, "its light edge to edge, as every row's")
	T.ok(F.listHeld:GetFrameLevel() > F.listFadeTop:GetFrameLevel(), "the card's shadow over the fade")
	F.listHeld.rows[1]:Click()
	T.ok(ns.cdb.closed["The Shaper's Terrace"], "its heading folds like any zone")
	T.eq(K.held, 2 + #ns.M.byZone["Un'Goro Crater"], "folded: its heading alone, then Un'Goro's block")
	F.listHeld.rows[2]:Click()
	card, last = cardBox(ns, F.listHeld), T.box(ns, F.listHeld.rows[2], F.list)
	T.near(card.y + card.h - (last.y + last.h), L.headMap.over, 0.01, "both folded: the last one's map down to the card's foot")
end)
-- You are here nearer the line under it than the edge over it
T.catches("-U(L.here.count), up", "-U(L.here.count), 0")
-- a folded zone's name off its card's middle
T.catches('(rows[held].kind == "zone" and H.padT or H.padB)', "H.padB")
-- a row's light runs out past the card's sides
T.catches("\t\tK.FitLights(row, mine)\n", "")
-- more room under your card than at its sides
T.catches("below = px(10 + 3)", "below = px(22)")

-- The user, 23 Dec 2026: "equal spacing", and the bar "kind of goes up": it started at the card's foot, a pixel from its corner.
T.test("the scroll bar: midway from the tick boxes to the frame, its track one gap clear of the card and of the list's foot", function()
	local ns = open(UNGORO)
	local F, K, L = ns.F, ns.ListKit, ns.Layout
	local gap = L.here.card.pad
	local function bar(pos)
		ns.S.listPos = pos
		ns.DrawRows()
		T.ok(F.listThumb:IsShown(), "the list scrolls")
		return T.box(ns, F.listThumb, F.list)
	end
	local card, b = cardBox(ns, F.listHeld), bar(0)
	-- the frame's dark line lies 1.4 px past the list's side, measured in game
	local tick = T.box(ns, F.rows[2].box, F.list)
	T.near(b.x + b.w / 2, (tick.x + tick.w - L.quest.box.hit + L.list.w + ns.Px(1.4)) / 2, ns.Px(1), "as far from the one as from the other")
	T.near(b.y - (card.y + card.h), gap, 0.01, "at the top: a gap under the card")
	T.near(b.y, T.box(ns, F.rows[1], F.list).y - L.headMap.over, 0.01, "level with the first zone's map")
	b = bar(1e6)
	T.near(L.list.h - (b.y + b.h), gap, 0.01, "at the end: a gap over the list's foot")
	ns.KeepSettings({ zoneFirst = false })
	T.near(bar(0).y, gap, 0.01, "no card held: a gap under the list's top")
	b = bar(1e6)
	T.near(L.list.h - (b.y + b.h), gap, 0.01, "and the same at the end")
end)
-- the bar starts at your card's corner
T.catches("heldH > 0 and K.heldH ", "heldH > 0 and K.heldH - gap ")

-- "Warm brown stone": only where the stone keeps its own colour; in another look the card is that look's, its drawing too.
T.test("the card and its drawing take the look's colours; a dim quest's name is a little brighter on it, never past full", function()
	local ns = open(UNGORO)
	local F, Logic, L = ns.F, ns.Logic, ns.Layout
	local tile = L.tex.tile.coll
	local own, other = { own = true, ground = { 0.1, 0.1, 0.1 } }, { ground = { 0.1, 0.05, 0.2 } }
	local plain, warm = Logic.TileTint(tile, own, 0.5), Logic.CardTint(tile, own, 0.5)
	T.ok(warm[1] > plain[1] and warm[3] < plain[3], "warmer than the stone")
	T.same(Logic.CardTint(tile, other, 0.5), Logic.TileTint(tile, other, 0.5), "another look's stone as it is")
	local ink = Logic.CardInk(other)
	T.ok(ink[3] == 1 and ink[1] < ink[3] and ink[2] < ink[1], "its drawing in its own colour")
	ink = Logic.CardInk(own)
	T.ok(ink[1] == 1 and ink[2] < ink[1] and ink[3] < ink[2], "else in brown")
	local was = ends(F.listHeld.card.stone[1]).b
	ns.SetLook("midnight")
	WOW.Advance(1)
	T.ok(not ns.SurfaceArt.Tones().own and ends(F.listHeld.card.stone[1]).b ~= was, "another look: at once")
	checkCard(ns, F.listHeld.card)
	-- the names
	local row = F.listHeld.rows[2]
	local q = row.data.q
	local r, g, b = ns.QuestTitleRGB(q)
	local k = math.max(1, math.min(ns.C.hereBright, 1 / math.max(r, g, b)))
	local function now()
		return select(2, row.title:GetTextColor())
	end
	T.near(now(), g * k, 0.005, "as bright as it may be")
	local dim = { 0.2, 0.6, 0.2 }
	for _, kind in ipairs(Logic.QUEST_KINDS) do
		ns.C.kinds[kind.key] = { dim, dim }
	end
	ns.ListKit.TitleRGB(row, q)
	T.near(now(), 0.6 * ns.C.hereBright, 0.005, "a dim one brighter")
	ns.ListKit.TitleRGB(row, q, 1)
	T.near(now(), 0.6 * ns.C.lightBright, 0.005, "under the pointer as any")
	for _, other in ipairs(F.rows) do
		if other:IsShown() and other.data.kind == "quest" then
			ns.ListKit.TitleRGB(other, other.data.q)
			T.near(select(2, other.title:GetTextColor()), 0.6 * ns.C.hereBright, 0.005, "on an opened zone's drawing too (openzone)")
		end
	end
end)
-- the heading's map over the card's light
T.catches("\ttop.raise = 2 ", "\ttop.raise = 0 ")
-- the card keeps the last look's colours
T.catches("\tns.Paint(function()\n\t\tcolour(c)\n\tend)\n", "")
-- a dim quest's name as dim on the card
T.catches("k = row.mine and k or 1", "k = 1")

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
	local ns = T.Load({ db = { zoneFirst = true }, cdb = { selected = 6184 } })
	ns.Show()
	local L, K = ns.Layout, ns.ListKit
	local M = L.headMap
	local r = { kind = "zone", zone = "Un'Goro Crater", open = false, count = 2, here = true }
	local row = K.MakeRow(ns.F.list)
	row:SetPoint("TOPLEFT", ns.F.list, "TOPLEFT", 0, -50)
	local function fill(cap, foot, other)
		r = { kind = "zone", zone = r.zone, open = false, count = 2, here = not other, cap = cap, foot = foot }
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
	local lines, masks = fill(nil, nil, true)
	T.ok(lines.top and lines.foot, "any other zone: a line over it and one under it")
	lines, masks = fill(nil, nil)
	T.ok(not lines.top and lines.foot, "yours: one line, under it")
	T.eq(next(masks), nil, "nothing cut")
	lines, masks = fill(true, true)
	T.ok(not lines.top and not lines.foot, "alone in its card: the card's own edge, no line")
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
-- a folded card's map square at its foot
T.catches(', rows[held].foot = true, rows[held].kind == "zone" or nil', " = true")
-- a line at the card's top
T.catches("{ mine and -1 or 0, m", "{ 0, m")
-- the map pokes out of the card's round corners
T.catches("\tcutCorners(m, w)\n", "")

T.test("crossing into another zone with the window open: the list moves at once; shut, at the next opening", function()
	local ns = open(UNGORO)
	T.eq(ns.F.listHeld.rows[1].data.zone, "The Shaper's Terrace")
	WOW.place = { real = "Azshara" }
	WOW.Say("ZONE_CHANGED_NEW_AREA")
	T.eq(ns.F.listHeld.rows[1].data.zone, "Azshara", "drawn again")
	ns.Hide()
	WOW.place = { real = "Felwood" }
	WOW.Say("ZONE_CHANGED_NEW_AREA")
	ns.Show()
	T.eq(ns.F.listHeld.rows[1].data.zone, "Felwood", "the next opening")
end)
-- a zone change with the window open leaves the list as it was
T.catches('ns.ListElsewhere() and "reveal" or nil', "nil")

-- The zone's name follows the ground inside an instance (docs/agents/quirks/quests.md, 1 Jan 2027).
T.test("inside a dungeon it is your zone in every part, whatever its ground is called; out again, it is not", function()
	local ns = open({ real = "Un'Goro Crater" })
	local function at(place, instance, event)
		WOW.place, WOW.instance = place, instance
		WOW.Say(event or "ZONE_CHANGED_INDOORS")
		return ns.rows[1].here and ns.rows[1].zone or "no card"
	end
	local terrace = { name = "The Shaper's Terrace", id = 3001 }
	T.eq(at({}, terrace, "PLAYER_ENTERING_WORLD"), terrace.name, "ground with no name at all")
	T.eq(at({ real = "Excavation Site - Bael Modan" }, terrace), terrace.name, "ground of another place")
	T.eq(at({ sub = "Azshara", real = "Felwood" }, terrace), terrace.name, "before any other heading")
	T.eq(at({ real = "Un'Goro Crater" }, terrace), terrace.name, "before the zone round it")
	T.eq(heads(ns.rows):match("^[^,]*,[^,]*"), "The Shaper's Terrace*,Un'Goro Crater*", "which comes next")
	T.eq(at({ real = "Un'Goro Crater" }, nil, "PLAYER_ENTERING_WORLD"), "Un'Goro Crater", "out again")
	T.ok(not heads(ns.rows):find("Terrace*", 1, true), "the dungeon like any other zone")
end)
-- the ground's own name goes before the dungeon's
T.catches("{ instance(), GetSubZoneText(), GetRealZoneText(), ", "{ GetSubZoneText(), GetRealZoneText(), instance(), ")

T.test("a dungeon the quest log spells otherwise goes by the log's name, in any language", function()
	local ns = open({ real = "Azshara" })
	WOW.areaNames = WOW.areaNames or {}
	for _, c in ipairs({ { "The Deadmines", "Deadmines" }, { "Die Todesminen", "Todesminen" } }) do
		WOW.areaNames[1581] = c[1]
		WOW.place, WOW.instance = { real = "Azshara" }, { name = c[2], id = 36 }
		WOW.Say("PLAYER_ENTERING_WORLD")
		local zones = { "Azshara", c[1] }
		T.eq(ns.Logic.HereOrder(zones, ns.HereNames())[1], c[1], c[2])
		T.eq(ns.Here().empty, c[1], "its card, with no quests for it")
	end
end)
-- the instance's own name alone
T.catches("[36] = 1581, ", "")

T.test("no quests for the dungeon: its name on the card, not the ground's; the zone round it when that has some", function()
	local ns = open({ real = "Excavation Site - Bael Modan" })
	WOW.instance = { name = "Gnomeregan", id = 90 }
	WOW.Say("PLAYER_ENTERING_WORLD")
	local rows = ns.F.listHeld.rows
	T.eq(rows[1].data.zone, "Gnomeregan")
	T.eq(rows[2].none:GetText(), "No quests here right now")
	WOW.place = { real = "Azshara" }
	WOW.Say("ZONE_CHANGED")
	T.eq(rows[1].data.zone, "Azshara", "the zone round it")
	-- what the game keeps secret is never read, and out in the world its name is the continent's
	local secret = issecretvalue
	issecretvalue = function(v)
		return v == "Gnomeregan"
	end
	WOW.Say("ZONE_CHANGED")
	T.eq(ns.Here().empty, "Azshara", "a secret name")
	issecretvalue = secret
	WOW.instance = { name = "Kalimdor", kind = "none", id = 1 }
	WOW.Say("ZONE_CHANGED")
	T.eq(ns.Here().empty, "Azshara", "no instance")
end)
-- the ground's name on the card
T.catches('local empty = names[1] ~= "" and names[1] or ', "local empty = ")
-- the continent taken for a dungeon
T.catches(' or kind == "none" then', " then")

-- (Before 24 Dec 2026 the first zone line crossed after each opening drew the list again and brought the picked quest back in view.)
T.test("a line crossed that changes nothing in the list leaves it as it is scrolled, the setting on or off", function()
	for _, on in ipairs({ true, false }) do
		local ns = open(UNGORO, { zoneFirst = on })
		ns.S.listPos = 200
		ns.DrawRows()
		local at, drawn, draw = ns.S.listPos, 0, ns.RenderList
		ns.RenderList = function(...)
			drawn = drawn + 1
			return draw(...)
		end
		T.ok(at > 0, "fixture: scrolled")
		WOW.Say("ZONE_CHANGED")
		WOW.place = on and WOW.place or { real = "Azshara" }
		WOW.Say("ZONE_CHANGED_NEW_AREA")
		T.eq(ns.S.listPos, at, "where it was")
		T.eq(drawn, 0, "nor is it drawn")
	end
end)
-- what the list was drawn for isn't noted
T.catches("\tK.NoteHere() -- ListHere.lua\n", "")

T.test("too tall to hold: your zone goes first and scrolls with the rest", function()
	local ns = open({ real = "Burning Steppes" })
	local K, L = ns.ListKit, ns.Layout
	local n = 1 + #ns.M.byZone["Burning Steppes"]
	T.eq(K.held, n, "held")
	local share = L.here.share
	L.here.share = K.heldH / L.ls.h * (1 + 1e-9) -- just fits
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
	local F, H, fl = ns.F, L.here, ns.F.hereFlow
	local card, px = cardBox(ns, fl), ns.Px
	T.near(card.y, px(10), 0.01, "scrolling: the card 10 px clear of the top")
	T.near(T.box(ns, F.rows[1], F.list).y - card.y, L.headMap.over, 0.01, "its heading's map up to its top line too")
	checkCard(ns, fl.card)
	T.near(card.x, H.card.pad, 0.01, "where the held one lies")
	T.near(card.y + card.h - (K.tops[n] + K.RowH(ns.rows[n])), H.padB, 0.01, "the room under its last quest")
	T.near(K.tops[n + 1] - (card.y + card.h), H.below, 0.01, "and before the next zone")
	-- In game, 23 Dec: level with the area, it hid its own quests (the game draws a clipping frame's rows at the frame's level).
	T.ok(fl:GetFrameLevel() < F.listArea:GetFrameLevel(), "under its rows, drawn at the level of what clips them")
	T.ok(fl.card.rim[1]:GetParent():GetFrameLevel() > F.listArea:GetFrameLevel(), "its light over them")
	ns.S.listPos = K.tops[2] -- a row down: it goes like any zone
	ns.DrawRows()
	T.near(cardBox(ns, fl).y, card.y - ns.Whole(K.tops[2]), 0.01, "the card scrolls with it, by whole pixels as its rows")
	ns.S.listPos = 0
	ns.DrawRows()
	-- alone in the list, its card still shows whole
	local rows = {}
	for i = 1, n do
		rows[i] = ns.rows[i]
	end
	K.Hold(rows, n)
	T.near(K.foot, K.blockH, 1e-9, "the list ends with its card")
	T.near(K.blockH, K.tops[n] + L.row.h + L.here.padB, 1e-9, "the room under its last quest in it")
end)
-- a block too tall for the list held over it
T.catches(" and K.blockH <= L.ls.h * H.share", "")
-- the card between two pixels, its rows on them
T.catches("K.PlaceCard, drawn)", "K.PlaceCard, pos)")
-- no room between a scrolling card and the next zone
T.catches("if i > 1 and i == n + 1 then\n\t\t\ty = y + gap", "if i > 1 and i == n + 1 then\n\t\t\ty = y")
-- your zone's card the list's grey, not warm
T.catches("return Logic.CardTint", "return Logic.TileTint")
-- the scrolling card hides its own quests
T.catches("\tarea.raise = 2\n", "\tarea.raise = 1\n")

T.test("a heading's end, as rows are reused: 'You are here' before the count or in its place", function()
	local ns = open({ real = "Moonglade" }, { zoneFirst = true, texHeads = "carve" })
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
	WOW.Say("ZONE_CHANGED_NEW_AREA")
	T.eq(head.data.zone, "The Shaper's Terrace", "the same row")
	T.near(at(head.count).x - (at(head.hereTag).x + at(head.hereTag).w), L.here.count, 0.01, "before the count")
	-- the same row with a heading that isn't yours
	local r = {}
	for k, v in pairs(head.data) do
		r[k] = v
	end
	r.here = nil
	ns.ListKit.FillHere(head, r)
	T.eq(head.hereTag:IsShown(), false)
	T.near(at(head.fold).y + at(head.fold).h / 2, L.zone.h / 2, 0.01, "its arrow in the row's own middle again")
	T.near(at(head.hover).x, 0, 0.01, "its light edge to edge again")
end)
-- You are here over the count's place
T.catches('r.count and "count" or "end"', '"end"')

T.test("off by default; on, your zone first and held at the top; one turned off by hand kept; it never scrolls away", function()
	local fresh = open(UNGORO, {})
	T.eq(fresh.Setting("zoneFirst"), false)
	T.eq(fresh.rows[1].zone, fresh.M.zones[1], "a fresh install: the log's order")
	T.ok(not fresh.F.listHeld or not fresh.F.listHeld:IsShown(), "no panel")
	fresh = open(UNGORO, { zoneFirst = true })
	T.eq(fresh.rows[1].zone, "The Shaper's Terrace", "switched on: your zone first")
	T.ok(fresh.F.listHeld:IsShown(), "and held")
	local own = open(UNGORO, { zoneFirst = false })
	T.ok(not own.Setting("zoneFirst"), "turned off by hand: kept")
	T.eq(own.rows[1].zone, own.M.zones[1], "the log's order")
	-- "At the top", which scrolled with the list, went with the setting (the user, 24 Dec 2026: the pin beside the search does it)
	local ns = open(UNGORO, { zoneFirst = true, zoneHold = false })
	T.eq(ns.db.zoneHold, nil, "a saved one is dropped")
	T.ok(ns.Setting("zoneFirst") and ns.F.listHeld:IsShown(), "pinned")
	ns.F.cog:Click()
	for _, name in ipairs({ "Current zone", "Sort quests", "Ready quests first" }) do
		T.eq(T.SettingRow(ns, name), nil, name .. ": the list's own buttons do it")
	end
end)

T.test("the header's button: the map pin between Ready and the sort button; a click turns your zone first off and on",
	function()
	local ns = open(UNGORO)
	local F = ns.F
	local b = F.hereSwitch
	T.ok(b and b:IsShown(), "shown")
	local sw, rd, sort = T.box(ns, b), T.box(ns, F.ready), T.box(ns, F.sortButton)
	T.near(sw.x - (rd.x + rd.w), ns.Layout.listHead.foldGap, 0.01, "right of Ready")
	T.near(sort.x - (sw.x + sw.w), ns.Layout.listHead.foldGap, 0.01, "left of the sort button (round 54)")
	local function lit(want, msg)
		for _, t in ipairs(b.lights) do
			T.eq(t:IsShown(), want, msg)
		end
		T.eq(b.well.fill[5]:IsShown(), not want, msg .. ": the dark well")
		T.eq(b.pin:GetAtlas(), want and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked", msg .. ": its pin")
	end
	lit(true, "lit while on")
	b:Click()
	T.eq(ns.Setting("zoneFirst"), false)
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
	T.eq(ns.Setting("zoneFirst"), true)
	T.eq(ns.rows[1].zone, "The Shaper's Terrace")
end)

T.test("your zone's highlight switched: its name's colour alone; nothing is painted anew", function()
	local ns = open({ real = "Winterspring" })
	local C, painted, paint = ns.C, 0, ns.PaintAll
	ns.PaintAll = function()
		painted = painted + 1
		paint()
	end
	local function seen(what, c)
		T.near((select(3, ns.F.listHeld.rows[1].name:GetTextColor())), c[3], 0.005, what)
	end
	seen("highlighted", C.hereName)
	ns.KeepSettings({ zoneHigh = false })
	seen("as any other's", C.zone)
	ns.KeepSettings({ zoneHigh = true })
	seen("highlighted again", C.hereName)
	T.eq(painted, 0, "nothing painted")
end)
-- the switch waits for the next change of the heading
T.catches('r.here and (ns.Setting("zoneHigh") and "high" or true) or false', "r.here or false")
