-- swapmotion (the open-back round, 15 Dec 2026; round 72, 24 Dec 2026: docs/decisions/swap-motion.md): how Swap's page opens
-- and goes back. "instant" swaps at once (as before); "fade" goes through (the outgoing writing first, then the incoming, never
-- both, while the grounds cross over): 0.2 s, Back 0.16 s. "slide" (the default) is One glide: 0.22 / 0.19 s, everything on one
-- number, the writing 30 units over inside its own clips, the header's row and the chain's panel with it. A second click turns
-- the motion from where it stands; nothing moves as the window opens straight to a page, and a motion under way snaps to its
-- end when the window hides. A row shows its press (title 1 unit in, its tint squeezed) and the right button held on the page
-- squeezes it with Back pressed. UI/Frame/SwapMotion.lua, SwapGlide.lua, SwapPress.lua.
local TOL = 0.01

local function open(db)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.2) -- the window has shown a moment: changes of view are seen
	return ns
end

local function otherRow(ns)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id ~= ns.S.sel then
			return row
		end
	end
end

-- The list's row clip: units right of its place; the page's text: units right of the page's scroll area.
local function listX(ns)
	local _, _, _, x = ns.F.listArea:GetPoint(1)
	return x / ns.Layout.k - ns.Layout.ls.x
end

local function pageX(ns)
	local _, _, _, x = ns.F.pageContent:GetPoint(1)
	return x / ns.Layout.k
end

-- How far a frame placed on the window or the header's row stands from x (units).
local function at(ns, f, x)
	return select(4, f:GetPoint(1)) / ns.Layout.k - x
end

-- Nothing left of a motion: each part whole and in place, nothing cut.
local function settled(ns, view, what)
	local F, L = ns.F, ns.Layout
	T.eq(ns.SwapMoving(), nil, what .. ": no motion")
	T.eq(F.list:IsShown(), view == "list", what .. ": the list")
	T.eq(F.page:IsShown(), view == "page", what .. ": the page")
	T.near(F.list:GetAlpha(), 1, TOL, what .. ": the list whole")
	T.near(F.page:GetAlpha(), 1, TOL, what .. ": the page whole")
	T.near(F.listArea:GetAlpha(), 1, TOL, what .. ": the rows' writing whole")
	T.near(F.pageArea:GetAlpha(), 1, TOL, what .. ": the text's writing whole")
	T.near(listX(ns), 0, TOL, what .. ": the rows in place")
	T.near(pageX(ns), 0, TOL, what .. ": the text in place")
	T.eq(F.listClip:GetFrameLevel(), F.list:GetFrameLevel() + 1, what .. ": the list at its own level")
	T.near(F.listClip:GetAlpha(), 1, TOL, what .. ": what is on the slate whole")
	T.eq(F.listRail:GetFrameLevel(), F.list:GetFrameLevel() + F.listRail.raise, what .. ": its scroll bar at its own level")
	T.near(F.listRail:GetAlpha(), 1, TOL, what .. ": and whole")
	for _, key in ipairs(F.listSurf.keys) do
		T.eq(F.listSurf[key]:GetParent(), F.listHolder, what .. ": the slate back in its place")
	end
	local _, fold = ns.ListHeadFold()
	T.near(at(ns, F.fold, fold), 0, TOL, what .. ": the header's controls in place")
	if F.swapBack then
		T.near(at(ns, F.swapBack, L.listHead.tabX), 0, TOL, what .. ": Back in place")
	end
	local row = F.swapRow and F.swapRow._calls and F.swapRow._calls.SetClipsChildren
	T.ok(not (row and row[1]), what .. ": Back's row uncut")
	T.near(F.drawer:GetAlpha(), 1, TOL, what .. ": the chain's panel whole")
	T.near(at(ns, F.drawer, L.wing.x), 0, TOL, what .. ": and in place")
	T.eq(F.drawer:IsShown(), ns.DrawerIsOpen(), what .. ": shown as it is open")
end

T.test("the setting: slide by default; instant swaps at once as before; the curve: fast out, slow in, from rest", function()
	local ns = open()
	T.eq(ns.Setting("swapMotion"), "slide")
	ns.KeepSettings({ swapMotion = "bogus" })
	T.eq(ns.Setting("swapMotion"), "slide", "unknown values: the default")
	T.eq(open({ swapMotion = "edge" }).Setting("swapMotion"), "slide", "a save with Soft edge, tried for a day: the default")
	ns = open()
	ns.KeepSettings({ swapMotion = "instant" })
	otherRow(ns):Click()
	settled(ns, "page", "instant open")
	ns.SwapBack()
	settled(ns, "list", "instant back")
	local C = ns.SwapCurve
	T.near(C(0), 0, 1e-6)
	T.near(C(1), 1, 1e-6)
	T.ok(C(0.05) < 0.01, "from rest: nothing jumps in the first frame")
	T.near(C(0.3), 0.37, 0.02, "past the fade's seam (0.35) by 30% of the time: the outgoing writing goes quickly")
	T.near(C(0.5), 0.78, 0.02, "fast out")
	T.ok(C(0.9) > 0.99, "slow in: settling softly")
end)

-- How much of the page shows through the list's slate: a glide's is `deep` pictures on each other, each as faint.
local function through(ns)
	local F = ns.F
	if ns.SwapStyle() == "fade" or not ns.SwapMoving() then
		return 1 - F.list:GetAlpha()
	end
	return (1 - F.listSlate:GetAlpha()) ^ ns.SurfaceDepth(F.listSurf)
end

-- The two writings as they show: the list's rows and the page's text under the list.
local function writings(ns)
	local F = ns.F
	return F.list:GetAlpha() * F.listClip:GetAlpha() * F.listArea:GetAlpha(), F.pageArea:GetAlpha() * through(ns)
