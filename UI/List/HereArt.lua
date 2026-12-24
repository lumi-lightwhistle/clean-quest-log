-- Clean Quest Log: your zone's looks (rounds 47 and 53, 22-23 Dec 2026, docs/decisions/zone-first.md): the raised card its
-- block lies on (the game's smooth Collections stone, a soft shadow, one thin light round its edge), "You are here" on its
-- headings, in the header's small dark well (UI/Header/HeadBox.lua), and the game's gold map pin, all in the look's colours.
-- ListHere.lua places the card and makes the button, ListPane.lua fills the rows. Sizes: L.here. The art: Media/Here* and
-- Card* (tools/make_art.py).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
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
function ns.HerePin(on, size)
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
-- The card
----------------------------------------
-- Its stone and the thin light round it, in the look's colours (Logic.CardTint).
local function colour(c)
	local H, tile, tones = L.here.card, L.tex.tile.coll, ns.SurfaceArt.Tones()
	local function at(share)
		return Logic.CardTint(tile, tones, H.lit[1] + (H.lit[2] - H.lit[1]) * share)
	end
	ns.ShadeRound(c.base, function(share)
		local t = at(share)
		return t[1] * tile.mean, t[2] * tile.mean, t[3] * tile.mean, 1
	end)
	for _, t in ipairs(c.stone) do
		if t.from then
			local a, b = at(t.from), at(t.to)
			ns.Gradient(t, "VERTICAL", b[1], b[2], b[3], 1, a[1], a[2], a[3], 1)
		end
	end
	local e = C.hereCard
	ns.ShadeRound(c.rim, function(share)
		return e[1], e[2], e[3], H.rim[1] + (H.rim[2] - H.rim[1]) * share
	end)
end

-- On `on`, over the list's surface (sublevels -8 to -1) and under the rows: the shadow it casts, its smooth stone (its round
-- corners the stone's plain colour), its headings' pictures going down it (HereMap.lua). Round its edge a line of light a
-- screen pixel wide, which adds to what it lies on: on a frame of its own, over the rows' maps and under the list's fades.
function K.HereCard(on)
	local H = L.here.card
	local top = CreateFrame("Frame", nil, on)
	top.raise = 2 -- over the held panel's rows, or the scroll area (kept by ns.SetTreeLevel)
	top:SetFrameLevel(on:GetFrameLevel() + top.raise)
	top:SetAllPoints(on)
	local c = { on = on, under = ns.Round(on, "BACKGROUND", 0), shade = ns.Round(on, "BACKGROUND", 0, "CardShade", 27 / 64),
		base = ns.Round(on, "BACKGROUND", 1), stone = {}, rim = ns.Round(top, "BACKGROUND", 0, "CardRim", 27 / 64), down = {} }
	ns.ShadeRound(c.under, flat({ 0, 0, 0 }, H.shade.under))
	ns.ShadeRound(c.shade, flat({ 0, 0, 0 }, 1))
	for i = 1, 3 do
		local t = on:CreateTexture(nil, "BACKGROUND", nil, 2)
		t:SetTexture(ns.MEDIA .. L.tex.tile.coll.file, "REPEAT", "REPEAT")
		c.stone[i] = t
	end
	for i = 1, 9 do
		c.rim[i]:SetBlendMode("ADD")
	end
	ns.Paint(function()
		colour(c)
	end)
	return c
end

-- From L.here.card's room under `on`'s top down to `foot` units under it, that room clear of the list's sides. Where it
-- already is: nothing (a scrolling one is asked for at every step).
function K.PlaceHereCard(c, foot)
	local H, size = L.here.card, L.tex.tile.size
	local x, w, h, r, s = H.pad, L.list.w - 2 * H.pad, foot - H.pad, H.round, H.shade.out
	if c.w == w and c.h == h and c.scale == L.k then
		return
	end
	c.w, c.h, c.scale = w, h, L.k
	ns.PlaceRound(c.under, nil, x, H.pad + H.shade.drop, w, h, r)
	ns.PlaceRound(c.shade, nil, x - s, H.pad + H.shade.drop - s, w + 2 * s, h + 2 * s, 1.5 * s)
	ns.PlaceRound(c.base, nil, x, H.pad, w, h, r)
	ns.PlaceRound(c.rim, nil, x, H.pad, w, h, 1.5 * r)
	-- between its corners, then down its two sides
	for i, b in ipairs({ { r, 0, w - 2 * r, h }, { 0, r, r, h - 2 * r }, { w - r, r, r, h - 2 * r } }) do
		local t, bx, by = c.stone[i], x + b[1], H.pad + b[2]
		ns.Place(t, c.on, bx, by, b[3], b[4])
		t:SetTexCoord(bx / size, (bx + b[3]) / size, by / size, (by + b[4]) / size)
		t.from, t.to = b[2] / h, (b[2] + b[4]) / h
	end
	colour(c)
end

----------------------------------------
-- A row's marks of your zone
----------------------------------------
-- "You are here" on a heading, between its line and its count: the pin and the words in a small dark well, pressed in (the user's
-- pick in round 47; gone with round 53's borders, asked back 23 Dec 2026).
local function tag(row)
	local T = L.here.tag
	local f = CreateFrame("Frame", nil, row)
	row.hereTag = f
	f.pin = ns.HerePin(f, T.pin)
	f.pin:SetPoint("CENTER", f, "LEFT", U(T.padL + T.pin / 2), 0)
	ns.PaintGold(f.pin)
	f.note = ns.Text(f, T.font, C.hereNote)
	f.note:SetText("You are here")
	f.note:SetPoint("LEFT", f, "LEFT", U(T.padL + T.pin + T.gap), -U(L.here.up)) -- its middle the count's
	f.well = ns.HeadBox.Well(f)
	ns.Paint(function()
		ns.ShadeRound(f.well.edge, flat(C.hereEdge, T.edgeA))
	end)
end

-- As wide as its words, or as its pin alone where the heading's name ends too near them (a dungeon's long name, its icon after
-- the tag). Asked at every fill: only a change does anything.
local function fitTag(row, r, icon)
	local f, T, Q = row.hereTag, L.here.tag, L.quest
	if f.zone == r.zone and f.n == r.count and f.icon == icon and f.rowW == row.w and f.scale == L.k then
		return
	end
	f.zone, f.n, f.icon, f.rowW, f.scale = r.zone, r.count, icon, row.w, L.k
	-- from the row's right side to the tag's
	local right = icon and Q.padR + Q.box.w + Q.box.gap + Q.chain / 2 + icon:GetWidth() / 2 / L.k + L.headPlace.icon.gap
		or r.count and Q.padR + Q.box.w / 2 + row.count:GetStringWidth() / 2 / L.k + L.here.count or L.zone.padR
	local w = T.padL + T.pin + T.gap + f.note:GetStringWidth() / L.k + T.padR
	local words = L.zone.x + row.name:GetStringWidth() / L.k + L.zone.line.gap + w + right <= row.w
	if not words then
		w = 2 * T.padL + T.pin
	end
	if f.w ~= w or f.k ~= L.k then
		f.w, f.k = w, L.k
		f.note:SetShown(words)
		f:SetSize(U(w), U(T.h))
		ns.HeadBox.PlaceWell(f.well, w, T.h, T.round)
	end
end

-- A row's lights reach the list's sides, the bar's lane too (the user, 23 Dec 2026), your zone's the card's.
local function reach(row, t, over)
	local pad = row.hereMine and L.here.card.pad or 0
	local x = pad - (L.ls.x - L.list.x)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", row, "TOPLEFT", U(x), U(over))
	t:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", U(L.list.w - 2 * pad + x - L.row.wScroll), -U(over))
end

function K.FitLights(row, mine)
	row.hereMine, row.lightK, row.lightOver = mine, L.k, 0
	reach(row, row.sel, 0)
	reach(row, row.hover, 0)
	K.LightPick(row) -- RowArt.lua
end

-- The pointer's: a heading's as far over and under it as its map (round 55), but not on your card, whose corners are round.
function K.FitHover(row)
	local over = row.kind == "zone" and not row.hereMine and L.headMap.over or 0
	if row.lightOver ~= over then
		row.lightOver = over
		reach(row, row.hover, over)
	end
end

-- A row's marks (its name's colour and count: K.FillZone): the tag on a heading; an empty card's line under it from where the
-- name starts. Every row, every fill (a row reused, or the setting turned off, drops them); a change only when the row's
-- state changed.
function K.FillHere(row, r)
	local zone, mine = r.kind == "zone", r.here and true or false
	if row.hereMine ~= mine or row.lightK ~= L.k then
		K.FitLights(row, mine)
	end
	if zone and mine and not row.hereTag then
		tag(row)
	end
	if row.hereTag and row.hereOn ~= (mine and zone) then
		row.hereOn = mine and zone
		row.hereTag:SetShown(row.hereOn)
	end
	if zone then
		local icon = mine and row.placeIcon and row.placeIcon:IsShown() and row.placeIcon or nil -- a dungeon's (HeadMap.lua)
		local at = mine and (icon and "icon" or r.count and "count" or "end") or "off"
		if row.hereAt ~= at then
			row.hereAt = at
			local up = mine and U(L.here.up) or 0
			if (row.foldUp or 0) ~= up then
				row.foldUp = up
				row.fold:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), up)
				row.foldShade:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), up - U(L.softBox.shade))
			end
			if mine then -- a heading with no quests has no count
				row.hereTag:ClearAllPoints()
				if icon then -- as high as that (K.MarkPlace)
					row.hereTag:SetPoint("RIGHT", row.placeIcon, "LEFT", -U(L.headPlace.icon.gap), 0)
				elseif r.count then
					row.hereTag:SetPoint("RIGHT", row.count, "LEFT", -U(L.here.count), up)
				else
					row.hereTag:SetPoint("RIGHT", row, "RIGHT", -U(L.zone.padR), up)
				end
			end
			K.EndRule(row, mine and row.hereTag or row.count)
		end
		if mine then
			fitTag(row, r, icon)
		end
	elseif r.kind == "none" and row.hereNone ~= mine then
		row.hereNone = mine
		row.none:ClearAllPoints()
		row.none:SetPoint("LEFT", row, "LEFT", U(mine and L.zone.x or L.zone.padL), 0)
	end
end
