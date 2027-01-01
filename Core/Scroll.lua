-- Clean Quest Log: scrolling without scroll frames: the slim pixel scroll (the page's and the drawer's), the wheel's
-- glide and the thumbs' drag (the list, the page, the chain pane). How a bar looks: Core/ScrollBar.lua.
local _, ns = ...
local L = ns.Layout
local U = ns.U
local max, min = math.max, math.min

----------------------------------------
-- The slim pixel scroll (the page's and the drawer's): no scroll frame, the content moved by whole pixels
----------------------------------------
-- The content `off` units up in its area, on a whole pixel of the screen: the client puts text on one by itself, but no art, so
-- anywhere between two a line stands off its icon, and the chain's bars are smeared (UI/Frame/Groove.lua).
function ns.ScrollTo(content, area, off)
	content.off = off
	content:SetPoint("TOPLEFT", area, "TOPLEFT", U(content.over or 0), U(ns.Whole(off)))
end

-- The content x units over as well, however it is scrolled meanwhile, till it is put back (0): Swap's slide.
function ns.ScrollOver(content, area, x)
	if (content.over or 0) ~= x then
		content.over = x
		ns.ScrollTo(content, area, content.off or 0)
	end
end

local ahead = 0 -- how far the pane a glide is drawing has still to go

-- The bar of what is `total` tall, `H` of it seen, `off` down it: `right` in from the area's right edge, on a track `top` down the area and
-- `run` long; none when all of it is seen. With its grip (ns.ThumbDrag).
function ns.PlaceThumb(thumb, area, off, total, H, right, top, run)
	local last = total - H
	if last > 0 then
		local th = ns.BarLength(run, H / total)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOPRIGHT", area, "TOPRIGHT", -U(right), -U(top + min(off / last, 1) * (run - th)))
		thumb:SetHeight(U(th))
		local seen = thumb:IsVisible()
		thumb.ending = max(0, min((off + ahead) / last, 1)) -- where its glide ends, as `at` (ScrollThread.lua)
		ns.ShowBar(thumb, true)
		ns.MoveBar(thumb, right, top, run, th, min(off / last, 1), seen)
	else
		ns.ShowBar(thumb, false)
	end
	ns.ShowGrip(thumb, last > 0)
end

-- The content sits in area (H tall) moved up by off, clamped to its height; its bar (ns.PlaceThumb, the track `top` and `foot` clear of the
-- area's ends) shows when it overflows by more than a rounding (Map mode's chain box is sized to its content). Returns the clamped offset.
function ns.SlimScroll(content, area, thumb, off, total, H, right, top, foot)
	if total - H <= 0.01 then
		total = H
	end
	off = max(0, min(off or 0, total - H))
	content:ClearAllPoints()
	ns.ScrollTo(content, area, off)
	ns.PlaceThumb(thumb, area, off, total, H, right, top, H - top - foot)
	return off
end

----------------------------------------
-- The wheel's glide and the thumbs' drag (the list, the page, the chain pane)
----------------------------------------
-- A notch moves the pane's target; the offset eases out (1 - (1 - t)^3) to it over WHEEL_TIME (CQT's 0.2 s) or `dur`; a
-- notch mid-run restarts to the combined target. get() reads the offset; set(v) draws v, returns the kept (clamped).
local WHEEL_TIME = 0.2
local glides = {}

-- A pane someone else moved since its glide's last step; a scroll frame gives its offset back a hair off (32 bits).
local function moved(g, now)
	return math.abs(now - g.at) > 1e-3
end

local function glide(dt)
	local busy = false
	for key, g in pairs(glides) do
		local now = g.get()
		g.t = g.t + dt
		local p = math.min(1, g.t / g.dur)
		local v = p >= 1 and g.to or g.from + (g.to - g.from) * (1 - (1 - p) ^ 3)
		if math.abs(g.to - v) < 0.25 then
			v = g.to
		end
		if moved(g, now) then
			glides[key] = nil
		else
			ahead = g.to - v
			g.at = g.set(v)
			ahead = 0
			if g.at ~= v or v == g.to then
				glides[key] = nil
			else
				busy = true
			end
		end
	end
	return busy
end

-- After an error in a glide (ST1): the glides dropped, each pane still where its glide left it drawn at its target (a pane
-- redrawn meanwhile kept, as glide drops it); one that fails again is passed by.
local function glideEnd()
	local list = glides
	glides, ahead = {}, 0
	for _, g in pairs(list) do
		local ok, now = pcall(g.get)
		if ok and not moved(g, now) then
			pcall(g.set, g.to)
		end
	end