end

-- n frames of dt, each with one writing at most.
local function frames(ns, n, dt, what)
	for i = 1, n do
		WOW.Advance(dt)
		local list, page = writings(ns)
		T.ok(math.min(list, page) < 0.001, ("%s, frame %d: one writing at a time (list %.2f, page %.2f)"):format(what, i,
			list, page))
	end
end

-- Where a glide of T seconds, begun at rest with this kick, is after t.
local function way(t, T, kick)
	local x = math.min(1, t / T)
	return kick * x * (1 - x) ^ 2 + x * x * (3 - 2 * x)
end

local function soft(x)
	x = math.min(1, math.max(0, x))
	return x * x * (3 - 2 * x)
end

T.test("slide (One glide): the clock starts after the click's own frame; everything on one number; Back is the mirror", function()
	local ns = open()
	local F, PX = ns.F, ns.Pixel()
	otherRow(ns):Click()
	T.eq(ns.SwapView(), "page")
	T.eq(ns.SwapMoving(), "page")
	T.ok(F.list:IsShown() and F.page:IsShown(), "both show while it moves")
	local function asItStood(what)
		T.near(through(ns), 0, TOL, what .. ": the slate whole")
		T.near(writings(ns), 1, TOL, what .. ": the rows whole")
		T.near(listX(ns), 0, TOL, what .. ": and in place")
		T.near(F.pageArea:GetAlpha(), 0, TOL, what .. ": the page's writing not yet")
		T.near(F.swapBack:GetAlpha(), 0, TOL, what .. ": Back not yet")
		T.near(F.chainBar:GetAlpha(), 0, TOL, what .. ": nor the chain's header, over the list")
		T.near(F.pageStrip:GetAlpha(), 0, TOL, what .. ": nor the button bar")
		T.ok(F.listCtl:IsShown() and F.listCtl:GetAlpha() > 0.99, what .. ": the list's controls as they stood")
	end
	asItStood("its first picture")
	T.near(F.page:GetAlpha(), 1, TOL, "the parchment whole under the slate: nothing ever thins to the window")
	T.near(pageX(ns), 30, PX, "the text 30 units right")
	WOW.Advance(0.04) -- the click's own frame, however long
	asItStood("the click's own frame")
	WOW.Advance(0.04) -- and what the click took, in the next one's time
	T.near(through(ns), way(0.012, 0.22, 2.4), 0.001, "the click's work doesn't count: no jump")
	WOW.Advance(0.04) -- and the frame after it: the map turned, the chain drawn (Core/Draw.lua)
	T.near(through(ns), way(0.024, 0.22, 2.4), 0.001, "nor does that")
	WOW.Advance(0.016)
	local p = way(0.04, 0.22, 2.4)
	T.near(through(ns), p, 0.001, "40 ms: as much of the page through the slate, however many pictures it is")
	T.ok(ns.SurfaceDepth(F.listSurf) > 1.5, "fixture: more than one")
	T.near(writings(ns), (1 - p) * (1 - soft(p / 0.5)), 0.001, "the rows' writing going")
	T.near(F.listRail:GetAlpha(), F.listClip:GetAlpha(), 0.001, "their scroll bar with it")
	T.ok(F.listRail:GetFrameLevel() > F.listClip:GetFrameLevel(), "over them still")
	T.near(F.pageRail:GetAlpha(), F.pageArea:GetAlpha(), 0.001, "the page's with its writing")
	T.near(F.pageArea:GetAlpha(), soft((p - 0.3) / 0.45), 0.001, "the page's coming")
	T.near(listX(ns), -30 * p, PX, "the rows going left")
	T.near(pageX(ns), 30 * (1 - p), PX, "the text coming from the right")
	local _, fold = ns.ListHeadFold()
	T.near(at(ns, F.fold, fold), listX(ns), TOL, "the header's controls with the rows")
	T.near(at(ns, F.searchBtn, F.searchX[1]), listX(ns), TOL, "the search too")
	T.near(at(ns, F.swapBack, ns.Layout.listHead.tabX), pageX(ns), TOL, "Back with the text")
	T.near(at(ns, F.swapAuto, F.swapAuto.at), pageX(ns), TOL, "its tick box too")
	T.ok(F.pageFadeFrame:IsIgnoringParentAlpha(), "the paper over the page's foot whole while its writing comes")
	WOW.Advance(0.02)
	p = way(0.06, 0.22, 2.4)
	T.near(F.rwPin.clip:GetAlpha(), soft((p - 0.3) / 0.45), 0.001, "the pinned rewards with the page's writing")
	T.ok(F.rwPin.edge and F.rwPin.edge:IsShown(), "on their plate")
	T.near(F.rwPin.edge:GetAlpha(), 1, 0.001, "its edge whole with the parchment, under the slate")
	for _, f in ipairs({ F.pageFadeFrame, F.rwPin, F.rwPin.edge, F.chainBar, F.pageArea, F.pageStrip }) do
		T.ok(F.listSlate:GetFrameLevel() > f:GetFrameLevel(), "the slate over all of the page: no strip of paper through it")
	end
	T.ok(F.listClip:GetFrameLevel() < ns.frame.NineSlice:GetFrameLevel(), "under the window's border")
	T.ok(F.listClip:GetFrameLevel() > F.listSlate:GetFrameLevel(), "the rows over the slate")
	for _, key in ipairs(F.listSurf.keys) do
		T.eq(F.listSurf[key]:GetParent(), F.listSlate, "the slate a layer of its own")
	end
	T.eq(F.swapRow._calls.SetClipsChildren[1], true, "Back and its tick box kept off the window's border")
	T.ok(F.swapRow:GetFrameLevel() > F.listHead:GetFrameLevel(), "over the header's own ground: cut, it draws whole at its level")
	T.ok(not (F.listHead._calls and F.listHead._calls.SetClipsChildren), "the header not cut: its line runs across the window")
	T.near(F.chainBar:GetAlpha(), F.pageArea:GetAlpha(), TOL, "the chain's header with the page's writing")
	WOW.Advance(0.17)
	settled(ns, "page", "opened in 0.22 s")
	T.ok(not F.pageFadeFrame:IsIgnoringParentAlpha())
	T.ok(not F.listCtl:IsShown() and not F.fold:IsVisible(), "the list's controls hidden")
	T.near(F.listCtl:GetAlpha(), 1, TOL, "whole again for their next showing")
	T.ok(F.swapBack:IsShown() and math.abs(F.swapBack:GetAlpha() - 1) < TOL, "Back whole")
	ns.SwapBack()
	T.eq(ns.SwapMoving(), "list")
	T.near(through(ns), 1, TOL, "its first picture is the page as it stood: the slate not yet")
	T.near(F.pageArea:GetAlpha(), 1, TOL, "the text whole")
	T.near(listX(ns), -30, PX, "the rows 30 units left")
	T.near(F.swapBack:GetAlpha(), 1, TOL, "Back as it stood")
	T.ok(F.listCtl:IsShown() and F.listCtl:GetAlpha() < 0.01, "the list's controls shown, not yet seen")
	WOW.Advance(0.05)
	WOW.Advance(0.05)
	WOW.Advance(0.05)
	WOW.Advance(0.026)
	p = 1 - way(0.05, 0.19, 2.4)
	T.near(through(ns), p, 0.001, "Back, 50 ms: the slate")
	T.near(writings(ns), (1 - p) * (1 - soft(p / 0.5)), 0.001, "the rows' writing coming")
	T.near(F.pageArea:GetAlpha(), soft((p - 0.3) / 0.45), 0.001, "the page's going")
	T.near(pageX(ns), 30 * (1 - p), PX, "the text going right")
	T.near(listX(ns), -30 * p, PX, "the rows coming back")
	WOW.Advance(0.05)
	WOW.Advance(0.1)
	settled(ns, "list", "back in 0.19 s")
	T.ok(F.fold:IsVisible() and math.abs(F.listCtl:GetAlpha() - 1) < TOL, "the list's controls whole")
	T.ok(not F.swapBack:IsShown(), "Back hidden")
	T.ok(not F.rwPin or not F.rwPin.clip or F.rwPin.clip:GetAlpha() == 1, "the pinned block whole again")
	T.eq(F.rwPin.edge:GetAlpha(), 1, "and the plate's edge")
end)
-- a part of the page left out of the one list: Back there with the list too
T.catches('{ "swapBack", view = "page", by = "back" }', '{ "swapBack", by = "back" }')
-- another: the chain's header over the list at once
T.catches('\t{ "chainBar", by = "bars" },', "")
-- Back takes as long as the open
T.catches("fwd and S.open or S.back", "S.open")
-- the frame with the map and the chain in it jumps the motion on
T.catches("r.n > 2 then", "r.n > 1 then")
-- the click's own work counts: the first picture already part of the way
T.catches("r.n == 0 and not r.turn", "false")
-- the paper at the page's foot drawn over the leaving list
T.catches("\ts:SetFrameLevel(over)\n", "")
-- Back and its tick box gone while the page moves
T.catches("listHead:GetFrameLevel() + 1", "listHead:GetFrameLevel()")
-- One glide dark halfway: each of the slate's pictures fades alone
T.catches("max(0, p) ^ (1 / depth)", "p")

