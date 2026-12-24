-- Clean Quest Log: how the settings window moves (round 75, 24 Dec 2026, docs/decisions/settings-feel.md). One page goes before the next
-- comes, sliding a little into place; the mark on the pages' names glides; for the pages about the map the window's top edge
-- comes down to the low strip. When the list changes sides the settings first cover both sides, the list changes behind them, and
-- they draw back to their own. All of it at once when nobody could see it. What is in the window: OptionsWindow.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local mix, clamp = ns.Mix, ns.Clamp
local abs, max, min = math.abs, math.max, math.min
local WHITE = C.white

-- Its parts, made by OptionsWindow.lua: panel; inner (all but its ground and edge: cut to it while it moves); full and low (each
-- one's grounds), ink and lowInk (their words and buttons); body and strip (the pages' place); more (what lies past the usual
-- width); mark and tab (the glides on the pages' names); nav and tabs (those names); pages (by number, each with its head).
local W = { pages = {}, nav = {}, tabs = {} }
K.Win = W

local left, right, high, low, seen, hint, navY, tabX, tabW -- its edges and height, how low, how much there, the foot's words, the marks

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
	if not (B and B.map) then
		return
	end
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
	W.more:SetShown(w > O.w)
	W.more:SetWidth(P(max(1, w - O.w)))
	local cut = w ~= O.w or high:Moving()
	if W.cut ~= cut then
		W.cut = cut
		W.inner:SetClipsChildren(cut)
	end
	back = back and (left:Moving() or right:Moving())
end

-- Over the map, from the window's metal to the gold of the seam beside the list, or along its foot (UI/Frame/Mode.lua calls it
-- whenever the map moves in the window).
function ns.PlaceOptions()
	if not (W.panel and L.mmBox and L.mmBox.map) then
		return
	end
	if not cover then
		left:Go(spot(), not back)
		right:Go(spot() + O.w, not back)
	end
	drawBox()
end

-- The list changes sides: draw() once the settings cover both. False when they can't (shut, the low strip): the caller draws.
function ns.CoverSides(draw)
	local B = L.mmBox
	if not (W.panel and W.panel:IsVisible() and B and B.map) or W.leaving or B.hidden or low.to ~= 0 or low.x > 0.02 then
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

----------------------------------------
-- The full window and the low strip, one going into the other
----------------------------------------
local function drawLow()
	local k = low.x
	W.full:SetShown(k < 1 or low.to < 1)
	W.full:SetAlpha(1 - k)
	W.ink:SetAlpha(k < 1 and share(1 - k) / (1 - k) or 0)
	W.low:SetShown(k > 0 or low.to > 0)
	W.low:SetAlpha(k)
	W.lowInk:SetAlpha(k > 0 and share(k) / k or 0)
end

----------------------------------------
-- The pages' names, the mark that glides over them
----------------------------------------
local function drawNames(list, near)
	for _, b in ipairs(list) do
		local k = near(b)
		if b.lit ~= b.hot.x then
			b.lit = b.hot.x
			K.Fade(b.over, b.way, OC.accent, A.hot * b.lit, 0) -- (a gradient takes no SetAlpha)
		end
		K.InkBetween(b.label, WHITE, OC.accent, k, mix(A.nav + A.hover * b.hot.x, 1, k))
	end
end

function W.DrawNav()
	W.mark:SetPoint("TOPLEFT", 0, -P(navY.x))
	drawNames(W.nav, function(b)
		return clamp(1 - abs(navY.x - b.y) / O.turn.nav, 0, 1)
	end)
end

function W.DrawTabs()
	W.tab:SetPoint("TOPLEFT", P(tabX.x), 0)
	W.tab:SetWidth(P(tabW.x))
	drawNames(W.tabs, function(b)
		return clamp(1 - abs(tabX.x - b.x) / max(O.turn.low, 0.6 * b.w), 0, 1)
	end)
end

----------------------------------------
-- Turning to a page
----------------------------------------
-- One of two or more things in the same place (a page and its head; a page's halves): it comes as the others have gone. Returns
-- its Show(on, snap).
function K.Turns(f, over, moves)
	local x
	local function draw()
		local a = share(x.x)
		f:SetShown(a > 0 or x.to > 0)
		f:SetAlpha(a)
		if moves then
			f:SetPoint("TOPLEFT", 0, -P(whole((1 - x.x) * O.turn.slide)))
		end
		if f.head then
			f.head:SetShown(a > 0 or x.to > 0)
			f.head:SetAlpha(a)
		end
	end
	x = ns.Spring(0, draw, 0.002, 1, over)
	return function(on, snap)
		x:Go(on and 1 or 0, snap, O.turn.kick)
		draw()
	end
end

-- Page i (ns.OPTION_PAGES), built; snap: at once.
function W.Turn(i, snap)
	local p = ns.OPTION_PAGES[i]
	for n, page in pairs(W.pages) do
		page.Turn(n == i, snap)
	end
	local was = low.to
	low:Go(p.low and 1 or 0, snap)
	high:Go(p.low and O.low.h or O.h, snap)
	hint:Go(p.tries and 1 or 0, snap)
	if p.low then
		tabX:Go(W.tabs[i].x, snap or was == 0)
		tabW:Go(W.tabs[i].w, snap or was == 0)
	else
		navY:Go(W.nav[i].y, snap or was == 1)
	end
	hint.draw()
	W.DrawNav()
	W.DrawTabs()
	drawLow()
	ns.PlaceOptions()
end

----------------------------------------
-- Coming and going
----------------------------------------
function W.Arm()
	local on = W.panel
	left, right, high = ns.Spring(0, drawBox, 0.3, 1, on), ns.Spring(O.w, drawBox, 0.3, 1, on), ns.Spring(O.h, drawBox, 0.3, 1, on)
	low = ns.Spring(0, drawLow, 0.002, 1, on)
	navY = ns.Spring(0, W.DrawNav, 0.15, 1, on)
	tabX, tabW = ns.Spring(0, W.DrawTabs, 0.15, 1, on), ns.Spring(1, W.DrawTabs, 0.15, 1, on)
	hint = ns.Spring(0, function()
		W.hint:SetShown(hint.x > 0 or hint.to > 0)
		W.hint:SetAlpha(hint.x)
	end, 0.004, 1, on)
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
	ns.Wait(O.rest.unfold, function()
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
