-- Clean Quest Log: the presses that go with Swap's motion (the user's picks, 15 Dec 2026, CQL-session-prompts/35-open-back:
-- "press both; squeeze row subtle; right-click btn + page squeeze subtle"). With the motion on (db.swapMotion "fade" or
-- "slide"), a quest row in Swap's list shows its press: the title 1 unit in (Blizzard's pushed title), the hover tint
-- deeper and drawn in to 97% (the tint only: scaling the row redrew its text at each step, which the user found
-- jittery, 15 Dec); let go over it and the press rides out with the leaving list, slide off and it is given back (the
-- list holds the row's press: UI/List/RowInput.lua). Holding the right button on the quest's side squeezes the page's
-- parchment to 98.5%, sinks what it holds a unit under a dark wash, with Back pressed: let go over it and the page
-- leaves still pressed in (Swap.lua's right-click goes Back), anywhere else both are given back. The motion itself:
-- SwapMotion.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local max = math.max

-- True while Swap's motion is on (the presses go with it; "instant" is as before).
local function on()
	local m = ns.SwapMotion and ns.SwapMotion()
	return m == "fade" or m == "slide"
end

----------------------------------------
-- The squeezes: a Scale animation held at its end (a long end delay), and a short one giving it back
----------------------------------------
-- The frame's squeeze kit, made the first time: `hold` (1 -> s, then held), `give` (the scale it stands at -> 1).
local function kit(f)
	local k = f.squeeze
	if k then
		return k
	end
	local M = L.mm.swapMotion
	k = { hold = f:CreateAnimationGroup(), give = f:CreateAnimationGroup() }
	k.down = k.hold:CreateAnimation("Scale")
	k.down:SetOrigin("CENTER", 0, 0)
	k.down:SetDuration(M.press)
	k.down:SetSmoothing("OUT")
	k.down:SetEndDelay(M.holdFor)
	k.up = k.give:CreateAnimation("Scale")
	k.up:SetOrigin("CENTER", 0, 0)
	k.up:SetDuration(M.give)
	k.up:SetSmoothing("OUT")
	f.squeeze = k
	return k
end

-- The scale a held squeeze stands at (its smooth progress from `from` to `s`).
local function where(k)
	local p = k.down.GetSmoothProgress and k.down:GetSmoothProgress() or 1
	return k.from + (k.s - k.from) * p
end

-- Squeezes f to s, held until let go; around its centre, or (ox, oy) from it.
function ns.SwapSqueeze(f, s, ox, oy)
	local k = kit(f)
	k.give:Stop()
	k.s = s
	k.from = 1
	k.ox, k.oy = ox or 0, oy or 0
	k.down:SetOrigin("CENTER", k.ox, k.oy)
	k.up:SetOrigin("CENTER", k.ox, k.oy)
	k.down:SetDuration(L.mm.swapMotion.press)
	k.down:SetScaleFrom(1, 1)
	k.down:SetScaleTo(s, s)
	k.hold:Stop()
	k.hold:Play()
end

-- Takes a held squeeze on from where it stands to s over dur, still held (Back carrying the page's press out with it,
-- so a quick click is one movement, not a press that stops and then a fade: the user, 15 Dec).
function ns.SwapSqueezeOn(f, s, dur)
	local k = f and f.squeeze
	if not (k and k.hold:IsPlaying()) then
		return
	end
	local cur = where(k)
	k.hold:Stop()
	k.from, k.s = cur, s
	k.down:SetDuration(dur)
	k.down:SetScaleFrom(cur, cur)
	k.down:SetScaleTo(s, s)
	k.hold:Play()
end

-- Lets f's squeeze go: eased back from where it stands, or at once (now: the frame is hidden or has gone).
function ns.SwapLetGo(f, now)
	local k = f and f.squeeze
	if not (k and k.hold:IsPlaying()) then
		return
	end
	local s = where(k)
	k.hold:Stop()
	if now or s > 0.9999 then
		return
	end
	k.up:SetScaleFrom(s, s)
	k.up:SetScaleTo(1, 1)
	k.give:Play()
end

-- The page's squeeze: F.page alone (its parchment, as first built). Never the text's clip (F.pageArea) or the pinned
-- rewards' clip: a Scale animation on a frame that clips its children hides every icon inside it while it plays and
-- leaves the text full size (seen in game 15 Dec, 98.5% and 90%), so they keep still and crisp.
local function squeezePage(s)
	ns.SwapSqueeze(F.page, s)
end

local function letGoPage(now)
	ns.SwapLetGo(F.page, now)
end

-- The page's pushed look while the right button holds it (the user, 15 Dec: "it doesn't feel like my right click is
-- pressing"): all it holds (the text, the pinned rewards) sinks `sink` units right and down, as Blizzard's pushed
-- label, and a dark wash lies over the whole page; let go off the page, both come up at once; Back carries them out with the page. By placement, not an animation: no
-- animation reaches inside the page's clips here. `sunk`: the text area's place as sunk, to undo only that.
local sunk

local function washFrame()
	local w = F.pagePress
	if not w then
		w = CreateFrame("Frame", nil, F.page)
		w:SetAllPoints(F.page)
		local t = w:CreateTexture(nil, "OVERLAY")
		t:SetAllPoints()
		t:SetColorTexture(unpack(ns.C.pagePress))
		-- it comes on with the squeeze, not at once: a fifth darker in one frame read as a step on a quick click
		w.fadeIn = t:CreateAnimationGroup()
		local a = w.fadeIn:CreateAnimation("Alpha")
		a:SetFromAlpha(0)
		a:SetToAlpha(1)
		a:SetDuration(L.mm.swapMotion.press)
		a:SetSmoothing("OUT")
		F.pagePress = w
	end
	local pin = F.rwPin
	local top = max(F.pageContent:GetFrameLevel(), F.pageFadeFrame and F.pageFadeFrame:GetFrameLevel() or 0,
		pin and pin:GetFrameLevel() or 0)
	w:SetFrameLevel(top + 5) -- over the text, its fade and the pinned block
	return w
end

local function pageLook(down)
	local a, d = F.pageArea, L.mm.swapMotion.sink
	local m = a.placeMemo
	if down and m and not sunk then
		sunk = { m.p, m.x, m.y, m.w, m.h } -- before Place (it rewrites the memo)
		ns.Place(a, m.p, m.x + d, m.y + d, m.w, m.h)
		ns.SinkPin(d)
		local w = washFrame()
		w:Show()
		w.fadeIn:Stop()
		w.fadeIn:Play()
	elseif not down and sunk then
		local b = sunk
		sunk = nil
		if m and m.p == b[1] and m.x == b[2] + d and m.y == b[3] + d then -- not placed afresh since (a relayout)
			ns.Place(a, b[1], b[2], b[3], b[4], b[5])
		end
		ns.SinkPin(0)
		F.pagePress.fadeIn:Stop()
		F.pagePress:Hide()
	end
end

----------------------------------------
-- The row's press (the left button on a quest row while Swap's list shows): the list holds and draws it
-- (UI/List/RowInput.lua); this says when, and the squeezes above make it
----------------------------------------
-- True when a left press on a list row shows (Swap's list in view, its motion on).
function ns.SwapRowPress()
	return on() and ns.SwapView() == "list"
end

-- A press that rode out with the leaving list is let go once it has gone (from the motion's end); the page's too.
function ns.SwapPressDone()
	letGoPage(true)
	pageLook(false)
	ns.DropRowPress(true)
end

----------------------------------------
-- Holding the right button on the quest's side
----------------------------------------
local held

-- Back's pressed look, through its own mouse scripts (Core/Widgets.lua's red button).
local function backLook(down)
	local b = F.swapBack
	local fn = b and b:GetScript(down and "OnMouseDown" or "OnMouseUp")
	if fn then
		fn(b)
	end
end

-- Back with the page still pressed: the pushed look (sink, wash) rides out with the leaving page and comes up at the
-- motion's end (ns.SwapPressDone), so letting go never flickers (the user, 15 Dec). Back's relayout places the text
-- area afresh: it is sunk again from there. No motion (unseen): it comes up at once.
local function goBack()
	held = nil
	backLook(false)
	ns.SwapBack()
	if ns.SwapMoving() == "list" then -- the press goes on as the page leaves: half as deep again, over Back
		local M = L.mm.swapMotion
		ns.SwapSqueezeOn(F.page, 1 - 1.5 * (1 - M.page), M.open * M.back)
	end
	local a, d, b = F.pageArea, L.mm.swapMotion.sink, sunk
	local m = a.placeMemo
	if b and m and (m.p ~= b[1] or m.x ~= b[2] + d or m.y ~= b[3] + d) then
		sunk = { m.p, m.x, m.y, m.w, m.h }
		ns.Place(a, m.p, m.x + d, m.y + d, m.w, m.h)
	end
	if not ns.SwapMoving() then
		ns.SwapPressDone()
	end
end

-- Let go over the page: Back at once, the press kept (goBack). A quick click doesn't wait for the press: its squeeze
-- goes on to its end as the page leaves, so the press still finishes, and Back starts on the release (the user, 15 Dec:
-- waiting for the press made a quick click feel slower than it is). True when it goes Back (Swap.lua's right-click
-- then leaves Back to it).
local function backOnRelease(self)
	if not (held and ns.SwapSideOver(self) and ns.SwapOpen()) then
		return false
	end
	goBack()
	return true
end

function ns.SwapPressTakesBack(self)
	return backOnRelease(self)
end

-- The right button down on the quest's side (Swap.lua's hooks, ns.ArmRightBack: the page, strip, header row and their
-- children): the press, with the motion on.
function ns.SwapPressDown(self, button)
	if button == "RightButton" and on() and ns.SwapOpen() and ns.SwapMoving() ~= "page" then
		held = self
		pageLook(true) -- before the squeeze: a frame shown while its parent's Scale plays draws as a small square (in game)
		squeezePage(L.mm.swapMotion.page)
		backLook(true)
	end
end

-- Over the frame with the page still open, Swap.lua's hook has gone Back and the motion took the squeeze; anywhere
-- else it is given back (Swap.lua's hook calls this after its own).
local function giveBack(self)
	held = nil
	pageLook(false)
	backLook(false)
	if not (ns.SwapSideOver(self) and ns.SwapOpen()) and not ns.SwapMoving() then
		letGoPage()
	end
end

function ns.SwapPressUp(self, button)
	if button ~= "RightButton" or not held or backOnRelease(self) then
		return
	end
	giveBack(self)
end

-- The frame holding the press hid before the release (a page redraw): it is given back, as let go off the page.
function ns.SwapPressLost(self)
	if held == self then
		held = nil
		pageLook(false)
		backLook(false)
		if not ns.SwapMoving() then
			letGoPage()
		end
	end
end

-- The window hid: nothing held, on the page or a row.
function ns.SwapPressReset()
	held = nil
	pageLook(false)
	ns.SwapPressDone()
	ns.DropRowPress()
end