end
local gliding = ns.EachFrame("scroll glide", glide, glideEnd)

function ns.Glide(key, get, set, d, hi, dur)
	local now = get()
	local g = glides[key]
	if not g or moved(g, now) then
		g = { to = now }
		glides[key] = g
	end
	g.get, g.set, g.at = get, set, now
	g.to = math.max(0, math.min(hi, g.to + d))
	g.dur, g.from, g.t = dur or WHEEL_TIME, now, 0
	gliding:Go()
end

function ns.StopGlide(key)
	glides[key] = nil
end

-- How far a pane has still to glide (0: it lies still).
function ns.GlideLeft(key)
	local g = glides[key]
	return g and math.abs(g.to - g.at) or 0
end

-- A slim scroll's thumb that drags: a frame (thumb.grip) over the texture, which takes no mouse. While held the offset
-- follows the pointer directly (no glide). info() returns total, H, hi (default total - H) and the bar's track (default H),
-- in units.
local GRIP_RAISE = 4 -- above the rows (area + 2) and their buttons (+ 3), under the seams

function ns.ThumbDrag(area, thumb, key, get, set, info)
	local grip = CreateFrame("Frame", nil, area)
	thumb.grip = grip
	grip.raise, grip.padSkip = GRIP_RAISE, true
	grip:SetFrameLevel(area:GetFrameLevel() + GRIP_RAISE)
	grip:SetAllPoints(thumb)
	grip:EnableMouse(true)
	grip:Hide()
	local drag, dragging
	local function pointer()
		local _, y = GetCursorPosition()
		return y / area:GetEffectiveScale() / ns.Layout.k
	end
	local function stop()
		drag = nil
		grip.dragging = false -- read by ns.HoverThumb (a field, not a widget call)
		dragging:Stop()
	end
	dragging = ns.EachFrame("scroll drag", function()
		if not (drag and IsMouseButtonDown("LeftButton")) then
			stop()
			return false
		end
		local total, H, hi, run = info()
		run = run or H
		local th = ns.BarLength(run, H / total)
		if total <= H or run <= th then
			return true
		end
		local v = drag.off + (drag.y - pointer()) * (total - H) / (run - th)
		v = math.max(0, math.min(hi or (total - H), v))
		if v ~= get() then
			set(v)
		end
		return true
	end, stop)
	grip:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then
			ns.StopGlide(key)
			drag = { y = pointer(), off = get() }
			grip.dragging = true
			dragging:Go()
		end
	end)
	grip:SetScript("OnMouseUp", stop)
	grip:SetScript("OnHide", stop)
	return grip
end

-- A pane's scroll bar is there as long as there is more to see, dim (L.barFade.dim), and bright while the pointer is on the pane or the bar
-- is dragged (round 92, docs/decisions/scroll-bar.md); the pointer checked a few times a second while the window is open (children take the
-- pointer, so the pane's own OnEnter / OnLeave can't tell). Soft both ways; alpha is set only while it changes. A pane that can't scroll
-- (ns.ShowGrip's thumb.overflow off) is not watched once its bar is dim.
local HOVER_EVERY = 0.05
function ns.HoverThumb(pane, thumb)
	local T = L.barFade
	local acc, over, v = 0, false, 0
	local function lit()
		thumb:SetAlpha(T.dim + (1 - T.dim) * ns.Smooth(v))
	end
	lit()
	ns.WhileShown(pane, "scroll bar", function(dt, first)
		if not thumb.overflow and v == 0 then
			return
		end
		acc = first and HOVER_EVERY or acc + dt -- as the pane comes, at once: the pointer may have left it meanwhile
		if acc >= HOVER_EVERY then
			acc = 0
			over = (thumb.grip and thumb.grip.dragging) or pane:IsMouseOver() or ns.PadOn(pane, true) -- one widget call a check
		end
		if over and v < 1 then
			v = min(1, v + dt / T.inT)
			lit()
		elseif not over and v > 0 then
			v = first and 0 or max(0, v - dt / T.outT)
			lit()
		end
	end, function() -- after an error (ST1): bright
		v = 1
		lit()
	end)
end

function ns.ShowGrip(thumb, on)
	thumb.overflow = on -- read by ns.HoverThumb
	local grip = thumb.grip
	if grip then
		grip:SetFrameLevel(grip:GetParent():GetFrameLevel() + GRIP_RAISE)
		grip:SetShown(on)
	end
end
