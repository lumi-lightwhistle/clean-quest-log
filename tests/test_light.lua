-- light (round 44 part 5, the user's picks, 22 Dec 2026, docs/decisions/map-light.md): the map highlight (UI/Frame/MapLight.lua,
-- MapShade.lua, MapGo.lua, MapSmall.lua, MapBack.lua, UI/Drawer/Map/LightRules.lua, UI/Page/PageLamp.lua). The darkness's
-- grid (pure): dark but for the places, no gap and no overlap. A person or a goal pointed at lit on the docked map; clicked:
-- the map there, the quest's own ping, then the light gone by itself, the turn-in's mark kept till the page closes, a
-- button back to the zone it was turned from; what lets it go early; an unfinished quest's mark grey with its note; the
-- small map for a place in another zone, under the chain panel or out of view; a row of the list.

local AZ, AZ_UI = 16, 1447
local DESO, DESO_UI = 405, 1443
local CW, CH = 1002, 668

----------------------------------------
-- The darkness (pure)
----------------------------------------
local S = { cell = 16, inner = 32, outer = 86 }

-- The share dark at x, y on the pieces g (n of them), and how many cover it.
local function shareAt(g, n, x, y)
	local t, over = nil, 0
	for i = 0, n - 1 do
		local x0, y0, x1, y1, a, b, c, d = unpack(g, i * 8 + 1, i * 8 + 8)
		if x >= x0 and x < x1 and y >= y0 and y < y1 then
			local u, v = (x - x0) / (x1 - x0), (y - y0) / (y1 - y0)
			t, over = (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v, over + 1
		end
	end
	return t and math.max(0, math.min(1, t)) or 0, over
end

T.test("the darkness: clear round a place, whole from the outer ring on, once everywhere, few pieces", function()
	T.MockLog()
	local grid = T.Load().Logic.ShadeGrid
	local g = {}
	local n = grid(g, { { 50, 50 } }, CW, CH, S)
	local X, Y = CW / 2, CH / 2
	T.eq(shareAt(g, n, X, Y), 0, "clear on the place")
	T.eq(shareAt(g, n, X + 20, Y + 10), 0, "and round it")
	T.eq(shareAt(g, n, 3, 3), 1, "dark in the corner")
	T.eq(shareAt(g, n, CW - 1, CH - 1), 1, "to the last pixel: the cells cut at the map's edge")
	T.near(shareAt(g, n, X + 59, Y), 0.5, 0.06, "half way between the two rings")
	for x = 1, CW - 1, 13 do
		for y = 1, CH - 1, 11 do
			local d = math.sqrt((x - X) ^ 2 + (y - Y) ^ 2)
			local t, over = shareAt(g, n, x, y)
			T.ok(over <= 1, "no piece over another at " .. x .. ", " .. y)
			T.ok(over == 1 or d < 40, "none missing at " .. x .. ", " .. y)
			if d > 86 + 20 then
				T.eq(t, 1, "dark at " .. x .. ", " .. y)
			end
		end
	end
	T.ok(n < 160, "the dark part joined to a few pieces: " .. n)
	T.eq(grid(g, {}, CW, CH, S), 1, "no place: one piece over all")
	T.eq(shareAt(g, 1, 500, 300), 1)
	-- the other way round, a light on the places; its table used again
	n = grid(g, { { 50, 50 }, { 52, 50 } }, CW, CH, S, true)
	T.eq(shareAt(g, n, X, Y), 1, "lit on the place")
	T.eq(shareAt(g, n, 3, 3), 0, "nothing elsewhere")
	T.ok(n < 170, "nothing drawn there: " .. n)
	-- a place at the map's edge, and one past it (Questie's data)
	T.eq(shareAt(g, grid(g, { { 0, 0 } }, CW, CH, S), 5, 5), 0)
	T.eq(grid(g, { { -30, 140 } }, CW, CH, S), 1, "off the map: all dark")
end)

T.test("the label: under what it names, over it at the map's foot, whole on the map and clear of the chain panel", function()
	T.MockLog()
	local at = T.Load().Logic.LabelAt
	local B = { x0 = 0, x1 = 697, h = 465 }
	T.same({ at(300, 100, 130, 80, 40, B, 4, 5) }, { 260, 134 }, "under, its middle")
	T.same({ at(300, 400, 440, 80, 40, B, 4, 5) }, { 260, 356 }, "no room under: over")
	T.same({ at(10, 100, 130, 80, 40, B, 4, 5) }, { 5, 134 }, "in from the left side")
	T.same({ at(690, 100, 130, 80, 40, B, 4, 5) }, { 612, 134 }, "and from the right")
	T.same({ at(450, 100, 130, 80, 40, { x0 = 0, x1 = 461, h = 465 }, 4, 5) }, { 376, 134 }, "clear of the chain panel")
end)

T.test("a clicked place's light: whole for 1 s, then gone over another, slowly at both ends", function()
	T.MockLog()
	local left = T.Load().Logic.LightLeft
	local A = { dark = 1, back = 1 }
	T.eq(left(0, A), 1)
	T.eq(left(1, A), 1)
	T.near(left(1.1, A), 0.976, 0.001, "slowly at first")
	T.near(left(1.5, A), 0.5, 1e-9, "half way")
	T.near(left(1.9, A), 0.024, 0.001)
	T.eq(left(2, A), 0)
	T.eq(left(60, A), 0)
end)

----------------------------------------
-- The add-on with a docked map
----------------------------------------
-- 92069 in Azshara: its first goal's bears (two clusters) there, Ogtinc its turn-in, not ready; 3509's beasts and its turn-in in
-- Desolace; 6804 ready, its turn-in in Azshara.
local function questie()
	local F = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI, [DESO] = DESO_UI } }, extra = {
		[92069] = { objectives = { { { 90001, "Claws of the Great Bear" } }, {}, {} } },
		[3509] = { name = "The Name of the Beast", questLevel = 58, zoneOrSort = DESO,
			objectives = { { { 90003, "Beast" } }, {}, {} }, finishedBy = { { 99002 }, {}, {} } },
		[6804] = { name = "Poisoned Water", questLevel = 56, zoneOrSort = AZ, finishedBy = { { 99001 }, {}, {} } },
	} })
	F.npcs[90001] = { name = "Great Bear", zoneID = AZ, spawns = { [AZ] = { { 40, 50 }, { 41, 51 }, { 70, 20 } } } }
	F.npcs[90003] = { name = "Beast", zoneID = DESO, spawns = { [DESO] = { { 30, 30 } } } }
	F.npcs[99001] = { name = "Ogtinc", zoneID = AZ, spawns = { [AZ] = { { 42.4, 42.6 } } } }
	F.npcs[99002] = { name = "Maurin", zoneID = DESO, spawns = { [DESO] = { { 60, 40 } } } }
	F.quests[92069] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ,
		preQuestSingle = {}, preQuestGroup = {}, childQuests = {}, startedBy = { {}, {}, {} },
		finishedBy = { { 99001 }, {}, {} } }
	Questie = Questie or {}
	Questie.ICON_TYPE_COMPLETE, Questie.ICON_TYPE_INCOMPLETE, Questie.ICON_TYPE_AVAILABLE_GRAY = 8, 12, 7
	Questie.usedIcons = { [8] = "complete", [12] = "incomplete", [7] = "gray" }
	return F
