-- Clean Quest Log: how the settings move (rounds 75 and 82, docs/decisions/settings-feel.md). They lie over the map, at the end away from the
-- quest chain's column, so the chain and the quest list stand beside them; one page goes before the next comes, sliding a little into
-- place, and the mark in the menu glides. When the list or the chain changes sides the settings first cover where they are and where
-- they go, the log changes behind them, and they draw back to their own. All of it at once when nobody could see it. What is in them:
-- OptionsWindow.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC = L.opt, C.opt
local K = ns.Opt
local P = K.P
local clamp = ns.Clamp
local abs, max, min = math.abs, math.max, math.min

-- Their parts, made by OptionsWindow.lua: panel (as large as the window, takes no mouse); beside (over the log: the dark, `show` the bar of
-- the example quests); box (the settings' own ground), inner (what is in it: cut to it while it moves), line and shade (on its side by the
-- chain); names (the menu's) and mark (what glides on them); body (the pages); current (the one on show).
local W = { names = {}, current = 1 }
K.Win = W

local left, right, seen, markY -- its edges, how much of it is there, the mark

local function whole(v)
	return math.floor(v + 0.5)
end

----------------------------------------
-- The box, over the map
----------------------------------------
local cover -- the draw that waits until the settings cover both places
local back -- on their way back from it

-- Where its left edge belongs, from the window's own, in the picture's pixels: with the map from mapX (units), the chain on its right or not.
local function spot(mapX, chainRight)
	return (chainRight and mapX or mapX + L.mmBox.map.w) / ns.Px(1) - (chainRight and 0 or O.w)
end

local function here()
	return spot(L.mmBox.map.x, L.wing.right)
end

-- Where it will, once the sides picked are drawn (Core/Layout/Arrange.lua).
local function there()
	local listRight = ns.Setting("mapSide") ~= "left"
	local x = L.sec.xl
	return spot(listRight and x or L.win.w - x - L.mmBox.map.w, listRight ~= (ns.Setting("mapChain") == "far"))
end

local function drawBox()
	if cover and abs(left.x - left.to) < O.turn.near and abs(right.x - right.to) < O.turn.near then
		local draw = cover
		cover, back = nil, true
		draw() -- the log with its new sides: ns.PlaceOptions below sends the edges home
		ns.PlaceOptions()
	end
	local M, x = L.mmBox.map, whole(left.x)
	local w = whole(right.x) - x
	W.box:SetPoint("TOPLEFT", W.panel, "TOPLEFT", P(x), -ns.U(M.y))
	W.box:SetSize(P(w), ns.U(M.h))
	local cut = w ~= O.w
	if W.cut ~= cut then
		W.cut = cut
		W.inner:SetClipsChildren(cut)
	end
	back = back and (left:Moving() or right:Moving())
end

-- The edge by the chain, and the shadow it casts on it.
local function drawSide()
	local onRight = L.wing.right
	if W.right == onRight then
		return
	end
	W.right = onRight
	local a, b = onRight and "RIGHT" or "LEFT", onRight and "LEFT" or "RIGHT"
	W.line:ClearAllPoints()
	W.line:SetPoint("TOP" .. a)
	W.line:SetPoint("BOTTOM" .. a)
	W.shade:ClearAllPoints()
	W.shade:SetPoint("TOP" .. b, W.box, "TOP" .. a)
	W.shade:SetPoint("BOTTOM" .. b, W.box, "BOTTOM" .. a)
	local dark = C.optA.shadow
	K.Fade(W.shade, "HORIZONTAL", K.BLACK, onRight and dark or 0, onRight and 0 or dark)
end

-- In their place (UI/Frame/Mode.lua calls it whenever the map moves in the window).
function ns.PlaceOptions()
	if not W.panel then
		return
	end
	if not cover then
		local x = whole(here())
		left:Go(x, not back)
		right:Go(x + O.w, not back)
	end
	drawSide()
	drawBox()
	W.show.Place()
end

-- The list or the chain changes sides: draw() once the settings cover both places. False when they can't (shut, or they stay where they
-- are): the caller draws.
function ns.CoverSides(draw)
	if not (W.panel and W.panel:IsVisible()) or W.leaving or L.mmBox.hidden then
		return false
	end
	local one, other = whole(here()), whole(there())
	if not cover and one == other then
		return false
	end
	left:Go(min(one, other, left.to))
	right:Go(max(one + O.w, other + O.w, right.to))
	cover = draw
	return true
end

----------------------------------------
-- The menu's mark, and turning to a page
----------------------------------------
function W.DrawNames()
	W.mark:SetPoint("TOPLEFT", 0, -P(markY.x))
	for _, b in ipairs(W.names) do
		local k = clamp(1 - abs(markY.x - b.y) / (0.6 * O.nav.row), 0, 1)
		K.InkBetween(b.label, { ns.MixRGB(OC.page, OC.title, b.hot.x) }, OC.gold, k)
	end
end

-- One of two or more things in the same place, `y` down: it comes as the others have gone. Returns its Show(on, snap). over: what they are
-- on.
function K.Turns(f, over, y)
	local x
	local function draw()
		local a = clamp((x.x - O.turn.from) / (1 - O.turn.from), 0, 1) -- the old is gone before the new comes
		f:SetShown(a > 0 or x.to > 0)
		f:SetAlpha(a)
		f:SetPoint("TOPLEFT", 0, -P(y + whole((1 - x.x) * O.turn.slide)))
	end
	x = ns.Spring(0, draw, 0.002, 1, over)
	return function(on, snap)
		f.padOut = not on
		x:Go(on and 1 or 0, snap, O.turn.kick)
		draw()
	end
end

local pages = {}

-- Page n on show, built the first time it is, and again if that failed.
function W.Turn(n, snap)
	local d, p = ns.OPTION_PAGES[n], pages[n]
	if not (p and p.whole) then
		if p then
			p.Turn(false, true)
		end
		p = K.Frame("Frame", W.body, 0, 0, O.page.w, 1)
		p.y, p.Turn = 0, K.Turns(p, W.body, 0)
		pages[n] = p
		p.whole = ns.Try("settings page", d.build, p)
		ns.LevelNew(p)
	end
	W.current, W.page = n, p
	for i, other in pairs(pages) do
		other.Turn(i == n, snap)
	end
	markY:Go(W.names[n].y, snap)
	W.DrawNames()
end

----------------------------------------
-- Coming and going
----------------------------------------
function W.Arm()
	local on = W.panel
	left, right = ns.Spring(0, drawBox, 0.3, 1, on), ns.Spring(O.w, drawBox, 0.3, 1, on)
	markY = ns.Spring(0, W.DrawNames, 0.15, 1, on)
	seen = ns.Spring(0, function()
		on:SetAlpha(seen.x)
		if seen.x == 0 and W.leaving then
			on:Hide()
		end
	end, 0.004)
end

function W.Come()
	W.leaving, W.panel.padOut = nil, nil
	seen:Go(1)
	ns.Wait(O.rest.ready, "settings", function()
		if W.panel:IsVisible() then
			ns.ReadyLists() -- before the first change needs it
		end
	end)
end

-- Shown but for a moment more: what shuts with it has shut (W.Left, OptionsWindow.lua).
function W.Go()
	if W.panel:IsVisible() and not W.leaving then
		W.leaving, W.panel.padOut = true, true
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