T.test("slide: never two texts to read at once, on whole pixels, never backwards", function()
	local ns = open()
	local F, PX = ns.F, ns.Pixel()
	for _, dir in ipairs({ "open", "back" }) do
		if dir == "open" then
			otherRow(ns):Click()
		else
			ns.SwapBack()
		end
		local was
		while ns.SwapMoving() do
			WOW.Advance(0.005)
			local list, page = writings(ns)
			T.ok(math.min(list, page) < 0.12, ("%s: the list's writing %.2f, the page's %.2f"):format(dir, list, page))
			for _, x in ipairs({ listX(ns), pageX(ns) }) do
				T.near(x / PX, math.floor(x / PX + 0.5), 1e-3, "whole pixels")
			end
			if ns.SwapMoving() then
				local x = pageX(ns) * (dir == "open" and -1 or 1)
				T.ok(not was or x >= was - 1e-6, dir .. ": one way all along")
				was = x
			end
		end
		settled(ns, dir == "open" and "page" or "list", dir)
	end
end)

-- The search's field: how far right of its place it stands, and how far right of its glass its words begin (units).
local function field(ns)
	local F = ns.F
	local head, left, words = WOW.AbsRect(F.listHead), WOW.AbsRect(F.searchWell), WOW.AbsRect(F.search)
	local _, _, glass = WOW.AbsRect((F.search:GetParent():GetRegions()))
	return left - head - F.searchX[1], words - glass
end

