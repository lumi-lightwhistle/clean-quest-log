-- Clean Quest Log: the map highlight's drawing on the docked map (UI/Frame/MapLight.lua says what is lit): the rest of the
-- map darker, a person's mark in its ring or the rings round a goal's places, a label in the game's own tooltip box. One
-- place's light turns to the next's without a blink (the user's pick, 23 Dec 2026, docs/decisions/map-light.md): the last
-- clear spot closes as the new one opens, the map round both as dark as it was, and the label slides over with the new
-- name in it. Our frames on the map's canvas, no mouse: the darkness over the art, the fog, the areas and our glows but
-- under every pin (icons stay as bright as they are; other quests' Questie icons are MapDim.lua's), the rest over all
-- pins, in the window's units at any zoom. Also your turn-in's own mark, which stays after its light.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local Li = ns.MapLight
local V = Li.view -- where the canvas stands in the slot (MapSight.lua)

local A = L.mm.light

local dark, lit, label, stay -- the darkness's frame; what stands over the pins; the label; your turn-in's mark
local on, last -- the light that shows a place, and the one before it: { dark, top (their frames), sheet, mark, rings, ... }
local glide -- while one turns to the other: { at, both (the map dark for both), x, y, w (the label's box where it slides from) }
local box = {} -- the label's box now: x, y, w

----------------------------------------
-- Making
----------------------------------------
-- The highest pins' level (the level manager's last kind), else over any it gives.
local TOP, TOP_ELSE = "PIN_FRAME_LEVEL_AREA_POI_BANNER", 6000

local function frame(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(false)
	return f
end

local function mark(f)
	return Li.MakeMark(f, { mark = A.mark, glow = A.glow, ring = A.ring.size })
end

local function level()
	dark:SetFrameLevel(ns.MapMarks.Level(dark:GetParent()) + 4) -- over our glows (its + 3)
	lit:SetFrameLevel(stay:GetFrameLevel() + 1)
	for _, l in ipairs({ on, last }) do
		l.dark:SetFrameLevel(dark:GetFrameLevel() + 1)
		ns.SetTreeLevel(l.top, lit:GetFrameLevel() + 1)
	end
	ns.SetTreeLevel(label, lit:GetFrameLevel() + 4) -- over both lights' marks and rings
end

local function light()
	local l = { dark = frame(dark), top = frame(lit) }
	l.dark:SetAllPoints(dark)
	l.top:SetAllPoints(lit)
	l.sheet, l.mark, l.rings = ns.Shade(l.dark, C.mapShade), mark(l.top), ns.Rings(l.top)
	return l
end

-- Which of the two shows a place: also for the tests.
local function name()
	Li.mark, Li.sheet, Li.rings, Li.on, Li.last = on.mark, on.sheet, on.rings, on, last
end

local function build(child, w, fresh)
	local moved = not dark or dark:GetParent() ~= child
	if not dark then
		dark, lit, stay = frame(child), frame(child), frame(child)
		dark:Hide()
		lit:Hide()
		stay:Hide()
		stay.mark = mark(stay)
		label = Li.Box(lit)
		on, last = light(), light()
		Li.dark, Li.top, Li.label, Li.stay = dark, lit, label, stay
		name()
	elseif moved then
		dark:SetParent(child)
		lit:SetParent(child)
		stay:SetParent(child)
	end
	if not (moved or fresh) then
		return
	end
	dark:SetAllPoints(child)
	for _, f in ipairs({ lit, stay }) do
		f:SetSize(1, 1)
		f:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
	end
	stay:SetFrameLevel(ns.MapMarks.PinLevel(w, TOP, TOP_ELSE) + 1)
	level()
end

----------------------------------------
-- A place in one light
----------------------------------------
-- The rings round place p's points, over the canvas at the user's zoom (whole at any: only what is in the slot is drawn).
local function layRings(l, p)
	if l.pts ~= p.pts then
		local m = L.mmBox.map
		l.list = p.pin and { { x = p.pts[1][1] / 100 * m.w, y = p.pts[1][2] / 100 * m.h, r = A.around.pin } }
		if not l.list then
			l.list, l.crowd = Logic.LitRings(p.pts, m.w, m.h, A.around)
		else
			l.crowd = false
		end
	end
	if l.pts == p.pts and l.x == V.x and l.y == V.y and l.w == V.w then
		return
	end
	l.x, l.y, l.w = V.x, V.y, V.w
	local m, z, out = L.mmBox.map, V.w / L.mmBox.map.w, {}
	for i, r in ipairs(l.list) do
		out[i] = { x = r.x * z, y = r.y * z, r = r.r * z }
	end
	l.rings:Lay(out, l.crowd, { x0 = math.max(0, -V.x), y0 = math.max(0, -V.y), x1 = math.min(V.w, m.w - V.x),
		y1 = math.min(V.h, m.h - V.y) })
	l.out = out
end

-- Place p (MapLight.lua's) in light l: its clear spots in the darkness (bright: none, the map as it is), its mark or rings.
local function lay(l, p, bright, child)
	local cw, ch = child:GetWidth(), child:GetHeight()
	if l.pts ~= p.pts or l.bright ~= bright or l.cw ~= cw or l.ch ~= ch then
		if bright then
			l.sheet:Clear()
		else
			l.sheet:Draw(p.pts, A.wide, A.wide * ch / cw, cw / A.wide, p.look and A.person or A.goal)
		end
		l.cw, l.ch, l.bright = cw, ch, bright
	end
	l.mark:Set(p.look, true, true)
	if p.look then
		l.rings:Clear()
		l.mark:Place(p.pts[1][1] / 100 * V.w, p.pts[1][2] / 100 * V.h)
	else
		layRings(l, p)
	end
	l.p, l.pts = p, p.pts
end

local function put(l)
	l.mark:Stop()
	l.rings:Clear()
	l.sheet:Clear()
	l.dark:SetAlpha(0)
	l.top:SetAlpha(0)
	l.p, l.pts = nil, nil
end

----------------------------------------
-- The label
----------------------------------------
-- How far clear of a goal's points (from y0 down to y1, in the slot) the label stands: past the rings round them.
local function clearOf(l, y0, y1)
	if l.crowd then
		return A.label.crowd
	end
	local off, h = A.label.area, L.mmBox.map.h
	for _, r in ipairs(l.out) do
		local y = V.y + r.y
		if y >= 0 and y <= h then
			off = math.max(off, y + r.r - y1 - A.label.over, y0 - y + r.r - A.label.over)
		end
	end
	return off
end

-- The label by what is in sight: under a person's mark or a goal's points, else over them; hidden when none is.
local function placeLabel(p)
	local x0, x1, y0, y1
	for _, pt in ipairs(p.pts) do
		local sees, X, Y = Li.Sees(pt)
		if sees then
			x0, x1 = math.min(x0 or X, X), math.max(x1 or X, X)
			y0, y1 = math.min(y0 or Y, Y), math.max(y1 or Y, Y)
		end
	end
	label:SetShown(x0 ~= nil)
	if not x0 then
		return
	end
	local w, h = Li.FillLabel(label, p)
	local m, off = L.mmBox.map, p.look and A.label.off or clearOf(on, y0, y1)
	local l, r = Li.ChainBox()
	local B = { x0 = l and l <= 0 and r or 0, x1 = l and l > 0 and l or m.w, h = m.h }
	local x, y = Logic.LabelAt((x0 + x1) / 2, y0 - off, y1 + off, w, h, B, A.label.gap, A.label.side)
	box.x, box.y, box.w = x - V.x, y - V.y, w
	label:SetPoint("TOPLEFT", lit, "TOPLEFT", box.x, -box.y)
end

----------------------------------------
-- From one place to the next
----------------------------------------
local function endGlide()
	glide = nil
	put(last)
	on.dark:SetAlpha(1)
	on.top:SetAlpha(1)
end

local function turn(now)
	local t = math.min(1, (now - glide.at) / A.glide)
	local u, gone, come, over = Logic.Glide(t, C.mapShade[4])
	last.top:SetAlpha(gone)
	on.top:SetAlpha(come)
	if glide.both then
		on.dark:SetAlpha(u)
		last.dark:SetAlpha(over)
	end
	if glide.w and label:IsShown() then
		label:SetWidth(glide.w + (box.w - glide.w) * u)
		label:SetPoint("TOPLEFT", lit, "TOPLEFT", glide.x + (box.x - glide.x) * u, -(glide.y + (box.y - glide.y) * u))
	end
	if t == 1 then
		endGlide()
	end
end

-- Whether one place's light is turning to another's.
function Li.Gliding()
	return glide ~= nil and GetTime() - glide.at < A.glide
end

----------------------------------------
-- All of it
----------------------------------------
-- Place p on the canvas (child of map w). bright: the map not darker (a quest opened from the list or its icon). fresh:
-- another place than the last. view: the map's view changed. ring: what is round it closes in (anew).
function Li.Draw(child, w, p, bright, fresh, view, ring)
	build(child, w, fresh)
	local now = GetTime()
	if glide and (fresh or view) then
		endGlide()
	end
	if fresh and on.p and lit:IsShown() then
		on, last = last, on
		name()
		glide = { at = now, both = not (last.bright or bright) }
		if label:IsShown() then
			glide.x, glide.y, glide.w = box.x, box.y, box.w
		end
		on.dark:SetAlpha(glide.both and 0 or 1)
	elseif fresh then
		on.dark:SetAlpha(1)
		on.top:SetAlpha(1)
	end
	lit:SetScale(1 / V.k)
	lay(on, p, bright or false, child)
	placeLabel(p)
	if ring and p.look then
		on.mark:Play()
	elseif ring then
		on.rings:Play(now)
	end
end

-- Each frame a place is lit: v of it (0..1).
function Li.Burn(v)
	local now = GetTime()
	if glide then
		turn(now)
	end
	on.rings:Tick(now)
	last.rings:Tick(now)
	Li.Fade(dark, on.bright and 0 or v, A.fade)
	Li.Fade(lit, v, A.show)
end

-- Nothing lit: all of it fades (at: at once, the map going too).
function Li.Out(at)
	if not dark then
		return
	end
	if at then
		endGlide()
		put(on)
		Li.Show(lit, false)
		Li.Show(dark, false)
	else
		Li.Fade(lit, 0, A.fade)
		Li.Fade(dark, 0, A.fade)
	end
end

----------------------------------------
-- Your turn-in's own mark
----------------------------------------
-- Place p's, on the map from its click on; nil: none. view: the map's view changed. low: fainter, another place is lit.
local held
function Li.Stay(child, w, p, view, low)
	if not p then
		if held then
			held = nil
			Li.Show(stay, false)
		end
		return
	end
	if view or held ~= p then
		build(child, w, not held)
		held = p
		stay:SetScale(1 / V.k)
		stay.mark:Set(p.look, false, false)
		stay.mark:Place(p.pts[1][1] / 100 * V.w, p.pts[1][2] / 100 * V.h)
	end
	Li.Fade(stay, low and A.low or 1, A.fade)
end

-- The place whose mark stays, while it shows; over: only when the pointer is on it, with no tooltip of an icon under it
-- saying the same.
function Li.Stays(over)
	if held and over and not (Li.Sees(held.pts[1]) and stay.mark.icon:IsMouseOver() and not GameTooltip:IsShown()) then
		return nil
	end
	return held
end
