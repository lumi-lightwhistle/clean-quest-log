-- swapmotion (the open-back round, 15 Dec 2026; CQL-session-prompts/35-open-back): how Swap's page opens and goes back.
-- "instant" swaps at once (as before); "fade" goes through (the outgoing writing first, then the incoming, never both,
-- while the grounds cross over); "slide" (the default) also slides the writing 30 units inside its own clips. Open 0.2 s, Back 0.16 s; a second click turns the motion from where it
-- stands; nothing moves as the window opens straight to a page, and a motion under way snaps to its end when the window
-- hides. A row shows its press (title 1 unit in, its tint squeezed) and the right button held on the page squeezes it
-- with Back pressed. UI/Frame/SwapMotion.lua, SwapPress.lua.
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

local function settled(ns, view, what)
	local F = ns.F
	T.eq(ns.SwapMoving(), nil, what .. ": no motion")
	T.eq(F.list:IsShown(), view == "list", what .. ": the list")
	T.eq(F.page:IsShown(), view == "page", what .. ": the page")
	T.near(F.list:GetAlpha(), 1, TOL, what .. ": the list whole")
	T.near(F.page:GetAlpha(), 1, TOL, what .. ": the page whole")
	T.near(F.listArea:GetAlpha(), 1, TOL, what .. ": the rows' writing whole")
	T.near(F.pageArea:GetAlpha(), 1, TOL, what .. ": the text's writing whole")
	T.near(listX(ns), 0, TOL, what .. ": the rows in place")
	T.near(pageX(ns), 0, TOL, what .. ": the text in place")
end

T.test("the setting: slide by default; instant swaps at once as before; the curve: fast out, slow in, from rest", function()
	local ns = open()
	T.eq(ns.SwapMotion(), "slide")
	ns.SetSwapMotion("bogus")
	T.eq(ns.SwapMotion(), "slide", "unknown values: the default")
	ns.SetSwapMotion("instant")
	otherRow(ns):Click()
	settled(ns, "page", "instant open")
	ns.SwapBack()
	settled(ns, "list", "instant back")
	local C = ns.SwapCurve
	T.near(C(0), 0, 1e-6)
	T.near(C(1), 1, 1e-6)
	T.ok(C(0.05) < 0.01, "from rest: nothing jumps in the first frame")
	T.near(C(0.3), 0.37, 0.02, "past the seam (0.35) by 30% of the time: the outgoing writing goes quickly")
	T.near(C(0.5), 0.78, 0.02, "fast out")
	T.ok(C(0.9) > 0.99, "slow in: settling softly")
end)

-- The two writings as they show: the list's (its rows under its slate) and the page's (its text under the list).
local function writings(F)
	local a = F.list:GetAlpha()
	return a * F.listArea:GetAlpha(), F.pageArea:GetAlpha() * (1 - a)
end

-- n frames of dt, each with one writing at most.
local function frames(F, n, dt, what)
	for i = 1, n do
		WOW.Advance(dt)
		local list, page = writings(F)
		T.ok(math.min(list, page) < 0.001, ("%s, frame %d: one writing at a time (list %.2f, page %.2f)"):format(what, i,
			list, page))
	end
end

