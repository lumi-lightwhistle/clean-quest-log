-- chainrows: the drawer's chain (renderDrawer 667, detailHTML 657) against the mock's measured boxes
-- (tests/fixtures/boxes.lua) to 0.5 units: heading, sum, rule, rows, icons, the expanded step's details and Show on
-- map; the path pieces; row clicks; Show on map (opens the world map, or a toast); scrolling past 404; and the draw
-- order of the rows.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local TOL = 0.5
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true } })
	ns.Show()
	-- The stub draws every string on one line; the two objectives these states show wrap to three lines in the mock
	-- and are clamped to two.
	ns.F.chainDetail.ob.GetNumLines = function()
		return 3
	end
	ns.RenderDrawer()
	WOW.Advance(0.3)
	return ns
end

-- A region's box in window units: x, y (down), w, h.
local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function near(a, b, what)
	T.near(a, b, TOL, what)
end

-- The fixture keeps JSON's u-escapes, which Lua 5.1 reads as plain letters ("u00b7"): back to UTF-8.
local function txt(s)
	return (s:gsub("u00b7", "\194\183"):gsub("u203a", "\226\128\186"))
end

local function at(ns, region, m, what, fields)
	T.ok(m, "mock box for " .. what)
	local g = box(ns, region)
	for _, f in ipairs(fields or { "x", "y", "w", "h" }) do
		near(g[f], m[f], what .. "." .. f)
	end
	return g
end

-- A text's line box top from its font string (placed half a leading below the line box's top).
local function lineTop(ns, fs, size, lh)
	return box(ns, fs).y - (lh - size) / 2
end

