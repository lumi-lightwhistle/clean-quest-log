-- list (rules): search, qShut, All in both modes, counts, empty and no-match rows, closed zones per character.
local function model()
	T.MockLog()
	local ns = T.Load()
	return ns, ns.Snapshot.Build()
end

local function S(q)
	q = q or ""
	return { q = q:lower(), qRaw = q, qShut = {} }
end

local function zones(rows)
	local out = {}
	for _, r in ipairs(rows) do
		if r.kind == "zone" then
			out[#out + 1] = r.zone .. (r.open and "+" or "-") .. r.count
		end
	end
	return table.concat(out, ",")
end

T.test("every zone with its count; closed zones per character", function()
	local ns, M = model()
	local closed = { Azshara = true }
	local rows, allOn = ns.Logic.Rows(M, S(), closed)
	T.eq(allOn, false)
	local n = 0
	for _, r in ipairs(rows) do
		if r.kind == "zone" then
			n = n + 1
		end
		if r.kind == "quest" then
			T.ok(r.q.zone ~= "Azshara", "no rows under a closed zone")
		end
	end
	T.eq(n, 19)
	T.ok(zones(rows):find("Azshara%-3"), zones(rows))
	rows, allOn = ns.Logic.Rows(M, S(), {})
	T.eq(allOn, true)
	T.eq(#rows, 19 + 37)
end)

T.test("search: title or zone, case-insensitive; zones with a match open; qShut lasts for the search", function()
	local ns, M = model()
	local closed = { Azshara = true }
	local s = S("AZSH")
	local rows = ns.Logic.Rows(M, s, closed)
	T.eq(zones(rows), "Azshara+3", "a zone name match, opened despite being closed")
	s = S("beast")
	rows = ns.Logic.Rows(M, s, closed)
	T.eq(zones(rows), "Azshara+1")
	ns.Logic.ToggleZone(s, closed, "Azshara")
	rows = ns.Logic.Rows(M, s, closed)
	T.eq(zones(rows), "Azshara-1", "shut for this search")
	T.eq(closed.Azshara, true, "the player's own state untouched")
	rows = ns.Logic.Rows(M, S(""), closed)
	T.ok(zones(rows):find("Azshara%-3"), "own state back when cleared")
end)
-- a search ignores zones shut for it
T.catches("\t\t\t\ton = not S.qShut[z]", "\t\t\t\ton = not closed[z]")

T.test("All, outside and during a search", function()
	local ns, M = model()
	local closed = {}
	local rows = ns.Logic.Rows(M, S(), closed)
	ns.Logic.ToggleAll(M, S(), closed, rows, false)
	for _, z in ipairs(M.zones) do
		T.eq(closed[z], true, "all shut")
	end
	closed.Azshara = nil
	ns.Logic.ToggleAll(M, S(), closed, rows, true)
	for _, z in ipairs(M.zones) do
		T.eq(closed[z], nil, "all open")
	end
	local s = S("a")
	rows = ns.Logic.Rows(M, s, closed)
	ns.Logic.ToggleAll(M, s, closed, rows, false)
	local _, allOn = ns.Logic.Rows(M, s, closed)
	T.eq(allOn, false)
	T.ok(next(s.qShut), "shut for the search")
	ns.Logic.ToggleAll(M, s, closed, rows, true)
	T.eq(next(s.qShut), nil, "reopened")
	T.eq(next(closed), nil, "the player's own state untouched")
end)

-- The fold button and the menu say which way (24 Dec 2026: the rule chose from the whole log, they went by what shows, and the menu
-- ran it a second time to put it right, which undid it where your card's heading isn't one of the log's).
T.test("Collapse all and Expand all: every heading shown, your card's with no quests too; each button does what it says", function()
	T.MockLog()
	T.FakeQuestie()
	WOW.place = { real = "Moonglade" } -- (no quest of the log's)
	local ns = T.Load({ db = { zoneFirst = true } })
	local F, closed, menu = ns.F, ns.cdb.closed, nil
	ns.Show()
	MenuUtil = { CreateContextMenu = function(owner, fill)
		menu = {}
		local root = { CreateTitle = function() end, CreateDivider = function() end, CreateButton = function(_, text, fn)
			menu[text] = fn
			return { SetEnabled = function(_, on)
				menu[text] = on and fn or nil
			end }
		end }
		fill(owner, root)
		return root
	end }
	local function all(text)
		ns.OpenRowMenu(F.rows[1], ns.rows[1])
		menu[text]()
	end
	local function headings()
		local open, shut = 0, 0
		for _, r in ipairs(ns.rows) do
			if r.kind == "zone" then
				open, shut = open + (r.open and 1 or 0), shut + (r.open and 0 or 1)
			end
		end
		return open .. " open " .. shut .. " shut"
	end
	local n = #ns.M.zones
	T.eq(ns.rows[1].zone .. " " .. headings(), "Moonglade " .. n + 1 .. " open 0 shut")
	all("Collapse all")
	T.eq(headings(), "0 open " .. n + 1 .. " shut", "your card's with them")
	T.eq(menu["Collapse all"] ~= nil and F.fold.allOn, false)
	all("Expand all")
	T.eq(headings(), n + 1 .. " open 0 shut")
	T.ok(F.fold.allOn, "a minus")
	closed.Moonglade = true
	ns.RenderAll()
	T.eq(F.fold.allOn, false, "your card's folded alone: a plus")
	F.fold:Click()
	T.eq(headings(), n + 1 .. " open 0 shut", "opened")
	-- on Ready with a folded zone that has nothing ready: out of sight, it doesn't choose the way
	local unready
	for _, z in ipairs(ns.M.zones) do
		local any
		for _, q in ipairs(ns.M.byZone[z]) do
			any = any or q.ready
		end
		unready = unready or not any and z
	end
	closed[unready] = true
	ns.SetFilter("ready")
	T.ok(F.fold.allOn, "fixture: every heading shown is open")
	F.fold:Click()
	T.eq(headings():match("^%d+ open"), "0 open", "shut at the first click")
end)
-- the way chosen from the whole log, not from what shows
T.catches("open = not Logic.AllOpen(rows)", "open = next(ns.cdb.closed) ~= nil")
-- your card's heading left out
T.catches("\tfor _, r in ipairs(rows) do\n\t\tif r.kind == \"zone\" then\n\t\t\tshut[r.zone] = not open or nil",
	"\tfor _, r in ipairs(rows) do\n\t\tif r.kind == \"zone\" and not r.empty then\n\t\t\tshut[r.zone] = not open or nil")

T.test("the search takes a capital and a small letter as one in the game's other languages too", function()
	local ns = T.Load()
	local L = ns.Logic
	T.eq(L.Small(" Westfall ÄÖÜß ÀÉÎÑÇÞ Œ × ŁódŹ"), " westfall äöüß àéîñçþ œ × ŁódŹ")
	T.eq(L.Lower("АБВГДЕЁЖЗИЙКЛМНОП РСТУФХЦЧШЩЪЫЬЭЮЯ абя"), "абвгдеёжзийклмноп рстуфхцчшщъыьэюя абя")
	T.eq(L.Lower("서부 몰락지대 西部荒野"), "서부 몰락지대 西部荒野", "those without capitals as they are")
	T.ok(L.SearchHit({ title = "Ödes Land", zone = "Ägypten" }, "ägyp") and L.SearchHit({ title = "Ödes Land" }, "ödes"))
	T.MockLog()
	ns = T.Load()
	ns.Show()
	ns.SetSearch("ÉCLAT")
	T.eq(ns.S.q, "éclat", "what is typed as well")
end)
-- the search knows A to Z alone
T.catches(':gsub("[\\195\\197\\208][\\128-\\191]", SMALL))', ")")

T.test("folded headings closer together than spaced out quests still fill the list to its foot", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { listGap = 10, questText = 15 } })
	local L, id = ns.Layout, 0
	local M = { zones = {}, byZone = {}, byId = {}, quests = {}, count = 0, max = 40, readyN = 0, readyXP = 0 }
	for i = 1, 30 do
		M.zones[i], M.byZone["Zone " .. i] = "Zone " .. i, { { id = 9000 + i, title = "One", level = 10, zone = "Zone " .. i, goals = {} } }
		ns.cdb.closed["Zone " .. i], id = true, id + 1
	end
	ns.Show()
	ns.M = M
	ns.Redraw({ list = true })
	local foot = 0
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() then
			foot = math.max(foot, -row.y / L.k + L.zone.h)
		end
	end
	T.ok(foot >= L.ls.h, "down to the list's foot: " .. foot .. " of " .. L.ls.h)
end)
-- the rows counted by a quest's height alone
T.catches("min(L.row.h, L.zone.h + L.zone.above)", "L.row.h")

T.test("empty log and no match", function()
	local ns = T.Load()
	local M = ns.Snapshot.Build()
	local rows, allOn = ns.Logic.Rows(M, S(), {})
	T.eq(#rows, 1)
	T.eq(rows[1].text, "Your quest log is empty")
	T.eq(allOn, false)
	T.MockLog()
	M = ns.Snapshot.Build()
	rows = ns.Logic.Rows(M, S("  Zzz"), {})
	T.eq(rows[1].text, 'No quests match "  Zzz"')
end)

T.test("right column and icons", function()
	local ns = T.Load()
	local L = ns.Logic
	local rt, ready = L.RightText({ ready = true, xp = 4950 })
	T.eq(rt, "", "a ready quest's XP never shows (17 Dec 2026)")
	T.ok(ready, "ready")
	T.eq(L.RightText({ goals = { { have = 3, need = 8 } } }), "", "no objective count")
	T.eq(L.RightText({ tag = "Dungeon" }), "", "dungeon: the letter says it")
	T.eq(L.RightText({ tag = "Raid", elite = true }), "", "raid: the letter says it")
	T.eq(L.RightText({ tag = "PvP" }), "", "PvP iconed")
	T.eq(L.RightText({ tag = "Escort" }), "Escort", "a tag without an icon stays a word")
	T.eq(L.RightText({ elite = true }), "", "no Elite word: the + says it")
	T.eq(L.RightText({ tag = "PvP", elite = true }), "", "PvP iconed, elite or not")
	T.same(L.RowIcons({ tag = "PvP", elite = true }), { "pvp" }, "PvP's icon only: no group icon, no chain")
	T.same(L.RowIcons({ tag = "Dungeon", elite = true }), {}, "no instance icon")
	T.same(L.RowIcons({ elite = true }), {}, "no group icon")
end)

T.test("type letters, as Clean Quest Tracker's T.TypeLetter (tag IDs, then Elite with no tag)", function()
	local L = T.Load().Logic
	T.eq(L.TypeLetter({ tagID = 81 }), "D", "dungeon")
	for _, id in ipairs({ 62, 88, 89 }) do
		T.eq(L.TypeLetter({ tagID = id }), "R", "raid " .. id)
	end
	T.eq(L.TypeLetter({ tagID = 1, elite = true }), "+", "group")
	T.eq(L.TypeLetter({ tagID = 0, elite = true }), "+", "no tag, Elite: a group quest")
	T.eq(L.TypeLetter({ tagID = 0 }), "", "no tag")
	T.eq(L.TypeLetter({ tagID = 41, tag = "PvP", elite = true }), "", "PvP: none, even when elite")
	T.eq(L.TypeLetter({ tagID = 81, tag = "Dungeon", elite = true }), "D", "a tag wins over Elite")
	T.eq(L.TypeLetter({ tag = "Raid" }), "R", "no tagID: the tag word")
	T.eq(L.TypeLetter({ elite = true }), "+")
	T.eq(L.RowTitle({ level = 59, tagID = 81, title = "Into the Depths" }), "[59D] Into the Depths")
	T.eq(L.RowTitle({ level = 59, title = "Plain" }), "[59] Plain")
	T.eq(L.RowTitle({ level = 60, tagID = 0, elite = true, title = "Group" }), "[60+] Group")
	T.eq(L.RowTitle({ level = 58, tagID = 81, title = "Done", ready = true }, "Complete"), "[58D] Done (Complete)",
		"a complete quest: the game's COMPLETE after the name, as CQT")
	T.eq(L.RowTitle({ level = 58, title = "Done", ready = true }), "[58] Done (Complete)", "no string: English")
	local level, name, tag = L.RowTitleParts({ level = 58, tagID = 81, title = "Done", ready = true }, "Complete")
	T.eq(level, "[58D]", "in the row's parts: the level, in its own column (round 44)")
	T.eq(name, "Done")
	T.eq(tag, " (Complete)", "and the tag, drawn whole after the cut name (13 Dec 2026)")
	T.eq(select(3, L.RowTitleParts({ level = 58, title = "Busy" })), "", "no tag until ready")
end)

T.test("title colours, as CQT's: complete green, else the game's difficulty for the quest, else the level's", function()
	local ns = T.Load()
	ns.M = { player = { level = 20 } }
	local function c(q)
		return ("%.3f,%.3f,%.3f"):format(ns.QuestTitleRGB(q))
	end
	T.eq(c({ id = 1, level = 20, ready = true }), "0.102,1.000,0.102", "complete: #1aff1a")
	T.eq(c({ id = 1, level = 20 }), ("%.3f,%.3f,%.3f"):format(ns.QuestRGB(20)), "no content API: the level's")
	local asked
	C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id)
		asked = id
		return 4
	end }
	GetDifficultyColor = function(d)
		return d == 4 and { r = 0.25, g = 0.5, b = 1 } or nil
	end
	T.eq(c({ id = 77, level = 20 }), "0.250,0.500,1.000", "the game's colour for the quest's difficulty")
	T.eq(asked, 77, "asked by quest ID")
	T.eq(c({ id = 77, level = 20, ready = true }), "0.102,1.000,0.102", "complete still wins")
	C_PlayerInfo.GetContentDifficultyQuestForPlayer = function()
		error("no data")
	end
	T.eq(c({ id = 77, level = 20 }), ("%.3f,%.3f,%.3f"):format(ns.QuestRGB(20)), "an error: the level's")
	C_PlayerInfo, GetDifficultyColor = nil, nil
end)

T.test("moves, where each row lies, the first in view, and the reveal", function()
	local ns, M = model()
	local L = ns.Logic
	local rows = L.Rows(M, S(), {})
	local order = L.Order(rows)
	T.eq(L.Move(rows, order[1], -1), order[1], "clamped at the top")
	T.eq(L.Move(rows, order[1], 1), order[2])
	T.eq(L.Move(rows, order[#order], 1), order[#order], "clamped at the end")
	-- a zone's heading 20 high with 6 over it after a folded one, 5 after a quest and 4 under it, a quest's row 18, 8 over the first
	local G, z, q = { h = 20, above = 6, after = 5, below = 4 }, { kind = "zone" }, { kind = "quest" }
	local tops, foot = L.RowTops({ z, q, q, z, q, { kind = "none" } }, G, 18, 8, 0, 0)
	T.same(tops, { 8, 32, 50, 73, 97, 115 }, "room over every heading but the first, and under each")
	T.eq(foot, 133, "the last one's end")
	tops = L.RowTops({ z, q, z, q }, G, 18, 8, 2, 3)
	T.same(tops, { 8, 32, 53, 77 }, "after your zone's block, its line's own room instead")
	T.same(L.RowTops({ z, z, q }, G, 18, 8, 0, 0), { 8, 34, 58 }, "a folded zone: only the next one's room")
	T.same({ L.RowTops({}, G, 18, 8, 0, 0) }, { {}, 8 }, "no rows")
	T.eq(L.FirstRow({}, 0), 1, "no rows: the first")
	T.eq(L.FirstRow({ 8, 28, 46 }, 0), 1, "over the first: the first")
	T.eq(L.FirstRow({ 8, 28, 46 }, 27.9), 1)
	T.eq(L.FirstRow({ 8, 28, 46 }, 28), 2)
	T.eq(L.FirstRow({ 8, 28, 46 }, 900), 3, "past the last: the last")
	T.eq(L.Reveal(100, 150, 168, 200, 36, 500), 100, "clear of both fades: left alone")
	T.eq(L.Reveal(100, 120, 138, 200, 36, 500), 84, "in the top fade: down to its foot")
	T.eq(L.Reveal(100, 280, 298, 200, 36, 500), 134, "in the foot's: up to it")
	T.eq(L.Reveal(100, 10, 28, 200, 36, 500), 0, "never over the top")
	T.eq(L.Reveal(100, 690, 708, 200, 36, 500), 500, "nor past the end")
	T.eq(L.AfterAbandon({ 1, 2, 3 }, 2), 3)
	T.eq(L.AfterAbandon({ 1, 2, 3 }, 3), 2)
	T.eq(L.AfterAbandon({ 2 }, 2, { { id = 9 } }), 9)
	T.eq(L.AfterAbandon({ 5, 6 }, 2), 5, "not visible: the first visible")
end)
-- a quest hard up against its zone's heading
T.catches("folded and G.below or ", "")
-- no room over a zone's heading
T.catches("(folded and G.above or G.after)", "0")

T.test("the Ready tab: only quests ready to turn in, zones without one drop out, the player's closed zones kept", function()
	local ns, M = model()
	local s = S()
	s.flt = "ready"
	local rows, allOn = ns.Logic.Rows(M, s, {})
	local n, z = 0, 0
	for _, r in ipairs(rows) do
		if r.kind == "quest" then
			n = n + 1
			T.ok(r.q.ready, r.q.title .. " is ready")
		elseif r.kind == "zone" then
			z = z + 1
			T.ok(r.count > 0, r.zone .. " holds a ready quest")
		end
	end
	T.eq(n, M.readyN, "every ready quest")
	T.ok(z > 0 and z < 19, "only the zones with one")
	T.eq(allOn, true)
	local first = rows[1].zone
	rows, allOn = ns.Logic.Rows(M, s, { [first] = true })
	T.eq(rows[1].open, false, "a closed zone stays closed under Ready")
	T.eq(allOn, false)
	-- with a search too: both filters
	s = S("zzzz")
	s.flt = "ready"
	rows = ns.Logic.Rows(M, s, {})
	T.eq(rows[1].kind, "none")
	-- nothing ready
	for _, q in ipairs(M.quests) do
		q.ready = false
	end
	s = S()
	s.flt = "ready"
	rows, allOn = ns.Logic.Rows(M, s, {})
	T.eq(#rows, 1)
	T.eq(rows[1].text, "Nothing is ready to turn in")
	T.eq(allOn, false)
end)

-- One pale light for every quest's row, its whole band, added to the ground (round 58, the user's pick "8"; round 44's was amber): the
-- picked quest's is fainter and gives way to it; a heading's is white.
T.test("the light under a row: the whole band, one light for every quest, a heading's white; the pick's gives way", function()
	T.MockLog()
	local ns = T.Load()
	ns.Show()
	WOW.RunTimers()
	local C, A = ns.C, ns.Layout.rowLight
	local function lit(t, a, c, what, over)
		local r1, g1, b1, a1 = t:GetVertexColor()
		T.near(a1, a, 1e-6, what .. ": its strength")
		T.same({ r1, g1, b1 }, { c[1], c[2], c[3] }, what .. ": its colour")
		T.eq(t._calls.SetBlendMode[1], "ADD", what .. ": added to the ground, not laid over it")
		local l, top1, r, foot1 = WOW.AbsRect(t)
		local _, rowTop, _, rowFoot = WOW.AbsRect(t:GetParent())
		local listL, _, listR = WOW.AbsRect(ns.F.list)
		T.near(top1 - rowTop, over or 0, 1e-6, what .. ": from its row's top, a heading's from its map's")
		T.near(rowFoot - foot1, over or 0, 1e-6, what .. ": and to its foot")
		T.near(l, listL, 1e-6, what .. ": from the list's side")
		T.near(r, listR, 1e-6, what .. ": to its other, under the bar's lane too")
	end
	local quests, zones, pick = 0, 0, nil
	for _, row in ipairs(ns.F.rows) do
		local r = row:IsShown() and row.data
		if r then
			local isSel = r.kind == "quest" and r.q.id == ns.S.sel
			T.eq(row.sel:IsShown(), isSel, "a light at rest under the picked quest alone")
			WOW.RunScript(row, "OnEnter")
			WOW.Advance(0.3)
			T.ok(row.hover:IsShown(), "lit")
			T.eq(row.sel:IsShown(), false, "one light at a time")
			if r.kind == "zone" then
				lit(row.hover, A.zone, C.white, "a heading", ns.U(ns.Layout.headMap.over))
				zones = zones + 1
			else
				lit(row.hover, A.hot, C.rowLight, r.q.title)
				quests = quests + 1
			end
			WOW.RunScript(row, "OnLeave")
			WOW.Advance(0.3)
			T.eq(row.hover:IsShown(), false, "off it: out")
			T.eq(row.sel:IsShown(), isSel, "the picked quest's back")
			pick = isSel and row or pick
		end
	end
	T.ok(quests > 5 and zones > 1 and pick, "fixture: quests, headings and the picked quest")
	lit(pick.sel, A.pick, C.rowLight, "the picked quest")
	T.ok(A.pick < A.hot and A.hot < A.press, "fainter than the pointer's, a press's deeper")
	-- the row on your zone's card, whose ground is lighter: a little less of both
	ns.ListKit.FitLights(pick, true)
	WOW.RunScript(pick, "OnEnter")
	T.near(select(4, pick.sel:GetVertexColor()), A.pick * A.card, 1e-6, "on your card: the picked quest's light")
	T.near(select(4, pick.hover:GetVertexColor()), A.hot * A.card, 1e-6, "on your card: the pointer's")
	WOW.RunScript(pick, "OnLeave")
end)
-- a heading's light short of its map at top and foot
T.catches("not (row.hereMine or row.simple) and L.headMap.over or ", "")
-- the picked quest lit as strongly as the row under the pointer
T.catches("sel, L.rowLight.pick", "sel, L.rowLight.hot")
-- the light's strength wiped by SetAlpha: a white bar in the game
T.catches("row.hover:Show()\nend", "row.hover:SetAlpha(1)\n\trow.hover:Show()\nend")
-- the picked quest as strongly lit on your card as off it
T.catches("\tK.LightPick(row) -- RowArt.lua\n", "")
-- a row's light short of the list's side
T.catches("U(L.list.w - 2 * pad + x - L.row.wScroll)", "0")

-- The user, 23 Dec 2026, of the light under a lone quest: "spacing left, right, up, down, spacing between it and its zone
-- header, and the zone that comes below it"; picked "2, Even": it had 5 px over it, 9 under it, 6 between two folded zones.
-- Then "a bit more padding ... top and bottom ... to help create a distinction of the actual section": "C, +8". Then each
-- heading "flush" with what is over it: "1, flush", the 2 px line shared.
T.test("a heading flush with the zone over it, its line shared; 16 px over an opened zone's quests and under them", function()
	T.MockLog()
	local ns = T.Load()
	ns.cdb.closed = { ["Alterac Valley"] = true, ["Azshara"] = true }
	ns.Show()
	WOW.RunTimers()
	local L, seen, last = ns.Layout, {}, nil
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() then
			seen[row.idx] = row
		end
	end
	local pairs2 = {}
	for i = 1, #seen do
		local zone = seen[i].data.kind == "zone"
		local b, over = T.box(ns, seen[i], ns.F.list), zone and L.headMap.over or 0
		if last then
			local what = (last.zone and "map" or "light") .. " to " .. (zone and "map" or "light")
			pairs2[what] = true
			local room = { ["light to light"] = 0, ["map to light"] = ns.Px(16), ["light to map"] = ns.Px(16 - 2),
				["map to map"] = -ns.Px(2) }
			T.near(b.y - over - last.foot, room[what], 0.01, what)
		end
		last = { zone = zone, foot = b.y + b.h + over }
	end
	T.same(pairs2, { ["map to map"] = true, ["map to light"] = true, ["light to map"] = true, ["light to light"] = true }, "each seen")
end)
-- more room under a lone quest's light than over it
T.catches("2 * over + apart, pad", "2 * over + apart, 2 * pad")

T.test("a row emptied under the pointer (a search) comes back at rest: its own colours, the picked quest's light", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6804 } })
	ns.Show()
	WOW.RunTimers()
	local function row(is)
		for _, r in ipairs(ns.F.rows) do
			if r:IsShown() and is(r.data) then
				return r
			end
		end
	end
	local function under(is, check)
		local r = row(is)
		WOW.mouseOver[r] = true
		WOW.RunScript(r, "OnEnter")
		WOW.Advance(0.3) -- lit
		ns.SetSearch("zzzz")
		WOW.mouseOver[r] = nil
		WOW.RunScript(r, "OnLeave")
		ns.SetSearch("")
		check(row(is))
	end
	local function own(r)
		local a, b, c = r.title:GetTextColor()
		local x, y, z = ns.QuestTitleRGB(r.data.q)
		T.near(a + b * 10 + c * 100, x + y * 10 + z * 100, 1e-6, "its title as at rest")
	end
	under(function(d)
		return d.kind == "quest" and d.q.id == ns.S.sel
	end, function(r)
		own(r)
		T.ok(r.sel:IsShown() and not r.hover:IsShown(), "the picked quest's light, not the pointer's")
	end)
	under(function(d)
		return d.kind == "quest" and d.q.id ~= ns.S.sel
	end, own)
	under(function(d)
		return d.kind == "zone"
	end, function(r)
		local white = ns.C.white
		local a, b, c = r.name:GetTextColor()
		T.ok(a ~= white[1] or b ~= white[2] or c ~= white[3], "a heading's name not left white")
	end)
end)
-- a row emptied under the pointer comes back lit
T.catches("row.memo = nil -- emptied", "row.hover:Hide() -- emptied")

T.test("ns.Gradient: colour objects; else SetGradientAlpha; else false", function()
	T.MockLog()
	local ns = T.Load()
	ns.Show()
	WOW.RunTimers()
	local got
	local t = {
		SetGradient = function(_, o, a, b)
			got = { o, a.r, a.g, a.b, a.a, b.r, b.g, b.b, b.a }
		end,
	}
	T.eq(ns.Gradient(t, "VERTICAL", 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8), true, "colour objects: drawn")
	T.same(got, { "VERTICAL", 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8 }, "colour objects, foot (left) first")
	t.SetGradient = function()
		error("numbers only") -- an older client
	end
	t.SetGradientAlpha = function(_, ...)
		got = { ... }
	end
	T.eq(ns.Gradient(t, "HORIZONTAL", 1, 2, 3, 4, 5, 6, 7, 8), true, "an older client's SetGradientAlpha: drawn")
	T.same(got, { "HORIZONTAL", 1, 2, 3, 4, 5, 6, 7, 8 }, "SetGradientAlpha: the same numbers")
	t.SetGradientAlpha = nil
	T.eq(ns.Gradient(t, "VERTICAL", 1, 2, 3, 4, 5, 6, 7, 8), false, "neither: false")
end)
-- no gradient on an older client (SetGradientAlpha dropped)
T.catches("tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, orient, r1, g1, b1, a1, r2, g2, b2, a2) or ", "")

-- A row's memo (K.MemoSame): every input of each kind of row, changed on its own, fills the row again; none changed,
-- nothing; the row keeps one memo table.
local function memoRows(db)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db })
	ns.Show()
	WOW.RunTimers()
	local quest, zone
	for _, row in ipairs(ns.F.rows) do
		local r = row:IsShown() and row.data
		if r and r.kind == "quest" and r.q.id ~= ns.S.sel and not quest then
			quest = row
		elseif r and r.kind == "zone" and not zone then
			zone = row
		end
	end
	return ns, quest, zone
