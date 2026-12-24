-- Clean Quest Log: the small art of the list's rows ("Quest log polish", round 44 part 4, 22 Dec 2026,
-- docs/decisions/list.md): a zone's heading (its soft arrow, down while open and right while shut, turning as you click
-- it; the thin line from its name to its count), the soft tick box ending a quest's row, and the light under a row, all in
-- the look's colours. ListRows.lua makes and fills the rows, HereArt.lua your zone's marks on them, RowFocus.lua the
-- box's button, RowInput.lua the hover. Sizes: L.zone, L.softBox, L.rowLight.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U
local K = ns.ListKit

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- A heading: its arrow
----------------------------------------
local SHUT = math.pi / 2 -- the art points down; a quarter turn: right
local turning, driver -- the row whose arrow is turning ({ row, from, to, t }), and what turns it

local function turn(row, a)
	row.turn = a
	row.fold:SetRotation(a)
	row.foldShade:SetRotation(a)
end

-- The turn over: its arrow where it was going.
local function settle()
	local T = turning
	turning = nil
	if T then
		turn(T.row, T.to)
	end
end

local function step(self, el)
	local T = turning
	if T then
		T.t = T.t + el / L.zone.turn
		if T.t < 1 and T.row:IsVisible() then
			turn(T.row, T.from + (T.to - T.from) * T.t * (2 - T.t)) -- eased out
			return
		end
		settle()
	end
	self:SetScript("OnUpdate", nil)
end

local guarded = ns.Guard("list arrow", step, function()
	turning = nil
end)

-- The arrow as the zone is, at once; or, on the heading just clicked (K.clicked, RowInput.lua), turned there.
function K.FillFold(row, r)
	local a = r.open and 0 or SHUT
	if turning and turning.row == row then
		turning = nil
	end
	if K.clicked == r.zone and row.turn and row.turn ~= a then
		settle() -- another heading clicked within the last one's turn
		turning = { row = row, from = row.turn, to = a, t = 0 }
		driver = driver or CreateFrame("Frame")
		driver:SetScript("OnUpdate", guarded)
	else
		turn(row, a)
	end
end

----------------------------------------
-- A heading: its arrow and its line, made with the row
----------------------------------------
-- Heading row's arrow and its shade, `v` of them there (0 to 1; nil: as much as there was): a texture's strength is its colour's or
-- SetAlpha's, whichever came last, so it goes with the colour, and a new theme leaves it as it is.
function K.PaintArrow(row, v)
	v = v or row.arrow or 1
	row.arrow = v
	local c = C.foldArrow
	row.fold:SetVertexColor(c[1], c[2], c[3], v)
	row.foldShade:SetVertexColor(0, 0, 0, L.softBox.shadeA * v)
end

function K.MakeHeading(row)
	local Z = L.zone
	for i, key in ipairs({ "foldShade", "fold" }) do
		local t = row:CreateTexture(nil, "ARTWORK", nil, i - 1)
		ns.Media(t, "FoldArrow")
		t:SetSize(U(Z.arrow), U(Z.arrow))
		t:SetPoint("LEFT", row, "LEFT", U(Z.padL), i == 1 and -U(L.softBox.shade) or 0)
		row[key] = t
	end
	ns.Paint(function()
		K.PaintArrow(row)
	end)
	row.rule = row:CreateTexture(nil, "ARTWORK")
	row.rule:SetTexture(WHITE)
	row.rule:SetPoint("LEFT", row.name, "RIGHT", U(Z.line.gap), -U(Z.line.drop))
	K.EndRule(row, row.count)
	ns.Paint(function()
		local g, a = C.zoneRule, Z.line.a
		ns.Gradient(row.rule, "HORIZONTAL", g[1], g[2], g[3], a[1], g[1], g[2], g[3], a[2])
	end)
end

-- A line's thickness v in whole screen pixels (K.pixel: one of them, in units), or the game draws it one thick on one row
-- and two on the next, by where each lies (seen in game).
function K.Whole(v)
	return K.pixel and math.max(1, math.floor(v / K.pixel + 0.5)) * K.pixel or v
end

function K.FitRule(row, pixel)
	if row.rulePixel ~= pixel then
		row.rulePixel = pixel
		row.rule:SetHeight(U(K.Whole(L.zone.line.h)))
	end