T.test("slide: the list's writing goes, then the page's comes, never both; the grounds cross over all the way; the rows go left and the text comes from the right; Back mirrors it", function()
	local ns = open()
	local F = ns.F
	local M, C, PX = ns.Layout.mm.swapMotion, ns.SwapCurve, ns.XPPixel()
	local function coming(p)
		return math.max(0, (p - M.seam) / (1 - M.seam))
	end
	otherRow(ns):Click()
	T.eq(ns.SwapView(), "page")
	T.eq(ns.SwapMoving(), "page")
	T.ok(F.list:IsShown() and F.page:IsShown(), "both show while it moves")
	-- its first frame is the list as it stood
	T.near(F.list:GetAlpha(), 1, TOL, "the slate whole")
	T.near(F.listArea:GetAlpha(), 1, TOL, "the rows whole")
	T.near(F.pageArea:GetAlpha(), 0, TOL, "the page's writing not yet")
	T.near(F.page:GetAlpha(), 1, TOL, "the parchment whole under the slate: nothing ever thins to the window")
	T.near(pageX(ns), 30, PX, "the text 30 units right")
	T.near(F.swapBack:GetAlpha(), 0, TOL, "Back not yet")
	T.ok(F.listCtl:IsShown() and F.listCtl:GetAlpha() > 0.99, "the list's controls as they stood")
	frames(F, 6, 0.01, "open")
	local p = C(0.3) -- 60 of 200 ms
	T.near(F.listArea:GetAlpha(), 0, TOL, "by 30% of the time the rows' writing has gone")
	T.near(F.pageArea:GetAlpha(), coming(p), 0.01, "and the text's is coming")
	T.near(F.list:GetAlpha(), 1 - p, 0.01, "the slate a third of the way over to the parchment")
	T.near(listX(ns), -30 * p, PX, "the rows going left")
	T.near(pageX(ns), 30 * (1 - p), PX, "the text coming from the right")
	T.ok(F.listCtl:GetAlpha() < 0.01, "the list's controls gone with its writing")
	frames(F, 4, 0.01, "open")
	p = C(0.5)
	T.near(F.pageArea:GetAlpha(), coming(p), 0.01, "half the time: the text two thirds in")
	T.near(F.swapBack:GetAlpha(), coming(p) * p, 0.01, "Back with the page's writing as it shows")
	if F.rwPin and F.rwPin.clip then
		T.near(F.rwPin.clip:GetAlpha(), coming(p) * p, 0.01, "the pinned rewards (drawn over the list) with it too")
	end
	T.ok(F.rwPin and F.rwPin.edge and F.rwPin.edge:IsShown(), "the pinned rewards on their plate")
	T.near(F.rwPin.edge:GetAlpha(), p, 0.01, "its edge (drawn over the list) as the parchment shows under the slate")
	WOW.Advance(0.1)
	settled(ns, "page", "opened")
	T.ok(not F.listCtl:IsShown() and not F.fold:IsVisible(), "the list's controls hidden")
	T.near(F.listCtl:GetAlpha(), 1, TOL, "whole again for their next showing")
	T.ok(F.swapBack:IsShown() and math.abs(F.swapBack:GetAlpha() - 1) < TOL, "Back whole")
	ns.SwapBack()
	T.eq(ns.SwapMoving(), "list")
	-- its first frame is the page as it stood
	T.near(F.list:GetAlpha(), 0, TOL, "the slate not yet")
	T.near(F.listArea:GetAlpha(), 0, TOL)
	T.near(F.pageArea:GetAlpha(), 1, TOL, "the text whole")
	T.near(listX(ns), -30, PX, "the rows 30 units left")
	T.near(F.swapBack:GetAlpha(), 1, TOL, "Back as it stood")
	T.ok(F.listCtl:IsShown() and F.listCtl:GetAlpha() < 0.01, "the list's controls shown, not yet seen")
	frames(F, 8, 0.01, "back")
	p = C(0.5) -- 80 of 160 ms
	T.near(F.pageArea:GetAlpha(), 0, TOL, "the text's writing gone")
	T.near(F.list:GetAlpha(), p, 0.01, "the slate most of the way over")
	T.near(F.listArea:GetAlpha(), coming(p), 0.01, "the rows' writing coming")
	T.near(F.listCtl:GetAlpha(), p * coming(p), 0.01, "the list's controls with it")
	T.near(F.swapBack:GetAlpha(), 0, TOL, "Back gone with the page's writing")
	T.near(pageX(ns), 30 * p, PX, "the text going right")
	T.near(listX(ns), -30 * (1 - p), PX, "the rows coming back")
	WOW.Advance(0.1)
	settled(ns, "list", "back in 0.16 s")
	T.ok(F.fold:IsVisible() and math.abs(F.listCtl:GetAlpha() - 1) < TOL, "the list's controls whole")
	T.ok(not F.swapBack:IsShown(), "Back hidden")
	T.ok(not F.rwPin or not F.rwPin.clip or F.rwPin.clip:GetAlpha() == 1, "the pinned block whole again")
	T.eq(F.rwPin.edge:GetAlpha(), 1, "and the plate's edge")
end)