end

local function art(ui)
	local tiles = {}
	for i = 1, 12 do
		tiles[i] = ui * 100 + i
	end
	WOW.mapArt[ui] = { layer = { layerWidth = CW, layerHeight = CH, tileWidth = 256, tileHeight = 256 }, tiles = tiles }
end

-- The canvas over the map's slot, k times as large as the whole map, its left and top x, y in from the slot's (units).
local function view(ns, w, k, x, y)
	local c = w.ScrollContainer.Child
	local slot = ns.F.mmMap
	c:SetScale(slot:GetWidth() / CW * (k or 1) * slot:GetEffectiveScale() / c:GetParent():GetEffectiveScale())
	c:SetPoint("TOPLEFT", slot, "TOPLEFT", (x or 0) / c:GetScale(), -(y or 0) / c:GetScale())
end

-- The window on quest id's page (92069), the map docked at its zone. opts: cdb, db, list (the list stays).
local function open(opts)
	opts = opts or {}
	T.MockLog()
	local w = T.FakeMap()
	WOW.mapInfo = { [AZ_UI] = { name = "Azshara", mapType = 3 }, [DESO_UI] = { name = "Desolace", mapType = 3 } }
	art(AZ_UI)
	art(DESO_UI)
	local F = questie()
	if opts.before then
		opts.before(F)
	end
	local ns = T.Load({ db = opts.db, cdb = opts.cdb or { selected = 92069 } })
	if not opts.list then
		ns.OpenSwap(true)
	end
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "docked")
	local c = CreateFrame("Frame", nil, w.ScrollContainer)
	w.ScrollContainer.Child = c
	c:SetSize(CW, CH)
	view(ns, w)
	WOW.NextFrame()
	return ns, w, ns.MapLight
end

local function enter(b)
	b:GetScript("OnEnter")(b)
end
local function leave(b)
	b:GetScript("OnLeave")(b)
end