T.test("a search and a glide: the field goes with the header's controls; after Back its words still stand right of its glass", function()
	local ns = open({ swapMotion = "slide" })
	local F = ns.F
	local _, gap = field(ns)
	T.ok(gap > 0, "fixture: the words right of the glass")
	local function backAndSearch(what)
		otherRow(ns):Click()
		WOW.Advance(0.4)
		ns.SwapBack()
		WOW.Advance(0.4)
		F.searchBtn:Click()
		F.search:SetText("azshara")
		WOW.Advance(0.4)
		T.ok(F.search:IsVisible(), "fixture: searching")
		local x, words = field(ns)
		T.near(words, gap, TOL, what .. ": the words right of the glass")
		T.near(x, 0, TOL, what .. ": the field in its place")
	end
	backAndSearch("a quest opened, then Back")
	otherRow(ns):Click() -- the next one, with the search still on
	WOW.Advance(0.01)
	WOW.Advance(0.012)
	WOW.Advance(0.028)
	T.ok(F.searchWell:IsVisible() and listX(ns) < -5, "fixture: on its way out")
	local x, words = field(ns)
	T.near(x, listX(ns), TOL, "the search's field with the rows")
	T.near(words, gap, TOL, "its words with it")
	WOW.Advance(0.4)
	ns.SwapBack()
	WOW.Advance(0.4)
	backAndSearch("one opened from a search, then Back")
end)
-- the slide moves the search's words, not their field: left on its glass
T.catches("at(F.searchWell, h, X", "at(F.search, h, X")
-- the search's field left behind as the header's controls slide
T.catches("\t\tat(F.searchWell, h, X[1] + x)\n", "")

T.test("a glide with the chain open: its panel slides out with the page, and goes with it", function()
	local ns = open({ swapMotion = "slide", autoChain = true })
	local F, L, PX = ns.F, ns.Layout, ns.Pixel()
	ns.PickQuest(6184)
	T.ok(ns.DrawerIsOpen(), "fixture: a chain")
	T.ok(not F.drawer:IsShown(), "drawn in the next frame, the page alone in the click's")
	WOW.NextFrame()
	T.near(F.drawer:GetAlpha(), 0, TOL, "not at once")
	T.near(at(ns, F.drawer, L.wing.x), 30, PX, "30 units in behind the quest's side")
	local clip = F.drawer:GetParent()
	T.ok(clip ~= F.mmOver and clip:GetParent() == F.mmOver, "in a frame over the map")
	T.eq(clip._calls.SetClipsChildren[1], true, "cut at the map's edge")
	T.near(clip:GetWidth(), L.mmBox.map.w * L.k, TOL, "as wide as the map")
	T.eq(F.mmEdge:GetParent(), clip, "its edge with it")
	T.ok(F.mmEdge:GetFrameLevel() > F.drawer:GetFrameLevel(), "over it")
	WOW.Advance(0.012)
	WOW.Advance(0.012)
	WOW.Advance(0.05)
	local a = F.drawer:GetAlpha()
	T.ok(a > 0.1 and a < 1, "coming")
	T.near(F.mmEdge:GetAlpha(), a, TOL, "the edge as clear")
	T.near(at(ns, F.drawer, L.wing.x), pageX(ns), TOL, "as far over as the page's text")
	WOW.Advance(0.3)
	settled(ns, "page", "open")
	T.eq(clip._calls.SetClipsChildren[1], false, "at rest nothing is cut")
	ns.SwapBack()
	T.eq(ns.DrawerIsOpen(), false, "shut")
	T.ok(F.drawer:IsShown() and F.mmEdge:IsShown(), "still seen as it goes")
	WOW.Advance(0.012)
	WOW.Advance(0.012)
	WOW.Advance(0.05)
	a = F.drawer:GetAlpha()
	T.ok(a > 0 and a < 1, "going")
	WOW.Advance(0.3)
	settled(ns, "list", "back")
	T.eq(F.mmEdge:IsShown(), false, "its edge gone too")
	local ns = open({ swapMotion = "fade", autoChain = true })
	ns.PickQuest(6184)
	T.near(ns.F.drawer:GetAlpha(), 1, TOL, "fade: the panel at once, as before")
	T.eq(ns.F.drawer:GetParent(), ns.F.mmOver, "where it was")
	WOW.Advance(0.3)
	ns.SwapBack()
	T.eq(ns.F.drawer:IsShown(), false, "and gone at once")
end)
-- the chain's panel gone at once on Back
T.catches("P.open or not ns.SwapTakesChain()", "true")

T.test("the page scrolled while it slides away: its text stays with the slide", function()
	local ns = open({ swapMotion = "slide" })
	WOW.quests[6184].desc = ("A long paragraph.\n\n"):rep(30) -- a page that scrolls
	ns.PickQuest(6184)
	WOW.Advance(0.5)
	ns.SwapBack()
	WOW.Advance(0.02)
	WOW.Advance(0.02)
	WOW.RunScript(ns.F.page, "OnMouseWheel", -1)
	local x, off = pageX(ns), ns.S.pageOff
	T.ok(x > 0, "on its way out")
	for i = 1, 5 do
		WOW.Advance(0.01)
		T.ok(pageX(ns) > x and ns.S.pageOff > off, "frame " .. i .. ": both go on")
		x, off = pageX(ns), ns.S.pageOff
	end
	ns.RenderPage() -- drawn meanwhile: an objective of it counted
	T.near(pageX(ns), x, TOL, "a draw leaves it there too")
	WOW.Advance(0.5)
	settled(ns, "list", "back")
end)
-- a page scrolled on its way out stands at its place again
T.catches('area, "TOPLEFT", U(content.over or 0), U(', 'area, "TOPLEFT", 0, U(')

