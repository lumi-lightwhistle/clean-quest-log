-- Clean Quest Log: your zone's looks (round 47, 22 Dec 2026, docs/decisions/zone-first.md): the raised card its block lies
-- on, the "You are here" tag of its headings, the game's gold map pin, and the small dark well the tag and the header's
-- button are drawn in, all in the look's colours. ListHere.lua places the card and makes the button, ListPane.lua fills
-- the rows. Sizes: L.here. The art: Media/Here* and Card* (tools/make_art.py).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U
local K = ns.ListKit

local WHITE = "Interface\\Buttons\\WHITE8X8"

local function flat(c, a)
	return function()
		return c[1], c[2], c[3], a
	end
end

----------------------------------------
-- The pin
----------------------------------------
-- The game's own map pin, `size` its gold wide (its art has clear room round it); the player's arrow on the map where the
-- client has no such art.
function K.HerePin(on, size)
	local t = on:CreateTexture(nil, "ARTWORK")
	K.PinArt(t, true)
	size = size * L.here.pinArt
	t:SetSize(U(size), U(size))
	return t
end

-- Gold and bright, or as the map has it while its place isn't tracked.
function K.PinArt(t, gold)
	ns.Atlas(t, gold and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked", "Interface\\WorldMap\\WorldMapArrow")
end

----------------------------------------
-- The well: dark, a soft shade inside its top, a thin gold line round it, a little light under its foot
----------------------------------------
function K.HereWell(on)
	local w = { fill = ns.Round(on, "BACKGROUND", 0, "HereWell", 12 / 32),
		edge = ns.Round(on, "BORDER", 0, "HereEdge", 12 / 32), lip = on:CreateTexture(nil, "BACKGROUND") }
	w.lip:SetTexture(WHITE)
	ns.PaintVertex(w.lip, C.boxLip)
	return w
end

-- Over a whole frame w x h, its corners `round` (the art has a quarter of that clear round it).
function K.PlaceHereWell(well, w, h, round)
	local m = round / 4
	for _, b in ipairs({ well.fill, well.edge }) do
		ns.PlaceRound(b, nil, -m, -m, w + 2 * m, h + 2 * m, 6 * m)
	end
	ns.Place(well.lip, well.fill.on, round, h, w - 2 * round, L.here.lip)
end

----------------------------------------
-- The card
----------------------------------------
-- On `on`, over the list's surface (sublevels -8 to -1) and under the rows: its shadow, its light (a little lighter than
-- the list, most at its top), the gold line round it, a thin light inside its top.
function K.HereCard(on)
	local H = L.here.card
	local c = { shade = ns.Round(on, "BACKGROUND", 0, "CardShade", 27 / 64), fill = ns.Round(on, "BACKGROUND", 1),
		edge = ns.Round(on, "BACKGROUND", 2, "CardEdge", 11 / 32), lip = on:CreateTexture(nil, "BACKGROUND", nil, 2) }
	c.lip:SetTexture(WHITE)
	ns.ShadeRound(c.shade, flat({ 0, 0, 0 }, H.shadeA))
	local w, a = C.hereCard, H.light
	ns.ShadeRound(c.fill, function(at)
		return w[1], w[2], w[3], a[1] + (a[2] - a[1]) * at
	end)
	c.lip:SetVertexColor(w[1], w[2], w[3], H.lipA)
	ns.Paint(function()
		ns.ShadeRound(c.edge, flat(C.hereEdge, H.edgeA))
	end)
	return c
end

-- From L.here.card's room under `on`'s top down to `foot` units under it, that room clear of the list's sides.
function K.PlaceHereCard(c, foot)
	local H = L.here.card
	local x, w, h, r = H.pad, L.list.w - 2 * H.pad, foot - H.pad, H.round
	local s, e = H.art.shade, H.art.edge
	ns.PlaceRound(c.shade, nil, x - s, H.pad - s, w + 2 * s, h + 2 * s, r + s)
	ns.PlaceRound(c.fill, nil, x, H.pad, w, h, r)
	ns.PlaceRound(c.edge, nil, x - e, H.pad - e, w + 2 * e, h + 2 * e, r + e)
	ns.Place(c.lip, c.fill.on, x + r, H.pad, w - 2 * r, H.line)
end

----------------------------------------
-- A row's marks of your zone
----------------------------------------
-- "You are here" on a heading, between its line and its count: the pin and the words in a well.
local function tag(row)
	local T = L.here.tag
	local f = CreateFrame("Frame", nil, row)
	row.hereTag = f
	f.pin = K.HerePin(f, T.pin)
	f.pin:SetPoint("CENTER", f, "LEFT", U(T.padL + T.pin / 2), 0)
	ns.PaintGold(f.pin)
	f.note = ns.Text(f, T.font, C.hereNote)
	f.note:SetText("You are here")
	f.note:SetPoint("LEFT", f, "LEFT", U(T.padL + T.pin + T.gap), 0)
	local w = T.padL + T.pin + T.gap + f.note:GetStringWidth() / L.k + T.padR
	f:SetSize(U(w), U(T.h))
	f.well = K.HereWell(f)
	K.PlaceHereWell(f.well, w, T.h, T.round)
	ns.Paint(function()
		ns.ShadeRound(f.well.edge, flat(C.hereEdge, T.edgeA))
	end)
end

-- A row's lights reach the card's sides, not the list's, on your zone's.
local function fitLights(row, mine)
	local x = L.here.card.pad - (L.ls.x - L.list.x)
	for _, t in ipairs({ row.sel, row.hover }) do
		t:ClearAllPoints()
		if mine then
			t:SetPoint("TOPLEFT", row, "TOPLEFT", U(x), 0)
			t:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", U(L.list.w - 2 * L.here.card.pad + x - L.row.wScroll), 0)
		else
			t:SetAllPoints(row)
		end
	end
end

-- A row's marks (its name's colour and count: K.FillZone): the tag on a heading; an empty card's line under it from where the
-- name starts. Every row, every fill (a row reused, or the setting turned off, drops them); a change only when the row's
-- state changed.
function K.FillHere(row, r)
	local zone, mine = r.kind == "zone", r.here and true or false
	if (row.hereMine or false) ~= mine then
		row.hereMine = mine
		fitLights(row, mine)
	end
	if zone and mine and not row.hereTag then
		tag(row)
	end
	if row.hereTag and row.hereOn ~= (mine and zone) then
		row.hereOn = mine and zone
		row.hereTag:SetShown(row.hereOn)
	end
	if zone then
		local at = mine and (r.count and "count" or "end") or "off"
		if row.hereAt ~= at then
			row.hereAt = at
			if mine then -- a heading with no quests has no count
				row.hereTag:ClearAllPoints()
				if r.count then
					row.hereTag:SetPoint("RIGHT", row.count, "LEFT", -U(L.here.count), 0)
				else
					row.hereTag:SetPoint("RIGHT", row, "RIGHT", -U(L.zone.padR), 0)
				end
			end
			K.EndRule(row, mine and row.hereTag or row.count)
		end
	elseif r.kind == "none" and row.hereNone ~= mine then
		row.hereNone = mine
		row.none:ClearAllPoints()
		row.none:SetPoint("LEFT", row, "LEFT", U(mine and L.zone.x or L.zone.padL), 0)
	end
end
