-- Clean Quest Log: how Swap's page opens and goes back: the clock, the starts, turns and ends, the panes' alphas (the user's
-- picks, 15 and 24 Dec 2026, docs/decisions/swap-motion.md). db.swapMotion: "instant", the way it was at first; "slide", One
-- glide (what it shows: SwapGlide.lua); and "fade", in which the views go through each other as
-- Material's "fade through" does: the outgoing view's writing goes first, and only then does the incoming view's come, so two
-- texts never show at once (the user, 15 Dec: in a dissolve the text "stays on afterwards"), while under the writing the
-- panes' grounds cross over all the way. The list's slate lies over the page's parchment, so only the list's alpha moves and
-- nothing ever thins to the window behind. What slides does so inside the clips it already has, so nothing crosses the map.
-- The header's row goes with its view's writing (the list's controls, Back). A second click turns the motion from where it
-- stands. Nothing moves while the window is shut or as it opens straight to a page (the user's rule: no unseen animations).
-- The presses (rows, the right button on the page): SwapPress.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Glide = ns.SwapGlide
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local SOUNDS = { open = "IG_SPELLBOOK_OPEN", back = "IG_SPELLBOOK_CLOSE" } -- the mailbox letter's book (829 / 830)

----------------------------------------
-- The curve: CSS's cubic-bezier as 33 samples, read with a straight line between them
----------------------------------------
local N = 32

local function bez(a1, a2, s)
	local r = 1 - s
	return 3 * r * r * s * a1 + 3 * r * s * s * a2 + s * s * s
end

local function curve(x1, y1, x2, y2)
	local lut = {}
	for i = 0, N do
		local lo, hi = 0, 1
		for _ = 1, 24 do
			local m = (lo + hi) / 2
			if bez(x1, x2, m) < i / N then
				lo = m
			else
				hi = m
			end
		end
		lut[i] = bez(y1, y2, (lo + hi) / 2)
	end
	return function(t)
		if t <= 0 then
			return 0
		elseif t >= 1 then
			return 1
		end
		local f = t * N
		local i = floor(f)
		return lut[i] + (lut[i + 1] - lut[i]) * (f - i)
	end
end

-- One curve for every part of the fade: Material's standard one (fast out, slow in). It starts from rest, so nothing jumps in the
-- first frame, and settles softly. The writing's windows are shares of its progress, as Material's are: the outgoing
-- writing leaves at full speed, the incoming lands gently.
local EASE = curve(0.4, 0, 0.2, 1)
ns.SwapCurve = EASE -- the search's field moves on it too (UI/Header/Search.lua); the tests

-- p's share of the way from lo to hi: 0 before it, 1 after.
local function share(p, lo, hi)
	if p >= hi then
		return 1
	elseif p <= lo then
		return 0
	end
	return (p - lo) / (hi - lo)
end

----------------------------------------
-- Where the panes stand
----------------------------------------
-- Numbers, painted by paint(): pos, from the list (0) to the page (1); a, the list's alpha (its slate and everything on
-- it, over the page: the grounds' cross-over); cl / cp, the list's / the page's writing (its rows' / its text's clip). A
-- view as seen: its writing whole, the other's gone. The glide's numbers, xl / xp and the rest: SwapGlide.lua.
local function pose(page)
	if page then
		return { pos = 1, a = 0, cl = 0, cp = 1 }
	end
	return { pos = 0, a = 1, cl = 1, cp = 0 }
end

local now = { pos = 0 } -- where everything stands while a motion runs
local run -- the motion under way: { t, n, dur, fwd, glide, px, from, to; a glide: v; a fade: seam }
local moving -- it, on the clock
local shownAt -- GetTime() of the window's last show

-- On whole screen pixels: text snaps to pixels and textures don't, so a fraction set the rewards' numbers and their
-- icons a pixel apart from frame to frame. Toward its place, so the last pixels don't come one by one.
local function snap(x)
	local px = run and run.px
	if px and px > 0 then
		return (x < 0 and -1 or 1) * floor(abs(x) / px + 0.001) * px
	end
	return x
end

-- The list's rows: their clip x units over (a frame where they stand still sets nothing). The page's text, and with it the
-- rewards pinned at the page's foot (PageRewardsPin.lua).
local function shiftList(x)
	ns.Move(F.listArea, L.ls.x + x)
end

local function shiftPage(x)
	ns.ScrollOver(F.pageContent, F.pageArea, x)
	ns.ShiftPin(x)
end

-- What each view shows, named here alone. A frame of ns.F by its key (some are made at their first use), or on the pinned rewards; `view`: the
-- one it shows in (none: with what it stands on); `by`: which of `now`'s numbers it is as strong as while the views cross (none: whole).
-- The list lies over the page, so what of the page's draws over the list goes by how much of the page shows.
local PARTS = {
	{ "list", view = "list", by = "a" },
	{ "listArea", by = "cl" }, -- its rows
	{ "listRail", by = "cl" }, -- their scroll bar
	{ "listCtl", view = "list", by = "ctl" }, -- the header's row: the list's controls
	{ "swapBack", view = "page", by = "back" }, -- or Back and its tick box
	{ "page", view = "page" },
	{ "pageArea", by = "cp" }, -- its text
	{ "pageRail", by = "cp" }, -- its scroll bar
	{ "clip", on = "rwPin", by = "pin" }, -- the pinned rewards (PageRewardsPin.lua)
	{ "edge", on = "rwPin", by = "ground" }, -- the plate's gold edge and cast shadow (PagePlate.lua)
	{ "pagePress", by = "ground" }, -- the press's wash (SwapPress.lua)
	{ "chainBar", by = "bars" }, -- the chain's header (PageChain.lua)
	{ "pageStrip", view = "page", by = "bars" }, -- the button bar
}

local function part(p)
	local on = p.on == nil and F or F[p.on]
	return on and on[p[1]]
end

-- The parts of `view` shown and the other's hidden; "both": all of them; nil: none.
function ns.ShowViewParts(view)
	for _, p in ipairs(PARTS) do
		local f = p.view and part(p)
		if f then
			f:SetShown(view == "both" or view == p.view)
		end
	end
	ns.DrawUnseen()
end

-- Each part as strong as s has it; nil: whole.
local function strength(s)
	for _, p in ipairs(PARTS) do
		local f = p.by and part(p)
		if f then
			f:SetAlpha(s and s[p.by] or 1)
		end
	end
end

-- The panes as `now` has them, while a motion runs.
local function paint()
	local s = now
	strength(s)
	if run.glide then
		shiftList(snap(s.xl))
		shiftPage(snap(s.xp))
		Glide.Paint(s, snap)
	end
end

-- Ends the motion: the view as Swap now has it (the other pane hidden), everything whole and in place, the header's
-- row as the view has it, the presses let go at once.
local function finish()
	if not run then
		return
	end
	run = nil
	moving:Stop()
	ns.ShowViewParts(ns.SwapView())
	strength()
	shiftList(0)
	shiftPage(0)
	Glide.End()
	ns.SwapPressDone()
	if ns.SwapView() == "page" then
		ns.Try("search dropped", ns.DropSearch) -- the list it filtered is out of sight (ns.PickQuest)
	end
end

-- One frame of a fade, t of its time gone: pos and the grounds all of the way on the curve; the outgoing writing in [0, seam]
-- of its progress, the incoming in [seam, 1].
local function fade(r, t)
	local p, f, to, s = EASE(t), r.from, r.to, now
	s.pos, s.a = f.pos + (to.pos - f.pos) * p, f.a + (to.a - f.a) * p
	local out, come = r.fwd and "cl" or "cp", r.fwd and "cp" or "cl"
	s[out] = f[out] + (to[out] - f[out]) * share(p, 0, r.seam)
	s[come] = f[come] + (to[come] - f[come]) * share(p, r.seam, 1)
	s.pin = s.cp * (1 - s.a) -- the page's writing as it shows under the list
	s.ground, s.bars, s.ctl, s.back = 1 - s.a, 1 - s.a, s.a * s.cl, s.pin
end

-- The most of a frame's time that counts: a stall slows the motion instead of skipping part of it. A glide's clock starts with
-- its second frame, and what the click itself took (the page laid out) and the frame after it (the map turned, the chain drawn:
-- Core/Draw.lua) doesn't count; a turn's never stands.
local STALL = 0.05
local function most(r)
	if not r.glide or r.n > 2 then
		return STALL
	end
	if r.n == 0 and not r.turn then
		return 0
	end
	return L.mm.swapMotion.first
end

local function step(_, el)
	local r = run
	r.t = r.t + min(el, most(r))
	r.n = r.n + 1
	if r.glide then
		local p
		p, now.v = Glide.At(r)
		Glide.Pose(now, p)
	else
		fade(r, min(1, r.t / r.dur))
	end
	paint()
	if r.t >= r.dur then
		finish()
	end
	return run ~= nil
end

-- After an error in the motion (ST1): the end as finish draws it, even after an error in finish itself; the presses let
-- go first (finish's last step), so a part that fails again can't keep them held.
local function stopped()
	ns.Try("swap motion", ns.SwapPressDone)
	run = true
	finish()
end
moving = ns.EachFrame("swap motion", step, stopped)

----------------------------------------
-- Starting, turning and stopping (from ns.PlaceSwap)
----------------------------------------
-- "fade" or "slide" (One glide) while the motion is on, else nil.
function ns.SwapStyle()
	local m = ns.Setting("swapMotion")
	return m ~= "instant" and m or nil
end

-- How long Back takes (the page's press goes on for as long: SwapPress.lua).
function ns.SwapBackTime()
	local M = L.mm.swapMotion
	return ns.SwapStyle() == "fade" and M.fade.open * M.fade.back or M.slide.back
end

-- Runs fn with every change of view in it shown at once and unheard.
local still
function ns.SwapStill(fn)
	finish()
	still = true
	ns.Try("view", fn)
	still = nil
end

-- Runs fn with a change of view in it moving as ever, but unheard: the settings' pages, while they are on show.
local hushed
function ns.SwapHushed(fn)
	hushed = true
	ns.Try("view", fn)
	hushed = nil
end

-- True when a change of view now would be seen: the window shows and has shown a moment (OpenQuest or a tracker's
-- click opening it straight to a page lays it out at once).
local function seen()
	local f = ns.frame
	return not still and f and f:IsVisible() and shownAt and GetTime() - shownAt >= L.mm.swapMotion.settle
end

local function sound(key)
	if not hushed then
		ns.Sound(SOUNDS[key])
	end
end

-- Snaps any motion to its end (the window hides, the view leaves Swap, the setting changes).
function ns.StopSwapMotion()
	finish()
end

-- After a draw while a motion is under way (ns.PickQuest, ns.SwapBack): its own fade instead of the page's, and
-- everything as the motion has it.
function ns.SwapAfterDraw()
	if run then
		F.pageFade:Stop()
		paint()
	end
end

-- True while the chain's panel leaves with its page (UI/Drawer/Pane/ChainState.lua): not one that stays, beside the list (the settings').
function ns.SwapTakesChain()
	return run ~= nil and run.glide == true and not run.fwd and not ns.MapChainOpen()
end

-- The view a motion under way goes to ("page" / "list"), else nil.
function ns.SwapMoving()
	return run and (run.fwd and "page" or "list") or nil
end

-- A fade to the page (fwd) or the list; a turn: from where everything stands, in the share of the way still to go.
local function startFade(fwd, turn)
	local M = L.mm.swapMotion.fade
	local from, to = turn and { pos = now.pos, a = now.a, cl = now.cl, cp = now.cp } or pose(not fwd), pose(fwd)
	local dur = M.open * (fwd and 1 or M.back)
	if turn then
		dur = dur * max(M.turnMin, abs(to.pos - from.pos))
	end
	-- the outgoing writing's window: all of the seam when it shows whole, none when it has gone already
	run = { t = 0, n = 0, dur = dur, fwd = fwd, seam = M.seam * (fwd and from.cl or from.cp), from = from, to = to }
	fade(run, 0)
end

-- A glide; a turn: from where it stands, at the speed it has.
local function startGlide(fwd, turn)
	local M = L.mm.swapMotion
	local S, to = M.slide, fwd and 1 or 0
	local from = turn and now.pos or 1 - to
	local dur = fwd and S.open or S.back
	local v = turn and now.v or S.kick * (to - from) / dur
	if turn then
		dur = dur * max(M.turn, abs(to - from))
	end
	run = { t = 0, n = 0, dur = dur, fwd = fwd, glide = true, turn = turn, from = from, to = to, v = v, px = ns.Pixel() }
	now.v = v
	Glide.Pose(now, from)
end

-- Swap's view changed from `was` to `view` ("list" / "page"; was nil: the first lay-out). True when a motion takes it over (both panes
-- and both sets of the header's controls shown until it ends); false: the caller shows the view at once.
function ns.SwapMove(was, view)
	local how = ns.SwapStyle()
	local pair = (was == "list" and view == "page") or (was == "page" and view == "list")
	if not (how and pair and seen()) then
		finish()
		return false
	end
	ns.LandBlend() -- a setting's look still on its way (Blend.lua)
	local fwd = view == "page"
	if how == "fade" then
		startFade(fwd, run ~= nil)
	else
		startGlide(fwd, run ~= nil)
		Glide.Start()
	end
	ns.ShowViewParts("both")
	paint()
	moving:Go()
	sound(fwd and "open" or "back")
	return true
end

----------------------------------------
-- Hooks on our own frames, made once the panes exist (from ns.PlaceSwap)
----------------------------------------
local armed

function ns.ArmSwapMotion()
	if armed or not (ns.frame and F.list and F.page) then
		return
	end
	armed = true
	ns.frame:HookScript("OnShow", function()
		shownAt = GetTime()
	end)
	ns.frame:HookScript("OnHide", function()
		shownAt = nil
		finish()
		ns.SwapPressReset()
	end)
	if ns.frame:IsVisible() then
		shownAt = GetTime()
	end
end