T.test("fade: the same way through, nothing slides, nothing re-anchored", function()
	local ns = open({ swapMotion = "fade" })
	local F = ns.F
	local M, C = ns.Layout.mm.swapMotion.fade, ns.SwapCurve
	otherRow(ns):Click()
	T.near(F.pageArea:GetAlpha(), 0, TOL)
	T.near(pageX(ns), 0, TOL, "the text in place from the start")
	-- each frame sets alphas only: nothing is re-anchored
	local moved, la, pc = 0, F.listArea.SetPoint, F.pageContent.SetPoint
	F.listArea.SetPoint = function(...)
		moved = moved + 1
		return la(...)
	end
	F.pageContent.SetPoint = function(...)
		moved = moved + 1
		return pc(...)
	end
	frames(ns, 10, 0.01, "fade")
	F.listArea.SetPoint, F.pageContent.SetPoint = la, pc
	T.eq(moved, 0, "a crossfade frame re-anchors nothing")
	local p = C(0.5)
	T.near(F.list:GetAlpha(), 1 - p, 0.01)
	T.near(F.listArea:GetAlpha(), 0, TOL)
	T.near(F.pageArea:GetAlpha(), (p - M.seam) / (1 - M.seam), 0.01)
	T.near(listX(ns), 0, TOL)
	T.near(pageX(ns), 0, TOL)
	WOW.Advance(0.15)
	settled(ns, "page", "faded")
end)

T.test("a second click turns the motion from where it stands: a glide's with its speed, a fade's in the time still to go", function()
	local ns = open({ swapMotion = "slide" })
	local F = ns.F
	otherRow(ns):Click()
	WOW.Advance(0.01)
	WOW.Advance(0.012)
	WOW.Advance(0.02)
	local x0 = pageX(ns)
	WOW.Advance(0.01)
	local x, a = pageX(ns), F.listSlate:GetAlpha()
	T.ok(x < x0, "fixture: on its way in")
	ns.SwapBack()
	T.eq(ns.SwapMoving(), "list")
	T.near(pageX(ns), x, TOL, "the text goes on from where it stood")
	T.near(F.listSlate:GetAlpha(), a, TOL, "the slate from where it stood")
	WOW.Advance(0.01)
	T.ok(pageX(ns) < x, "on the way it was going for a moment: it slows, turns, never stops dead")
	WOW.Advance(0.25)
	settled(ns, "list", "turned and done")
	T.ok(not F.swapBack:IsShown())
	-- four quick clicks, then rest
	for _ = 1, 2 do
		otherRow(ns):Click()
		WOW.Advance(0.03)
		WOW.Advance(0.03)
		ns.SwapBack()
		WOW.Advance(0.02)
	end
	T.ok(F.pageArea:GetAlpha() >= 0 and pageX(ns) <= 30 and pageX(ns) >= 0, "never past its ends")
	WOW.Advance(0.3)
	settled(ns, "list", "quick clicks")
	local ns = open({ swapMotion = "fade" })
	local F = ns.F
	otherRow(ns):Click()
	WOW.Advance(0.05)
	local a, cl = F.list:GetAlpha(), F.listArea:GetAlpha()
	ns.SwapBack()
	T.eq(ns.SwapMoving(), "list")
	T.near(F.list:GetAlpha(), a, TOL, "the slate from where it stood")
	T.near(F.listArea:GetAlpha(), cl, TOL, "the rows' writing from where it stood")
	frames(ns, 4, 0.01, "turned early")
	WOW.Advance(0.12) -- the share of the way it had come (a quarter): well within a Back
	settled(ns, "list", "turned and done within a Back")
	T.ok(not F.swapBack:IsShown())
	-- turned late: the text's writing goes first, then the rows' comes
	otherRow(ns):Click()
	WOW.Advance(0.1)
	local page = F.pageArea:GetAlpha()
	T.ok(page > 0.5, "the text's writing most of the way in")
	ns.SwapBack()
	T.near(F.pageArea:GetAlpha(), page, TOL, "from where it stood")
	frames(ns, 12, 0.01, "turned late")
	WOW.Advance(0.1)
	settled(ns, "list", "turned late and done")
end)
-- a second click stops the motion dead before it turns
T.catches("local v = turn and now.v", "local v = turn and 0")

T.test("a chain already open beside the list (its row menu) stays as it is when a quest opens, and goes with the page", function()
	local ns = open({ swapMotion = "slide" })
	local F, L = ns.F, ns.Layout
	ns.SelectQuest(6184)
	ns.ShowChain()
	T.ok(ns.SwapView() == "list" and F.drawer:IsShown(), "fixture: open beside the list")
	WOW.Advance(0.5)
	ns.PickQuest(6184)
	T.eq(ns.SwapMoving(), "page")
	repeat
		T.near(F.drawer:GetAlpha(), 1, TOL, "whole: it never blinks out and in")
		T.near(at(ns, F.drawer, L.wing.x), 0, TOL, "in place")
		WOW.Advance(0.01)
	until not ns.SwapMoving()
	settled(ns, "page", "open")
	ns.SwapBack()
	WOW.Advance(0.012)
	WOW.Advance(0.012)
	WOW.Advance(0.08)
	T.ok(F.drawer:IsShown() and F.drawer:GetAlpha() < 1, "Back: going with the page")
	WOW.Advance(0.4)
	settled(ns, "list", "back")
end)
-- a chain open beside the list hidden and slid in again
T.catches("comes or ns.SwapTakesChain() or not (F.drawer and F.drawer:IsShown())", "true")

