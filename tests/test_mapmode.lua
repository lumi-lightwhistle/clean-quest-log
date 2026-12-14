-- mapmode (MM1, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): the second mode beside Lumi's. The boxes (the map
-- 701 x 467.33 flush with the frame, the panel 330 with the list over the page and a grip, mirrored, Lumi's put back
-- exactly), the live switch (title, drawer shut, the map moved into its place and back, the lock only moving), the
-- map zoomed to the quest's place and the breadcrumbs, the grip's drag and reset, the cog's Mode and side radios,
-- Blizzard's maximise, and Map mode saved across a login.
local TOL = 0.01

local AZ, AZ_UI = 16, 1447

-- 92069 in Azshara: a pack of wolves (Questie's places), Ogtinc the turn-in.
local function places(F)
	F.npcs[90001] = { name = "Plague Wolf", zoneID = AZ, spawns = { [AZ] = { { 40, 50 }, { 41, 51 }, { 40.5, 49 } } } }
	F.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
end

local function open(sel, db)
	T.MockLog()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } },
		extra = { [92069] = { objectives = { { { 90001, "Plague Wolf" } }, {}, {} } } } })
	places(F)
	local ns = T.Load({ db = db, cdb = { selected = sel or 92069, drawerWant = true } })
	ns.Show()
	return ns
end

