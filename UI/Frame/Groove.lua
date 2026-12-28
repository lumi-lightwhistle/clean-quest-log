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
local abs, floor, max, min = math.abs, math.floor, math.max, math.min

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

-- Where the groove's frame stands on the screen (units): along the groove, and across it.
local function stands(g)
	local x, y = (g.on:GetLeft() or 0) / L.k, -(g.on:GetTop() or 0) / L.k
	if g.down then
		return y, x
	end
	return x, y
end

-- Texture t from a to b along the groove, `thick` across it.
local function put(g, t, a, b, thick)
	a, b = ns.Whole(a, g.along), ns.Whole(b, g.along)
	local on = b - a > 0.01 -- a size of 0 is no size to the client: hidden instead
	t:SetShown(on)
	if not on then
		return
	end
	local m0 = ns.Whole(g.m - thick / 2, g.across)
	thick = ns.Thick(thick)
	if g.down then
		ns.Place(t, g.on, m0, a, thick, b - a)
	else
		ns.Place(t, g.on, a, m0, b - a, thick)
	end
end

-- An art's three parts, a to b: kept (ns.SettleGrooves).
local function lay(g, ts, a, b, thick)
	ts.a, ts.b, ts.thick = a, b, thick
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
local made = {} -- every groove

local function addLight(g)
	local t = g.on:CreateTexture(nil, g.layer, nil, g.sub + 2)
	ns.Media(t, "GrooveLight")
	t:Hide()
	g.lights[#g.lights + 1] = t
	return t
end

function ns.Groove(on, layer, sub, down)
	local g = { on = on, layer = layer, sub = sub or 0, down = down, steps = {}, n = 0 }
	made[#made + 1] = g
	g.bed, g.rim = three(g, "GrooveBed", 0, SLOT), three(g, "GrooveRim", 1, SLOT)
	g.lights = { on = 0 } -- on: how many shine
	addLight(g)
	return g
end

-- The slot round what lies in it, a to b along it, its middle m across it.
function ns.PlaceGroove(g, a, b, m)
	local G, c = L.groove, C.chainRim
	g.m, g.laid = m, true
	g.along, g.across = stands(g)
	lay(g, g.bed, a - G.over, b + G.over, G.art)
	lay(g, g.rim, a - G.over, b + G.over, G.art)
	for i = 1, 3 do
		g.rim[i]:SetVertexColor(c[1], c[2], c[3], G.rim)
	end
end

function ns.HideGroove(g)
	g.laid = nil
	for _, ts in ipairs({ g.bed, g.rim }) do
		for i = 1, 3 do
			ts[i]:Hide()
		end
	end
	ns.GrooveDark(g)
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

-- No light in it, till the next.
function ns.GrooveDark(g)
	for _, t in ipairs(g.lights) do
		t:Hide()
	end
	g.lights.on = 0
end

-- The soft light round a step of yours, a to b.
function ns.GrooveLight(g, a, b)
	local G, c = g.down and L.groove.stand or L.groove.light, C.chainGlow
	local half, mid = (b - a) * G.share + G.more, (a + b) / 2
	local n = g.lights.on + 1
	local t = g.lights[n] or addLight(g)
	g.lights.on = n
	t:SetVertexColor(c[1], c[2], c[3], G.a)
	t.shine = { mid - half, mid + half, G.thick }
	put(g, t, unpack(t.shine))
end

----------------------------------------
-- Moved with its frame
----------------------------------------
-- d isn't a whole number of pixels.
local function between(d)
	return abs(d - ns.Whole(d)) > ns.Pixel() / 50
end

-- Each groove in view whose frame moved since it was laid, by a part of a pixel: laid again where it stands now. After every draw
-- (Core/Draw.lua) and as the window is let go (UI/Frame/Window.lua), so what is drawn in one needs no thought for where it is.
function ns.SettleGrooves()
	for _, g in ipairs(made) do
		if g.laid and g.on:IsVisible() then
			local along, across = stands(g)
			if between(along - g.along) or between(across - g.across) then
				g.along, g.across = along, across
				lay(g, g.bed, g.bed.a, g.bed.b, g.bed.thick)
				lay(g, g.rim, g.rim.a, g.rim.b, g.rim.thick)
				for i = 1, g.n do
					local ts = g.steps[i]
					lay(g, ts, ts.a, ts.b, ts.thick)
				end
				for i = 1, g.lights.on do
					put(g, g.lights[i], unpack(g.lights[i].shine))
				end
			end
		end
	end
end