T.test("fade: the same way through, nothing slides, nothing re-anchored", function()
	local ns = open({ swapMotion = "fade" })
	local F = ns.F
	local M, C = ns.Layout.mm.swapMotion, ns.SwapCurve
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
	frames(F, 10, 0.01, "fade")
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

T.test("a second click turns the motion from where it stands, in the time still to go", function()
	local ns = open()
	local F = ns.F
	otherRow(ns):Click()
	WOW.Advance(0.05)
	local x, a, cl = pageX(ns), F.list:GetAlpha(), F.listArea:GetAlpha()
	ns.SwapBack()
	T.eq(ns.SwapMoving(), "list")
	T.near(pageX(ns), x, TOL, "the text goes back from where it stood")
	T.near(F.list:GetAlpha(), a, TOL, "the slate from where it stood")
	T.near(F.listArea:GetAlpha(), cl, TOL, "the rows' writing from where it stood")
	frames(F, 4, 0.01, "turned early")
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
	frames(F, 12, 0.01, "turned late")
	WOW.Advance(0.1)
	settled(ns, "list", "turned late and done")
end)

T.test("unseen: no motion as the window opens straight to a page; a hide mid-motion snaps it, on the list", function()
	local ns = open()
	local id = otherRow(ns).data.q.id
	ns.Hide()
	T.ok(CleanQuestLog.OpenQuest(id), "OpenQuest while shut")
	settled(ns, "page", "opened straight to the page")
	ns.SwapBack()
	settled(ns, "list", "Back at once: the window has only just shown")
	WOW.Advance(0.2)
	otherRow(ns):Click()
	T.eq(ns.SwapMoving(), "page")
	ns.Hide()
	settled(ns, "list", "hidden mid-motion: snapped, then back to the list")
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
	WOW.Advance(0.3)
	T.ok(not row.hover.squeeze.hold:IsPlaying(), "let go once the list has gone")
	local _, _, _, x3 = row.level:GetPoint(1)
	T.near(x3, x0, TOL)
	-- the right button on the page: squeezed with Back pressed; let go off the page: given back
	WOW.RunScript(F.page, "OnMouseDown", "RightButton")
	T.ok(F.page.squeeze.hold:IsPlaying() and F.swapBack.pressed, "page squeezed, Back pressed")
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
	T.ok(not F.page.squeeze.hold:IsPlaying() and not F.swapBack.pressed, "given back")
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
	WOW.Advance(0.2)
	settled(ns, "list", "back")
	T.ok(not F.page.squeeze.hold:IsPlaying())
	T.ok(not F.pagePress:IsShown(), "the pushed look gone once the page has")
	T.near(F.pageArea.placeMemo.y, ns.Layout.ps.y + F.pageBar, TOL, "and up again")
	-- a quick click: Back on the release, the press going on to its end as the page leaves
	otherRow(ns):Click()
	WOW.Advance(0.3)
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
	T.near(F.pagePress:GetAlpha(), 1 - F.list:GetAlpha(), TOL, "the wash lifts as the slate comes over the page")
	WOW.Advance(0.2)
	settled(ns, "list", "back after a quick click")
	T.ok(not F.pagePress:IsShown() and (not F.rwPin or (F.rwPin.sink or 0) == 0), "all up once it has gone")
	-- with the motion off, no press
	ns.SetSwapMotion("instant")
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
	WOW.Advance(0.3)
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
	WOW.Advance(0.2)
	settled(ns, "list", "back")
end)

T.test("the sound: the book opens and closes with the motion; the setting turns it off (on by default)", function()
	local played, play = {}, PlaySound
	SOUNDKIT.IG_SPELLBOOK_OPEN, SOUNDKIT.IG_SPELLBOOK_CLOSE = 829, 830
	PlaySound = function(id)
		played[#played + 1] = id
	end
	local ns = open()
	T.eq(ns.SoundFocus(), true, "on by default, the clicks' switch")
	played = {} -- the window's own open sound
	otherRow(ns):Click()
	WOW.Advance(0.3)
	ns.SwapBack()
	WOW.Advance(0.3)
	T.eq(table.concat(played, " "), "829 830", "open, then back")
	ns.SetSoundFocus(false)
	otherRow(ns):Click()
	WOW.Advance(0.3)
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
	T.eq(row.titleAt, nil, "nothing kept")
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
	WOW.Advance(0.3)
	local link = F.chainBar
	WOW.RunScript(link, "OnMouseDown", "RightButton")
	T.ok(F.pagePress:IsShown() and F.swapBack.pressed, "pressed from the line")
	link:Hide() -- a page redraw hides it before the release: no OnMouseUp comes
	T.ok(not F.pagePress:IsShown() and not F.swapBack.pressed, "given back, not stuck down")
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
	WOW.Advance(0.3)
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
	WOW.Advance(0.3)
	ns.frame:Hide()
	F.page:Hide() -- while the window is shut
	ns.frame:Show()
	T.eq(F.chainBar:IsVisible(), F.page:IsVisible(), "the window shown again")
end)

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
	WOW.Advance(0.3)
	ns.Party.fake = nil
end)
