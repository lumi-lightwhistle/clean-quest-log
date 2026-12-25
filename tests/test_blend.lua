-- blend: a change made from the settings goes over into the log (round 75, 24 Dec 2026, docs/decisions/settings-feel.md; UI/Frame/Blend.lua,
-- UI/List/ListTwin.lua): one look melts into the next; what is the same on both holds still at full strength; a new choice on the way
-- goes on from what is on the screen; a theme's colours go from one to the other; all of it is there, and as a log drawn straight
-- from the saved settings, soon after; and at once when the settings are shut.
local SOON = 0.6

local function open(db, shut)
	T.MockLog()
	T.FakeQuestie()
	db = db or {}
	db.schema = 3
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	if not shut then
		ns.F.cog:Click()
		WOW.Advance(1)
	end
	return ns
end

-- How much of f shows, all it stands on counted.
local function shows(f)
	local a = 1
	while f and f ~= UIParent do
		if not f:IsShown() then
			return 0
		end
		a = a * f:GetAlpha()
		if f._ignoreAlpha then
			break
		end
		f = f:GetParent()
	end
	return a
end

-- The rows on show, what they stand for: { row, y } by key.
local function rows(ns)
	local out = {}
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data then
			out[ns.Logic.RowKey(row.data)] = row
		end
	end
	return out
end