end

local function copy(t, k, v)
	local c = {}
	for key, val in pairs(t) do
		c[key] = val
	end
	if k then
		c[k] = v
	end
	return c
end

T.test("a quest row's memo: each input on its own fills it again; the same inputs, nothing", function()
	local ns, row = memoRows()
	local K, L, q, rowW = ns.ListKit, ns.Layout, row.data.q, row.memo.rowW
	local fills, focus = 0, K.FillFocus
	K.FillFocus = function(...)
		fills = fills + 1
		return focus(...)
	end
	local memo = row.memo
	local function fill(qq, w)
		local n = fills
		K.FillQuest(row, qq or q, w or rowW)
		return fills - n
	end
	local function each(what, change, undo)
		T.eq(fill(), 0, what .. ": kept before")
		change()
		T.eq(fill(), 1, what .. ": filled again")
		T.eq(fill(), 0, what .. ": then kept")
		undo()
		T.eq(fill(), 1, what .. ": filled back")
	end
	T.eq(fill(copy(q)), 1, "q: a new record")
	T.eq(fill(), 1, "q: back")
	T.eq(fill(q, rowW + 1), 1, "rowW")
	T.eq(fill(), 1, "rowW: back")
	local sel = ns.S.sel
	each("isSel", function()
		ns.S.sel = q.id
	end, function()
		ns.S.sel = sel
	end)
	local has = ns.Questie.HasChain
	each("chain", function()
		ns.Questie.HasChain = function(id)
			if id == q.id then
				return not has(id)
			end
			return has(id)
		end
	end, function()
		ns.Questie.HasChain = has
	end)
	local focused = ns.FocusedQuest
	each("isF", function()
		ns.FocusedQuest = function()
			return q.id
		end
	end, function()
		ns.FocusedQuest = focused
	end)
	T.ok(row.memo == memo, "one memo table, reused")
end)
-- a quest row's memo ignores the focus (a stale focus icon)
T.catches("chainOn, rowW, isF, pt", "chainOn, rowW, false, pt")
-- a memo compares only its first input
T.catches("while i <= n and m[keys", "n = 1\n\t\twhile i <= n and m[keys")
-- a memo never keeps (every redraw refills)
T.catches("if i > n then\n\t\t\treturn true", "if false then\n\t\t\treturn true")

