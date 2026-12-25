-- Clean Quest Log: how the settings window moves (round 75, 24 Dec 2026, docs/decisions/settings-feel.md). One page goes before the next
-- comes, sliding a little into place, and a page's parts do the same (K.Stack); the mark on the pages' names glides; for what is about
-- the map or the chain the window's top edge comes down, its foot staying put, so they are in sight over it. When the list changes sides
-- the settings first cover both sides, the list changes behind them, and they draw back to their own. All of it at once when nobody
-- could see it. What is in the window: OptionsWindow.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local mix, clamp = ns.Mix, ns.Clamp
local abs, max, min = math.abs, math.max, math.min
local WHITE = C.white

-- Its parts, made by OptionsWindow.lua: panel; inner (all but its ground and edge: cut to it while it moves); bar and foot (over and
-- under the pages, as wide as it is); names (the pages', on the bar) and mark (what glides on those); body (the pages: K.Stack).
local W = { names = {} }
K.Win = W

local left, right, high, seen, markX, markW -- its edges and height, how much of it is there, the mark

local function whole(v)
	return math.floor(v + 0.5)
end

-- What is seen of something that is x of the way there: the old is gone before the new comes.
local function share(x)
	return clamp((x - O.turn.from) / (1 - O.turn.from), 0, 1)
end

----------------------------------------
-- Its box, over the map
----------------------------------------
local cover -- the draw that waits until the settings cover both sides
local back -- on their way back from it

-- Where its left edge belongs, from the window's own, in the picture's pixels.
local function spot()
	return ns.U(L.mmBox.map.x) / P(1) + (L.mmBox.side == "left" and 0 or 1)
end

local function drawBox()
	local B = L.mmBox
	if cover and abs(left.x - left.to) < O.turn.near and abs(right.x - right.to) < O.turn.near then
		local draw = cover
		cover, back = nil, true
		draw() -- the list on its other side: ns.PlaceOptions below sends the edges home
		ns.PlaceOptions()
	end
	local at, h = spot(), whole(high.x)
	local x, w = at + whole(left.x - at), O.w + whole(right.x - at - O.w) - whole(left.x - at)
	W.panel:SetPoint("BOTTOMLEFT", ns.frame, "TOPLEFT", P(x), -ns.U(B.map.y + B.map.h) - P(1))
	W.panel:SetSize(P(w), P(h))
	local cut = w ~= O.w or high:Moving()
	if W.cut ~= cut then
		W.cut = cut
		W.inner:SetClipsChildren(cut)
	end
	back = back and (left:Moving() or right:Moving())
end

-- Over the map, from the window's metal to the gold of the seam beside the list, its foot on the map's (UI/Frame/Mode.lua calls it
-- whenever the map moves in the window).
function ns.PlaceOptions()
	if not W.panel then
		return
	end
	if not cover then
		left:Go(spot(), not back)
		right:Go(spot() + O.w, not back)
	end
	drawBox()
end

-- The list changes sides: draw() once the settings cover both. False when they can't (shut, or not as high as the map): the caller
-- draws.
function ns.CoverSides(draw)
	local B = L.mmBox
	if not (W.panel and W.panel:IsVisible()) or W.leaving or B.hidden or high.to ~= O.h or high:Moving() then
		return false
	end
	if not cover then
		local here, there = B.map.x, L.win.w - B.map.x - B.map.w
		local one, other = spot(), spot() + ns.U(there - here) / P(1)
		left:Go(min(one, other))
		right:Go(max(one, other) + O.w)
	end
	cover = draw
	return true
end

-- As high as what is on show needs.
function W.High(h, snap)
	high:Go(h, snap)
	ns.PlaceOptions()
end

----------------------------------------
-- The pages' names, the mark that glides over them
----------------------------------------
function W.DrawNames()
	W.mark:SetPoint("TOPLEFT", P(markX.x), 0)
	W.mark:SetWidth(P(markW.x))
	for _, b in ipairs(W.names) do
		if b.lit ~= b.hot.x then
			b.lit = b.hot.x
			K.Fade(b.over, "VERTICAL", OC.accent, A.hot * b.lit, 0) -- (a gradient takes no SetAlpha)
		end
		local k = clamp(1 - abs(markX.x - b.x) / max(O.turn.mark, 0.6 * b.w), 0, 1)
		K.InkBetween(b.label, WHITE, OC.accent, k, mix(A.nav + A.hover * b.hot.x, 1, k))
	end
end

function W.Mark(i, snap)
	markX:Go(W.names[i].x, snap)
	markW:Go(W.names[i].w, snap)
	W.DrawNames()
end

----------------------------------------
-- Turning to a page, or to a part of one
----------------------------------------
-- One of two or more things in the same place: it comes as the others have gone. Returns its Show(on, snap). f.foot: what goes with
-- it elsewhere in the window.
function K.Turns(f, over)
	local x
	local function draw()
		local a = share(x.x)
		f:SetShown(a > 0 or x.to > 0)
		f:SetAlpha(a)
		f:SetPoint("TOPLEFT", 0, -P(whole((1 - x.x) * O.turn.slide)))
		f.foot:SetShown(a > 0 or x.to > 0)
		f.foot:SetAlpha(a)
	end
	x = ns.Spring(0, draw, 0.002, 1, over)
	return function(on, snap)
		x:Go(on and 1 or 0, snap, O.turn.kick)
		draw()
	end
end

-- Things in the same place in `parent`, one of them on show: the window's pages, a page's parts, a part's own two. defs: for each
-- { build(leaf, def), hint: what the window's foot says meanwhile, high: how high the window is (nil: all of it), shows: what the log
-- shows (OptionsShow.lua) }, built the first time it is opened, and again if that failed. Returns box: Open(n, snap), now, leaves;
-- parent.box is it.
function K.Stack(parent, defs)
	local box = K.Frame("Frame", parent, 0, 0, O.wide, 1)
	box.defs, box.leaves, parent.box = defs, {}, box
	function box.Open(n, snap)
		local leaf, d = box.leaves[n], defs[n]
		if not (leaf and leaf.whole) then
			if leaf then
				leaf.Turn(false, true)
			end
			leaf = K.Frame("Frame", box, 0, 0, O.wide, O.h - O.bar.h - O.foot.h)
			leaf.foot = CreateFrame("Frame", nil, parent.foot)
			leaf.foot:SetAllPoints()
			leaf.hint = K.Text(leaf.foot, O.font.say, d.hint or "", O.x - O.edge, O.foot.mid, WHITE, A.say)
			leaf.Turn = K.Turns(leaf, box)
			box.leaves[n] = leaf
			leaf.whole = ns.Try("settings page", d.build, leaf, d)
			ns.LevelNew(leaf)
			ns.LevelNew(leaf.foot)
		end
		box.now = n
		for i, l in pairs(box.leaves) do
			l.Turn(i == n, snap)
		end
		return leaf
	end
	return box
end

-- draw(snap) whenever something changes while `parent` is on show (K.Refresh).
function K.Live(parent, label, draw)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(1, 1)
	r:SetPoint("TOPLEFT")
	function r:Refresh(snap)
		draw(snap)
	end
	return K.Add(r, { label = label })
end

-- What the window's foot says while `leaf` is on show, as things are.
function K.Hint(leaf, words)
	K.Live(leaf, "Hint", function()
		leaf.hint:SetText(words())
	end)
end

-- What is on show says of `key` ("high", "shows"), the innermost that says anything.
function W.Says(key)
	local box, v = W.body.box, nil
	while box and box.now do
		local d = box.defs[box.now]
		if d[key] ~= nil then
			v = d[key]
		end
		box = box.leaves[box.now].box
	end
	return v
end

----------------------------------------
-- Coming and going
----------------------------------------
function W.Arm()
	local on = W.panel
	left, right, high = ns.Spring(0, drawBox, 0.3, 1, on), ns.Spring(O.w, drawBox, 0.3, 1, on), ns.Spring(O.h, drawBox, 0.3, 1, on)
	markX, markW = ns.Spring(0, W.DrawNames, 0.15, 1, on), ns.Spring(1, W.DrawNames, 0.15, 1, on)
	seen = ns.Spring(0, function()
		on:SetAlpha(seen.x)
		if seen.x == 0 and W.leaving then
			on:Hide()
		end
	end, 0.004)
end

function W.Come()
	W.leaving = nil
	seen:Go(1)
	ns.Wait(O.rest.unfold, "settings", function()
		if W.panel:IsVisible() then
			ns.ReadyLists() -- before the first change needs it
		end
	end)
end

-- Shown but for a moment more: what shuts with it has shut (W.Left, OptionsWindow.lua).
function W.Go()
	if W.panel:IsVisible() and not W.leaving then
		W.leaving = true
		W.Left()
		seen:Go(0)
	elseif not W.leaving then
		W.panel:Hide()
	end
end

-- Hidden, now: nothing is left on its way.
function W.Land()
	W.leaving = nil
	seen:Go(0, true)
	ns.LandBlend()
	if cover then
		local draw = cover
		cover = nil
		draw()
	end
	back = nil
end

-- Shut at once with all that goes with it, before what asked for it goes on (docs/agents/quirks/drawing.md).
function W.Shut()
	W.panel:Hide()
	W.Land()
	W.Left()
end
