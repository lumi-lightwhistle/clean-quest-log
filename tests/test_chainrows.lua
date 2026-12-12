-- chainrows (build 2, quest-chain option C round 4, the mock's chainHTML): the pane's header and sub-header, the rows
-- (bead, "[lvl] Title", "+XP", "NPC · Zone", colours, the current row's band), more than three done steps left out,
-- the threads, picking a step, the map slot build 3 fills, scrolling, World map, and the rows' draw order.
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true } })
	ns.Show()
	return ns
end

-- A region's box in window units: x, y (down), w, h.
local function box(ns, region, of)
	local wl, wt = WOW.AbsRect(of or ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function rgb(fs)
	local r, g, b = fs:GetTextColor()
	return { r, g, b }
end

local function sameRGB(got, want, what)
	for i = 1, 3 do
		T.near(got[i], want[i], 1e-6, what)
	end
end

local function rows(ns)
	local out = {}
	for _, row in ipairs(ns.F.chainRows) do
		if row:IsShown() then
			out[#out + 1] = row
		end
	end
	return out
end

T.test("6184: the header, the sub-header and six rows at the mock's places", function()
	local ns = open(6184)
	local F, L, C = ns.F, ns.Layout, ns.C
	T.eq(F.wingHead.zone:GetText(), "Western Plaguelands", "the header names the quest's zone")
	T.eq(F.wingHead.world.label:GetText(), "World map")
	local hb = box(ns, F.wingHead)
	T.near(hb.x, 831.6, 0.01)
	T.near(hb.w, 254.6, 0.01)
	T.ok(F.chainSub:IsShown())
	T.eq(F.chainSub.label:GetText(), "Quest chain")
	T.eq(F.chainSub.step:GetText(), "Step 3 of 6")
	local sb = box(ns, F.chainSub)
	T.near(sb.y, 30.7 + 24.44 + 169.8 + 2.22, 0.01, "sub-header under the map and its rule (build 3)")
	T.near(sb.h, 18, 0.01)
	local list = rows(ns)
	T.eq(#list, 6)
	local want = {
		{ "done", "[60] The First and the Last", "Highlord Bolvar Fordragon \194\183 Stormwind City", nil },
		{ "done", "[60] Honor the Dead", "Master Mathias Shaw \194\183 Stormwind City", nil },
		{ "current", "[60] Flint Shadowmore", "Master Mathias Shaw \194\183 Stormwind City", "+4,950" },
		{ "next", "[60] The Eastern Plagues", "Flint Shadowmore \194\183 Western Plaguelands", "+8,300" },
		{ "future", "[60] The Blightcaller Cometh", "Flint Shadowmore \194\183 Western Plaguelands", "+6,600" },
		{ "future", "[60] Order Must Be Restored", "Highlord Bolvar Fordragon \194\183 Stormwind City", "+9,950" },
	}
	local BEAD = { done = "BeadDone", current = "BeadCurrent", next = "BeadNext", future = "BeadLater" }
	for k, row in ipairs(list) do
		local w = want[k]
		local b = box(ns, row, F.drawerContent)
		T.near(b.x, 4, 0.01, "row " .. k .. " 4 in")
		T.near(b.y, 3 + (k - 1) * 31, 0.01, "row " .. k .. " y")
		T.near(b.w, 254.6 - 8, 0.01, "row " .. k .. " w")
		T.near(b.h, 31, 0.01)
		T.eq(row.title:GetText(), w[2])
		T.eq(row.sub:GetText(), w[3])
		sameRGB(rgb(row.title), C.rowTitle[w[1]], "row " .. k .. " title colour")
		sameRGB(rgb(row.sub), w[1] == "done" and C.rowSubDone or C.paneSec, "row " .. k .. " sub colour")
		T.eq(row.xp:IsShown(), w[4] ~= nil, "row " .. k .. " XP only on steps not done")
		if w[4] then
			T.eq(row.xp:GetText(), w[4])
			sameRGB(rgb(row.xp), C.ice, "XP ice")
		end
		T.eq(row.bead:GetTexture(), ns.MEDIA .. BEAD[w[1]], "row " .. k .. " bead")
		local bb = box(ns, row.bead, row)
		T.near(bb.x, 6 - 0.8, 0.01)
		T.near(bb.y, 5 - 0.8, 0.01)
		T.near(bb.w, 9.6, 0.01, "8 and the 0.8 rim")
		T.eq(row.band:IsShown(), w[1] == "current", "row " .. k .. " band only on the current step")
		local tb = box(ns, row.title, row)
		T.near(tb.x, 21, 0.01)
		T.near(tb.y, 3.2, 0.01)
		local ub = box(ns, row.sub, row)
		T.near(ub.x, 21, 0.01)
		T.near(ub.y, 17.6, 0.01)
	end
	local cur = list[3]
	T.eq(cur.band:GetTexture(), SELBAND)
	local r, g, b = ns.QuestRGB(60)
	local vr, vg, vb = cur.band:GetVertexColor()
	T.near(vr, r, 1e-6, "with light: the quest's colour")
	T.near(vg, g, 1e-6)
	T.near(vb, b, 1e-6)
	ns.SetIdea("light", false)
	vr, vg, vb = cur.band:GetVertexColor()
	T.near(vr, 1, 1e-6, "without light: the orange band")
	T.near(vg, 0.5, 1e-6)
	T.near(vb, 0.25, 1e-6)
end)

T.test("titles are cut to leave 52 for the XP (6 on done rows); the sub line to 6 from the right", function()
	local ns = open(6184)
	local list = rows(ns)
	for k, row in ipairs(list) do
		local room = row.data.state == "done" and 6 or 52
		T.ok(row.title:GetWidth() <= 246.6 - 21 - room + 1e-6, "row " .. k .. " title room")
		T.ok(row.sub:GetWidth() <= 246.6 - 21 - 6 + 1e-6, "row " .. k .. " sub room")
	end
end)

T.test("more than three done steps are left out; three or fewer show", function()
	local ns = open(3509)
	local list = rows(ns)
	T.eq(#list, 7, "nine done steps left out of 16")
	T.eq(list[1].data.state, "current", "the list starts at the current step")
	T.eq(list[1].index, 10)
	ns.SelectQuest(3566) -- three done
	list = rows(ns)
	T.eq(#list, 4)
	T.eq(list[1].data.state, "done")
	T.eq(ns.F.chainEnd, 3 + 4 * 31, "F.chainEnd: where the rows end (build 3's Where to go)")
end)

T.test("threads: solid green after done, gold dots after the current, grey dots after others; path off: none", function()
	local ns = open(6184)
	local C = ns.C
	local list = rows(ns)
	for k, row in ipairs(list) do
		local t = row.thread
		T.eq(t:IsShown(), k < #list, "row " .. k .. ": a thread unless last")
		if k < #list then
			local b = box(ns, t, ns.F.drawerContent)
			T.near(b.x, 13, 0.01, "x 13")
			T.near(b.w, 2, 0.01)
			T.near(b.y, 3 + (k - 1) * 31 + 14.5, 0.01, "from the bead + 1.5")
			T.near(b.h, 20, 0.01, "to the next bead - 1.5")
			local state = row.data.state
			local want = state == "done" and C.thread.done or (state == "current" and C.thread.current)
				or C.thread.future
			local r, g, bb = t:GetVertexColor()
			sameRGB({ r, g, bb }, want, "row " .. k .. " thread colour")
			T.eq(t:GetTexture() == WHITE, state == "done", "solid only after a done step")
		end
	end
	ns.SetIdea("path", false)
	for k, row in ipairs(rows(ns)) do
		T.eq(row.thread:IsShown(), false, "row " .. k .. " no thread")
	end
end)

T.test("a click picks a step, a second lets it go; a new quest clears the pick; the tray follows", function()
	local ns = open(6184)
	local F = ns.F
	local list = rows(ns)
	T.eq(F.trayState, "chain")
	list[4]:Click()
	T.eq(ns.S.pick, 4)
	T.ok(list[4].pickA:IsShown() and list[4].pickEdge:IsShown(), "the picked look")
	T.near(box(ns, list[4].pickEdge, list[4]).w, 1.2, 0.01, "the gold edge")
	T.eq(list[3].pickA:IsShown(), false)
	T.eq(F.trayState, "step")
	list[4]:Click()
	T.eq(ns.S.pick, nil)
	T.eq(F.trayState, "chain")
	list[5]:Click()
	T.eq(ns.S.pick, 5)
	ns.SelectQuest(3509)
	T.eq(ns.S.pick, nil, "a new selected quest lets the pick go")
	ns.S.pick = 99 -- a pick the chain no longer has (the log changed)
	ns.RenderDrawer()
	T.eq(ns.S.pick, nil)
end)

T.test("hover: a white light over the row", function()
	local ns = open(6184)
	local row = rows(ns)[2]
	WOW.RunScript(row, "OnEnter")
	T.ok(row.hover:IsShown())
	WOW.RunScript(row, "OnLeave")
	T.eq(row.hover:IsShown(), false)
end)

T.test("the map slot: everything below follows the map; folding it gives the rows room; scrolling on overflow", function()
	local ns = open(4726)
	local F, L = ns.F, ns.Layout
	T.ok(F.mapSlot.rule:IsShown(), "the gold rule at the slot's foot")
	T.near(box(ns, F.map).h, 169.8, 0.01, "the map at its art's aspect across the pane (254.6 x 683 / 1024)")
	T.near(box(ns, F.chainSub).y, 30.7 + 24.44 + 169.8 + 2.22, 0.01, "the sub-header under the map")
	T.ok(F.drawerThumb:IsShown(), "ten rows under the open map overflow: the thumb shows")
	local rb = box(ns, rows(ns)[1], F.drawerContent)
	T.near(rb.w, 254.6 - L.thumb.w - 8, 0.01, "rows narrower by the thumb")
	local y0 = box(ns, rows(ns)[1]).y
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(box(ns, rows(ns)[1]).y, y0 - 62, 0.01, "one wheel step: 62 (two rows)")
	ns.FoldMap(true)
	T.near(box(ns, F.map).h, 44, 0.01, "folded: the 44 strip")
	T.near(box(ns, F.chainSub).y, 30.7 + 24.44 + 44 + 2.22, 0.01)
	T.ok(F.mapStripLabel:IsShown(), "the strip's label")
	ns.FoldMap(false)
	T.near(box(ns, F.chainSub).y, 30.7 + 24.44 + 169.8 + 2.22, 0.01, "unfolded")
	T.eq(F.mapStripLabel:IsShown(), false)
end)

T.test("World map: opens the world map at the quest's zone", function()
	local ns = open(6184)
	WOW.worldMap, ns.lastToast = nil, nil
	ns.F.wingHead.world:Click()
	T.ok(WOW.worldMap ~= nil or ns.lastToast ~= nil, "a map or a toast")
	T.eq(ns.lastToast == nil, WOW.worldMap ~= nil)
	-- no map for the zone: a toast and no map
	WOW.worldMap = nil
	T.eq(ns.ShowOnMap({ name = "Lost", zoneID = 999 }), nil)
	T.eq(ns.lastToast, "No map position for Lost")
end)

T.test("draw order: rows above the plate, under the seams and the face's chrome, after a raise too", function()
	local ns = open(3509)
	local F = ns.F
	local function check()
		local body = F.drawerBody:GetFrameLevel()
		T.eq(F.drawerArea:GetFrameLevel(), body + 1, "the scroll area above the plate")
		T.eq(F.drawerContent:GetFrameLevel(), body + 2)
		for i, row in ipairs(F.chainRows) do
			T.eq(row:GetFrameLevel(), body + 3, "row " .. i .. " on the content")
			T.ok(row:GetFrameLevel() < F.seams:GetFrameLevel(), "row " .. i .. " under the seams")
		end
	end
	check()
	ns.frame:SetFrameLevel(40)
	WOW.Advance(0.1)
	check()
	ns.SelectQuest(6184)
	ns.SelectQuest(4726) -- more rows made after ApplyLevels follow the same rule
	check()
end)

T.test("the selected quest leaving the log while a step is picked lets the pick go", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.pick, 4)
	WOW.RemoveQuest(6184)
	WOW.Advance(1)
	T.ok(ns.S.sel ~= 6184, "another quest is selected")
	T.eq(ns.S.pick, nil, "the pick went with it")
end)

T.test("the chain rebuilt for the same quest keeps the pick when its rows are the same, lets it go when not", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.pick, 4)
	ns.RenderDrawer()
	T.eq(ns.S.pick, 4, "the same chain keeps it")
	ns.Questie.Reset(true) -- every model rebuild resets the chain cache (a kill credit, build 3's review)
	ns.RenderDrawer()
	T.eq(ns.S.pick, 4, "a new table with the same rows keeps it")
	local Q = ns.Questie
	local keep = Q.Chain
	Q.Chain = function(id)
		local c = keep(id)
		local out = {}
		for k, v in pairs(c) do
			out[k] = v
		end
		out.rows = {}
		for i, r in ipairs(c.rows) do
			out.rows[i] = r
		end
		table.remove(out.rows, 1)
		return out
	end
	ns.RenderDrawer()
	Q.Chain = keep
	T.eq(ns.S.pick, nil, "rows that differ: the pick goes")
	T.eq(ns.F.trayState, "chain")
end)