-- (In game, 24 Dec 2026: names cut in a window made larger, with room beside them.)
T.test("how the list looks is one note: a row last filled in other sizes, at another scale or in another theme is dressed anew", function()
	local ns, row = memoRows()
	local K, L, fills = ns.ListKit, ns.Layout, 0
	local focus = K.FillFocus
	K.FillFocus = function(r, ...)
		fills = fills + (r == row and 1 or 0)
		return focus(r, ...)
	end
	local function draw()
		local n = fills
		ns.DrawRows()
		return fills - n
	end
	local function once(what)
		T.eq(draw(), 1, what .. ": filled again")
		T.eq(draw(), 0, what .. ": then kept")
	end
	local function each(what, t, key, v)
		local was = t[key]
		t[key] = v
		once(what)
		t[key] = was
		once(what .. ", back")
	end
	T.eq(draw(), 0, "nothing changed")
	local real = GetPhysicalScreenSize
	for _, of in ipairs({ 1371, 1440 }) do -- the screen's height
		function GetPhysicalScreenSize()
			return 2560, of
		end
		ns.MeasurePixel()
		once("a pixel of the screen, " .. of)
	end
	GetPhysicalScreenSize = real
	each("the window's size", L, "k", L.k * 1.25)
	each("the words", L.row, "font", L.row.font + 1)
	ns.PaintAll()
	once("the words in their first colours again")
end)
-- a row keeps the first look it had
T.catches("if row.look ~= K.look and not row.fixed then", "if row.look == nil then")
-- the screen isn't part of it
T.catches('sizes() .. "/" .. ns.Pixel()', 'sizes() .. "/"')
-- a repaint leaves the list's names in their first colours
T.catches("painted = painted + 1", "painted = 0")

