-- Clean Quest Log: your zone's card with its heading's picture carried on down behind its quests as a faint drawing in the
-- card's own brown, as on WoW Forever's Professions cards (round 53, the user's pick "5b", 23 Dec 2026,
-- docs/decisions/zone-first.md): the zone's map, or a dungeon's or raid's big painting, on from where the heading's slice of it
-- ends, fading; the heading keeps its colours, a dungeon's stay in it. One with no big painting: the bare card. On the card's
-- own frame: over its stone, under the rows. The heading's slice and how one is drawn: HeadMap.lua; the card: HereArt.lua,
-- ListHere.lua; sizes: L.headMap, L.headPlace.big.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local U = ns.U
local K = ns.ListKit
local max, min = math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"

local A = ns.HeadArt
local downs = {} -- one for each heading a card has had

----------------------------------------
-- One heading's
----------------------------------------
-- m's pieces fading to nothing at their foot, `high` down: one soft mask over them all; another cuts the card's round corner
-- out of them where they reach its foot (`low`: how far down that is; nil: they don't, and it cuts nothing).
local function fade(m, w, high, low)
	if not m.fade then
		m.fade, m.round = m.row:CreateMaskTexture(), m.row:CreateMaskTexture()
		m.fade:SetTexture(ns.MEDIA .. "HereFade", "CLAMP", "CLAMP")
	end
	local corner = L.headMap.corner
	m.fade:SetPoint("TOPLEFT", m.row, "TOPLEFT", U(m.x), U(m.top))
	m.fade:SetSize(U(w), U(high))
	m.round:SetTexture(low and ns.MEDIA .. "CardCornerFoot" or WHITE, "CLAMP", "CLAMP")
	m.round:SetPoint("TOPLEFT", m.row, "TOPLEFT", U(m.x + w - corner), U(m.top - (low or 0) + corner))
	m.round:SetSize(U(corner), U(corner))
	for i = 1, m.n do
		local t = m.pool[i]
		if not t.fades then
			t.fades = true
			t:AddMaskTexture(m.fade)
			t:AddMaskTexture(m.round)
		end
	end
end

-- s: what heading r shows, from its foot, `y` under the card frame's top, `deep` at most, `last`: down to the card's own foot; never to
-- the map's torn edge, nor past the painting's. A card that ends sooner cuts it there, half faded. r nil, no picture there, its switch
-- off (Settings > Quest list > Background) or no room: nothing.
local function draw(s, r, y, deep, last)
	local M, B, w = L.headMap, L.headPlace.big, L.list.w - 2 * L.here.card.pad
	local p = r and s.row.CreateMaskTexture and ns.HeadPictures() and ns.OpenStrong(r.zone) > 0 and ns.HeadPlace(r.zone)
	local big, cut = p and p.pic and p.pic.big, p and p.ui and A.slice(p, w, r)
	local head, room, hold = L.zone.h + 2 * M.over, 0, M.hold
	s.r, s.y, s.most, s.last, s.hot, s.n = r, y, deep, last, nil, 0
	if cut then
		room = min(M.down, (cut.mh - M.torn - cut.y - cut.h) * cut.k)
	elseif big then
		room = (B.art[4] - big.y) * B.k - head
		hold = min(B.hold, room)
	end
	last = last and deep <= room
	deep = min(deep or 0, room)
	s.shown = deep >= M.least
	if s.shown then
		s.x, s.top, s.dim = L.here.card.pad, -y, 1
		local k = ns.Setting("texHeadsStrong") / 100
		if cut then
			A.map(s, { k = cut.k, pieces = Logic.CutMap(cut.files, cut.x, cut.y + cut.h, cut.w, deep / cut.k) }, w, true, k, 1)
		else
			s.maps = {}
			A.big(s, p.pic, w, k, head, deep)
			A.tint(s)
		end
		fade(s, w, last and max(deep, hold) or deep, last and deep or nil)
	end
	for i = s.n + 1, #s.pool do
		A.up(s.pool[i], false)
	end
end

----------------------------------------
-- A card's
----------------------------------------
local function new(on)
	local s = { row = on, pool = {}, lift = L.headMap.lift, low = true }
	downs[#downs + 1] = s
	return s
end

-- Card c's: each heading's down to the next one or to the card's foot. Your zone's `n` rows, their `tops` and their `foot`, all
-- `y0` under the card frame's top. Only when one of these is another.
function K.PlaceMaps(c, rows, n, tops, y0, foot)
	local key = { L.k, y0, foot, tostring(ns.HeadPictures()), ns.Setting("texHeadsStrong") }
	for i = 1, n do
		if rows[i].kind == "zone" then
			key[#key + 1] = ("%s %s %s %s"):format(rows[i].zone, tops[i], tostring(ns.HeadPlace(rows[i].zone)), ns.OpenStrong(rows[i].zone))
		end
	end
	key = table.concat(key, "|") -- (a list laid out anew at every letter of a search)
	if c.key == key then
		return
	end
	c.key = nil
	local M, used, to = L.headMap, 0, foot
	for i = n, 1, -1 do
		if rows[i].kind == "zone" then
			local from = tops[i] + L.zone.h + M.over
			used = used + 1
			c.down[used] = c.down[used] or new(c.on)
			draw(c.down[used], rows[i], y0 + from, to - from, to == foot)
			to = tops[i] - M.over
		end
	end
	for i = used + 1, #c.down do
		draw(c.down[i])
	end
	c.key = key
end

-- What the card has of heading row's picture, in as much of the pointer's light as the heading.
function K.LightCard(row)
	local m, r = row.map, row.data
	if m and m.cut and r and r.here then
		for _, s in ipairs(downs) do
			if s.shown and not s.still and s.r.zone == r.zone and (s.hot or 0) ~= (m.hot or 0) then
				s.hot = m.hot
				A.tint(s)
			end
		end
	end
end

-- A heading's map and its lines with `v` of the pointer's light on them, 0 to 1 (true: all; RowInput.lua), down its card too.
function K.LightMap(row, v)
	local m = row.map
	v = v == true and 1 or v or 0
	if not m or (m.hot or 0) == v then
		return
	end
	m.hot = v
	if m.cut then
		A.tint(m)
		A.lines(m)
		K.LightCard(row)
	end
end

-- The heading's picture, lines and icon with `share` of their colour gone (0: none): a group not in use (SortPanel.lua).
function K.WashMap(row, share)
	local m = row.map
	if m and (m.washed or 0) ~= share then
		m.washed = share
		A.tint(m)
		A.lines(m)
		for _, t in ipairs(m.pool) do
			t:SetDesaturation(max(share, t.grey))
		end
		if row.placeIcon then
			row.placeIcon:SetDesaturation(share)
		end
	end
end

-- Another strength picked, or another look's colours (ns.RenderHeadMaps).
function K.RenderDowns()
	for _, s in ipairs(downs) do
		if s.r and not s.still then -- (still: ListTwin.lua)
			draw(s, s.r, s.y, s.most, s.last)
		end
	end
end