-- The label's words on the map, "|" between its lines; nil when it doesn't show.
local function label(Li, b)
	b = b or Li.label
	if not (b and b:IsVisible()) then
		return nil
	end
	local out = {}
	for _, k in ipairs({ "title", "line", "note", "act" }) do
		if b[k] and b[k]:IsShown() then
			out[#out + 1] = b[k]:GetText()
		end
	end
	return table.concat(out, "|")
end

local function goalRow(ns)
	for _, b in ipairs(ns.F.pageBlocks.goals) do
		if b:IsShown() and b.where then
			return b
		end
	end
end

----------------------------------------
-- The peek
----------------------------------------
T.test("the turn-in pointed at: the map darker but round them, a grey mark ringed, the game's box of words; left: gone", function()
	local ns, w, Li = open()
	local b, A = ns.F.pageBlocks.metaBtn, ns.Layout.mm.light
	T.eq(Li.dark, nil, "nothing made until something is lit")
	enter(b)
	T.ok(Li.top:IsShown() and Li.dark:IsShown(), "lit at once")
	T.eq(GameTooltip:IsShown(), false, "the map says it: no tooltip as well")
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
	T.eq(Li.label:GetParent(), Li.top)
	-- unfinished: grey, its note grey, no gold light
	T.eq(Li.mark.icon:GetTexture(), "incomplete", "Questie's own grey mark")
	T.eq(Li.mark.icon._calls.SetDesaturated[1], true)
	T.eq(Li.mark.glow:IsShown(), false, "no gold behind it")
	local r, g, bl = Li.mark.ring:GetVertexColor()
	T.near(r, ns.C.mapRingNot[1], 1e-6)
	T.near(bl, ns.C.mapRingNot[3], 1e-6, "its ring grey")
	r, g, bl = Li.label.note:GetTextColor()
	T.near(g, ns.C.note["not"][2], 1e-6, "the note grey")
	-- where: on the canvas, in the window's units at any zoom, over the pins; the darkness under them, over our glows
	local _, rel, _, x, y = Li.mark.icon:GetPoint(1)
	T.eq(rel, Li.top)
	T.near(x, 42.4 / 100 * ns.F.mmMap:GetWidth(), 0.01)
	T.near(-y, 42.6 / 100 * CH * ns.F.mmMap:GetWidth() / CW, 0.01)
	T.near(Li.top:GetEffectiveScale(), ns.F.mmMap:GetEffectiveScale(), 1e-6, "the window's units")
	T.eq(Li.dark:GetFrameLevel(), ns.Layout.mm.marks.level + 4)
	T.ok(Li.top:GetFrameLevel() > 3000, "over every pin")
	T.eq(Li.dark:IsMouseEnabled() or Li.top:IsMouseEnabled() or Li.label:IsMouseEnabled(), false, "clicks pass through")
	T.near(ns.C.mapShade[4], 0.5, 1e-9, "50 % darker (the user's pick, 22 Dec 2026)")
	-- in: from nothing, over 0.14 s
	T.eq(Li.dark:GetAlpha(), 0)
	WOW.Advance(A.fade / 2)
	T.ok(Li.dark:GetAlpha() > 0.2 and Li.dark:GetAlpha() < 0.9, "on its way")
	WOW.Advance(A.fade)
	T.eq(Li.dark:GetAlpha(), 1)
	T.ok(Li.mark.anim:IsPlaying(), "the ring once")
	WOW.FinishAnimations()
	WOW.NextFrame()
	T.eq(Li.mark.anim:IsPlaying(), false, "and not again")
	leave(b)
	T.eq(Li.top:IsShown(), false, "the mark gone at once")
	T.ok(Li.dark:IsShown(), "the darkness fading")
	WOW.Advance(A.fade * 2)
	T.eq(Li.dark:IsShown(), false)
end)

T.test("a quest that can be handed in: the gold mark and ring, its note green", function()
	local ns, w, Li = open({ cdb = { selected = 6804 } })
	enter(ns.F.pageBlocks.metaBtn)
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Ready to turn in")
	T.eq(Li.mark.icon:GetTexture(), "complete")
	T.eq(Li.mark.icon._calls.SetDesaturated[1], false)
	T.ok(Li.mark.glow:IsShown(), "gold behind it")
	local r, g, b = Li.mark.ring:GetVertexColor()
	T.near(b, ns.C.mapRing[3], 1e-6, "its ring gold")
	r, g = Li.label.note:GetTextColor()
	T.near(r, ns.C.note.ready[1], 1e-6)
	T.near(g, 1, 1e-6, "green")
end)

T.test("a goal pointed at: all its places lit under one label; its row's light at 45 %", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	T.near(ns.C.goalHot[4], 0.495, 1e-9, "the picture's 1.1 x 45 %")
	enter(b)
	T.eq(label(Li), "Claws of the Great Bear|0/1 \194\183 Azshara")
	T.eq(#Li.lit.pts, 3, "every place")
	T.eq(Li.mark.icon:IsShown() or Li.mark.ring:IsShown(), false, "no person's mark")
	T.eq(GameTooltip:IsShown(), false)
	local _, _, _, x, y = Li.label:GetPoint(1)
	local W = ns.F.mmMap:GetWidth()
	T.near(x + Li.label:GetWidth() / 2, 55 / 100 * W, 0.01, "the middle of them")
	T.ok(-y > 51 / 100 * CH * W / CW, "under the lowest")
	leave(b)
	T.eq(Li.lit, nil)
end)

T.test("zoomed: the label by what is in view; out of view, the small map; the map can't show it at all: today's tooltip", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	enter(b)
	view(ns, w, 3, -60 / 100 * 3 * 697, 0) -- the far spawn (70, 20) alone in view
	WOW.NextFrame()
	local _, _, _, x = Li.label:GetPoint(1)
	T.near(x + Li.label:GetWidth() / 2, 70 / 100 * 3 * ns.F.mmMap:GetWidth(), 0.01, "under the one in view")
	T.near(Li.top:GetEffectiveScale(), ns.F.mmMap:GetEffectiveScale(), 1e-6, "as large as before")
	view(ns, w, 4, 0, 0) -- none in view
	WOW.NextFrame()
	T.eq(Li.lit, nil)
	T.ok(ns.F.mapSmall:IsShown(), "the small map instead")
	leave(b)
	T.eq(ns.F.mapSmall:IsShown(), false)
	WOW.mapArt[AZ_UI] = nil -- a zone with no art
	enter(b)
	T.eq(ns.F.mapSmall:IsShown(), false)
	T.ok(GameTooltip:IsOwned(b), "the page's tooltip says where")
	leave(b)
end)

----------------------------------------
-- The click
----------------------------------------
-- Questie's icons on the docked map: { quest, Type, ObjectiveIndex, x, y[, map] }.
local function icons(list)
	local child, frames = WorldMapFrame.ScrollContainer.Child, {}
	for i, p in ipairs(list) do
		local name = "QuestieFrame95" .. i
		local f = CreateFrame("Button", name, child)
		f.data, f.x, f.y, f.UiMapID = { Id = p[1], Type = p[2], ObjectiveIndex = p[3] }, p[4], p[5], p[6] or AZ_UI
		frames[p[1]] = frames[p[1]] or {}
		frames[p[1]][name] = name
	end
	local old = QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, m)
		return m == "QuestieMap" and { questIdFrames = frames } or old(self, m)
	end
end

-- The rings playing on the map: "x,y pulses size strength" for each, in order.
local function rung(ns)
	local P, out = ns.MapPing, {}
	for _, s in ipairs(P.root and P.root:IsShown() and P.pool or {}) do
		if s.f:IsShown() and s.rings:IsPlaying() then
			local n = 0
			for _, g in ipairs(s.rings.anims) do
				n = n + (g:IsPlaying() and 1 or 0)
			end
			local _, _, _, x, y = s.f:GetPoint(1)
			local k = s.f:GetScale()
			out[#out + 1] = ("%.1f,%.1f %d %.0f %.2f"):format(x * k / CW * 100, -y * k / CH * 100, n,
				s.rings.tex[1]:GetWidth(), s.f:GetAlpha())
		end
	end
	return table.concat(out, " ")
end

-- Whether the first spot's rings are grey (nil: never said).
local function greys(ns)
	return ns.MapPing.pool[1].rings.grey or false
end

local function run(secs)
	for _ = 1, math.floor(secs / 0.02 + 0.5) do
		WOW.Advance(0.02)
	end
end

T.test("a click on the turn-in: the quest's own ping, once; dark for 1 s, gone over another; their mark stays till the page closes",
	function()
		local ns, w, Li = open()
		local b, A = ns.F.pageBlocks.metaBtn, ns.Layout.mm.light
		WOW.mouseOver[b] = true
		enter(b)
		run(1)
		WOW.FinishAnimations()
		T.ok(Li.mark.ring:IsShown(), "ringed while pointed at")
		b:Click()
		T.eq(#w.queue, 0, "their map shows already: not turned")
		-- the ping the map has: its rings, full, on them; one pulse (the user's pick); no ring of ours round them
		T.eq(rung(ns), "42.4,42.6 1 90 1.00")
		T.eq(ns.MapPing.pool[1].rings.tex[1]:GetTexture(), "Interface\\Minimap\\UI-Minimap-Ping-Expand", "Blizzard's rings")
		T.eq(greys(ns), true, "its rings grey: it can't be handed in")
		T.eq(Li.mark.ring:IsShown() or Li.mark.anim:IsPlaying(), false)
		T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
		T.eq(ns.F.mapBack, nil, "no map to go back to: no button")
		T.eq(ns.S.obj, "end")
		-- its time: whole, then away; the pointer resting on the name doesn't hold it
		run(0.96)
		T.eq(Li.dark:GetAlpha(), 1, "whole for a second")
		T.eq(Li.top:GetAlpha(), 1)
		run(0.54)
		T.near(Li.dark:GetAlpha(), 0.5, 0.04, "half way at 1.5 s")
		T.near(Li.top:GetAlpha(), 0.5, 0.04, "the label with it")
		T.eq(Li.stay:GetAlpha(), 1, "their mark whole")
		run(0.54)
		T.eq(Li.dark:IsShown() or Li.top:IsShown(), false, "the map the user's again")
		T.eq(Li.go or Li.lit, nil)
		T.eq(rung(ns), "", "the ping over")
		run(1)
		T.eq(Li.lit, nil, "the pointer still on the name: not lit again")
		T.ok(b.lit:IsShown(), "the name hot under it")
		-- the mark: grey, on them, no ring, no mouse
		local function stays()
			return Li.stay:IsShown() and Li.stay:GetAlpha() == 1 and Li.stay.mark.icon:IsShown()
		end
		T.ok(stays(), "the \"?\" stays")
		T.eq(Li.stay.mark.icon:GetTexture(), "incomplete")
		T.eq(Li.stay.mark.icon._calls.SetDesaturated[1], true, "grey: it can't be handed in")
		T.eq(Li.stay.mark.ring:IsShown() or Li.stay.mark.glow:IsShown() or Li.stay:IsMouseEnabled(), false)
		view(ns, w, 2, -200, -100)
		WOW.NextFrame()
		local _, _, _, x = Li.stay.mark.icon:GetPoint(1)
		T.near(x, 42.4 / 100 * 2 * ns.F.mmMap:GetWidth(), 0.01, "on them at any zoom")
		-- the name pointed at anew: lit as before
		WOW.mouseOver[b] = nil
		leave(b)
		enter(b)
		T.eq(Li.lit and Li.lit.key, "end:92069")
		leave(b)
		-- fainter while another place is lit
		local g = goalRow(ns)
		enter(g)
		run(0.3)
		T.near(Li.stay:GetAlpha(), A.low, 1e-6)
		leave(g)
		run(0.3)
		T.ok(stays())
		-- Back; another quest; the window shut
		ns.SwapBack()
		WOW.NextFrame()
		T.eq(ns.S.obj, nil, "Back")
		T.eq(Li.stay:IsShown(), false)
		ns.OpenSwap()
		WOW.NextFrame()
		T.eq(Li.stay:IsShown(), false, "the page opened again: not clicked")
		b:Click()
		run(4)
		T.ok(stays())
		ns.SelectQuest(6804)
		WOW.NextFrame()
		T.eq(ns.S.obj, nil, "another quest")
		T.eq(Li.stay:IsShown(), false)
		b:Click()
		T.eq(Li.lit.key, "end:6804")
		T.eq(greys(ns), false, "a ready one's are not")
		run(4)
		T.eq(Li.stay.mark.icon:GetTexture(), "complete", "gold: it can be handed in")
		ns.Hide()
		T.eq(Li.stay:IsShown() or Li.dark:IsShown() or Li.top:IsShown(), false, "nothing left on the game's map")
		T.eq(ns.S.obj, nil, "the window shut")
	end)

T.test("a click on a goal: its own icons of Questie's ping, as a tracker click's; not another goal's or quest's", function()
	local ns, w, Li = open()
	icons({ { 92069, "monster", 1, 40.4, 50.4 }, { 92069, "monster", 1, 70, 20 }, { 92069, "item", 2, 10, 80 },
		{ 92069, "complete", nil, 42.4, 42.6 }, { 6804, "monster", 1, 5, 5 }, { 92069, "monster", 1, 20, 20, DESO_UI } })
	local b = goalRow(ns)
	enter(b)
	b:Click()
	local got = rung(ns)
	T.ok(got == "40.4,50.4 1 90 0.80 70.0,20.0 1 90 0.80" or got == "70.0,20.0 1 90 0.80 40.4,50.4 1 90 0.80", got)
	T.eq(Li.lit.key, "goal:92069:1")
	T.ok(Li.dark:IsShown() and #Li.lit.pts == 3, "the rest dark round every place")
	T.eq(ns.S.obj, nil, "no mark of the turn-in's")
	run(2.04)
	T.eq(Li.lit, nil)
	T.eq(Li.dark:IsShown() or Li.top:IsShown() or Li.stay:IsShown(), false, "nothing of it stays")
	-- the same again: again, from the start; never off
	b:Click()
	run(1.5)
	b:Click()
	T.ok(rung(ns) ~= "", "the ping anew")
	run(0.9)
	T.eq(Li.dark:GetAlpha(), 1, "its time from the last click")
end)

T.test("a goal Questie draws no icons for yet: half a second's wait, dark meanwhile, then on its points", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	b:Click()
	T.eq(rung(ns), "")
	run(0.44)
	T.eq(rung(ns), "", "still looking")
	T.ok(Li.dark:IsShown())
	run(0.12)
	T.eq(#ns.MapPing.pool, 2, "the two near ones ring once")
	T.ok(rung(ns):find("40.0,50.0 1", 1, true), rung(ns))
	run(0.96)
	T.eq(Li.dark:GetAlpha(), 1, "its second from the ping on")
end)

T.test("the clicked line keeps a light behind it, fading with the map's; the page drawn again: in its new place; gone: none", function()
	local ns, w, Li = open()
	local B, on = ns.F.pageBlocks, nil
	local place, hide, shade = ns.PlaceRound, ns.HideRound, ns.ShadeRound
	ns.PlaceRound = function(b, rel, x, y, bw, bh, ...)
		if b.on == B.metaBtn:GetParent() and b ~= B.goalHot and not (b.shade == nil) then
			on = on or {}
			on.b, on.rel, on.x, on.y, on.w, on.h = b, rel, x, y, bw, bh
		end
		return place(b, rel, x, y, bw, bh, ...)
	end
	local function strength()
		return on.b[2]._calls.SetGradient[3].a / ns.C.lineLamp.top[4] -- its top piece as coloured
	end
	B.metaBtn:Click()
	T.ok(on and on.b.shown, "lit")
	T.eq(on.rel, nil)
	T.near(on.x, B.metaBtn.box.x, 1e-6, "behind the name")
	T.near(on.w, B.metaBtn.box.w, 1e-6)
	T.eq(strength(), 1)
	run(1.5)
	T.near(strength(), 0.5, 0.04, "fading with it")
	-- another line: it goes there
	local g = goalRow(ns)
	g:Click()
	T.eq(on.rel, g, "behind the goal's row")
	T.eq(on.w, g.w)
	on.rel = nil
	ns.RenderPage()
	T.ok(on.rel and on.rel:IsShown() and on.b.shown, "the page drawn again: still there")
	run(2.6)
	T.eq(on.b.shown, nil, "gone with the light")
	B.metaBtn:Click()
	T.ok(on.b.shown)
	ns.SelectQuest(6804)
	T.eq(on.b.shown, nil, "another quest's page: none")
	ns.PlaceRound, ns.HideRound, ns.ShadeRound = place, hide, shade
end)

T.test("a goal or the turn-in in another zone: the small map; a click turns the map there; Back to the zone it was", function()
	local ns, w, Li = open()
	w.setMap(DESO_UI) -- the user looks at Desolace
	WOW.NextFrame()
	local b, B = ns.F.pageBlocks.metaBtn, ns.Layout.mm.small
	enter(b)
	local f = ns.F.mapSmall
	T.ok(f:IsShown(), "the small map")
	T.eq(Li.lit, nil, "the docked one as it was")
	T.eq(f.name:GetText() .. "|" .. f.side:GetText() .. "|" .. f.where:GetText() .. "|" .. f.foot:GetText(),
		"Ogtinc|Not finished: 0 of 2 goals|Azshara \194\183 42.4, 42.6|Click to go there")
	T.eq(f.pic.tiles[1]:GetTexture(), AZ_UI * 100 + 1, "Azshara's own art")
	T.eq(f.pic.tiles[1]._calls.SetDesaturated[1], false, "in its colours")
	T.ok(f.mark.icon:IsShown())
	local _, _, _, x, y = f:GetPoint(1)
	local m = ns.Layout.mmBox.map
	T.near(x + f:GetWidth(), m.x + m.w - B.inset, 0.01, "against the page's side of the map")
	T.ok(-y >= m.y and -y + f:GetHeight() <= m.y + m.h, "whole on the map")
	T.eq(GameTooltip:IsShown(), false)
	b:Click()
	T.eq(f:IsShown(), false, "it gives way at once")
	T.eq(ns.S.home, DESO_UI)
	T.eq(w.queue[#w.queue], AZ_UI, "the map turned through the game")
	T.eq(rung(ns), "", "nothing till it comes")
	w.deliver()
	WOW.NextFrame()
	T.eq(Li.lit.key, "end:92069", "lit there")
	T.eq(rung(ns), "42.4,42.6 1 90 1.00", "and pinged there")
	leave(b)
	local back = ns.F.mapBack
	T.ok(back:IsShown())
	T.eq(back.btn.word:GetText(), "Back to Desolace")
	T.eq(ns.S.mapZ, AZ)
	-- a goal clicked there as well: still back to Desolace
	local g = goalRow(ns)
	enter(g)
	T.eq(Li.lit.key, "goal:92069:1", "on the map shown")
	g:Click()
	T.eq(ns.S.home, DESO_UI)
	leave(g)
	T.ok(back:IsShown())
	run(4)
	T.ok(back:IsShown(), "it stays after the light")
	back.btn:Click()
	T.eq(ns.S.home, nil)
	T.eq(ns.S.mapZ, nil)
	T.eq(w.queue[#w.queue], DESO_UI, "back where they were")
	while #w.queue > 0 do
		w.deliver()
	end
	WOW.Advance(1)
	T.eq(back:IsShown(), false)
	T.eq(Li.lit, nil)
	T.eq(w.mapID, DESO_UI, "and it stays there")
	-- a goal's small map; its click
	enter(g)
	T.eq(f.name:GetText() .. "|" .. f.side:GetText() .. "|" .. f.where:GetText() .. "|" .. f.foot:GetText(),
		"Claws of the Great Bear|0/1|Azshara|Click to go there")
	g:Click()
	w.deliver()
	WOW.NextFrame()
	T.eq(Li.lit.key, "goal:92069:1")
	T.ok(back:IsShown())
	-- the page's Back: the button goes with it
	ns.SwapBack()
	WOW.NextFrame()
	T.eq(ns.S.home, nil)
	T.eq(back:IsShown(), false)
end)

T.test("the map turned away by the user: the light goes at once, the map stays theirs; a moment of the game's own is none", function()
	local ns, w, Li = open()
	w.setMap(DESO_UI)
	WOW.NextFrame()
	ns.F.pageBlocks.metaBtn:Click()
	w.deliver()
	run(1.2)
	T.ok(ns.F.mapBack:IsShown())
	w.setMap(DESO_UI)
	WOW.NextFrame()
	T.eq(Li.lit or Li.go, nil, "let go at once")
	T.eq(rung(ns), "", "its ping too")
	T.eq(ns.F.mapBack:IsShown(), false)
	w.setMap(AZ_UI)
	WOW.Advance(1)
	T.ok(ns.F.mapBack:IsShown(), "there and back in a moment: the button still")
	T.ok(Li.stay:IsShown(), "and their mark")
	w.setMap(DESO_UI)
	for _ = 1, 4 do
		WOW.Advance(0.1)
	end
	WOW.RunTimers()
	T.eq(ns.S.home, nil, "the user's own turn")
	T.eq(ns.S.mapZ, nil)
	WOW.Advance(1)
	ns.RenderDrawer()
	T.eq(#w.queue, 0, "the map not turned again")
	T.eq(w.mapID, DESO_UI)
	w.setMap(AZ_UI)
	WOW.NextFrame()
	T.eq(ns.F.mapBack:IsShown(), false, "no way back from where they went themselves")
	T.ok(Li.stay:IsShown(), "their mark on their own map")
end)

T.test("a turn-in in another zone than the quest's, the map turned on by the user: not turned back to the quest's either", function()
	local ns, w = open({ before = function(F)
		F.quests[92069].finishedBy = { { 99002 }, {}, {} } -- Maurin, in Desolace
	end })
	ns.F.pageBlocks.metaBtn:Click()
	w.deliver()
	run(1)
	T.eq(w.mapID, DESO_UI)
	T.eq(ns.F.mapBack.btn.word:GetText(), "Back to Azshara")
	w.setMap(1453)
	for _ = 1, 4 do
		WOW.Advance(0.1)
	end
	WOW.RunTimers()
	T.eq(ns.S.mapZ, nil, "let go")
	WOW.Advance(1)
	ns.RenderDrawer()
	T.eq(#w.queue, 0, "the map not turned again")
	T.eq(w.mapID, 1453)
end)

T.test("the map not there in time: the click let go; no light out of the blue when it comes", function()
	local ns, w, Li = open()
	w.setMap(DESO_UI)
	WOW.NextFrame()
	ns.F.pageBlocks.metaBtn:Click()
	T.ok(Li.go, "waiting for it")
	run(ns.Layout.mm.ping.wait + 0.1)
	T.eq(Li.go, nil, "not for ever")
	w.deliver()
	WOW.NextFrame()
	T.eq(Li.lit, nil)
	T.eq(rung(ns), "")
	T.ok(ns.F.mapBack:IsShown() and Li.stay:IsShown(), "their mark and the way back all the same")
end)

T.test("the map moved or zoomed meanwhile: let go at once, quickly out; the game settling its view first doesn't count", function()
	local ns, w, Li = open()
	local b = ns.F.pageBlocks.metaBtn
	b:Click()
	run(0.1)
	view(ns, w, 1.02, 0, 0)
	run(0.1)
	T.eq(Li.go.cut, nil, "still settling")
	run(0.2)
	view(ns, w, 1.02, -6, 0) -- dragged
	WOW.NextFrame()
	T.ok(Li.go.cut, "let go")
	T.eq(rung(ns), "")
	run(0.12)
	T.ok(Li.dark:GetAlpha() > 0.2 and Li.dark:GetAlpha() < 0.8, "on its way out")
	run(0.2)
	T.eq(Li.dark:IsShown() or Li.top:IsShown(), false)
	T.eq(Li.go, nil)
	T.ok(Li.stay:IsShown(), "their mark stays")
	-- the list hidden: the whole map the user's
	b:Click()
	run(0.5)
	ns.SetListHidden(true)
	run(0.4)
	T.eq(Li.go or Li.lit, nil)
	T.ok(Li.stay:IsShown())
	ns.SetListHidden(false)
	-- another quest's page: quickly out too
	b:Click()
	run(0.5)
	ns.SelectQuest(6804)
	run(0.4)
	T.eq(Li.go or Li.lit, nil)
end)

T.test("zoomed out of their view: a click shows the map whole again, them on it", function()
	local ns, w, Li = open()
	local b = ns.F.pageBlocks.metaBtn
	view(ns, w, 4, 0, 0)
	w.ScrollContainer.targetScrollX = 0.1 -- the game's own view: not the whole map (D.Fits)
	WOW.NextFrame()
	enter(b)
	T.eq(ns.F.mapSmall.foot:GetText(), "Click to show it", "their map shows, not them")
	b:Click()
	T.eq(w.queue[#w.queue], AZ_UI, "their map again, whole")
	T.eq(#w.queue, 2, "by way of another (MapDock.lua's D.Refresh)")
	T.eq(rung(ns), "", "not till they are in view")
	while #w.queue > 0 do
		w.deliver()
	end
	view(ns, w)
	WOW.NextFrame()
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
	T.eq(rung(ns), "42.4,42.6 1 90 1.00")
	T.eq(ns.F.mapSmall:IsShown(), false)
	T.eq(ns.F.mapBack, nil, "the same zone: no button")
	-- in view at the user's zoom: left as it is
	view(ns, w, 2, -200, -200)
	run(1)
	b:Click()
	T.eq(#w.queue, 0, "the user's zoom kept")
	T.eq(Li.lit.key, "end:92069")
end)

T.test("in combat: a place on the map shown works; one the map must turn to does nothing, then or after, and says so", function()
	local ns, w, Li = open({ cdb = { selected = 92069, drawerWant = true } })
	local b = ns.F.pageBlocks.metaBtn
	WOW.EnterCombat()
	b:Click()
	T.eq(Li.lit.key, "end:92069")
	T.eq(rung(ns), "42.4,42.6 1 90 1.00")
	WOW.LeaveCombat()
	ns.SelectQuest(6804)
	run(1)
	w.setMap(DESO_UI)
	run(0.5)
	ns.LeavePlace()
	WOW.EnterCombat()
	WOW.mouseOver[b] = true
	enter(b)
	T.eq(ns.F.mapSmall.foot:GetText(), "The map can't turn in combat")
	b:Click()
	T.eq(ns.S.obj, nil, "nothing")
	T.eq(ns.S.home, nil)
	T.ok(ns.F.mapSmall:IsShown(), "the small map still says where")
	T.eq(ns.MapDock.owed, nil, "nothing owed")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(ns.F.mapSmall.foot:GetText(), "Click to go there")
	WOW.mouseOver[b] = nil
	leave(b)
	WOW.NextFrame()
	T.eq(#w.queue, 0)
	T.eq(w.mapID, DESO_UI, "the map stays")
	-- the way back, in combat
	b:Click()
	w.deliver()
	WOW.EnterCombat()
	ns.lastToast = nil
	ns.F.mapBack.btn:Click()
	T.eq(ns.lastToast, "The map can't turn in combat")
	T.eq(ns.S.home, DESO_UI, "still offered")
	WOW.LeaveCombat()
end)

T.test("a person in a zone with no known map: the tooltip says where; a click goes nowhere", function()
	local ns, w, Li = open({ before = function(F)
		F.npcs[99001].zoneID, F.npcs[99001].spawns = 9999, { [9999] = { { 10, 10 } } }
	end })
	local b = ns.F.pageBlocks.metaBtn
	T.ok(b:IsShown())
	enter(b)
	T.ok(GameTooltip:IsOwned(b))
	for _, l in ipairs(WOW.tooltip.lines) do
		T.eq(tostring(l.text):find("Click", 1, true), nil, "no click offered")
	end
	b:Click()
	T.eq(ns.S.obj or ns.S.home or Li.go, nil)
end)

T.test("the page drawn again under the pointer: the light stays, no ring twice; its name gone or moved away: left, no ghost", function()
	local ns, w, Li = open()
	local b = ns.F.pageBlocks.metaBtn
	WOW.mouseOver[b] = true
	enter(b)
	WOW.Advance(1)
	WOW.FinishAnimations()
	WOW.NextFrame()
	ns.RenderPage()
	WOW.NextFrame()
	T.eq(Li.lit and Li.lit.key, "end:92069", "still lit")
	T.eq(Li.mark.anim:IsPlaying(), false, "as it was")
	T.eq(Li.dark:GetAlpha(), 1)
	T.ok(b.over and b.lit:IsShown(), "the name too")
	-- after a click: drawn again, the pointer resting on it lights it no more
	b:Click()
	run(3.2)
	ns.RenderPage()
	run(0.2)
	T.eq(Li.lit, nil)
	T.eq(GameTooltip:IsShown(), false, "nor a tooltip")
	WOW.mouseOver[b] = nil
	ns.RenderPage() -- its words moved
	T.eq(Li.lit, nil)
	T.eq(b.lit:IsShown(), false)
	-- another quest's page, with nobody to name
	WOW.mouseOver[b] = true
	enter(b)
	b:Click()
	ns.Questie.Turnin = function() end
	ns.SelectQuest(3509)
	run(0.4)
	T.eq(b:IsShown(), false)
	T.eq(b.over or b.line:IsShown() or b.icon:IsShown() or b.lit:IsShown() or false, false, "nothing of it left on the page")
	T.eq(Li.lit, nil)
end)

T.test("the turn-in's mark pointed at says who; not where Questie's own icon already does", function()
	local ns, w, Li = open()
	ns.F.pageBlocks.metaBtn:Click()
	run(4)
	T.eq(label(Li), nil)
	WOW.mouseOver[Li.stay.mark.icon] = true
	WOW.NextFrame()
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
	T.eq(Li.dark:IsShown(), false, "the map as it is")
	T.eq(Li.mark.icon:IsShown() or Li.mark.ring:IsShown(), false, "no second mark")
	GameTooltip:SetOwner(UIParent)
	GameTooltip:Show()
	WOW.NextFrame()
	T.eq(label(Li), nil, "a tooltip says it")
	GameTooltip:Hide()
	WOW.mouseOver[Li.stay.mark.icon] = nil
	WOW.NextFrame()
	T.eq(label(Li), nil)
end)

T.test("a tracker click's pulse and a clicked place: the last one alone", function()
	local ns, w, Li = open()
	icons({ { 92069, "monster", 1, 40, 50 } })
	ns.F.pageBlocks.metaBtn:Click()
	run(0.4)
	T.ok(ns.PulseQuest(92069))
	run(0.4)
	T.eq(Li.go or Li.lit, nil, "the light let go")
	T.eq(rung(ns), "40.0,50.0 3 90 0.80", "the tracker's three pulses play on")
	ns.F.pageBlocks.metaBtn:Click()
	T.eq(ns.MapPing.mode, nil)
	T.eq(rung(ns), "42.4,42.6 1 90 1.00")
end)

----------------------------------------
-- The chain's step, the chain panel over the map
----------------------------------------
T.test("under the open chain panel: the small map; a click on a step's person shuts it, the step stays on the page", function()
	local ns, w, Li = open({ cdb = { selected = 6184, drawerWant = true }, before = function(F)
		F.npcs[99001].spawns[AZ] = { { 97, 10 } } -- under the panel, on the map's page side
		for _, q in pairs(F.quests) do
			q.startedBy, q.finishedBy, q.zoneOrSort = { { 99001 }, {}, {} }, { { 99001 }, {}, {} }, AZ
		end
	end })
	T.ok(ns.DrawerIsOpen(), "the chain over the map")
	local at
	for i, r in ipairs(ns.SelectedChain().rows) do
		if r.state ~= "current" and r.start and r.start.name then
			at = at or i
		end
	end
	ns.F.chainRows[at]:Click()
	WOW.NextFrame()
	local r, b = ns.StepOnPage(), ns.F.pageBlocks.giverBtn
	enter(b)
	T.ok(ns.F.mapSmall and ns.F.mapSmall:IsShown(), "hidden by the panel: the small map")
	T.eq(ns.F.mapSmall.foot:GetText(), "Click to show it")
	T.eq(ns.F.mapSmall.mark.icon:GetTexture(), "gray", "a giver's grey mark")
	T.ok(ns.F.mapSmall.side:GetText():find("^Step " .. r.step), ns.F.mapSmall.side:GetText())
	T.ok(ns.F.mapSmall:GetFrameLevel() > ns.F.mmEdge:GetFrameLevel(), "over the panel")
	local ground = ns.F.mapSmall.ground
	T.ok(ground:IsShown() and ground:GetWidth() > ns.F.mapSmall:GetWidth() * 0.95, "none of its words through the box")
	b:Click()
	WOW.NextFrame()
	T.eq(ns.DrawerIsOpen(), false, "the panel out of the way")
	T.eq(ns.StepOnPage(), r, "the step still on the page")
	T.eq(Li.lit.key, "from:6184:" .. at)
	T.eq(ns.F.mapSmall:IsShown(), false)
	run(3.2)
	T.eq(Li.lit, nil)
	T.eq(Li.stay:IsShown(), false, "only your own turn-in's mark stays")
	ns.ShowChain()
	T.eq(ns.StepOnPage(), r)
	ns.HideChain()
	T.eq(ns.StepOnPage(), nil, "shut by its header: your quest's page")
	T.eq(ns.S.mapZ, nil, "and its map")
end)

T.test("the chain beside them stays open, zoomed away from them too; the turn-in's click always shuts it", function()
	local ns, w, Li = open({ cdb = { selected = 6184, drawerWant = true }, before = function(F)
		for _, q in pairs(F.quests) do
			q.startedBy, q.finishedBy, q.zoneOrSort = { { 99001 }, {}, {} }, { { 99001 }, {}, {} }, AZ
		end
	end })
	local at
	for i, r in ipairs(ns.SelectedChain().rows) do
		if r.state ~= "current" and r.start and r.start.name then
			at = at or i
		end
	end
	ns.F.chainRows[at]:Click()
	view(ns, w, 4, 0, 0)
	WOW.NextFrame()
	enter(ns.F.pageBlocks.giverBtn)
	ns.F.pageBlocks.giverBtn:Click()
	T.eq(Li.go.p.who, "from")
	T.ok(ns.DrawerIsOpen(), "nothing hides them")
	while #w.queue > 0 do
		w.deliver()
	end
	ns.LeaveStep()
	T.ok(ns.DrawerIsOpen())
	ns.F.pageBlocks.metaBtn:Click()
	T.eq(ns.S.obj, "end")
	T.eq(ns.DrawerIsOpen(), false, "the whole map shows (the user, 14 Dec 2026)")
	ns.ShowChain()
	T.eq(ns.S.obj, "end", "the chain opened again: their mark stays")
	ns.F.chainRows[at]:Click()
	T.eq(ns.S.pick, at)
	run(0.1)
	T.eq(Li.stay:IsShown(), false, "away while a step is on the page")
	ns.LeaveStep()
	run(0.1)
	T.eq(ns.S.obj, "end")
	T.ok(Li.stay:IsShown(), "back with your quest's page")
	ns.HideChain()
	T.eq(ns.S.obj, "end")
end)

T.test("a page sliding in or out: nothing of the list's row, nothing of the page's line; nor does a click on it", function()
	local ns, w, Li = open({ list = true })
	C_Map.GetBestMapForUnit = function()
		return DESO_UI
	end
	local function none(why)
		for _ = 1, 14 do
			while #w.queue > 0 do
				w.deliver()
			end
			run(0.02)
			T.eq(Li.lit, nil, why)
			T.eq(ns.F.mapSmall and ns.F.mapSmall:IsShown() or false, false, why)
		end
	end
	w.setMap(AZ_UI)
	run(1)
	ns.MarkHover(3509) -- Desolace's: its beasts aren't on this map
	run(0.3)
	ns.PickQuest(3509)
	T.ok(ns.SwapMoving(), "on its way in")
	none("nothing of the list's row")
	T.eq(w.mapID, DESO_UI)
	-- Back with the pointer on a goal: the map goes to the player's zone
	ns.MarkHover(nil)
	ns.SelectQuest(92069)
	while #w.queue > 0 do
		w.deliver()
	end
	run(1)
	local g, b = goalRow(ns), ns.F.pageBlocks.metaBtn
	WOW.mouseOver[g] = true
	enter(g)
	run(0.3)
	T.eq(Li.lit and Li.lit.key, "goal:92069:1")
	ns.SwapBack()
	T.ok(ns.SwapMoving(), "on its way out")
	run(0.02)
	b:Click()
	T.eq(ns.S.obj, nil, "nor does a click on it")
	T.eq(ns.S.home, nil)
	none("nothing of the page's line")
	WOW.mouseOver[g] = nil
end)

T.test("the same quest asked for again (a tracker click), or ready meanwhile: its mark stays, gold once it can be handed in", function()
	local ns, w, Li = open()
	ns.F.pageBlocks.metaBtn:Click()
	run(4)
	ns.SelectQuest(92069, true)
	WOW.NextFrame()
	T.eq(ns.S.obj, "end", "asked for again")
	T.ok(Li.stay:IsShown())
	T.eq(Li.stay.mark.icon:GetTexture(), "incomplete")
	local M = setmetatable({ byId = setmetatable({}, { __index = ns.M.byId }) }, { __index = ns.M })
	M.byId[92069] = setmetatable({ ready = true }, { __index = ns.M.byId[92069] })
	ns.M = M
	WOW.NextFrame()
	T.eq(Li.stay.mark.icon:GetTexture(), "complete", "from the log as it is now")
end)

T.test("in combat, more: zoomed away from them, nothing; a map owed from opening the quest is off once they are lit", function()
	local ns, w, Li = open({ cdb = { selected = 6804 }, before = function(F)
		F.npcs[90001].zoneID, F.npcs[90001].spawns = DESO, { [DESO] = { { 40, 50 } } } -- 92069's goal; its turn-in in Azshara
	end })
	local b = ns.F.pageBlocks.metaBtn
	view(ns, w, 4, 0, 0)
	w.ScrollContainer.targetScrollX = 0.1
	enter(b) -- (its view read, as under any pointer)
	WOW.EnterCombat()
	b:Click()
	leave(b)
	T.eq(ns.S.obj or ns.MapDock.owed or Li.go, nil, "the map can't show it whole again: nothing")
	view(ns, w)
	w.ScrollContainer.targetScrollX = 0.5
	ns.SelectQuest(92069)
	T.ok(ns.MapDock.owed, "its own zone's owed")
	enter(b)
	b:Click()
	T.eq(Li.lit and Li.lit.key, "end:92069")
	T.eq(ns.MapDock.owed, nil, "the last asked for is what shows")
	WOW.LeaveCombat()
	run(0.5)
	T.eq(#w.queue, 0)
end)

T.test("the button back to the whole world: named as the path over the map names it", function()
	local ns, w = open()
	WOW.mapInfo[947] = { name = "Azeroth", mapType = 1 }
	w.setMap(947)
	WOW.NextFrame()
	ns.F.pageBlocks.metaBtn:Click()
	while #w.queue > 0 do
		w.deliver()
	end
	WOW.NextFrame()
	T.eq(ns.F.mapBack.btn.word:GetText(), "Back to World")
end)

T.test("the button back: clear of the open chain panel; used early, the light goes at once; gone with the window", function()
	local ns, w, Li = open({ cdb = { selected = 6184, drawerWant = true }, before = function(F)
		F.npcs[99001].spawns[AZ] = { { 20, 50 } }
		for _, q in pairs(F.quests) do
			q.startedBy, q.finishedBy, q.zoneOrSort = { { 99001 }, {}, {} }, { { 99001 }, {}, {} }, AZ
		end
	end })
	w.setMap(DESO_UI)
	run(1)
	ns.F.pageBlocks.metaBtn:Click()
	while #w.queue > 0 do
		w.deliver()
	end
	WOW.NextFrame()
	local f = ns.F.mapBack
	local function right()
		local _, _, _, x = f:GetPoint(1)
		return x
	end
	local m, B, W = ns.Layout.mmBox.map, ns.Layout.mm.back, ns.Layout.wing
	T.near(right(), m.x + m.w - B.right, 1e-6, "short of the game's own button")
	ns.ShowChain()
	run(0.1)
	T.near(right(), W.x - B.chain, 1e-6, "clear of the panel")
	ns.HideChain()
	ns.F.pageBlocks.metaBtn:Click()
	run(0.2)
	f.btn:Click()
	T.ok(not Li.go or Li.go.cut, "the light on its way out, the map still turning")
	while #w.queue > 0 do
		w.deliver()
	end
	ns.F.pageBlocks.metaBtn:Click()
	while #w.queue > 0 do
		w.deliver()
	end
	WOW.NextFrame()
	T.ok(Li.back and f:IsShown())
	ns.Hide()
	T.eq(Li.back or Li.small, nil)
	T.eq(f:IsShown(), false)
end)

T.test("the small map's explored areas over its art, each on its own layer; other zones' tiles used again: on theirs", function()
	local ns, w = open()
	local function area(file, x, top)
		return { textureWidth = 300, textureHeight = 100, offsetX = x, offsetY = 50, isShownByMouseOver = false,
			isDrawOnTopLayer = top, fileDataIDs = { file, file + 1 } }
	end
	local lists = { [DESO_UI] = { area(10, 100, false), area(20, 200, true) }, [AZ_UI] = { area(30, 100, true), area(40, 0, false) } }
	C_MapExplorationInfo = { GetExploredMapTextures = function(ui)
		return lists[ui]
	end }
	local host = CreateFrame("Frame", nil, UIParent)
	local function drawn()
		local out = {}
		for _, t in ipairs(host.explored) do
			if t:IsShown() then
				local _, sub = t:GetDrawLayer()
				out[#out + 1] = t:GetTexture() .. ":" .. sub
			end
		end
		return table.concat(out, " ")
	end
	T.ok(ns.DrawMapArt(host, DESO_UI, CW, CH))
	T.eq(drawn(), "10:1 11:1 20:2 21:2", "over the others")
	local _, _, _, x, y = host.explored[2]:GetPoint(1)
	T.near(x, 356, 1e-6, "its second piece beside the first")
	T.near(y, -50, 1e-6)
	T.near(host.explored[2]:GetWidth(), 44, 1e-6, "cut to the area")
	T.ok(ns.DrawMapArt(host, AZ_UI, CW, CH))
	T.eq(drawn(), "30:2 31:2 40:1 41:1", "over the others")
	T.ok(ns.DrawMapArt(host, AZ_UI, CW, CH, 0.4))
	T.eq(drawn(), "", "a grey one: the base alone")
	C_MapExplorationInfo = nil
end)

T.test("a step's note", function()
	T.MockLog()
	local note = T.Load().Logic.StepNote
	T.same({ note("done", 2, 10) }, { "Step 2: done", "past" })
	T.same({ note("ahead", 7, 10) }, { "Step 7 of 10: later", "not" })
	T.same({ note("ahead", 12, 10) }, { "A later step", "not" }, "one outside the count")
end)

----------------------------------------
-- A row of the list, the looks
----------------------------------------
T.test("a row of the list: its quest's goal, or its turn-in, where the shown map has it; the setting off: none", function()
	local ns, w, Li = open({ list = true })
	w.setMap(AZ_UI)
	ns.MarkHover(92069)
	T.eq(Li.lit, nil, "nothing drawn by the hover itself")
	WOW.NextFrame()
	T.eq(label(Li), "Claws That Rend, Tusks that Gore|0/1 \194\183 Azshara", "its quest's name; no pin from a row")
	ns.MarkHover(6804)
	WOW.NextFrame()
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Ready to turn in")
	T.ok(Li.dark:IsShown(), "the darkness stays from row to row")
	ns.MarkHover(3509)
	WOW.NextFrame()
	T.eq(Li.lit, nil, "Desolace's: not on this map")
	T.eq(ns.F.mapSmall, nil, "and no small map for a row")
	ns.db.mapHover = "off"
	ns.MarkHover(92069)
	WOW.NextFrame()
	T.eq(Li.lit, nil)
	-- Questie still loading: asked again till it knows
	ns.db.mapHover = nil
	local turnin, ready = ns.Questie.Turnin, ns.Questie.QuestieReady
	ns.Questie.Turnin = function() end
	ns.Questie.QuestieReady = function()
		return false
	end
	ns.MarkHover(6804)
	WOW.NextFrame()
	T.eq(Li.lit, nil, "not known yet")
	ns.Questie.Turnin, ns.Questie.QuestieReady = turnin, ready
	WOW.NextFrame()
	T.eq(Li.lit and Li.lit.key, "row:6804")
	-- its page in the list's place: a hover the client never ended counts no more
	ns.OpenSwap(true)
	WOW.NextFrame()
	T.eq(ns.F.list:IsVisible(), false)
	T.eq(Li.lit, nil, "no row under the pointer")
end)

T.test("the button back wears the look's colours, live", function()
	local ns, w = open()
	w.setMap(DESO_UI)
	WOW.NextFrame()
	ns.F.pageBlocks.metaBtn:Click()
	w.deliver()
	local b = ns.F.mapBack.btn
	enter(b)
	T.near(b.word:GetTextColor(), 1, 1e-6, "lit under the pointer")
	leave(b)
	local function edge()
		local c = b.edge[1]._calls.SetGradient[2]
		return c.r + 10 * c.g + 100 * c.b
	end
	enter(b)
	local was = edge()
	leave(b)
	ns.WearLook(ns.Logic.LookPicks("iron"))
	ns.PaintAll()
	enter(b)
	T.ok(math.abs(edge() - was) > 0.2, "its light in the look's metal")
	leave(b)
	ns.WearLook(ns.Logic.LookPicks(ns.Logic.LOOK_DEFAULT))
	ns.PaintAll()
end)
