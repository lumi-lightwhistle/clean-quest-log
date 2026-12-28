-- light (round 44 part 5, the user's picks, 22 Dec 2026; one look for every ping, 23 Dec 2026: docs/decisions/map-light.md):
-- the map highlight (UI/Map/MapLight.lua, MapLamp.lua, MapShade.lua, MapGo.lua, MapSmall.lua, MapBack.lua,
-- UI/Map/LightRules.lua, UI/Page/PageLamp.lua; its rings: test_rings.lua). The darkness's grid (pure): dark but for the
-- places, no gap and no overlap. The pointer's light: it waits, holds and turns to the next without a blink. A person or a
-- goal pointed at lit on the docked map; clicked: the map there, its ring once more, then the light gone by itself, the
-- turn-in's mark kept till the page closes, a button back to the zone it was turned from; what lets it go early; an unfinished
-- quest's mark grey with its note; the small map for a place in another zone, under the chain panel or out of view.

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
	-- a place at the map's edge, and one past it (Questie's data)
	T.eq(shareAt(g, grid(g, { { 0, 0 } }, CW, CH, S), 5, 5), 0)
	T.eq(grid(g, { { -30, 140 } }, CW, CH, S), 1, "off the map: all dark")
end)
-- the whole map dark, the place too
T.catches("max(-0.5, min(1.5, (sqrt(far[i]) - inner) / (outer - inner)))", "1.5")
-- the dark part in a piece per row
T.catches("o and out[o + 1] == x0 and out[o + 3] == x1 and out[o + 4] == y0", "false")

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
-- the label runs off the map's foot
T.catches("if y + h > B.h - side", "if false")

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

local function run(secs)
	for _ = 1, math.floor(secs / 0.02 + 0.5) do
		WOW.Advance(0.02)
	end
end

-- The pointer on line b, resting there till it lights.
local function point(b)
	enter(b)
	run(0.18)
end