-- Every row frame of the list that shows at all, of any copy.
local function every(ns)
	local out = {}
	for _, f in ipairs({ ns.F.listArea:GetChildren() }) do
		if f.data and f.level and shows(f) > 0 then
			out[#out + 1] = f
		end
	end
	return out
end

-- As a log opened with the same settings saved: every row's place, size, words, and nothing on its way.
local function settled(ns, what)
	T.ok(ns.Resting(), what .. ": nothing runs")
	local fresh = {}
	for _, row in ipairs(every(ns)) do
		fresh[#fresh + 1] = row
		T.near(row:GetAlpha(), 1, 1e-6, what .. ": a row whole")
	end
	local n = 0
	for _, row in pairs(rows(ns)) do
		n = n + 1
		T.eq(row:GetFrameLevel(), ns.F.listArea:GetFrameLevel() + 1, what .. ": at its own level")
	end
	T.eq(#fresh, n, what .. ": one list, no other copy")
	T.eq(ns.F.listArea:GetFrameLevel(), ns.F.listHolder:GetFrameLevel() + ns.F.listArea.raise, what .. ": the area too")
end

T.test("the headings' look changes: quests hold still at full strength, only the headings go over; then one list again", function()
	local ns = open()
	local before = rows(ns)
	ns.KeepSettings({ texHeads = "paper" })
	local quests = 0
	for frame = 1, 12 do
		local best = {}
		for _, row in ipairs(every(ns)) do
			local key = ns.Logic.RowKey(row.data)
			best[key] = math.max(best[key] or 0, shows(row))
		end
		for key, row in pairs(before) do
			if row.kind == "quest" and best[key] then
				quests = quests + 1
				T.near(best[key], 1, 1e-6, "frame " .. frame .. ": " .. key .. " never dips")
			elseif best[key] then
				T.ok(best[key] > 0.45, "frame " .. frame .. ": " .. key .. " never thin: " .. best[key])
			end
		end
		WOW.Advance(0.01)
	end
	T.ok(quests > 20, "fixture: quests seen " .. quests)
	T.ok(not ns.Resting(), "still on its way")
	WOW.Advance(SOON)
	settled(ns, "there")
	T.eq(ns.Setting("texHeads"), "paper")
	T.eq(#ns.errors, 0)
end)
-- every row fades when the headings change
T.catches("elseif same.Row(old, row)", "elseif false")

T.test("no jump from one frame to the next: a row that goes over is never much stronger or fainter a hundredth of a second later", function()
	local ns = open()
	ns.KeepSettings({ texHeads = "line" })
	WOW.Advance(0.03)
	local was = {}
	for i = 1, 40 do
		if i == 6 then
			ns.KeepSettings({ texHeads = "map" }) -- turned round half way
		elseif i == 12 then
			ns.KeepSettings({ texHeads = "line" })
		end
		for _, row in ipairs(every(ns)) do
			local a = shows(row)
			if was[row] then
				T.ok(math.abs(a - was[row]) < 0.45, "step " .. i .. ": " .. was[row] .. " to " .. a)
			else
				T.ok(a < 0.45 or i == 1, "step " .. i .. ": come out of nothing at " .. a)
			end
		end
		was = {}
		for _, row in ipairs(every(ns)) do
			was[row] = shows(row)
		end
		WOW.Advance(0.01)
	end
	WOW.Advance(SOON)
	settled(ns, "there")
end)
-- the list stays at the levels it goes over at
T.catches("\tunstack()\nend\n", "end\n")

T.test("another size, another order, headings: they go over and end as a list drawn so from the start", function()
	local ns = open()
	local function same(what)
		WOW.Advance(1)
		settled(ns, what)
		ns.S.listPos = 0 -- (a size keeps the picked quest in view)
		ns.DrawRows()
		local db = {}
		for k, v in pairs(ns.db) do
			db[k] = v
		end
		local mine = {}
		for key, row in pairs(rows(ns)) do
			mine[key] = { row.y, row:GetHeight(), row.kind }
		end
		return mine, db
	end
	ns.KeepSettings({ listGap = 4 })
	ns.KeepSettings({ texHeads = "line" })
	ns.KeepSettings({ zoneFirst = true })
	local mine, db = same("three at once")
	T.eq(#ns.errors, 0)
	local other = open(db, true)
	local n = 0
	for key, row in pairs(rows(other)) do
		n = n + 1
		T.ok(mine[key], key .. ": there")
		T.near(mine[key][1], row.y, 1e-6, key .. ": its place")
		T.near(mine[key][2], row:GetHeight(), 1e-6, key .. ": its height")
	end
	T.ok(n > 5, "fixture")
end)

T.test("a theme's colours go from one to the next, none past either; a third picked on the way starts from what shows", function()
	local ns = open()
	local C = ns.C
	local a = { C.gold[1], C.gold[2], C.gold[3] }
	ns.SetLook("midnight")
	T.near(C.gold[1], a[1], 1e-6, "the click's own frame: as it was")
	WOW.Advance(0.03)
	local mid = { C.gold[1], C.gold[2], C.gold[3] }
	T.ok(math.abs(mid[1] - a[1]) + math.abs(mid[2] - a[2]) + math.abs(mid[3] - a[3]) > 0.01, "on its way")
	ns.SetLook("wine")
	T.near(C.gold[1], mid[1], 1e-6, "from what shows")
	T.near(C.gold[3], mid[3], 1e-6)
	WOW.Advance(SOON)
	local wine = { C.gold[1], C.gold[2], C.gold[3] }
	T.ok(not C.namesWay and not C.art.warm.grey, "the theme's own art, nothing between")
	settled(ns, "Wine")
	local other = open({ look = "wine" }, true)
	for i = 1, 3 do
		T.near(wine[i], other.C.gold[i], 1e-9, "as Wine opened with")
	end
	T.eq(#ns.errors, 0)
end)
-- a third theme starts from the second whole
T.catches(" = ns.LookWay(run.picks", "(1")

T.test("a theme that has come is drawn whole once more, a part a frame: no frame has the paint and a pane, or two panes", function()
	local ns = open()
	local now, most, drawn = 0, 0, {}
	for _, name in ipairs({ "PaintAll", "RenderList", "RenderDrawer", "RenderXP" }) do
		local fn = ns[name]
		ns[name] = function(...)
			now = now + 1
			drawn[name] = true
			return fn(...)
		end
	end
	ns.SetLook("midnight")
	T.eq(now, 0, "the click's own frame: nothing painted, nothing changed yet")
	for _ = 1, 60 do
		most, now = math.max(most, now), 0
		WOW.Advance(0.01)
	end
	T.eq(most, 1, "one of them a frame")
	T.ok(drawn.RenderList and drawn.RenderDrawer and drawn.RenderXP, "each of them drawn")
	settled(ns, "there")
	drawn = {}
	ns.SetLook("wine")
	WOW.Advance(0.01)
	ns.LandBlend()
	T.ok(drawn.RenderDrawer and drawn.RenderXP, "landed half way: all of it at once")
	drawn = {}
	WOW.Advance(SOON)
	T.eq(next(drawn), nil, "and nothing left to draw")
end)
-- a theme that has come draws the whole window in one frame
T.catches("at = 1\n\t\tafter:Go()", "at = 1\n\t\tlast()")

T.test("another theme's small pictures are painted a few a frame, all of them soon, each in the theme picked last", function()
	local ns = open()
	for i, p in ipairs(ns.OPTION_PAGES) do
		if p.name == "Theme" then
			ns.F.options.nav[i]:Click()
		end
	end
	WOW.Advance(SOON)
	local most, all, painted = 0, 0, 0
	local fn = ns.InLook
	ns.InLook = function(...)
		painted = painted + 1
		return fn(...)
	end
	ns.SetLook("midnight")
	ns.Opt.Refresh()
	T.eq(painted, 0, "none in the click's own frame")
	WOW.NextFrame()
	ns.SetLook("wine")
	ns.Opt.Refresh()
	for _ = 1, 12 do
		most, all, painted = math.max(most, painted), all + painted, 0
		WOW.NextFrame()
	end
	T.ok(most > 0 and most <= ns.Layout.opt.pics, "at most " .. most .. " a frame")
	T.ok(all >= 8, "every one: " .. all) -- the eight buttons; a corner is its own theme's
	T.eq(painted, 0, "and no more")
	WOW.Advance(SOON)
	T.ok(ns.Resting())
end)
-- another theme paints fourteen pictures in the click's frame
T.catches("if first or now then", "if true then")

T.test("a strength goes from value to value; the list's ground from one picture to another; both as saved in the end", function()
	local ns = open({ texList = "book", texHeads = "line", openMaps = false }) -- its picture whole behind the list
	ns.KeepSettings({ texHeadsStrong = 20 })
	WOW.Advance(0.03)
	local v = ns.Setting("texHeadsStrong")
	T.ok(v < 90 and v > 20, "on its way: " .. v)
	T.eq(ns.db.texHeadsStrong, 20, "saved at once")
	WOW.Advance(SOON)
	T.eq(ns.Setting("texHeadsStrong"), 20)
	local s = ns.F.listSurf
	local function file()
		return s.art and s.art:IsShown() and tostring(s.art:GetTexture()):match("(%w+)$") or "none"
	end
	local book = file()
	ns.KeepSettings({ texList = "lionTop" })
	T.eq(file(), book, "the click's own frame: the old one")
	WOW.Advance(SOON)
	T.ok(file() ~= book and file() ~= "none", "then the new")
	T.ok(ns.Resting())
end)

T.test("shut, at once: nothing on its way; and a quest opened, or the log shut, half way: all of it there first", function()
	local ns = open(nil, true)
	ns.KeepSettings({ texHeads = "line" })
	settled(ns, "the settings shut")
	ns.SetLook("wine")
	T.ok(not ns.C.kindsWay and ns.Resting(), "a theme too")
	ns = open()
	ns.KeepSettings({ texHeads = "line" })
	ns.SetLook("wine")
	WOW.Advance(0.03)
	T.ok(#every(ns) > 0 and not ns.Resting(), "on its way")
	ns.Hide()
	T.ok(not ns.C.kindsWay, "the log shut: there")
	ns.Show()
	WOW.Advance(SOON)
	settled(ns, "opened again")
	T.eq(ns.Setting("texHeads") .. " " .. ns.Look(), "line wine")
	T.eq(#ns.errors, 0)
end)
-- the log shut half way keeps two lists
T.catches("ns.LandBlend()\n\tif cover", "if cover")

T.test("the list's side: behind the settings, which cover both sides first and draw back after", function()
	local ns = open()
	local p = ns.F.options
	local function box()
		local l, _, r = WOW.AbsRect(p)
		return l, r
	end
	local function edge()
		return (WOW.AbsRect(ns.F.list))
	end
	local l0, r0 = box()
	local list = edge()
	ns.KeepSettings({ mapSide = "left" })
	for _ = 1, 60 do
		local now = edge()
		if now ~= list then
			break
		end
		WOW.Advance(0.01)
	end
	local l, r = box()
	local wl, _, wr = WOW.AbsRect(ns.F.list)
	T.ok(edge() ~= list, "the list on its other side")
	T.ok(wl >= l - 6 and wr <= r + 6 and r - l > 1.3 * (r0 - l0), "under the settings as it came")
	WOW.Advance(1)
	l, r = box()
	T.near(r - l, r0 - l0, 1, "drawn back to their width")
	T.ok(l > select(3, WOW.AbsRect(ns.F.list)) - 6, "beside the list again")
	T.ok(ns.Resting())
	T.eq(#ns.errors, 0)
end)
-- the list changes sides in plain sight
T.catches("if not ns.CoverSides(redraw) then\n\t\t\tredraw()\n\t\tend", "redraw()")
