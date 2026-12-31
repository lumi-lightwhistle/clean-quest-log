-- optionsdark: a setting pointed at, all of the log it doesn't change goes dark (UI/Options/OptionsDark.lua; round 82, 25 Dec 2026,
-- docs/decisions/settings.md): what it changes stays bright, where the list and the chain say it is (ns.ListParts, ns.ChainParts), also as
-- it moves; nothing is dark twice; the settings and the headers never are.
local SOON = 0.6

local function open(db)
	T.MockLog()
	T.FakeQuestie({ zones = { ui = { [618] = 1452, [28] = 1422, [139] = 1423 }, dungeons = { [2017] = { "Stratholme" } } } })
	WOW.areaNames = { [2017] = "Stratholme" }
	db = db or {}
	db.schema = 4
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	ns.F.cog:Click()
	WOW.Advance(SOON)
	return ns
end

-- The line of the setting called `label` (or line `label` of a page's colours), the pointer on it or gone from it.
local function lineOf(ns, p, label)
	local r = type(label) == "number" and p.lines[label] or T.SettingRow(ns, label) or T.fail("no setting " .. label)
	while r and not r.Enter do
		r = r:GetParent()
	end
	return r or T.fail(label .. ": no line")
end

local function enter(r)
	WOW.mouseOver[r] = true
	WOW.RunScript(r, "OnEnter")
	WOW.Advance(SOON)
end

local function leave(r)
	WOW.mouseOver[r] = nil
	WOW.RunScript(r, "OnLeave")
	WOW.Advance(SOON)
end

----------------------------------------
-- How much of a frame is dark: 0 none, 1 all of it
----------------------------------------
local function pieces(ns)
	local out, dark = {}, ns.Opt.dark
	for _, t in ipairs(dark and dark:IsVisible() and dark:GetAlpha() > 0.1 and dark or {}) do
		if t:IsShown() then
			out[#out + 1] = { WOW.AbsRect(t) }
		end
	end
	return out
end

-- What two boxes (left, top, right, foot; the top is the larger) share.
local function shared(a, b)
	local w, h = math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[2], b[2]) - math.max(a[4], b[4])
	return w > 0 and h > 0 and w * h or 0
end

-- clip: only what of it lies in that one.
local function dark(ns, f, clip)
	local r, sum = { WOW.AbsRect(f) }, 0
	if clip then
		local c = { WOW.AbsRect(clip) }
		r = { math.max(r[1], c[1]), math.min(r[2], c[2]), math.min(r[3], c[3]), math.max(r[4], c[4]) }
	end
	for _, p in ipairs(pieces(ns)) do
		sum = sum + shared(p, r)
	end
	return sum / math.max(shared(r, r), 1e-9)
end

-- The list's rows, those held at its top among them.
local function listed(ns)
	local out = { clip = ns.F.listHolder }
	ns.ListKit.EachRow(function(row)
		out[#out + 1] = row
	end)
	return out
end

-- The rows of the list, or of the chain, for which is(r) is true are bright, all the others dark.
local function check(ns, rows, is, what)
	local lit = 0
	for _, row in ipairs(rows) do
		if row:IsVisible() and row.data then
			local bright = is(row.data)
			lit = lit + (bright and 1 or 0)
			T.near(dark(ns, row, rows.clip), bright and 0 or 1, 0.02, what .. ": " .. tostring(row.data.zone or row.data.title or row.data.q and row.data.q.title))
		end
	end
	return lit
end

----------------------------------------
-- The tests
----------------------------------------
T.test("what a setting changes stays bright, the rest of the list and the chain goes dark; the settings and the headers never", function()
	local ns = open()
	local F = ns.F
	local function zone(r)
		return r.kind == "zone"
	end
	local function none()
		return false
	end
	for _, c in ipairs({
		{ "Zone bars", "Picture strength", zone, none },
		{ "Zone bars", "Gold zone name", function(r)
			return r.here
		end },
		{ "Quest names", 1, function(r)
			return r.kind == "quest" and ns.QuestKind(r.q) == "deadly"
		end, none },
		{ "Theme colours", 1, none, none, "pageStrip" },
		{ "Theme colours", 4, none, none, "page" },
	}) do
		local r = lineOf(ns, T.SettingsPage(ns, c[1]), c[2])
		T.eq(#pieces(ns), 0, c[1] .. ": not pointed at")
		enter(r)
		local what = c[1] .. ", " .. c[2]
		if F.list:IsVisible() then
			T.ok(check(ns, listed(ns), c[3], what) > 0, what .. ": something is bright")
		else
			T.near(dark(ns, F[c[5]]), 0, 0.001, what .. ": bright")
		end
		if c[4] and ns.DrawerIsOpen() then
			F.chainRows.clip = F.drawer
			check(ns, F.chainRows, c[4], what .. ", the chain")
		end
		local all = pieces(ns)
		T.ok(#all > 0, what)
		for i, a in ipairs(all) do
			for n = i + 1, #all do
				T.near(shared(a, all[n]), 0, 0.01, what .. ": dark twice")
			end
		end
		T.near(dark(ns, F.options.box), 0, 0.001, what .. ": the settings")
		T.eq(dark(ns, F.listHead), 0, what .. ": the list's header")
		leave(r)
		T.eq(#pieces(ns), 0, what .. ": gone with the pointer")
	end
	T.eq(#ns.errors, 0)
end)
-- all quests stay bright, whichever kind is pointed at
T.catches("if not what or ns.QuestKind(r.q) == what then", "if true then")
-- your zone's bar isn't found
T.catches("row:IsVisible() and row.data and row.data.here then", "row:IsVisible() and row.data and row.data.hereabouts then")
-- the list's side left out
T.catches("out[2] = { B.x, B.y, B.x + B.w, B.y + B.h }", "out[1] = { B.x, B.y, B.x + B.w, B.y + B.h }")

T.test("behind an open zone's quests: the map's strength lights the zones', the dungeon picture's the dungeons'", function()
	local ns = open()
	local p = T.SettingsPage(ns, "Background")
	for field, kind in pairs({ openMapStrong = false, openPicStrong = true }) do
		local r, seen = lineOf(ns, p, field), 0
		enter(r)
		for _, b in ipairs(ns.F.openBeds) do
			if b:IsVisible() then
				local bright = (ns.HeadKind(b.zone) ~= nil) == kind
				seen = seen + (bright and 1 or 0)
				local d = dark(ns, b)
				T.ok(bright and d < 0.02 or not bright and d > 0.9, field .. ", " .. b.zone .. ": " .. d)
			end
		end
		T.ok(seen > 0, field)
		leave(r)
	end
	T.eq(#ns.errors, 0)
end)
-- both lit by either
T.catches('(ns.HeadKind(bed.zone) ~= nil) == (what == "pic")', "true")

T.test("on a quest's page: the box you choose from, the reputation beside the coins (where it will be, too)", function()
	local ns = open()
	local p = T.SettingsPage(ns, "Quest page")
	local r = lineOf(ns, p, "Box around rewards")
	enter(r)
	T.near(dark(ns, ns.F.rwPin.B.groups[1].back[1]), 0, 0.05, "the box")
	T.ok(dark(ns, ns.F.pageBlocks.title) > 0.98, "the title")
	leave(r)
	r = lineOf(ns, p, "Reputation reward")
	enter(r)
	T.eq(#ns.RepMedals(), 0, "fixture: it comes without")
	local function lit(all)
		local n = 0
		for _, m in ipairs(ns.RepMedals(all)) do
			if m:IsVisible() then
				n = n + 1
				T.near(dark(ns, m), 0, 0.02, "bright")
			end
		end
		return n
	end
	T.ok(lit(true) >= 2, "off: the experience and the coins it would stand beside")
	ns.KeepSettings({ repMedal = true })
	WOW.Advance(SOON)
	T.eq(lit(), 1, "on: itself")
	for _, m in ipairs(ns.RepMedals(true)) do
		T.ok(m.rep or not m:IsVisible() or dark(ns, m) > 0.5, "the others dark")
	end
	leave(r)
	enter(lineOf(ns, p, "Reward icon size"))
	WOW.Advance(SOON)
	T.eq(lit(true), 3, "their size: all of them")
	T.ok(dark(ns, ns.F.pageBlocks.title) > 0.98)
	T.eq(#ns.errors, 0)
end)

T.catches("\tmedals(put, true)", "\tmedals(put)")

T.test("it follows the list as it scrolls, and goes with the settings", function()
	local ns = open({ headHeight = 10, listGap = 8 })
	local r = lineOf(ns, T.SettingsPage(ns, "Quest names"), 2)
	enter(r)
	local function hard(q)
		return q.kind == "quest" and ns.QuestKind(q.q) == "hard"
	end
	T.eq(check(ns, listed(ns), hard, "still"), 1)
	ns.ListKit.SetListPos(14)
	WOW.Advance(0.05)
	T.eq(check(ns, listed(ns), hard, "scrolled"), 1)
	ns.F.options.done:Click()
	WOW.Advance(1)
	T.eq(#pieces(ns), 0, "Done: none of it left")
	T.eq(#ns.errors, 0)
end)
