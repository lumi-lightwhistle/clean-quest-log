-- Clean Quest Log: the small art of the list's rows ("Quest log polish", round 44 part 4, 22 Dec 2026,
-- docs/decisions/list.md): a zone's heading (its soft arrow, down while open and right while shut, turning as you click
-- it; the thin line from its name to its count; "You are here" on yours), the soft tick box ending a quest's row, and
-- the light under a row, all in the look's colours. ListRows.lua makes and fills the rows, RowFocus.lua the box's
-- button, RowInput.lua the hover. Sizes: L.zone, L.softBox, L.rowLight.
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
function K.MakeHeading(row)
	local Z = L.zone
	for i, key in ipairs({ "foldShade", "fold" }) do
		local t = row:CreateTexture(nil, "ARTWORK", nil, i - 1)
		ns.Media(t, "FoldArrow")
		t:SetSize(U(Z.arrow), U(Z.arrow))
		t:SetPoint("LEFT", row, "LEFT", U(Z.padL), i == 1 and -U(L.softBox.shade) or 0)
		row[key] = t
	end
	row.foldShade:SetVertexColor(0, 0, 0, L.softBox.shadeA)
	ns.PaintVertex(row.fold, C.foldArrow)
	row.rule = row:CreateTexture(nil, "ARTWORK")
	row.rule:SetTexture(WHITE)
	row.rule:SetPoint("LEFT", row.name, "RIGHT", U(Z.line.gap), -U(Z.line.drop))
	K.EndRule(row, row.count)
	ns.Paint(function()
		local g, a = C.zoneRule, Z.line.a
		ns.Gradient(row.rule, "HORIZONTAL", g[1], g[2], g[3], a[1], g[1], g[2], g[3], a[2])
	end)
end

-- The line's thickness in whole screen pixels (`pixel`: one of them, in units), or the game draws it one thick on one row
-- and two on the next, by where each lies (seen in game).
function K.FitRule(row, pixel)
	if row.rulePixel ~= pixel then
		row.rulePixel = pixel
		row.rule:SetHeight(U(math.max(1, math.floor(L.zone.line.h / pixel + 0.5)) * pixel))
	end
end

-- The line ends `gap` before `at`: the count, or "You are here" before it (ListHere.lua).
function K.EndRule(row, at)
	row.rule:SetPoint("RIGHT", at, "LEFT", -U(L.zone.line.gap), -U(L.zone.line.drop))
end

----------------------------------------
-- Your zone's marks on a row (round 41, docs/decisions/zone-first.md)
----------------------------------------
-- The map's player arrow, turned to point right: a heading's and the header's switch's (ListHere.lua).
function K.HereArrow(on)
	local t = on:CreateTexture(nil, "ARTWORK")
	t:SetTexture("Interface\\WorldMap\\WorldMapArrow")
	t:SetRotation(-math.pi / 2)
	t:SetSize(U(L.here.arrow.w), U(L.here.arrow.h))
	return t
end

-- A row's marks of your zone (its name's colour and count: K.FillZone): "You are here" with the map's arrow between its
-- heading's line and count; "No quests here" under it from where the name starts. Every row, every fill (a row reused,
-- or the setting turned off, drops them); a change only when the row's state changed.
local function parts(row)
	if row.hereNote then
		return
	end
	row.hereNote = ns.Text(row, L.zone.countFont, C.hereNote)
	row.hereNote:SetText("You are here")
	row.hereArrow = K.HereArrow(row)
	row.hereArrow:SetPoint("RIGHT", row.hereNote, "LEFT", -U(L.here.gap), 0)
end

function K.FillHere(row, r)
	local zone, mine = r.kind == "zone", r.here and true or false
	if zone and mine then
		parts(row)
	end
	if row.hereNote and row.hereOn ~= (mine and zone) then
		row.hereOn = mine and zone
		row.hereNote:SetShown(row.hereOn)
		row.hereArrow:SetShown(row.hereOn)
	end
	if zone then
		local at = mine and (r.count and "count" or "end") or "off"
		if row.hereAt ~= at then
			row.hereAt = at
			if mine then -- a heading with no quests has no count
				row.hereNote:ClearAllPoints()
				if r.count then
					row.hereNote:SetPoint("RIGHT", row.count, "LEFT", -U(L.here.count), 0)
				else
					row.hereNote:SetPoint("RIGHT", row, "RIGHT", -U(L.zone.padR), 0)
				end
			end
			K.EndRule(row, mine and row.hereArrow or row.count)
		end
	elseif r.kind == "none" and row.hereNone ~= mine then
		row.hereNone = mine
		row.none:ClearAllPoints()
		row.none:SetPoint("LEFT", row, "LEFT", U(mine and L.zone.x or L.zone.padL), 0)
	end
end

----------------------------------------
-- The light under a row
----------------------------------------
-- A vertical gradient the whole band wide, a[1] strong at its top to a[2] at its foot: a quest's warm, a heading's
-- white; flat, half way between the two, where the client has no gradients.
local function light(t, a, top, foot)
	top, foot = top or C.rowTop, foot or C.rowFoot
	if not ns.Gradient(t, "VERTICAL", foot[1], foot[2], foot[3], a[2], top[1], top[2], top[3], a[1]) then
		local mid = (a[1] + a[2]) / 2
		t:SetVertexColor(top[1], top[2], top[3], mid)
	end
end

-- The light under the pointer: a heading's, or a quest's (`down`: while Swap's press holds it). Shown already, it is only
-- painted: shown again mid-squeeze it would draw as a small square (in game).
function K.LightRow(row, down)
	if row.kind == "zone" then
		light(row.hover, L.rowLight.zone, C.white, C.white)
	else
		light(row.hover, down and L.rowLight.press or L.rowLight.hot)
	end
	row.hover:Show()
end

-- A row's two lights, made with it: the picked quest's (`sel`), the pointer's over it.
function K.MakeLights(row)
	for i, key in ipairs({ "sel", "hover" }) do
		local t = row:CreateTexture(nil, "BACKGROUND", nil, i)
		t:SetTexture(WHITE)
		t:SetAllPoints(row)
		t:Hide()
		row[key] = t
	end
	ns.Paint(function()
		light(row.sel, L.rowLight.pick)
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
function K.SoftBox(b, w)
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