T.test("a zone row's memo: each input on its own fills it again", function()
	local ns, _, row = memoRows()
	local K, r = ns.ListKit, row.data
	local names, set = 0, row.name.SetText
	row.name.SetText = function(...)
		names = names + 1
		return set(...)
	end
	local memo = row.memo
	local function fill(rr)
		local n = names
		K.FillZone(row, rr)
		return names - n
	end
	T.eq(fill(copy(r)), 0, "the same values: kept")
	for _, change in ipairs({ { "zone", "Elsewhere" }, { "open", not r.open }, { "count", (r.count or 0) + 1 } }) do
		T.eq(fill(copy(r, change[1], change[2])), 1, change[1] .. ": filled again")
		T.eq(fill(r), 1, change[1] .. ": back")
	end
	local w = row.w
	row.w = (w or 0) + 1
	T.eq(fill(r), 1, "w: filled again")
	row.w = w
	T.eq(fill(r), 1, "w: back")
	T.ok(row.memo == memo, "one memo table, reused (a new one each refill before)")
end)
-- a zone row's memo ignores the row's width
T.catches("count or -1, row.w or ", "count or -1, ")

-- The list structure review (15 Dec 2026): the hover has one owner (UI/List/RowInput.lua), so a redraw under a still
-- pointer keeps it, a quest that moves into the hovered row takes over its tooltip, and a row no longer
-- under the pointer is let go.
local function hoverSetup()
	T.MockLog()
	local ns = T.Load()
	ns.Show()
	WOW.RunTimers()
	local rows = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" and row.data.q.id ~= ns.S.sel then
			rows[#rows + 1] = row
		end
	end
	return ns, rows
end

T.test("hover: a redraw under a still pointer keeps the hover and its title", function()
	local ns, rows = hoverSetup()
	local row = rows[1]
	local id = row.data.q.id
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnEnter")
	WOW.Advance(0.3)
	local r1, g1, b1 = row.title:GetTextColor()
	ns.RenderList()
	T.ok(row.hover:IsShown(), "the tint stays")
	T.same({ row.title:GetTextColor() }, { r1, g1, b1 }, "the title stays lit")
	-- the hovered quest leaves the log: the quest now in that row takes the hover
	WOW.RemoveQuest(id)
	WOW.RunTimers()
	T.ok(row.data and row.data.kind == "quest" and row.data.q.id ~= id, "another quest in the row")
	T.ok(row.hover:IsShown(), "still lit")
	-- the pointer has gone (the wheel moved the row): let go at the next redraw
	WOW.mouseOver[row] = nil
	ns.RenderList()
	WOW.Advance(0.3)
	T.eq(row.hover:IsShown(), false, "let go")
end)

-- The user, 23 Dec 2026, of the soft light on quests: "the more I drag it, the more it looks like a snake following me. I don't
-- want the animation thing to apply to quest titles."
T.test("a quest's light is there at once and gone at once: none trails behind the pointer", function()
	local ns = hoverSetup()
	local A, last = ns.Layout.rowLight, nil
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			if last then
				WOW.mouseOver[last] = nil
				WOW.RunScript(last, "OnLeave")
				T.eq(last.hover:IsShown(), false, "the one left: dark, no time gone by")
				T.eq(last.sel:IsShown() and last.sel:GetAlpha(), last.data.q.id == ns.S.sel and A.pick, "the picked one's own light back whole")
			end
			WOW.mouseOver[row] = true
			WOW.RunScript(row, "OnEnter")
			T.eq(row.hover:IsShown() and row.hover:GetAlpha(), A.hot, "the one pointed at: lit whole")
			last = row
		end
	end
	T.ok(last, "fixture: quests")
end)
-- a quest's light fades, trailing after the pointer
T.catches('(on or row.data and row.data.kind == "quest") and not (on and K.Moving()', "on and not K.Moving(")

T.test("while the wheel moves the list nothing lights under the pointer; the row it ends on does, and says its name", function()
	local ns = hoverSetup()
	local F, E = ns.F, ns.Layout.rowFade
	local rows = {}
	for _, row in ipairs(F.rows) do
		if row:IsShown() and row.data.kind == "quest" then
			rows[#rows + 1] = row
		end
	end
	local a, b, c = rows[1], rows[2], rows[3]
	local function onto(row, from)
		WOW.mouseOver[from] = nil
		WOW.RunScript(from, "OnLeave")
		WOW.mouseOver[row] = true
		WOW.RunScript(row, "OnEnter")
	end
	WOW.mouseOver[a] = true
	WOW.RunScript(a, "OnEnter")
	WOW.Advance(0.3)
	T.eq(a.hover:GetAlpha(), ns.Layout.rowLight.hot, "fixture: lit")
	T.ok(ns.ListKit.ListRange() > 0, "fixture")
	local pos = ns.S.listPos
	WOW.RunScript(F.list, "OnMouseWheel", -1)
	WOW.Advance(0.02)
	T.ok(ns.S.listPos > pos, "fixture: the list moves")
	T.eq(a.hover:IsShown(), false, "the light out as the list goes")
	b.cut = true
	onto(b, a)
	WOW.Advance(0.02)
	T.eq(b.hover:IsShown(), false, "sliding by under the pointer: dark")
	onto(c, b)
	c.cut = true
	WOW.RunScript(c, "OnEnter")
	T.ok(not GameTooltip:IsOwned(c), "no name yet")
	WOW.Advance(0.02)
	T.eq(b.hover:IsShown() or c.hover:IsShown(), false, "nor the next")
	WOW.Advance(0.4)
	T.near(ns.GlideLeft("list"), 0, 1e-9, "the list still")
	T.eq(c.hover:IsShown() and c.hover:GetAlpha(), ns.Layout.rowLight.hot, "the one it ends on lit")
	T.eq(b.hover:IsShown(), false, "alone")
	T.ok(GameTooltip:IsOwned(c), "and its name told")
	-- at the end of its way the wheel moves nothing: the light stays
	ns.S.listPos = 0
	ns.DrawRows()
	WOW.mouseOver[c] = true
	WOW.Advance(0.3)
	WOW.RunScript(F.list, "OnMouseWheel", 1)
	WOW.Advance(0.02)
	T.eq(c.hover:GetAlpha(), ns.Layout.rowLight.hot, "nowhere to go: still lit")
	-- a heading still half lit, brought round by the wheel to a quest: dark at once
	WOW.mouseOver[c] = nil
	WOW.RunScript(c, "OnLeave")
	local z
	for _, row in ipairs(F.rows) do
		z = z or row:IsShown() and row.data.kind == "zone" and row
	end
	WOW.mouseOver[z] = true
	WOW.RunScript(z, "OnEnter")
	WOW.mouseOver[z] = nil
	WOW.RunScript(z, "OnLeave")
	WOW.Advance(E.outT / 2)
	T.ok(z.glow > 0 and z.glow < 1, "fixture: on its way out")
	z.data = b.data
	ns.ListKit.FillRow(z, z.data, c.w)
	T.eq(z.hover:IsShown() or z.glow > 0, false, "a quest in it: no light of the heading's")
	T.near(select(2, z.title:GetTextColor()), select(2, ns.QuestTitleRGB(b.data.q)), 1e-6, "its own colour")
	T.ok(E.near < ns.Layout.row.h, "within a row of where it ends")
end)
-- each row the wheel slides under the pointer lights
T.catches("hovered and K.Moving()", "false")
-- a row brought round by the wheel keeps the last quest's light
T.catches("row ~= hovered and Logic.RowKey(row.data) ~= row.glowKey", "false")

T.test("hover: onto the row's own focus icon or tick box it stays as it is; off the row it goes; one row at a time",
	function()
		local ns, rows = hoverSetup()
		local row = rows[1]
		WOW.mouseOver[row] = true
		WOW.RunScript(row, "OnEnter")
		WOW.Advance(0.3)
		local fills, focus = 0, ns.ListKit.FillFocus
		ns.ListKit.FillFocus = function(...)
			fills = fills + 1
			return focus(...)
		end
		for _, part in ipairs({ "poi", "box" }) do
			WOW.mouseOver[row[part]] = true -- the client: the row's leave, then the button's enter
			WOW.RunScript(row, "OnLeave")
			WOW.Advance(0.3)
			T.ok(row.hover:IsShown(), part .. ": the tint stays")
			WOW.RunScript(row[part], "OnEnter")
			WOW.Advance(0.3)
			T.ok(row.hover:IsShown(), part .. ": still lit")
			T.eq(fills, 0, part .. ": no refill")
			WOW.mouseOver[row[part]] = nil -- back onto the row's body
			WOW.RunScript(row[part], "OnLeave")
			WOW.Advance(0.3)
			T.ok(row.hover:IsShown(), part .. ": back on the row, still lit")
		end
		WOW.mouseOver[row.poi], WOW.mouseOver[row] = true, true
		WOW.RunScript(row, "OnLeave")
		WOW.RunScript(row.poi, "OnEnter")
		WOW.mouseOver[row.poi], WOW.mouseOver[row] = nil, nil -- off the row from its icon
		WOW.RunScript(row.poi, "OnLeave")
		WOW.Advance(0.3)
		T.eq(row.hover:IsShown(), false, "off the row: let go")
		-- a leave the client never sent: entering the next row still lets the first go
		local other = rows[2]
		WOW.mouseOver[row] = true
		WOW.RunScript(row, "OnEnter")
		WOW.Advance(0.3)
		WOW.mouseOver[row], WOW.mouseOver[other] = nil, true
		WOW.RunScript(other, "OnEnter")
		WOW.Advance(0.3)
		T.eq(row.hover:IsShown(), false, "the first row let go")
		T.ok(other.hover:IsShown(), "the second lit")
	end)

T.test("parts: a row changing kind hides every part of the others, whatever it was before", function()
	local ns = hoverSetup()
	local zone
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data.kind == "zone" then
			zone = row
			break
		end
	end
	T.ok(zone, "a zone row")
	-- a quest part shown out of turn on the zone row (none does now: this keeps it so)
	for _, k in ipairs({ "tag", "chain", "sel" }) do
		zone[k]:Show()
	end
	ns.SetSearch("no quest is called this")
	WOW.RunTimers()
	T.eq(zone.kind, "none", "the zone row is the no-match line now") -- the first row
	for _, k in ipairs({ "tag", "chain", "sel", "fold", "foldShade", "rule", "name", "count", "title", "level", "right" }) do
		T.eq(zone[k]:IsShown(), false, k .. " hidden")
	end
end)

-- The list structure review (15 Dec 2026): a row walked through everything the list does to it (hover, redraws, the
-- wheel, a fold, Swap's press, the window hiding mid-press) draws as a fresh one when it is over:
-- nothing an earlier state set stays behind. A row's look: every shown part, by its name on the row, with its place,
-- text, colours, alpha and texture.
local function fmt(v)
	return type(v) == "number" and string.format("%.3f", v) or tostring(v)
end

local function lookOf(row)
	local names = {}
	local function name(t, prefix)
		for k, v in pairs(t) do
			if type(k) == "string" and k:sub(1, 1) ~= "_" and type(v) == "table" and v.IsShown and not names[v] then
				names[v] = prefix .. k
			end
		end
	end
	name(row, "")
	local out = {}
	local function walk(o, path)
		if not o:IsShown() then
			return
		end
		local bits = { names[o] or path }
		for i = 1, o:GetNumPoints() do
			local p, rel, rp, x, y = o:GetPoint(i)
			bits[#bits + 1] = table.concat({ p, names[rel] or (rel == row and "row") or "?", rp, fmt(x), fmt(y) }, ",")
		end
		for _, m in ipairs({ "GetText", "GetTextColor", "GetVertexColor", "GetAlpha", "GetTexture", "GetAtlas" }) do
			if o[m] then
				local vals = { o[m](o) }
				for i, v in ipairs(vals) do
					vals[i] = fmt(v)
				end
				bits[#bits + 1] = m .. "=" .. table.concat(vals, ",")
			end
		end
		out[#out + 1] = table.concat(bits, " ")
		for i, r in ipairs({ o:GetRegions() }) do
			walk(r, path .. ".r" .. i)
		end
		for i, c in ipairs({ o:GetChildren() }) do
			walk(c, path .. ".c" .. i)
		end
	end
	walk(row, "row")
	table.sort(out)
	return out
end

-- Every drawn row's look, by its place in the list.
local function listLook(ns)
	local by = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data then
			by[row.idx] = lookOf(row)
		end
	end
	return by
end

local function swapList()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.2)
	return ns
end

local function firstRow(ns, kind, skip)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == kind and row ~= skip
			and (kind ~= "quest" or row.data.q.id ~= ns.S.sel) then
			return row
		end
	end
end

T.test("rows: walked through hover, redraws, the wheel, a fold and a press, they draw as fresh ones",
	function()
		local ns = swapList()
		local F = ns.F
		-- hover, then a redraw under it, then the wheel moves the list under the still pointer
		local a = firstRow(ns, "quest")
		WOW.mouseOver[a] = true
		WOW.RunScript(a, "OnEnter")
		ns.RenderList()
		WOW.RunScript(F.list, "OnMouseWheel", -1)
		WOW.Advance(0.5)
		WOW.mouseOver[a] = nil
		WOW.RunScript(a, "OnLeave")
		WOW.RunScript(F.list, "OnMouseWheel", 1)
		WOW.Advance(0.5)
		T.eq(ns.S.listPos, 0, "back at the top")
		-- fold a zone and open it again, with the pointer on it
		local z = firstRow(ns, "zone")
		WOW.mouseOver[z] = true
		WOW.RunScript(z, "OnEnter")
		WOW.RunScript(z, "OnClick", "LeftButton")
		WOW.RunScript(z, "OnClick", "LeftButton")
		WOW.mouseOver[z] = nil
		WOW.RunScript(z, "OnLeave")
		-- a press slid off, and a press the window hid
		local b = firstRow(ns, "quest")
		WOW.mouseOver[b] = true
		WOW.RunScript(b, "OnEnter")
		WOW.RunScript(b, "OnMouseDown", "LeftButton")
		WOW.mouseOver[b] = nil
		WOW.RunScript(b, "OnLeave")
		WOW.RunScript(b, "OnMouseUp", "LeftButton")
		local c = firstRow(ns, "quest", b)
		WOW.mouseOver[c] = true
		WOW.RunScript(c, "OnEnter")
		WOW.RunScript(c, "OnMouseDown", "LeftButton")
		ns.RenderList()
		ns.Hide()
		WOW.mouseOver[c] = nil
		ns.Show()
		WOW.Advance(0.5)
		T.eq(ns.SwapView(), "list", "still the list")
		local walked = listLook(ns)

		local fresh = listLook(swapList())
		local n = 0
		for idx, want in pairs(fresh) do
			n = n + 1
			T.same(walked[idx], want, "row " .. idx .. " as fresh")
		end
		T.ok(n >= 10, "rows compared: " .. n)
		for idx in pairs(walked) do
			T.ok(fresh[idx], "row " .. idx .. " drawn in both")
		end
	end)

----------------------------------------
-- The foot's fade (21 Dec 2026)
----------------------------------------
T.test("the list's foot fades while more rows lie below; none at its end or when the list fits", function()
	local ns = swapList()
	local F, L, K = ns.F, ns.Layout, ns.ListKit
	local fr = F.listFade
	local function sized(h)
		L.list.h, L.ls.h = h + L.list.h - L.ls.h, h
		ns.PlaceBox(F.list, ns.frame, L.list)
		ns.PlaceSurface(F.listSurf, L.list.w, L.list.h)
		ns.Place(F.listArea, ns.frame, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
		ns.DrawRows()
	end
	local up = F.listFadeTop
	sized(ns.ListKit.foot + 1)
	T.eq(fr:IsShown(), false, "the list fits")
	T.eq(up:IsShown(), false)
	sized(5 * L.row.h + 4)
	T.ok(fr:IsShown(), "more rows below")
	T.eq(up:IsShown(), false, "at the top: nothing above, no top fade")
	local l, _, r, b = WOW.AbsRect(fr)
	local _, _, _, ab = WOW.AbsRect(F.listArea)
	local pl, _, pr, pb = WOW.AbsRect(F.list)
	T.near(b, pb, 0.01, "past the area's clip to the pane's foot: no bright pixel row left under it")
	local _, st = WOW.AbsRect(fr.foot.top)
	T.near(st, ab + ns.U(1), 0.01, "solid from a unit inside the area's edge")
	T.near(l, pl, 0.01, "from the pane's left")
	T.near(r, pr, 0.01, "to its right: over the sides of your zone's card too")
	T.near(fr.tex.top:GetHeight(), ns.U(2 * L.row.h - 2), 0.01, "two rows high")
	T.ok(F.listThumb:GetParent():GetFrameLevel() > fr:GetFrameLevel(), "the bar over it")
	for _, row in ipairs(F.rows) do
		T.ok(fr:GetFrameLevel() > (row.box or row):GetFrameLevel() and fr:GetFrameLevel() > (row.poi or row):GetFrameLevel(),
			"over the rows and their buttons")
	end
	T.ok(not fr:IsMouseEnabled(), "clicks go through")
	local _, _, last = K.ListRange()
	K.SetListPos(last)
	T.eq(fr:IsShown(), false, "at the end: nothing more, no fade")
	T.ok(up:IsShown(), "rows above")
	T.eq(up:GetAlpha(), 1)
	K.SetListPos(last - L.row.h / 2)
	T.near(fr:GetAlpha(), 0.5, 0.001, "half a row from the end: half gone, nothing to pop")
	K.SetListPos(L.row.h / 4)
	T.near(up:GetAlpha(), 0.25, 0.001, "the top one too")
	T.eq(fr:GetAlpha(), 1, "the foot's still whole")
	K.SetListPos(last - L.row.h)
	T.ok(fr:IsShown() and up:IsShown(), "in the middle: both ends fade")
	T.eq(fr:GetAlpha(), 1, "a whole row from the end: full, the cut row hidden")
	local _, ut = WOW.AbsRect(up)
	local _, at = WOW.AbsRect(F.listArea)
	local _, pt = WOW.AbsRect(F.list)
	T.near(ut, pt, 0.01, "the top fade from the pane's top")
	T.near(at, pt, 0.01, "where the rows start too: the first heading is flush with the header")
	T.near(L.listPad.top, L.headMap.over, 1e-6, "its map to the very top")
	T.near(up.tex.top:GetHeight(), ns.U(2 * L.row.h - 2), 0.01, "as high as the foot's")
	T.near(up.foot.top:GetHeight(), ns.U(L.ls.y - L.list.y + 1), 0.01, "solid to a unit inside the area's edge")
	T.ok(not up:IsMouseEnabled(), "clicks go through")
	-- each a slice of the list's own surface (UI/Frame/Surface.lua; round 44): the same colour at the same height, clear
	-- toward the rows. SetGradient keeps (orientation, foot, top).
	local g = up.tex.top._calls.SetGradient
	T.eq(g[2].a, 0, "clear toward the rows")
	T.eq(g[3].a, 1, "whole at the top")
	local surf = F.listSurf
	local function at2(y) -- the list's red at y units down
		local m = L.surf.mid * L.list.h
		local t = y <= m and surf.top or surf.foot
		local h, c = (y <= m and y / m) or (y - m) / (L.list.h - m), t._calls.SetGradient
		return c[3].r + (c[2].r - c[3].r) * h
	end
	local y1 = L.ls.y - L.list.y + L.ls.h -- the area's foot
	g = fr.tex.top._calls.SetGradient
	T.near(g[3].r, at2(y1 + 1 - 2 * L.row.h), 1e-6, "the foot's fade: the list's colour at its top")
	T.near(g[2].r, at2(y1 - 1), 1e-6, "and at its foot, on the solid end")
	T.near(fr.foot.top._calls.SetGradient[2].r, at2(L.list.h), 1e-6, "the solid end, to the pane's foot")
	T.near(fr.tex.left._calls.SetTexCoord[1], (L.ls.x - L.list.x) / L.surf.edgeW, 1e-6, "the side's shade as deep there")
end)
-- a gap over the first heading
T.catches("listPad = { top = px(3", "listPad = { top = px(22")

T.test("a revealed pick sits clear of both fades, not in them", function()
	local ns = swapList()
	local F, L = ns.F, ns.Layout
	L.ls.h = 8 * L.row.h
	ns.Place(F.listArea, ns.frame, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	local at, id
	for n, r in ipairs(ns.rows) do
		if r.kind == "quest" and n >= 9 and n < #ns.rows - 3 then
			at, id = n, r.q.id
			break
		end
	end
	local top = ns.ListKit.tops[at]
	ns.S.sel, ns.S.listPos = id, 0
	ns.Redraw({ list = "reveal" })
	T.near(top + L.row.h - ns.S.listPos, L.ls.h - 2 * L.row.h, 1e-6, "the pick's foot at the foot fade's top")
	ns.S.listPos = top -- the pick the first row shown
	ns.Redraw({ list = "reveal" })
	T.near(top - ns.S.listPos, 2 * L.row.h, 1e-6, "the pick's top at the top fade's foot")
end)