local function rel(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function near(got, want, what)
	for _, k in ipairs({ "x", "y", "w", "h" }) do
		if want[k] then
			T.near(got[k], want[k], TOL, what .. " " .. k)
		end
	end
end

-- Every number in L's boxes, by path.
local function numbers(t, path, out, seen)
	out, seen = out or {}, seen or {}
	if seen[t] then
		return out
	end
	seen[t] = true
	for k, v in pairs(t) do
		local p = path .. "." .. tostring(k)
		if type(v) == "number" then
			out[p] = v
		elseif type(v) == "table" then
			numbers(v, p, out, seen)
		end
	end
	return out
end

----------------------------------------
T.test("the boxes: the map, its band, the panel stacked; mirrored; Lumi's boxes put back exactly", function()
	local ns = T.Load()
	local L = ns.Layout
	local before = numbers(L, "L")
	L.SetMode("map", { side = "right" })
	local B = L.mmBox
	T.near(L.win.w, 1048.3, TOL, "the window: map, seam, panel and the frame")
	T.near(L.win.h, 558, TOL, "Lumi's default height")
	near(B.map, { x = 6.1, y = 535.2 - 467.33, w = 701, h = 467.33 }, "the map flush left, its foot the panes' foot")
	near(B.band, { x = 6.1, y = 30.7, w = 701, h = 535.2 - 467.33 - 30.7 }, "the crumbs' band")
	T.near(L.sec.c1, 708.8, TOL, "C1 between the map and the panel")
	near(L.list, { x = 710.5, y = 55.14, w = 330 }, "the list at the panel's top")
	T.eq(L.list.h, L.SplitHeight(0.4, L.SplitRoom()), "0.4 of the room")
	T.near(B.grip.y, L.list.y + L.list.h, TOL, "the grip under the list")
	T.near(L.page.y, B.grip.y + L.mm.grip.h, TOL, "the page under the grip")
	T.near(L.page.y + L.page.h, L.strip.y - L.sec.seam, TOL, "down to the strip's seam")
	near(L.page, { x = 710.5, w = 330 }, "the page across the panel")
	T.near(L.ps.contentW, 328 - L.ps.padL - L.ps.padR - L.thumb.w, TOL, "the page's text width")
	T.near(L.listHead.tabX - L.listHead.x, L.head.pad, TOL, "the glass a pad in: no ring over the panel")
	T.near(L.close.x, 1048.3 - 24, TOL, "the close box follows the right edge")
	T.near(L.modeBtn.x, 1048.3 - 92, TOL, "the mode button too")
	L.SetMode("map", { side = "left", split = 0.6 })
	B = L.mmBox
	near(L.list, { x = 6.1, w = 330 }, "mirrored: the panel at the left")
	near(B.map, { x = 339.5, w = 701 }, "the map at the right")
	T.near(L.listHead.tabX, 62.11, TOL, "the glass after the ring, as Lumi's")
	T.eq(L.list.h, L.SplitHeight(0.6, L.SplitRoom()))
	L.SetMode("lumi", { widths = L.DEFAULT_WIDTHS, height = L.DEFAULT_HEIGHT })
	local after = numbers(L, "L")
	for p, v in pairs(before) do
		T.near(after[p], v, 1e-9, p .. " put back")
	end
	T.eq(L.mmBox, nil)
end)

T.test("SplitHeight: the share of the room, the list and the page keeping their least", function()
	local L = T.Load().Layout
	local G = L.mm.grip
	T.eq(L.SplitHeight(0.5, 400), 200)
	T.eq(L.SplitHeight(0.01, 400), 160, "an unsaved split: 0.4")
	T.eq(L.SplitHeight(0.1, 400), G.minList, "never under the list's least")
	T.eq(L.SplitHeight(0.9, 400), 400 - G.minPage, "the page keeps its least")
	T.eq(L.ValidSplit(0.95), nil)
	T.eq(L.ValidSplit(0 / 0), nil)
end)

T.test("switching live: the title, the drawer shut, the map moved in and back, the top-left kept", function()
	local ns = open()
	local F, f, L = ns.F, ns.frame, ns.Layout
	T.ok(ns.IsWide(), "Lumi's mode with the pane open")
	local left, top = f:GetLeft(), f:GetTop()
	ns.SetMode("map")
	T.eq(CleanQuestLogDB.mode, "map", "saved")
	T.ok(ns.InMapMode())
	T.eq(ns.IsWide(), false, "the pane shut")
	T.eq(F.drawer:IsShown(), false)
	T.near(f:GetWidth(), 1048.3, TOL, "the window's width")
	T.near(f:GetHeight(), 558, TOL)
	T.near(f:GetLeft(), left, TOL, "the left edge kept")
	T.near(f:GetTop(), top, TOL, "the top kept")
	T.eq(f.TitleContainer.TitleText:GetText(), "Map & Quest Log", "Blizzard's title")
	T.eq(F.pageHead:IsShown(), false, "no page header")
	T.ok(F.mmMap:IsShown() and F.mmBand:IsShown() and F.mmGrip:IsShown() and F.maxBtn:IsShown())
	T.eq(F.map:GetParent(), F.mmMap, "the map moves into Map mode's place")
	for _, k in ipairs(F.knots) do
		T.eq(k:IsShown(), false, "no title knots")
	end
	near(rel(ns, F.mmMap), L.mmBox.map, "the map's place")
	near(rel(ns, F.list), L.list, "the list in the panel")
	near(rel(ns, F.page), L.page, "the page under it")
	ns.SetUnlocked(true)
	T.eq(F.resize.list:IsShown() or F.resize.edge:IsShown() or F.resize.corner:IsShown(), false,
		"unlocked: no resize handles, the title still moves the window")
	ns.SetUnlocked(false)
	ns.SetMode("lumi")
	T.eq(ns.InMapMode(), false)
	T.ok(ns.IsWide(), "the pane's wish opens it again")
	T.eq(F.map:GetParent(), F.mapSlot, "the map back in the pane")
	T.eq(f.TitleContainer.TitleText:GetText(), "Quest Log")
	T.ok(F.pageHead:IsShown())
	T.eq(F.maxBtn:IsShown() or F.mmMap:IsShown(), false)
	T.ok(F.mapFold:IsShown(), "the fold button back")
	T.near(L.win.w, ns.Layout.DEFAULT_WIDTHS.list + ns.Layout.DEFAULT_WIDTHS.page + 17.3, TOL, "Lumi's widths")
	ns.SetUnlocked(true)
	T.ok(F.resize.list:IsShown() and F.resize.edge:IsShown() and F.resize.corner:IsShown(), "the handles back")
end)

T.test("the map at Blizzard's size, zoomed to the quest's place; the crumbs; the turn-in line", function()
	local ns = open(92069, { mode = "map" })
	local F, L = ns.F, ns.Layout
	T.ok(F.map:IsShown())
	T.near(F.map:GetHeight(), 467.33, TOL, "467.33 high")
	T.near(F.mapView.w, 701, TOL)
	T.ok(F.mapView.iw > 701 * 1.5, "zoomed in on the pack")
	T.eq(F.mapFold:IsShown(), false, "never folded")
	local x = 40.3 / 100 * F.mapView.iw - F.mapView.ox
	T.ok(x > 200 and x < 500, "the pack near the middle")
	local text = F.mmBand.text:GetText()
	T.eq(text:sub(1, 5), "World", "the crumbs start at World")
	T.ok(text:find(F.mapCtx.zName, 1, true), "and end at the zone")
	T.eq(F.mmMap.note:IsShown(), false)
	-- the page's turn-in line turns the map to the turn-in; the pane's wish stays
	local want = CleanQuestLogCharDB.drawerWant
	ns.PickTurnin()
	T.eq(ns.S.obj, "end")
	T.eq(ns.IsWide(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, want, "the pane's wish untouched")
	T.near(L.mm.map.w, 701, TOL)
end)

T.test("the grip: a drag trades the list's height for the page's, saved; a double-click puts 0.4 back", function()
	local ns = open(92069, { mode = "map" })
	local F, L = ns.F, ns.Layout
	local g = F.mmGrip
	local h0 = L.list.h
	WOW.cursorY = 300
	g:GetScript("OnMouseDown")(g, "LeftButton")
	WOW.cursorY = 260 -- 40 units down
	WOW.NextFrame()
	T.near(L.list.h, h0 + 40, TOL, "the list 40 taller")
	near(rel(ns, F.list), { h = h0 + 40 }, "the list frame follows")
	near(rel(ns, F.page), L.page, "the page follows")
	g:GetScript("OnMouseUp")(g)
	T.near(CleanQuestLogDB.mapSplit, (h0 + 40) / L.SplitRoom(), 1e-6, "saved")
	WOW.Advance(1)
	g:GetScript("OnMouseDown")(g, "LeftButton")
	g:GetScript("OnMouseUp")(g)
	g:GetScript("OnMouseDown")(g, "LeftButton")
	T.eq(CleanQuestLogDB.mapSplit, nil, "the default is not saved")
	T.eq(L.list.h, h0, "0.4 again")
end)

T.test("the cog: Mode radios, Map mode options > Quest log side; each shuts the menu", function()
	local items = {}
	local function root(list)
		local r = {}
		function r:CreateTitle(t)
			list[#list + 1] = { kind = "t", text = t }
		end
		function r:CreateDivider() end
		function r:CreateCheckbox() end
		function r:CreateButton(t)
			local sub = {}
			list[#list + 1] = { kind = "b", text = t, items = sub }
			return root(sub)
		end
		function r:CreateRadio(t, isSel, setSel)
			list[#list + 1] = { kind = "r", text = t, isSel = isSel, setSel = setSel }
			return { SetEnabled = function() end }
		end
		return r
	end
	MenuResponse = { Refresh = 2, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		gen(owner, root(items))
	end }
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local function find(list, text)
		for _, it in ipairs(list) do
			if it.text == text then
				return it
			end
		end
	end
	T.eq(items[2].text, "Mode")
	local lumi, map = find(items, "Lumi's mode"), find(items, "Map mode")
	T.ok(lumi.isSel() and not map.isSel(), "Lumi's mode by default")
	T.eq(map.setSel(), MenuResponse.CloseAll)
	T.ok(ns.InMapMode() and map.isSel())
	local side = find(find(items, "Map mode options").items, "Quest log side")
	local right, left = find(side.items, "Right, map on the left"), find(side.items, "Left, map on the right")
	T.ok(right.isSel(), "right by default")
	T.eq(left.setSel(), MenuResponse.CloseAll)
	T.eq(CleanQuestLogDB.mapSide, "left")
	T.near(rel(ns, ns.F.mmMap).x, 339.5, TOL, "mirrored at once")
	T.near(rel(ns, ns.F.list).x, 6.1, TOL)
	lumi.setSel()
	T.eq(ns.InMapMode(), false)
end)

T.test("maximise: Blizzard's own button's path, the world map full screen on the zone shown", function()
	local calls = {}
	WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
	WorldMapFrame:Hide()
	function WorldMapFrame.HandleUserActionMaximizeSelf(self)
		calls[#calls + 1] = "max"
		self:Show()
	end
	function WorldMapFrame.SetMapID(_, id)
		calls[#calls + 1] = id
	end
	local ns = open(92069, { mode = "map" })
	local b = ns.F.maxBtn
	b:GetScript("OnClick")(b)
	T.eq(ns.frame:IsShown(), false, "this window shuts")
	T.eq(calls[1], "max")
	T.eq(calls[2], AZ_UI, "the zone shown here")
end)

T.test("Map mode saved: the window opens in it after a login; unknown values dropped", function()
	local ns = open(92069, { mode = "map", mapSide = "left", mapSplit = 0.55 })
	T.ok(ns.InMapMode())
	T.eq(ns.MapSide(), "left")
	T.eq(ns.Layout.list.h, ns.Layout.SplitHeight(0.55, ns.Layout.SplitRoom()))
	ns = open(92069, { mode = "lumi?", mapSide = "up", mapSplit = 2 })
	T.eq(ns.InMapMode(), false)
	T.eq(CleanQuestLogDB.mode, nil)
	T.eq(CleanQuestLogDB.mapSide, nil)
	T.eq(CleanQuestLogDB.mapSplit, nil)
end)