-- The mock's chain rows in order: { key, state } for div#din>div.cr.<state>:<n>.
local function mockRows(boxes)
	local out = {}
	for key, b in pairs(boxes) do
		local state, n = key:match("^div#din>div%.cr%.(%a+):(%d+)$")
		if state then
			out[#out + 1] = { key = key, state = state, n = tonumber(n), box = b }
		end
	end
	table.sort(out, function(a, b)
		return a.n < b.n
	end)
	return out
end

local function checkState(state, sel)
	local D = B.states[state].boxes
	local ns = open(sel)
	local F, L = ns.F, ns.Layout
	T.eq(ns.DrawerIsOpen(), true)
	at(ns, F.drawer, D["div#dr>div.dbox:0"], "drawer box")
	at(ns, F.drawerInner, D["div#din"], "inner panel")
	local H, CH = F.chainHead, L.chain
	local dh, span = D["div#din>div.dh:0"], D["div#din>div.dh:0>span"]
	near(box(ns, H.title).x, dh.x, "heading x")
	near(lineTop(ns, H.title, CH.head.font, CH.head.lh), dh.y, "heading top")
	local sb = box(ns, H.step)
	near(sb.x + sb.w, span.x + span.w, "step count's right edge")
	near(lineTop(ns, H.step, CH.step.font, CH.step.lh), span.y, "step count top")
	T.eq(H.step:GetText(), span.text)
	local ds = D["div#din>div.ds:1"]
	near(box(ns, H.sum).x, ds.x, "sum x")
	near(lineTop(ns, H.sum, CH.sum.font, CH.sum.lh), ds.y, "sum top")
	T.eq(H.sum:GetText(), ds.text)
	at(ns, H.rule, D["div#din>div.dl:2"], "rule")

	local rows = mockRows(D)
	T.ok(#rows >= 6, "mock rows found")
	for i, m in ipairs(rows) do
		local row = F.chainRows[i]
		T.ok(row and row:IsShown(), "row " .. i .. " shown")
		T.eq(row.data.state, m.state, "row " .. i .. " state")
		at(ns, row, m.box, "row " .. i)
		at(ns, row.icon, D[m.key .. ">i.ci"], "row " .. i .. " icon")
		local ct = D[m.key .. ">span.ct"]
		local tb = box(ns, row.text)
		near(tb.x, ct.x, "row " .. i .. " text x")
		near(tb.y + tb.h / 2, ct.y + ct.h / 2, "row " .. i .. " text centre")
		T.eq(row.text:GetText(), ct.text, "row " .. i .. " text")
		T.eq(row.band:IsShown(), m.state == "current", "row " .. i .. " band")
	end
	T.ok(not F.chainRows[#rows + 1] or not F.chainRows[#rows + 1]:IsShown(), "no extra row")

	-- The expanded step's details
	local cdKey
	for key in pairs(D) do
		if key:match("^div#din>div%.cd:%d+$") then
			cdKey = key
		end
	end
	local d = F.chainDetail
	T.ok(d:IsShown(), "details shown")
	at(ns, d, D[cdKey], "details")
	local Dt = L.chain.detail
	local function line(fs, key, what)
		local m = D[cdKey .. ">" .. key]
		T.ok(m, "mock " .. key)
		near(box(ns, fs).x, 867, what .. " x")
		near(lineTop(ns, fs, Dt.font, Dt.lh), m.y, what .. " top")
		return m
	end
	local loc = line(d.loc, "div.loc:0", "place line")
	T.eq(d.loc:GetText(), txt(loc.text))
	local k = line(d.startK, "div:1>span.k:0", "Starts")
	T.eq(d.startK:GetText(), k.text)
	T.eq(d.startV:GetText(), D[cdKey .. ">div:1>span.v:1"].text)
	local kb, vb = box(ns, d.startK), box(ns, d.startV)
	near(vb.x, kb.x + kb.w + 5, "value 5 after its key")
	T.eq(d.startLoc:GetText(), line(d.startLoc, "div.loc:2", "start place").text)
	T.eq(d.endK:IsShown(), false, "no Ends line: the same NPC")
	line(d.rewardK, "div:3>span.k:0", "Reward")
	T.eq(d.rewardV:GetText(), D[cdKey .. ">div:3>span.v:1"].text)
	local ob = D[cdKey .. ">div.ob:4"]
	near(lineTop(ns, d.ob, Dt.font, Dt.lh), ob.y, "objective top")
	near(box(ns, d.ob).h, ob.h, "objective clamped to two lines")
	local mb = at(ns, d.map, D[cdKey .. ">span.btn.mapb"], "Show on map", { "x", "y", "h" })
	local cap = ns.RedCap(16)
	near(mb.w, d.map.label:GetStringWidth() + 6 + 2 * cap, "Show on map width")
	return ns, rows
end

T.test("default state (6184): heading, rows and details at the mock's boxes", function()
	checkState("default", 6184)
end)

T.test("long chain (3509): 19 steps in 16 rows, details, the box held at 404 and scrolling", function()
	local ns, rows = checkState("longchain", 3509)
	T.eq(#rows, 16)
	T.eq(#ns.SelectedChain().rows, 16)
	T.eq(ns.SelectedChain().total, 19)
	local F = ns.F
	T.ok(F.drawerThumb:IsShown(), "thumb shown")
	near(box(ns, F.drawerThumb).x, 1065.33, "thumb at the panel's right edge")
	near(box(ns, F.drawerThumb).w, 8.67, "thumb width")
	-- the wheel scrolls three rows a notch, clamped at both ends
	local row1 = box(ns, F.chainRows[1]).y
	F.drawerBody:GetScript("OnMouseWheel")(F.drawerBody, -1)
	near(box(ns, F.chainRows[1]).y, row1 - 54, "one notch down")
	for _ = 1, 20 do
		F.drawerBody:GetScript("OnMouseWheel")(F.drawerBody, -1)
	end
	local total = F.drawerTotal
	near(ns.S.drawerOff, total - 404, "clamped at the bottom")
	local tb = box(ns, F.drawerThumb)
	near(tb.y + tb.h, 79 + 404, "thumb at the bottom")
	-- a new quest starts at the top
	ns.SelectQuest(6184)
	T.eq(ns.S.drawerOff, 0)
	T.eq(F.drawerThumb:IsShown(), false, "short chain: no thumb")
end)

T.test("path pieces: green where walked, dotted ahead, ends hidden; rings on future rows", function()
	local ns = open(6184)
	local F = ns.F
	local dot = ns.MEDIA .. "PathDot"
	local function kind(t)
		if not t:IsShown() then
			return "none"
		end
		return t:GetTexture() == WHITE and "green" or (t:GetTexture() == dot and "dots" or "?")
	end
	-- rows: done, done, current, next (open), future, future
	local want = {
		{ "none", "green" }, { "green", "green" }, { "green", "dots" }, { "dots", "dots" }, { "dots", "dots" },
		{ "dots", "none" },
	}
	for i, w in ipairs(want) do
		local row = F.chainRows[i]
		T.eq(kind(row.up), w[1], "row " .. i .. " above")
		T.eq(kind(row.down), w[2], "row " .. i .. " below")
	end
	T.eq(kind(F.chainDetail.path), "dots", "down the open step's details")
	local r, g, b = F.chainRows[1].down:GetVertexColor()
	T.near(r, 0x3f / 255, 0.002)
	T.near(g, 0x9c / 255, 0.002)
	T.eq(F.chainRows[5].icon:GetTexture(), ns.MEDIA .. "PathRing", "future row ring")
	T.eq(F.chainRows[1].icon:GetTexture(), "Interface\\RaidFrame\\ReadyCheck-Ready")
	T.eq(F.chainRows[3].icon:GetTexture(), "Interface\\ChatFrame\\ChatFrameExpandArrow")
	T.eq(F.chainRows[4].icon:GetTexture(), "Interface\\GossipFrame\\AvailableQuestIcon")
	T.eq(F.chainRows[3].band:GetTexture(), SELBAND)
	-- a done step opened: its details' path is green; the last step opened: no path below it or down its details
	F.chainRows[2]:Click()
	T.eq(kind(F.chainDetail.path), "green")
	F.chainRows[6]:Click()
	T.eq(kind(F.chainDetail.path), "none")
	T.eq(kind(F.chainRows[6].down), "none")
end)

T.test("a row click opens its details, a second click shuts them; the box follows", function()
	local ns = open(6184)
	local F = ns.F
	local h0 = box(ns, F.drawer).h
	T.eq(ns.S.step, 4, "the next step opens first")
	F.chainRows[3]:Click()
	T.eq(ns.S.step, 3)
	near(box(ns, F.chainDetail).y, box(ns, F.chainRows[3]).y + 18, "details under row 3")
	near(box(ns, F.chainRows[4]).y, box(ns, F.chainDetail).y + box(ns, F.chainDetail).h, "row 4 under them")
	F.chainRows[3]:Click()
	T.eq(ns.S.step, -1)
	T.eq(F.chainDetail:IsShown(), false)
	near(box(ns, F.drawer).h, h0 - 131.32, "the box shrinks by the details")
	near(box(ns, F.chainRows[4]).y, box(ns, F.chainRows[3]).y + 18, "rows close up")
	-- a rebuild keeps the choice; a new quest goes back to the default
	ns.RenderAll()
	T.eq(ns.S.step, -1)
	ns.SelectQuest(3509)
	ns.SelectQuest(6184)
	T.eq(ns.S.step, 4)
end)

T.test("Show on map: opens the world map at the zone (no waypoint, no TomTom); a toast when there is no map", function()
	local ns = open(6184)
	local d = ns.F.chainDetail
	WOW.worldMap, ns.lastToast = nil, nil
	local tomtom = false
	TomTom = { AddWaypoint = function()
		tomtom = true
	end }
	d.map:Click()
	T.eq(WOW.worldMap, 28, "the world map opens at Western Plaguelands")
	T.eq(tomtom, false, "TomTom is left alone")
	T.eq(ns.lastToast, nil, "no toast: the open map is the answer")
	TomTom = nil
	-- no map for the zone: a toast and no map
	WOW.worldMap = nil
	T.eq(ns.ShowOnMap({ name = "Lost", zone = "?", zoneID = 999, x = 1, y = 2 }), nil)
	T.eq(WOW.worldMap, nil)
	T.eq(ns.lastToast, "No map position for Lost")
	-- the map refusing to open, or missing: the same toast
	local openMap = OpenWorldMap
	OpenWorldMap = function()
		error("blocked")
	end
	T.eq(ns.ShowOnMap({ name = "Flint", zone = "WPL", zoneID = 28, x = 1, y = 2 }), nil)
	T.eq(ns.lastToast, "No map position for Flint")
	OpenWorldMap = nil
	T.eq(ns.ShowOnMap({ name = "Oslow", zone = "WPL", zoneID = 28, x = 1, y = 2 }), nil)
	T.eq(ns.lastToast, "No map position for Oslow")
	OpenWorldMap = openMap
	-- a step whose giver has no coordinates has no button
	local r = ns.SelectedChain().rows[4]
	local x = r.start.x
	r.start.x = nil
	ns.RenderDrawer()
	T.eq(d.map:IsShown(), false)
	r.start.x = x
end)

T.test("details: margins collapse (place line 3, objective 3 -> 3), Ends shown for another NPC", function()
	local ns = open(6184)
	local d = ns.F.chainDetail
	local r = ns.SelectedChain().rows[4]
	local s, xp = r.start, r.xp
	r.start, r.xp, r["end"] = nil, nil, nil -- (with no giver, an end NPC would show as Ends)
	ns.RenderDrawer()
	local lb, ob = box(ns, d.loc), box(ns, d.ob)
	local Dt = ns.Layout.chain.detail
	local locBottom = lb.y - (Dt.lh - Dt.font) / 2 + Dt.lh
	near(ob.y - (Dt.lh - Dt.font) / 2 - locBottom, 3, "3 between, not 6")
	T.eq(d.startK:IsShown(), false)
	T.eq(d.map:IsShown(), false, "no giver, no map button")
	-- the step ends at someone else: an Ends line and its place
	r.start, r.xp = s, xp
	r["end"] = { name = "Someone Else", zone = "Elsewhere", x = 1.5, y = 2 }
	ns.RenderDrawer()
	T.ok(d.endK:IsShown(), "Ends shown")
	T.eq(d.endV:GetText(), "Someone Else")
	T.eq(d.endLoc:GetText(), "Elsewhere 1.5, 2")
	near(box(ns, d.endK).y, box(ns, d.startLoc).y + Dt.lh + 3, "Ends under the start's place, 3 apart")
end)

T.test("no chain: nothing in the panel, the box shrinks to its padding", function()
	local ns = open(2741)
	local F = ns.F
	T.eq(ns.HasChain(), false)
	T.eq(F.chainHead.title:IsShown(), false)
	T.eq(F.chainDetail:IsShown(), false)
	for _, row in ipairs(F.chainRows) do
		T.eq(row:IsShown(), false)
	end
	near(F.drawer:GetHeight(), 35, "box height: padding only (the mock's 35)")
end)

T.test("draw order: rows and details above the inner panel, all under the face, after a raise too", function()
	local ns = open(3509)
	local F = ns.F
	local function check()
		local inner = F.drawerInner:GetFrameLevel()
		T.eq(F.drawerArea:GetFrameLevel(), inner + 1, "scroll area above the panel's gradient and shade")
		T.eq(F.drawerContent:GetFrameLevel(), inner + 2)
		local face = F.face:GetFrameLevel()
		for i, row in ipairs(F.chainRows) do
			T.eq(row:GetFrameLevel(), inner + 3, "row " .. i .. " above the panel, on the content")
			T.ok(row:GetFrameLevel() < face, "row " .. i .. " under the face")
		end
		T.eq(F.chainDetail:GetFrameLevel(), inner + 3, "details on the content")
		T.eq(F.chainDetail.map:GetFrameLevel(), inner + 4, "the map button above the details")
		T.ok(F.chainDetail.map:GetFrameLevel() < face, "the map button under the face")
		-- the thumb (a texture of the area) never sits under a row: rows end left of it
		local rb, tb = box(ns, F.chainRows[1]), box(ns, F.drawerThumb)
		T.ok(rb.x + rb.w <= tb.x, "rows end left of the thumb")
	end
	check()
	ns.frame:SetFrameLevel(40)
	WOW.Advance(0.1)
	check()
	-- rows made after ApplyLevels (a longer chain later) follow the same rule
	ns.SelectQuest(6184)
	ns.SelectQuest(3509)
	check()
end)