-- What closes in on the lit place: "mark" (a person's ring), "2 rings", "a line"; "" once at rest or with nothing lit.
local function closing(Li)
	local on = Li.on
	if not Li.lit then
		return ""
	elseif Li.lit.look then
		return on.mark.ring:IsShown() and on.mark.anim:IsPlaying() and "mark" or ""
	end
	return on.rings.at and (on.crowd and "a line" or #on.list .. " rings") or ""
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
	T.eq(GameTooltip:IsShown(), false, "the map says it: no tooltip as well")
	run(0.14)
	T.eq(Li.lit, nil, "not while the pointer only passes")
	run(0.02)
	T.ok(Li.top:IsShown() and Li.dark:IsShown(), "lit once it rests there")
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
	T.eq(rel, Li.on.top)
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
	run(0.2)
	T.eq(Li.dark:GetAlpha(), 1, "slipping off changes nothing")
	enter(b)
	run(0.3)
	T.eq(Li.dark:GetAlpha(), 1, "back on it: as it was")
	T.eq(Li.mark.anim:IsPlaying(), false, "its ring not again")
	leave(b)
	run(0.24)
	T.eq(Li.lit, nil, "left: let go")
	T.ok(Li.dark:IsShown() and Li.top:IsShown(), "fading")
	WOW.Advance(A.fade * 2)
	T.eq(Li.dark:IsShown() or Li.top:IsShown(), false)
end)
-- an unfinished quest's mark gold
T.catches('q.ready and "ready" or "not', '"ready')
-- the mark and its label grow with the map's zoom
T.catches("\tlit:SetScale(1 / V.k)\n", "")
-- the darkness over the game's and Questie's icons
T.catches("dark:GetParent()) + 4", "dark:GetParent()) + 40")

T.test("a quest that can be handed in: the gold mark and ring, its note green", function()
	local ns, w, Li = open({ cdb = { selected = 6804 } })
	point(ns.F.pageBlocks.metaBtn)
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

T.test("a goal pointed at: all its places lit, a ring round each, under one label; its row's light at 45 %", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	T.near(ns.C.goalHot[4], 0.495, 1e-9, "the picture's 1.1 x 45 %")
	point(b)
	T.eq(label(Li), "Claws of the Great Bear|0/1 \194\183 Azshara")
	T.eq(#Li.lit.pts, 3, "every place")
	T.eq(closing(Li), "2 rings", "the two near each other in one")
	T.eq(Li.mark.icon:IsShown() or Li.mark.ring:IsShown(), false, "no person's mark")
	T.eq(GameTooltip:IsShown(), false)
	local _, _, _, x, y = Li.label:GetPoint(1)
	local W = ns.F.mmMap:GetWidth()
	T.near(x + Li.label:GetWidth() / 2, 55 / 100 * W, 0.01, "the middle of them")
	local low = Li.on.out[1].x < Li.on.out[2].x and Li.on.out[1] or Li.on.out[2]
	T.ok(-y > low.y + low.r, "under the lowest one's ring")
	run(0.54)
	T.eq(closing(Li), "", "at rest")
	T.ok(Li.rings.n > 0, "and there")
	leave(b)
	run(0.24)
	T.eq(Li.lit, nil)
end)
-- a goal's rings stand there, never closing in
T.catches("\t\ton.rings:Play(now)\n", "")

T.test("zoomed: the label by what is in view; out of view, the small map; the map can't show it at all: today's tooltip", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	point(b)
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
	run(0.24)
	T.eq(ns.F.mapSmall:IsShown(), false)
	WOW.mapArt[AZ_UI] = nil -- a zone with no art
	enter(b)
	T.eq(ns.F.mapSmall:IsShown(), false)
	T.ok(GameTooltip:IsOwned(b), "the page's tooltip says where")
	leave(b)
end)
-- the label by places out of view
T.catches("if sees then\n\t\t\tx0, x1 =", "if true then\n\t\t\tx0, x1 =")

T.test("from one line to the next: the map stays dark, one clear spot closes as the next opens, the name slides over", function()
	local ns, w, Li = open()
	local a, b, A = ns.F.pageBlocks.metaBtn, goalRow(ns), ns.Layout.mm.light
	point(a)
	run(0.6)
	local was, _, _, _, x0 = Li.on, Li.label:GetPoint(1)
	-- the pointer over the gap between them, and on
	leave(a)
	run(0.04)
	enter(b)
	run(0.08)
	T.eq(Li.lit.who, "end", "till it rests there")
	run(0.04)
	T.eq(Li.lit.who, "goal")
	T.eq(Li.last, was, "the last light under the new one")
	T.eq(label(Li), "Claws of the Great Bear|0/1 \194\183 Azshara", "the new name in the box at once")
	local d, least, most, seen = ns.C.mapShade[4], 1, 0, {}
	for _ = 1, 14 do
		local n, o = Li.on.dark:GetAlpha(), was.dark:GetAlpha()
		local dark = 1 - (1 - d * n) * (1 - d * o) -- where neither is clear
		least, most = math.min(least, dark), math.max(most, dark)
		seen[#seen + 1] = select(4, Li.label:GetPoint(1))
		T.eq(Li.dark:GetAlpha(), 1, "the whole of it never blinks")
		run(0.02)
	end
	T.near(least, d, 1e-6, "as dark all the way")
	T.near(most, d, 1e-6)
	T.eq(seen[1], x0, "the box from where it stood")
	for i = 2, #seen do
		T.ok((seen[i] - seen[i - 1]) * (seen[#seen] - x0) >= 0, "straight over")
	end
	T.ok(seen[5] ~= x0 and seen[5] ~= seen[#seen], "sliding")
	T.eq(was.dark:GetAlpha() + was.top:GetAlpha(), 0, "the last one gone")
	T.eq(Li.on.top:GetAlpha(), 1)
	T.eq(Li.Gliding(), false)
	-- down a list of lines without a rest: the first stays lit
	leave(b)
	enter(a)
	run(0.06)
	leave(a)
	enter(b)
	run(0.06)
	leave(b)
	enter(a)
	run(0.06)
	T.eq(Li.lit.who, "goal", "nothing changed under a pointer passing over")
	T.eq(Li.dark:GetAlpha(), 1)
	-- a click acts at once
	a:Click()
	T.eq(Li.lit.who, "end")
end)
-- the map brightens between two lines (a blink)
T.catches("last.dark:SetAlpha(over", "last.dark:SetAlpha(1 - u")
-- the label jumps from one place to the next
T.catches("glide.w and label:IsShown()", "false")

----------------------------------------
-- The click
----------------------------------------
T.test("a click on the turn-in: its ring once more; dark for 1 s, gone over another; their mark stays till the page closes",
	function()
		local ns, w, Li = open()
		local b, A = ns.F.pageBlocks.metaBtn, ns.Layout.mm.light
		WOW.mouseOver[b] = true
		enter(b)
		run(1)
		WOW.FinishAnimations()
		WOW.NextFrame()
		T.ok(Li.mark.ring:IsShown() and closing(Li) == "", "ringed while pointed at")
		b:Click()
		T.eq(#w.queue, 0, "their map shows already: not turned")
		T.eq(closing(Li), "mark", "their ring closes in once more")
		T.eq(Li.Gliding(), false, "the same light")
		T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
		T.eq(ns.F.mapBack, nil, "no map to go back to: no button")
		T.eq(ns.S.panel.obj, "end")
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
		point(b)
		T.eq(Li.lit and Li.lit.key, "end:92069")
		leave(b)
		run(0.4)
		-- fainter while another place is lit
		local g = goalRow(ns)
		enter(g)
		run(0.3)
		T.near(Li.stay:GetAlpha(), A.low, 1e-6)
		leave(g)
		run(0.4)
		T.ok(stays())
		-- Back; another quest; the window shut
		ns.SwapBack()
		WOW.NextFrame()
		T.eq(ns.S.panel.obj, nil, "Back")
		T.eq(Li.stay:IsShown(), false)
		ns.OpenSwap()
		WOW.NextFrame()
		T.eq(Li.stay:IsShown(), false, "the page opened again: not clicked")
		b:Click()
		run(4)
		T.ok(stays())
		ns.SelectQuest(6804)
		WOW.NextFrame()
		T.eq(ns.S.panel.obj, nil, "another quest")
		T.eq(Li.stay:IsShown(), false)
		b:Click()
		T.eq(Li.lit.key, "end:6804")
		T.eq(Li.mark.icon._calls.SetDesaturated[1], false, "a ready one's is gold")
		run(4)
		T.eq(Li.stay.mark.icon:GetTexture(), "complete", "gold: it can be handed in")
		ns.Hide()
		T.eq(Li.stay:IsShown() or Li.dark:IsShown() or Li.top:IsShown(), false, "nothing left on the game's map")
		T.eq(ns.S.panel.obj, nil, "the window shut")
	end)
-- the turn-in's mark goes with the light
T.catches('ns.S.panel.obj == "end" and not ns.S.panel.pick and child and asked("end")', "false")
-- the turn-in's mark outlives the page's Back
T.catches("\tend\n\tns.ResetStep()\nend\n", "\tend\nend\n")
-- the map stays dark after a click
T.catches("LightLeft(now - G.on", "LightLeft(0")
-- the turn-in's mark as strong as the lit place
T.catches("at and p and p.key ~= at.key", "false")

T.test("a click on a goal: its rings close in once more, then its light goes; the same again: from the start", function()
	local ns, w, Li = open()
	local b = goalRow(ns)
	point(b)
	run(0.54)
	T.eq(closing(Li), "")
	b:Click()
	T.eq(closing(Li), "2 rings", "something happens on the click")
	T.eq(Li.lit.key, "goal:92069:1")
	T.ok(Li.dark:IsShown() and #Li.lit.pts == 3, "the rest dark round every place")
	T.eq(ns.S.panel.obj, nil, "no mark of the turn-in's")
	run(0.52)
	T.eq(closing(Li), "", "at rest while it is lit")
	T.ok(Li.rings.n > 0)
	run(1.52)
	T.eq(Li.lit, nil)
	T.eq(Li.dark:IsShown() or Li.top:IsShown() or Li.stay:IsShown(), false, "nothing of it stays")
	b:Click()
	run(1.5)
	b:Click()
	T.eq(closing(Li), "2 rings", "anew")
	run(0.9)
	T.eq(Li.dark:GetAlpha(), 1, "its time from the last click")
end)
-- a click on a line already lit: nothing happens on the map
T.catches(" or G and G.ring or false", "")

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
-- the page's light behind the line doesn't fade with the map's
T.catches("elseif lamp.shown then", "elseif false then")

T.test("a goal or the turn-in in another zone: the small map; a click turns the map there; Back to the zone it was", function()
	local ns, w, Li = open()
	w.setMap(DESO_UI) -- the user looks at Desolace
	WOW.NextFrame()
	local b, B = ns.F.pageBlocks.metaBtn, ns.Layout.mm.small
	point(b)
	local f = ns.F.mapSmall
	T.ok(f:IsShown(), "the small map")
	T.eq(f.mark.anim:IsPlaying(), true, "their ring closing in")
	T.eq(Li.lit, nil, "the docked one as it was")
	T.eq(f.name:GetText() .. "|" .. f.side:GetText() .. "|" .. f.where:GetText() .. "|" .. f.foot:GetText(),
		"Ogtinc|Not finished: 0 of 2 goals|Azshara \194\183 42.4, 42.6|Click to go there")
	T.eq(f.pic.tiles[1]:GetTexture(), AZ_UI * 100 + 1, "Azshara's own art")
	T.eq(f.pic.tiles[1]._calls.SetDesaturated[1], false, "in its colours")
	T.ok(f.mark.icon:IsShown())
	-- edge to edge (the user's pick, 23 Dec 2026), in the picture's pixels: the same 14 clear all round the words, their
	-- capitals 17 high in the name and 15 in the rest
	local function mid(fs)
		return select(5, fs:GetPoint(1)) * -1.8 - ns.Layout.head.ink * select(2, fs:GetFont()) * 1.8
	end
	local top, w0 = select(5, f.pic:GetPoint(1)) * -1.8, f:GetWidth() * 1.8
	T.near(select(4, f.pic:GetPoint(1)) * 1.8, 5, 0.01, "the picture from one side of the frame")
	T.near(w0 - 5 - f.pic:GetWidth() * 1.8, 5, 0.01, "to the other")
	T.near(mid(f.name) - 17 / 2 - 6, 14, 0.01, "the frame to the name")
	T.near(mid(f.side), mid(f.name) + 1, 0.01, "the note on the name's line")
	T.near(top - mid(f.where) - 15 / 2, 14, 0.01, "the last words to the picture")
	T.near(mid(f.foot) - 15 / 2 - top - f.pic:GetHeight() * 1.8, 14, 0.01, "the picture to its foot's words")
	T.near(f:GetHeight() * 1.8 - 6 - mid(f.foot) - 15 / 2, 14, 0.01, "them to the frame")
	T.ok(select(2, f.where:GetFont()) < select(2, f.name:GetFont()) - 1, "smaller than the name")
	local _, _, _, x, y = f:GetPoint(1)
	local m = ns.Layout.mmBox.map
	T.near(x + f:GetWidth(), m.x + m.w - B.inset, 0.01, "against the page's side of the map")
	T.ok(-y >= m.y and -y + f:GetHeight() <= m.y + m.h, "whole on the map")
	T.eq(GameTooltip:IsShown(), false)
	b:Click()
	T.eq(f:IsShown(), false, "it gives way at once")
	T.eq(ns.S.panel.home, DESO_UI)
	T.eq(w.queue[#w.queue], AZ_UI, "the map turned through the game")
	w.deliver()
	T.eq(Li.lit.key, "end:92069", "lit there")
	T.eq(closing(Li), "mark", "and ringed there")
	leave(b)
	local back = ns.F.mapBack
	T.ok(back:IsShown())
	T.eq(back.btn.word:GetText(), "Back to Desolace")
	T.eq(ns.S.panel.mapZ, AZ)
	-- a goal clicked there as well: still back to Desolace
	local g = goalRow(ns)
	point(g)
	T.eq(Li.lit.key, "goal:92069:1", "on the map shown")
	g:Click()
	T.eq(ns.S.panel.home, DESO_UI)
	leave(g)
	T.ok(back:IsShown())
	run(4)
	T.ok(back:IsShown(), "it stays after the light")
	back.btn:Click()
	T.eq(ns.S.panel.home, nil)
	T.eq(ns.S.panel.mapZ, nil)
	T.eq(w.queue[#w.queue], DESO_UI, "back where they were")
	while #w.queue > 0 do
		w.deliver()
	end
	WOW.Advance(1)
	T.eq(back:IsShown(), false)
	T.eq(Li.lit, nil)
	T.eq(w.mapID, DESO_UI, "and it stays there")
	-- a goal's small map, slid to from the turn-in's; its click
	point(b)
	T.ok(f:IsShown())
	local y0 = f.y
	leave(b)
	enter(g)
	run(0.12)
	T.eq(f.name:GetText(), "Claws of the Great Bear")
	T.eq(f:GetAlpha(), 1, "it never blinks")
	T.near(f.y, y0, 0.01, "from where it stood")
	run(0.1)
	T.ok(f.y ~= y0, "on its way")
	run(0.4)
	T.eq(f.mark.icon:IsShown(), false)
	T.ok(f.rings.n > 0, "its places ringed, as on the docked map")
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
	T.eq(ns.S.panel.home, nil)
	T.eq(back:IsShown(), false)
end)
-- the small map's foot words against its picture
T.catches("y = y + B.ph + B.pic", "y = y + B.ph")
-- no way back to the map it was turned from
T.catches("S.panel.home or shown or p", "p")
-- the small map jumps from one line to the next
T.catches("if was and not again", "if false")
-- a goal's places unmarked on the small map
T.catches("\t\tlayRings(p.pts)\n", "")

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
	T.eq(ns.S.panel.home, nil, "the user's own turn")
	T.eq(ns.S.panel.mapZ, nil)
	WOW.Advance(1)
	ns.RenderDrawer()
	T.eq(#w.queue, 0, "the map not turned again")
	T.eq(w.mapID, DESO_UI)
	w.setMap(AZ_UI)
	WOW.NextFrame()
	T.eq(ns.F.mapBack:IsShown(), false, "no way back from where they went themselves")
	T.ok(Li.stay:IsShown(), "their mark on their own map")
end)
-- a moment of another map takes the way back
T.catches("GetTime() - away.since >= L.mm.light.away", "true")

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
	T.eq(ns.S.panel.mapZ, nil, "let go")
	WOW.Advance(1)
	ns.RenderDrawer()
	T.eq(#w.queue, 0, "the map not turned again")
	T.eq(w.mapID, 1453)
end)
-- the map turned back to the quest's after the user turned it away
T.catches("ns.MapDock.Keep(ns.Redraw, ", "ns.Redraw(")

T.test("the map not there in time: the click let go; no light out of the blue when it comes", function()
	local ns, w, Li = open()
	w.setMap(DESO_UI)
	WOW.NextFrame()
	w.late = true
	ns.F.pageBlocks.metaBtn:Click()
	T.ok(Li.go, "waiting for it")
	run(0.1)
	T.eq(Li.lit, nil, "nothing till it comes")
	run(ns.Layout.mm.light.wait + 0.1)
	T.eq(Li.go, nil, "not for ever")
	w.deliver()
	WOW.NextFrame()
	T.eq(Li.lit, nil)
	T.ok(ns.F.mapBack:IsShown() and Li.stay:IsShown(), "their mark and the way back all the same")
end)
-- a map that comes late lights up out of the blue
T.catches("now - G.at > A.wait or ", "")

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
-- the map stays dark while the user drags it
T.catches("> A.stir", "> 1e9")
-- the game settling its view lets the light go
T.catches("now - G.on < A.settle", "now == G.on")

T.test("zoomed out of their view: a click shows the map whole again, them on it", function()
	local ns, w, Li = open()
	local b = ns.F.pageBlocks.metaBtn
	view(ns, w, 4, 0, 0)
	w.ScrollContainer.targetScrollX = 0.1 -- the game's own view: not the whole map (D.Fits)
	WOW.NextFrame()
	point(b)
	T.eq(ns.F.mapSmall.foot:GetText(), "Click to show it", "their map shows, not them")
	b:Click()
	T.eq(w.queue[#w.queue], AZ_UI, "their map again, whole")
	T.eq(#w.queue, 2, "by way of another (MapDock.lua's D.Refresh)")
	T.eq(Li.lit, nil, "not till they are in view")
	while #w.queue > 0 do
		w.deliver()
	end
	view(ns, w)
	WOW.NextFrame()
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
	T.eq(closing(Li), "mark")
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
	T.eq(closing(Li), "mark")
	WOW.LeaveCombat()
	ns.SelectQuest(6804)
	run(1)
	w.setMap(DESO_UI)
	run(0.5)
	ns.LeavePlace()
	WOW.EnterCombat()
	WOW.mouseOver[b] = true
	point(b)
	T.eq(ns.F.mapSmall.foot:GetText(), "The map can't turn in combat")
	b:Click()
	T.eq(ns.S.panel.obj, nil, "nothing")
	T.eq(ns.S.panel.home, nil)
	T.ok(ns.F.mapSmall:IsShown(), "the small map still says where")
	T.eq(ns.MapDock.Stands(), "docked", "nothing owed")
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
	ns.F.mapBack.btn:Click()
	T.eq(T.Chat(), "Clean Quest Log: The map can't turn in combat.")
	T.eq(ns.S.panel.home, DESO_UI, "still offered")
	WOW.LeaveCombat()
end)
-- a click in combat owes the map a turn
T.catches("ns.InCombat() and (off or shown ~= p.ui)", "false")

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
	T.eq(ns.S.panel.obj or ns.S.panel.home or Li.go, nil)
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
	local B = ns.F.pageBlocks
	for _, t in ipairs({ B.capLines[1], B.capLines[2], B.capRest, B.objective, B.turnin }) do
		T.eq(t:IsShown() and (t:GetText() or ""):find("Ogtinc", 1, true) or nil, nil, "its words nowhere in the new page's")
	end
	T.eq(Li.lit, nil)
end)
-- a link gone from the page writes its words over the new page's as the pointer leaves it
T.catches("if btn:IsShown() then -- (gone", "if true then -- (gone")
-- the light comes back under a resting pointer
T.catches("h.owner == owner and h.key == p.key", "false")

T.test("the turn-in's mark pointed at lights as their name does; not where Questie's own icon already says it", function()
	local ns, w, Li = open()
	ns.F.pageBlocks.metaBtn:Click()
	run(4)
	T.eq(label(Li), nil)
	WOW.mouseOver[Li.stay.mark.icon] = true
	run(0.12)
	T.eq(Li.lit, nil, "not under a pointer passing over")
	run(0.06)
	T.eq(label(Li), "Ogtinc|Azshara \194\183 42.4, 42.6|Not finished: 0 of 2 goals")
	T.eq(closing(Li), "mark", "ringed")
	run(0.2)
	T.eq(Li.dark:GetAlpha(), 1, "the rest of the map dark")
	GameTooltip:SetOwner(UIParent)
	GameTooltip:Show()
	run(0.5)
	T.eq(label(Li), nil, "a tooltip says it")
	GameTooltip:Hide()
	run(0.2)
	T.ok(label(Li))
	WOW.mouseOver[Li.stay.mark.icon] = nil
	run(0.5)
	T.eq(label(Li), nil)
end)
-- the turn-in's mark on the map pointed at: nothing
T.catches(" or map and Li.Stays(true)", "")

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
	T.eq(Li.lit, nil, "hidden by the panel: not lit by its row's click")
	point(b)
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
	T.eq(ns.S.panel.mapZ, nil, "and its map")
end)
-- a person under the chain panel lit where nobody sees them
T.catches("l ~= nil and X >= l and X <= r and Y <= foot", "false")
-- a person clicked under the chain panel stays under it
T.catches("(under or mine)", "mine")
-- the chain panel's words through the small map
T.catches('\tf.ground:SetPoint("BOTTOMRIGHT", -B.ground, B.ground)\n', "")

T.test("a step of the chain picked: whom it is about lit once, no line of the page; your own step: nothing", function()
	local ns, w, Li = open({ cdb = { selected = 6184, drawerWant = true }, before = function(F)
		F.npcs[99002].zoneID, F.npcs[99002].spawns = AZ, { [AZ] = { { 60, 40 } } }
		for _, q in pairs(F.quests) do
			q.startedBy, q.finishedBy, q.zoneOrSort = { { 99001 }, {}, {} }, { { 99002 }, {}, {} }, AZ
		end
	end })
	local rows, done, later, mine = ns.SelectedChain().rows, nil, nil, nil
	for i, r in ipairs(rows) do
		done = done or r.state == "done" and i
		later = later or r.state ~= "done" and r.state ~= "current" and i
		mine = mine or r.state == "current" and i
	end
	local lamp, light = nil, ns.LightLine
	ns.LightLine = function(p, v)
		lamp = p
		return light(p, v)
	end
	ns.F.chainRows[later]:Click()
	WOW.NextFrame()
	T.eq(Li.lit and Li.lit.key, "from:6184:" .. later, "a later one: who gives it")
	T.eq(closing(Li), "mark")
	T.eq(Li.dark:IsShown(), true)
	T.eq(lamp, nil, "nothing on the page was clicked")
	run(2.1)
	T.eq(Li.lit, nil, "gone by itself")
	if done then
		ns.F.chainRows[done]:Click()
		WOW.NextFrame()
		T.eq(Li.lit and Li.lit.key, "to:6184:" .. done, "a done one: who took it")
	end
	ns.F.chainRows[mine]:Click()
	run(0.3)
	T.eq(Li.lit, nil, "your own step: your quest's page, nothing lit")
	ns.LightLine = light
end)
-- a step of the chain picked: its person not lit
T.catches("on and ns.StepOnPage()", "false")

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
	T.eq(ns.S.panel.obj, "end")
	T.eq(ns.DrawerIsOpen(), false, "the whole map shows (the user, 14 Dec 2026)")
	ns.ShowChain()
	T.eq(ns.S.panel.obj, "end", "the chain opened again: their mark stays")
	ns.F.chainRows[at]:Click()
	T.eq(ns.S.panel.pick, at)
	run(0.1)
	T.eq(Li.stay:IsShown(), false, "away while a step is on the page")
	ns.LeaveStep()
	run(0.1)
	T.eq(ns.S.panel.obj, "end")
	T.ok(Li.stay:IsShown(), "back with your quest's page")
	ns.HideChain()
	T.eq(ns.S.panel.obj, "end")
end)
-- the chain stays open at the turn-in's click
T.catches("(under or mine)", "under")
-- your turn-in's mark by another step's page
T.catches("and not ns.S.panel.pick and ", "and ")

T.test("a page sliding in or out: nothing of the page's line; nor does a click on it", function()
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
			T.eq(Li.lit and Li.lit.who ~= "open" or false, false, why)
			T.eq(ns.F.mapSmall and ns.F.mapSmall:IsShown() or false, false, why)
		end
	end
	w.setMap(AZ_UI)
	run(1)
	ns.PickQuest(3509)
	T.ok(ns.SwapMoving(), "on its way in")
	none("nothing by itself")
	T.eq(w.mapID, DESO_UI)
	-- Back with the pointer on a goal: the map goes to the player's zone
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
	T.eq(ns.S.panel.obj, nil, "nor does a click on it")
	T.eq(ns.S.panel.home, nil)
	none("nothing of the page's line")
	WOW.mouseOver[g] = nil
end)
-- a click on the page sliding away leaves its mark on the list's map
T.catches('ns.SwapView() == "list" and ns.SwapMoving()', "false")
-- the page's line lit as the page slides away
T.catches('= ns.SwapView() == "page"', "= true")

T.test("the same quest asked for again (a tracker click), or ready meanwhile: its mark stays, gold once it can be handed in", function()
	local ns, w, Li = open()
	ns.F.pageBlocks.metaBtn:Click()
	run(4)
	ns.SelectQuest(92069, true)
	WOW.NextFrame()
	T.eq(ns.S.panel.obj, "end", "asked for again")
	T.ok(Li.stay:IsShown())
	T.eq(Li.stay.mark.icon:GetTexture(), "incomplete")
	local M = setmetatable({ byId = setmetatable({}, { __index = ns.M.byId }) }, { __index = ns.M })
	M.byId[92069] = setmetatable({ ready = true }, { __index = ns.M.byId[92069] })
	ns.M = M
	WOW.NextFrame()
	T.eq(Li.stay.mark.icon:GetTexture(), "complete", "from the log as it is now")
end)
-- the same quest from the tracker drops the turn-in's mark
T.catches("not changed and S.panel.obj or nil", "nil")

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
	T.eq(ns.S.panel.obj or Li.go, nil, "the map can't show it whole again: nothing")
	T.eq(ns.MapDock.Stands(), "docked")
	view(ns, w)
	w.ScrollContainer.targetScrollX = 0.5
	ns.SelectQuest(92069)
	T.eq(ns.MapDock.Stands(), "docked owed", "its own zone's")
	enter(b)
	b:Click()
	T.eq(Li.lit and Li.lit.key, "end:92069")
	T.eq(ns.MapDock.Stands(), "docked", "the last asked for is what shows")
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
-- Back to Azeroth, World on the path beside it
T.catches("info.mapType == 1 and", "false and")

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
	WOW.Fire("MAP_EXPLORATION_UPDATED")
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
-- an explored area under its neighbour on the next small map
T.catches('\t\tt:SetDrawLayer("BORDER", f.sub)\n', "")

T.test("a step's note", function()
	T.MockLog()
	local note = T.Load().Logic.StepNote
	T.same({ note({ state = "done", step = 2 }, 10) }, { "Step 2: done", "past" })
	T.same({ note({ state = "future", step = 7 }, 10) }, { "Step 7 of 10: later", "not" })
	T.same({ note({ state = "future", step = 11, fork = "Opens 2 quests" }, 10) }, { "Opens next", "not" }, "one the last step opens")
	for state, says in pairs({ done = "done", log = "in your log", future = "later" }) do
		T.same({ note({ state = state, under = {} }, 10) }, { "Side quest: " .. says, state == "done" and "past" or "not" })
	end
end)
T.catches("elseif r.fork then\n\t\treturn", "elseif false then\n\t\treturn")
T.catches('log = "Side quest: in your log"', "")

----------------------------------------
-- The looks
----------------------------------------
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
-- the button back keeps its gold in every look
T.catches("pathArrowHot mapBack.btnHot", "pathArrowHot")

----------------------------------------
-- A zone not seen yet: the last one in view till its art is read (UI/Map/MapHold.lua)
----------------------------------------
-- The game's canvas reading a zone's files: w.reading (its art), its explored pin's isWaitingForLoad.
local function reader(w)
	local pin = CreateFrame("Frame", nil, w.ScrollContainer.Child)
	pin.pinTemplate = "MapExplorationPinTemplate"
	function w.AreDetailLayersLoaded()
		return not w.reading
	end
	return pin
end

-- The zone our frame shows: nil while it isn't seen.
local function kept(ns)
	local f = ns.MapHold.frame
	return f:IsShown() and f:GetAlpha() == 1 and (f.tiles[1]:GetTexture() - 1) / 100 or nil
end

T.test("a zone not seen yet: the last one stays in view till its art and what you have explored are read", function()
	local ns, w = open()
	local pin = reader(w)
	WOW.NextFrame()
	WOW.NextFrame()
	T.eq(ns.MapHold.frame, nil, "not in the frame its art is in: that one has enough to do")
	run(0.2)
	local f = ns.MapHold.frame
	T.eq(kept(ns), nil, "every map there at once: unseen")
	T.ok(f:IsShown() and f.map == AZ_UI, "but drawn and read, for the next turn")
	T.eq(f:GetParent(), w.ScrollContainer.Child)
	T.ok(f:GetFrameLevel() < ns.MapMarks.Level(w.ScrollContainer.Child), "under the areas and the pins")
	w.reading, pin.isWaitingForLoad = true, true
	w.setMap(DESO_UI)
	WOW.NextFrame()
	T.eq(kept(ns), AZ_UI, "the zone before, in the very frame the game hides its own")
	w.reading = false
	WOW.NextFrame()
	T.eq(kept(ns), AZ_UI, "what you have explored is still to come")
	pin.isWaitingForLoad = nil
	WOW.NextFrame()
	T.eq(kept(ns), nil, "all in: the zone itself")
	run(3.04) -- (between two whole looks)
	pin.isWaitingForLoad = true
	WOW.NextFrame()
	T.eq(kept(ns), DESO_UI, "you explored more of it, all at rest for a while: itself, in the very next frame")
	pin.isWaitingForLoad = nil
	WOW.NextFrame()
	T.eq(kept(ns), nil)
	w.reading = true
	w.setMap(AZ_UI)
	WOW.NextFrame()
	T.eq(kept(ns), DESO_UI, "and the next time the one before that")
	run(1.1)
	T.eq(kept(ns), nil, "a file that never comes: not the wrong zone for good")
end)
T.catches("return pin ~= nil and pin.isWaitingForLoad == true", "return false")
T.catches("GetTime() - since > WAIT and 0 or 1", "1")
T.catches("elseif GetTime() - seen >= SOON then", "else")
T.catches("return new ~= nil or since ~= nil or pin ~= nil and pin.isWaitingForLoad == true", "return new ~= nil or since ~= nil")
T.catches('ns.Try("map hold", ns.MapHold.Look, w)', "")
T.catches("if not held or held.map ~= map then", "if not held then")

T.test("the window shut while a zone is read: nothing of ours left on the player's own map, nor the zone of before as it opens", function()
	local ns, w = open()
	reader(w)
	run(0.2)
	w.reading = true
	w.setMap(DESO_UI)
	WOW.NextFrame()
	T.eq(kept(ns), AZ_UI)
	ns.MapDock.HandOver()
	T.ok(not ns.MapHold.frame:IsShown(), "the map given to the player")
	ns.Show()
	w.deliver()
	WOW.NextFrame()
	T.eq(kept(ns), nil, "opened anew")
end)
T.catches('{ "hold", "arrow",', '{ "arrow",')

T.test("a quest opened with none of its places on the map: looked for till the map has settled, no longer", function()
	local ns, w, Li = open()
	local n = 0
	Li.Opened = function()
		n = n + 1
	end
	ns.LightQuest(ns.S.sel)
	run(0.2)
	T.ok(Li.go and n > 1, "the game's own mark may still come")
	run(0.2)
	T.eq(Li.go, nil, "it has settled")
	n = 0
	run(1)
	T.eq(n, 0, "not looked for again")
end)
-- looked for at every frame for four seconds
T.catches("if now - G.there > A.settle then", "if false then")
