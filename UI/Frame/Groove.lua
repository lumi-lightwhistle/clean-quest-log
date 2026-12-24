-- Clean Quest Log: the groove the quest chain's progress lies in (round 49, the user's picks "36" and "48", 23 Dec 2026,
-- docs/decisions/chain-panel.md): a dark slot with a thin bronze edge and lit pieces in it, one look wherever a chain is
-- measured: the header's steps (UI/Page/PageChain.lua), the bars down the open chain (UI/Drawer/Chain/ChainBar.lua) and the
-- Rewards view's bars (UI/Drawer/Panel/TrayLists.lua). It lies along a line or stands (`down`). Sizes: L.groove. All of it
-- goes on whole screen pixels, its art two dots a pixel: the client only skips dots when it draws an art smaller, which left the
-- small corners jagged and no two steps alike (the user, 23 Dec 2026: "a wee bit pixelated"). Whole ones of the screen, not of
-- the window: the client draws art between pixels as it is told to, and the window's parts stand anywhere.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local floor, max, min = math.floor, math.max, math.min

-- An art's three parts along the groove: an end, one row of its middle drawn out, the other end. The slot's fill `of` their file.
local STEP = { { 0, 0.5 }, { 0.5, 0.5 }, { 0.5, 1 }, of = 1 }
local SLOT = { { 0, 0.3125 }, { 0.3125, 0.3125 }, { 0.3125, 0.625 }, of = 0.625 }

local function three(g, name, sub, cuts)
	local ts = {}
	for i, cut in ipairs(cuts) do
		local t = g.on:CreateTexture(nil, g.layer, nil, g.sub + sub)
		ns.Media(t, name)
		if g.down then
			t:SetTexCoord(0, cuts.of, cut[1], cut[2])
		else
			t:SetTexCoord(cut[1], cut[2], 0, cuts.of)
		end
		ts[i] = t
	end
	return ts
end

-- v on the nearest whole pixel of the screen, `at`: what v is measured from, on the screen.
local function snap(g, v, at)
	return floor((v + at) / g.px + 0.5) * g.px - at
end

-- Texture t from a to b along the groove, `thick` across it.
local function put(g, t, a, b, thick)
	a, b = snap(g, a, g.along), snap(g, b, g.along)
	local on = b - a > 0.01 -- a size of 0 is no size to the client: hidden instead
	t:SetShown(on)
	if not on then
		return
	end
	local m0 = snap(g, g.m - thick / 2, g.across)
	thick = max(g.px, snap(g, thick, 0))
	if g.down then
		ns.Place(t, g.on, m0, a, thick, b - a)
	else
		ns.Place(t, g.on, a, m0, b - a, thick)
	end
end

-- An art's three parts, a to b.
local function lay(g, ts, a, b, thick)
	local cap = min(thick / 2, (b - a) / 2)
	put(g, ts[1], a, a + cap, thick)
	put(g, ts[2], a + cap, b - cap, thick)
	put(g, ts[3], b - cap, b, thick)
end

-- One of colour c's three (0 to 1), as strong at a piece's lit side and at the other, each carried on into the clear round it.
local function ends(v, gloss)
	local lit, dark = min(1, v * (1 + gloss)), min(1, v * (1 - gloss))
	local on = (lit - dark) * L.groove.clear / L.groove.h
	return max(0, min(1, lit + on)), max(0, min(1, dark - on))
end

-- Colour c, `gloss` lighter on its lit side (its top; standing, its left) and darker on the other.
local function shine(g, t, c, a, gloss)
	local r, r2 = ends(c[1], gloss)
	local gr, g2 = ends(c[2], gloss)
	local b, b2 = ends(c[3], gloss)
	if g.down then
		ns.Gradient(t, "HORIZONTAL", r, gr, b, a, r2, g2, b2, a)
	else
		ns.Gradient(t, "VERTICAL", r2, g2, b2, a, r, gr, b, a)
	end
end

----------------------------------------
-- The slot
----------------------------------------
function ns.Groove(on, layer, sub, down)
	local g = { on = on, layer = layer, sub = sub or 0, down = down, steps = {}, n = 0 }
	g.bed, g.rim = three(g, "GrooveBed", 0, SLOT), three(g, "GrooveRim", 1, SLOT)
	g.light = on:CreateTexture(nil, layer, nil, g.sub + 2)
	ns.Media(g.light, "GrooveLight")
	g.light:Hide()
	return g
end

-- The slot round what lies in it, a to b along it, its middle m across it; px: a pixel of the screen (ns.XPPixel),
-- for several drawn at once.
function ns.PlaceGroove(g, a, b, m, px)
	local G, c = L.groove, C.chainRim
	g.m, g.px = m, px or ns.XPPixel()
	local x, y = (g.on:GetLeft() or 0) / L.k, -(g.on:GetTop() or 0) / L.k
	g.along, g.across = g.down and y or x, g.down and x or y
	lay(g, g.bed, a - G.over, b + G.over, G.art)
	lay(g, g.rim, a - G.over, b + G.over, G.art)
	for i = 1, 3 do
		g.rim[i]:SetVertexColor(c[1], c[2], c[3], G.rim)
	end
end

function ns.HideGroove(g)
	for _, ts in ipairs({ g.bed, g.rim }) do
		for i = 1, 3 do
			ts[i]:Hide()
		end
	end
	g.light:Hide()
	ns.GrooveSteps(g, 0)
end

----------------------------------------
-- What lies in it
----------------------------------------
-- Piece i, from a to b, in colour c, `al` strong; gloss: how far its light goes (L.groove.gloss).
function ns.GrooveStep(g, i, a, b, c, al, gloss)
	local ts = g.steps[i]
	if not ts then
		ts = three(g, "GrooveStep", 3, STEP)
		g.steps[i] = ts
	end
	local G = L.groove
	lay(g, ts, a - G.clear, b + G.clear, G.h + 2 * G.clear)
	for k = 1, 3 do
		shine(g, ts[k], c, al or 1, gloss or G.gloss)
	end
	ts.on = true
end

-- It has n pieces: the ones past them hidden.
function ns.GrooveSteps(g, n)
	for i = n + 1, #g.steps do
		if g.steps[i].on then
			g.steps[i].on = nil
			for k = 1, 3 do
				g.steps[i][k]:Hide()
			end
		end
	end
	g.n = n
end

-- The soft light round your step, a to b.
function ns.GrooveLight(g, a, b)
	local G, c = g.down and L.groove.stand or L.groove.light, C.chainGlow
	local half, mid = (b - a) * G.share + G.more, (a + b) / 2
	g.light:SetVertexColor(c[1], c[2], c[3], G.a)
	put(g, g.light, mid - half, mid + half, G.thick)
end
