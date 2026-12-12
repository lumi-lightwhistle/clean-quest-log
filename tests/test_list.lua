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

T.test("All, outside and during a search", function()
	local ns, M = model()
	local closed = {}
	local rows = ns.Logic.Rows(M, S(), closed)
	ns.Logic.ToggleAll(M, S(), closed, rows)
	for _, z in ipairs(M.zones) do
		T.eq(closed[z], true, "all shut when all were open")
	end
	closed.Azshara = nil
	ns.Logic.ToggleAll(M, S(), closed, rows)
	for _, z in ipairs(M.zones) do
		T.eq(closed[z], nil, "all open when some were shut")
	end
	local s = S("a")
	rows = ns.Logic.Rows(M, s, closed)
	ns.Logic.ToggleAll(M, s, closed, rows)
	local _, allOn = ns.Logic.Rows(M, s, closed)
	T.eq(allOn, false)
	T.ok(next(s.qShut), "shut for the search")
	ns.Logic.ToggleAll(M, s, closed, ns.Logic.Rows(M, s, closed))
	T.eq(next(s.qShut), nil, "reopened")
	T.eq(next(closed), nil, "the player's own state untouched")
end)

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
	T.eq(L.RightText({ ready = true, xp = 4950 }, true), "+4,950")
	T.eq(L.RightText({ goals = { { have = 3, need = 8 } } }, true), "3/8")
	T.eq(L.RightText({ goals = { { have = 0, need = 1 } }, tag = "Dungeon" }, true), "", "iconed tag hidden")
	T.eq(L.RightText({ goals = { { have = 0, need = 1 } }, tag = "Dungeon" }, false), "Dungeon")
	T.eq(L.RightText({ elite = true }, true), "")
	T.eq(L.RightText({ elite = true }, false), "Elite")
	T.eq(L.RightText({ tag = "Raid" }, true), "Raid", "a tag without an icon stays a word")
	T.same(L.RowIcons({ tag = "PvP", elite = true }, true), { "pvp", "elite", "chain" })
end)

T.test("moves and reveal in whole rows", function()
	local ns, M = model()
	local L = ns.Logic
	local rows = L.Rows(M, S(), {})
	local order = L.Order(rows)
	T.eq(L.Move(rows, order[1], -1), order[1], "clamped at the top")
	T.eq(L.Move(rows, order[1], 1), order[2])
	T.eq(L.Move(rows, order[#order], 1), order[#order], "clamped at the end")
	T.eq(L.MaxOffset(56, 426), 33)
	T.eq(L.Reveal(rows, order[#order], 0, 426), 33)
	T.eq(L.Reveal(rows, order[1], 20, 426), 1)
	T.eq(L.AfterAbandon({ 1, 2, 3 }, 2), 3)
	T.eq(L.AfterAbandon({ 1, 2, 3 }, 3), 2)
	T.eq(L.AfterAbandon({ 2 }, 2, { { id = 9 } }), 9)
	T.eq(L.AfterAbandon({ 5, 6 }, 2), 5, "not visible: the first visible")
end)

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