T.test("your zone held at the list's top: its rows go with the list's, its card fades in place, before the slate", function()
	WOW.place = { sub = "The Shaper's Terrace", real = "Un'Goro Crater" }
	local ns = open({ swapMotion = "slide", zoneFirst = true })
	local F, L = ns.F, ns.Layout
	local held = F.listHeld
	T.ok(held and held:IsShown(), "fixture: held")
	T.eq(held.rows[1]:GetParent(), held.area, "its rows on one frame")
	T.eq(held.area:GetFrameLevel(), held:GetFrameLevel(), "at the panel's own level")
	local function x()
		return select(4, held.area:GetPoint(1)) / L.k
	end
	otherRow(ns):Click()
	WOW.Advance(0.01)
	WOW.Advance(0.012)
	WOW.Advance(0.028)
	T.near(x(), listX(ns), TOL, "as far over as the list's")
	T.ok(x() < -5, "fixture: moving")
	T.near(select(4, held:GetPoint(1)), 0, TOL, "the card still")
	T.near(held:GetAlpha(), 1, TOL, "as faint: with all that is on the slate")
	T.near(held.area:GetAlpha(), 1, TOL, "and once only")
	repeat
		WOW.Advance(0.002)
		local p = 1 - pageX(ns) / 30
		T.ok(p < 0.8 or F.listClip:GetAlpha() < 0.01, "its card gone before the slate: no dark box over the page's title")
	until p > 0.9
	WOW.Advance(0.4)
	settled(ns, "page", "open")
	ns.SwapBack()
	WOW.Advance(0.5)
	settled(ns, "list", "back")
	T.near(x(), 0, TOL, "the held rows in place")
	T.near(held:GetAlpha(), 1, TOL, "whole")
	WOW.place = nil
end)

T.test("unseen: no motion as the window opens straight to a page; a hide mid-motion snaps it, on the list", function()
	for _, how in ipairs({ "slide", "fade" }) do
		local ns = open({ swapMotion = how })
		local id = otherRow(ns).data.q.id
		ns.Hide()
		T.ok(CleanQuestLog.OpenQuest(id), "OpenQuest while shut")
		settled(ns, "page", how .. ": opened straight to the page")
		ns.SwapBack()
		settled(ns, "list", how .. ": Back at once: the window has only just shown")
		WOW.Advance(0.2)
		ns.PickQuest(6184) -- one with a chain
		T.eq(ns.SwapMoving(), "page")
		WOW.Advance(0.03)
		WOW.Advance(0.03)
		ns.Hide()
		settled(ns, "list", how .. ": hidden mid-motion: snapped, then back to the list")
		ns.Show()
		WOW.Advance(0.2)
		ns.PickQuest(6184)
		WOW.Advance(0.03)
		ns.KeepSettings({ swapMotion = "instant" })
		settled(ns, "page", how .. ": another pick in the settings snaps it too")
	end
end)

T.test("the press: a row's title 1 unit in and its tint squeezed, given back off the row; the right button squeezes the page", function()
	local ns = open()
	local F, k = ns.F, ns.Layout.k
	local row = otherRow(ns)
	local _, _, _, x0, y0 = row.level:GetPoint(1)
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnMouseDown", "LeftButton")
	local _, _, _, x1, y1 = row.level:GetPoint(1)
	T.near((x1 - x0) / k, 1, TOL, "title right")
	T.near((y0 - y1) / k, 1, TOL, "title down")
	T.ok(row.hover.squeeze and row.hover.squeeze.hold:IsPlaying() and not row.squeeze, "the tint squeezed, not the text")
	WOW.mouseOver[row] = nil
	WOW.RunScript(row, "OnLeave")
	local _, _, _, x2 = row.level:GetPoint(1)
	T.near(x2, x0, TOL, "slid off: the title back")
	T.ok(not row.hover.squeeze.hold:IsPlaying() and row.hover.squeeze.give:IsPlaying(), "slid off: the squeeze given back")
	WOW.RunScript(row, "OnMouseUp", "LeftButton")
	T.eq(ns.SwapView(), "list", "let go off the row: nothing opens")
	-- held through the click: rides out with the list, let go when it has gone
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnMouseDown", "LeftButton")
	WOW.RunScript(row, "OnMouseUp", "LeftButton")
	row:Click()
	WOW.mouseOver[row] = nil
	T.ok(row.hover.squeeze.hold:IsPlaying(), "the press leaves with the list")
	WOW.Advance(0.4)
	T.ok(not row.hover.squeeze.hold:IsPlaying(), "let go once the list has gone")
	local _, _, _, x3 = row.level:GetPoint(1)
	T.near(x3, x0, TOL)
	-- the right button on the page: squeezed with Back pressed; let go off the page: given back
	WOW.RunScript(F.page, "OnMouseDown", "RightButton")
	T.ok(F.page.squeeze.hold:IsPlaying() and F.swapBack.down, "page squeezed, Back pressed")
	-- never a clip frame (a Scale on one hides the icons inside it, in game)
	T.ok(not F.pageArea.squeeze and not (F.rwPin and F.rwPin.clip.squeeze), "the clips keep still")
	-- pushed: the text area (and the pinned block) a unit right and down, the wash over the page
	local sink, m = ns.Layout.mm.swapMotion.sink, F.pageArea.placeMemo
	T.near(m.x, ns.Layout.ps.x + sink, TOL, "the text sunk right")
	T.near(m.y, ns.Layout.ps.y + F.pageBar + sink, TOL, "and down")
	T.ok(F.pagePress:IsShown(), "the wash over the page")
	T.ok(F.pagePress.fadeIn:IsPlaying(), "the wash comes on with the squeeze, not at once")
	T.ok(F.pagePress:GetFrameLevel() > F.pageContent:GetFrameLevel(), "over the text")
	if F.rwPin and F.rwPin.at then
		T.eq(F.rwPin.sink, sink, "the pinned block sunk with it")
	end
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	T.near(F.pageArea.placeMemo.x, ns.Layout.ps.x, TOL, "up again on let go")
	T.near(F.pageArea.placeMemo.y, ns.Layout.ps.y + F.pageBar, TOL)
	T.ok(not F.pagePress:IsShown(), "the wash gone")
	T.ok(not F.rwPin or (F.rwPin.sink or 0) == 0)
	T.ok(not F.page.squeeze.hold:IsPlaying() and not F.swapBack.down, "given back")
	T.eq(ns.SwapView(), "page")
	-- held past the press, let go over it: Back at once, the page leaving pressed in
	local M = ns.Layout.mm.swapMotion
	WOW.RunScript(F.page, "OnMouseDown", "RightButton")
	WOW.mouseOver[F.page] = true
	WOW.Advance(M.press + 0.05)
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapMoving(), "list")
	T.ok(F.pagePress:IsShown(), "let go: the pushed look leaves with the page (no flicker)")
	T.near(F.pageArea.placeMemo.y, ns.Layout.ps.y + F.pageBar + M.sink, TOL, "still sunk after Back's relayout")
	T.ok(F.page.squeeze.hold:IsPlaying(), "the page leaves pressed in")
	WOW.Advance(0.4)
	settled(ns, "list", "back")
	T.ok(not F.page.squeeze.hold:IsPlaying())
	T.ok(not F.pagePress:IsShown(), "the pushed look gone once the page has")
	T.near(F.pageArea.placeMemo.y, ns.Layout.ps.y + F.pageBar, TOL, "and up again")
	-- a quick click: Back on the release, the press going on to its end as the page leaves
	otherRow(ns):Click()
	WOW.Advance(0.4)
	T.eq(ns.SwapView(), "page")
	WOW.RunScript(F.page, "OnMouseDown", "RightButton")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapMoving(), "list", "quick click: Back at once, not after the press")
	T.ok(F.pagePress:IsShown(), "pressed as it leaves")
	T.ok(F.page.squeeze.hold:IsPlaying(), "the squeeze going on to its end")
	T.near(F.page.squeeze.s, 1 - 1.5 * (1 - M.page), TOL, "taken on deeper as the page leaves: one movement")
	T.near(F.page.squeeze.from, M.page, TOL, "from where it stood (the stub has no smooth progress: the press's end)")
	WOW.Advance(0.05)
	T.ok(F.pagePress:IsShown(), "still pressed as it leaves")
	T.near(F.pagePress:GetAlpha(), 1, TOL, "the wash whole under the slate as it comes over the page")
	WOW.Advance(0.4)
	settled(ns, "list", "back after a quick click")
	T.ok(not F.pagePress:IsShown() and (not F.rwPin or (F.rwPin.sink or 0) == 0), "all up once it has gone")
	-- with the motion off, no press
	ns.KeepSettings({ swapMotion = "instant" })
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnMouseDown", "LeftButton")
	local _, _, _, x4 = row.level:GetPoint(1)
	T.near(x4, x0, TOL, "instant: no press")
	WOW.mouseOver[row] = nil