end

-- The line ends `gap` before `at`: the count, or "You are here" before it (HereArt.lua).
function K.EndRule(row, at)
	row.rule:SetPoint("RIGHT", at, "LEFT", -U(L.zone.line.gap), -U(L.zone.line.drop))
end

----------------------------------------
-- The light under a row
----------------------------------------
-- An even, pale light added to the ground, the whole band wide (round 58, the user's pick "8"): `a` strong, less on your zone's lighter
-- card; the quest chain's rows have the same (C.rowLight), a heading's is white. Never SetAlpha on one: it replaces `a`, a white bar
-- (docs/agents/quirks.md).
local function light(row, t, a, c)
	c = c or C.rowLight
	t:SetVertexColor(c[1], c[2], c[3], a * (row.hereMine and L.rowLight.card or 1))
end

-- The light under the pointer, `v` of it (0 to 1; none: all): a quest's (`down`: while Swap's press holds it), or a heading's that has no
-- map; one with a map lights that itself, nothing laid over it (K.LightMap; the user's pick "A", 23 Dec 2026), but a carved one's
-- is laid over its band (round 70). Shown already, it is only
-- painted: shown again mid-squeeze it would draw as a small square (in game).
function K.LightRow(row, down, v)
	if row.kind == "zone" and row.map and row.map.cut and not row.map.cut.carved then
		row.hover:Hide()
		return
	end
	K.FitHover(row) -- HereArt.lua
	if row.kind == "zone" then
		light(row, row.hover, L.rowLight.zone * (v or 1), C.white)
	else
		light(row, row.hover, down and L.rowLight.press or L.rowLight.hot)
	end
	row.hover:Show()
end

function K.LightPick(row)
	light(row, row.sel, L.rowLight.pick)
end

-- A row's two lights, made with it: the picked quest's (`sel`), the pointer's over it.
function K.MakeLights(row)
	for i, key in ipairs({ "sel", "hover" }) do
		local t = row:CreateTexture(nil, "BACKGROUND", nil, i)
		t:SetTexture(WHITE)
		t:SetBlendMode("ADD")
		t:Hide()
		row[key] = t
	end
	K.FitLights(row, false) -- HereArt.lua
	ns.Paint(function()
		K.LightPick(row)
	end)
end

----------------------------------------
-- The soft tick box
----------------------------------------
local function piece(on, layer, sub, name, size, y)
	local t = on:CreateTexture(nil, layer, nil, sub)
	ns.Media(t, name)
	t:SetSize(U(size), U(size))
	t:SetPoint("CENTER", on, "CENTER", 0, -U(y or 0))
	return t
end

-- The box on button b, `w` wide, at its middle; under the pointer its edge and a glow round it. Returns the tick and
-- its shade, to show while ticked.
function ns.SoftBox(b, w)
	local B = L.softBox
	b.fill = piece(b, "ARTWORK", 0, "SoftBox", w * B.art)
	b.rim = piece(b, "ARTWORK", 1, "SoftBoxEdge", w * B.art)
	b.lip = b:CreateTexture(nil, "ARTWORK", nil, 0)
	b.lip:SetTexture(WHITE)
	b.lip:SetSize(U(w - 2 * B.round), U(B.lip))
	b.lip:SetPoint("TOP", b, "CENTER", 0, -U(w / 2))
	b.glow = piece(b, "HIGHLIGHT", 0, "SoftBoxGlow", w * B.glow)
	b.hot = piece(b, "HIGHLIGHT", 1, "SoftBoxEdge", w * B.art)
	local shade = piece(b, "ARTWORK", 2, "SoftTick", B.tick, B.shade)
	shade:SetVertexColor(0, 0, 0, B.shadeA)
	local tick = piece(b, "ARTWORK", 3, "SoftTick", B.tick)
	ns.PaintVertex(b.rim, C.boxEdge, B.edgeA)
	ns.PaintVertex(b.lip, C.boxLip)
	ns.PaintVertex(b.glow, C.boxGlow, B.glowA)
	ns.PaintVertex(b.hot, C.boxHot, B.hotA)
	ns.PaintVertex(tick, C.boxTick)
	return tick, shade
end