end)

-- The first-time help tip over the page (UI/Frame/SwapBar.lua): a right-click on it goes Back pressed like the page's,
-- then puts it away (hiding it first would drop the press it holds: the review, 17 Dec 2026).
T.test("the press on the first-time help tip: the page leaves pressed in, then the tip goes for good", function()
	local ns = open(nil)
	local F = ns.F
	otherRow(ns):Click()
	WOW.Advance(0.4)
	local tip = F.swapTip
	T.ok(tip and tip:IsVisible(), "the tip shows")
	WOW.RunScript(tip, "OnMouseDown", "RightButton")
	T.ok(F.page.squeeze.hold:IsPlaying(), "pressed")
	WOW.mouseOver[tip] = true
	WOW.RunScript(tip, "OnMouseUp", "RightButton")
	WOW.mouseOver[tip] = nil
	T.eq(ns.SwapMoving(), "list", "Back")
	T.ok(F.pagePress:IsShown() and F.page.squeeze.hold:IsPlaying(), "the page leaves pressed in")
	T.eq(tip:IsShown(), false, "the tip put away")
	T.eq(CleanQuestLogDB.tipRightBack, true, "for good")
	WOW.Advance(0.4)
	settled(ns, "list", "back")
end)

T.test("the sound: the book opens and closes with the motion; the setting turns it off (on by default)", function()
	local played, play = {}, PlaySound
	SOUNDKIT.IG_SPELLBOOK_OPEN, SOUNDKIT.IG_SPELLBOOK_CLOSE = 829, 830
	PlaySound = function(id)
		played[#played + 1] = id
	end
	local ns = open()
	T.eq(ns.Setting("soundFocus"), true, "on by default, the clicks' switch")
	played = {} -- the window's own open sound
	otherRow(ns):Click()
	WOW.Advance(0.4)
	ns.SwapBack()
	WOW.Advance(0.4)
	T.eq(table.concat(played, " "), "829 830", "open, then back")
	ns.KeepSettings({ soundFocus = false })
	otherRow(ns):Click()
	WOW.Advance(0.4)
	ns.SwapBack()
	T.eq(#played, 2, "off: silent")
	PlaySound, SOUNDKIT.IG_SPELLBOOK_OPEN, SOUNDKIT.IG_SPELLBOOK_CLOSE = play, nil, nil
end)

-- The list structure review (15 Dec 2026): the row's press is the list's (UI/List/RowInput.lua), so a redraw keeps it
-- as drawn and the window hiding mid-press leaves nothing behind (the title moved, the tint squeezed).
T.test("the press: a redraw keeps it as it is; the window hiding mid-press drops it", function()
	local ns = open()
	local k, P = ns.Layout.k, ns.Layout.rowLight.press
	local row = otherRow(ns)
	local _, _, _, x0, y0 = row.level:GetPoint(1)
	WOW.mouseOver[row] = true
	WOW.RunScript(row, "OnEnter")
	WOW.RunScript(row, "OnMouseDown", "LeftButton")
	ns.RenderList()
	T.ok(row.hover:IsShown(), "still lit")
	T.near(select(4, row.hover:GetVertexColor()), P, 1e-6, "still the press's deeper tint")
	T.ok(row.hover.squeeze.hold:IsPlaying(), "still squeezed")
	local _, _, _, x1 = row.level:GetPoint(1)
	T.near((x1 - x0) / k, 1, TOL, "the title still in")
	ns.Hide() -- the button still down: the client sends the row no mouse-up
	local _, _, _, x2, y2 = row.level:GetPoint(1)
	T.near(x2, x0, TOL, "hidden: the title back")
	T.near(y2, y0, TOL)
	T.ok(not row.hover.squeeze.hold:IsPlaying(), "hidden: the squeeze let go")
	T.ok(not row.sunk, "nothing kept")
	WOW.mouseOver[row] = nil
	ns.Show()
	WOW.RunTimers()
	T.eq(row.hover:IsShown(), false, "shown again: no tint left")
	local _, _, _, x3 = row.level:GetPoint(1)
	T.near(x3, x0, TOL, "shown again: the title where it belongs")
end)

T.test("the press from a child of the page (the chain header): shown; the child hidden mid-hold gives it back", function()
	local ns = open({ swapMotion = "fade" })
	local F = ns.F
	ns.PickQuest(6184)
	WOW.Advance(0.4)
	local link = F.chainBar
	WOW.RunScript(link, "OnMouseDown", "RightButton")
	T.ok(F.pagePress:IsShown() and F.swapBack.down, "pressed from the line")
	link:Hide() -- a page redraw hides it before the release: no OnMouseUp comes
	T.ok(not F.pagePress:IsShown() and not F.swapBack.down, "given back, not stuck down")
	T.near(F.pageArea.placeMemo.y, ns.Layout.ps.y + F.pageBar, TOL, "the text up again")
	T.eq(ns.SwapView(), "page")
	link:Show()
	WOW.mouseOver[link] = true
	WOW.RunScript(link, "OnMouseUp", "RightButton")
	WOW.mouseOver[link] = nil
	T.eq(ns.SwapView(), "list", "let go over it after all: Back")
end)

T.test("the page's squeeze leaves the chain header alone (its map's pieces came apart: stripes); it still comes and goes with the page", function()
	local ns = open({ swapMotion = "fade" })
	local F = ns.F
	local function with(what)
		T.eq(F.chainBar:IsVisible(), F.page:IsVisible(), what)
	end
	T.eq(F.page:IsVisible(), false, "fixture: the list")
	with("with the list: neither")
	ns.PickQuest(6184)
	WOW.Advance(0.4)
	T.ok(F.page:IsVisible(), "fixture")
	with("with the page: both")
	WOW.RunScript(F.page, "OnMouseDown", "RightButton")
	T.ok(F.pagePress:IsShown(), "fixture: pressed")
	local f = F.chainBar
	while f do
		T.ok(f ~= F.page, "not on what is squeezed")
		f = f:GetParent()
	end
	T.eq(F.chainBar:GetFrameLevel(), F.page:GetFrameLevel() + F.chainBar.raise, "over the page as before")
	T.ok(F.chainBar:GetFrameLevel() < F.pagePress:GetFrameLevel(), "under the press's wash")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	WOW.Advance(0.5)
	T.eq(ns.SwapView(), "list", "fixture: Back")
	with("back at the list: neither")
	ns.PickQuest(6184)
	WOW.Advance(0.4)
	ns.frame:Hide()
	F.page:Hide() -- while the window is shut
	ns.frame:Show()
	T.eq(F.chainBar:IsVisible(), F.page:IsVisible(), "the window shown again")
end)
-- the chain header squeezed with the page: stripes in its map
T.catches('", nil, holder(pane)', '", nil, pane')

T.test("the press and the party pill: let go where it began, the click follows; anywhere else, given back", function()
	local ns = open()
	ns.Party.fake = 2
	ns.CheckListParty()
	local row = otherRow(ns)
	local pill = row.pill
	T.ok(pill and pill:IsShown(), "a pill")
	local _, _, _, x0 = row.level:GetPoint(1)
	local function titleX()
		return (select(4, row.level:GetPoint(1)))
	end
	-- pressed on the pill, let go on the row's body: no click comes (the game's), so given back
	WOW.mouseOver[row], WOW.mouseOver[pill] = true, true
	WOW.RunScript(pill, "OnMouseDown", "LeftButton")
	T.ok(titleX() ~= x0, "a press on the pill presses the row")
	WOW.mouseOver[pill] = nil
	WOW.RunScript(pill, "OnMouseUp", "LeftButton")
	T.near(titleX(), x0, TOL, "pill to body: given back")
	-- pressed on the body, let go on the pill
	WOW.RunScript(row, "OnMouseDown", "LeftButton")
	WOW.mouseOver[pill] = true
	WOW.RunScript(row, "OnLeave")
	WOW.RunScript(row, "OnMouseUp", "LeftButton")
	T.near(titleX(), x0, TOL, "body to pill: given back")
	WOW.RunScript(row, "OnEnter")
	T.near(titleX(), x0, TOL, "and not pressed again on coming back")
	-- pressed and let go on the pill: its click is the row's, the press rides out with the list
	WOW.RunScript(pill, "OnMouseDown", "LeftButton")
	WOW.RunScript(pill, "OnMouseUp", "LeftButton")
	pill:Click("LeftButton")
	T.eq(ns.SwapMoving(), "page", "the quest opens")
	T.ok(row.hover.squeeze.hold:IsPlaying(), "the press leaves with the list")
	WOW.mouseOver[row], WOW.mouseOver[pill] = nil, nil
	WOW.Advance(0.4)
	ns.Party.fake = nil
end)
-- a press begun on the party pill kept when let go on the row
T.catches("\t\tthere = onPill(row)\n", "\t\tthere = row:IsMouseOver()\n")
