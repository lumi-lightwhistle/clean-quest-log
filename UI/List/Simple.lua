-- Clean Quest Log: "Simple" headings (round 74, the user, 24 Dec 2026, docs/decisions/simple-headings.md; Settings > Quest list > Zone
-- headings): "headerless almost ... just like the title and how it kind of like fits in". The zone's bare name over its quests'
-- icons, after it how many quests while it is folded, a dungeon's, a raid's or a battleground's mark (HeadMark.lua), and the arrow only
-- under the pointer; a fine line between two zones. Every one's row is one height, folded or open, its words in the middle. Behind a
-- dungeon's row and its quests its painting, faint, at the right, from line to line; a zone's quests have its map: both lie on the
-- list's beds (OpenZone.lua). With a map or an old map picked, a heading that has neither map nor painting is one too (K.IsSimple), in a
-- row as high as the others'. row.simple: how a row's words are; L.zone.simple: how the list's rows lie.
-- Sizes: L.simple; the rows' own: Core/Layout/ListSize.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local U = ns.U
local Logic = ns.Logic
local K = ns.ListKit
local max, min = math.max, math.min

local S = L.simple

----------------------------------------
-- A row, as the headings picked have it
----------------------------------------
-- Whether heading r on row is a "Simple" one: picked, or there is nothing to show of it (a class's, a profession's). A carved one's stone
-- needs no picture.
function K.IsSimple(row, r)
	local look = row.heads or ns.Setting("texHeads")
	return not r.place and (L.zone.simple or look == "line" or look ~= "carve" and not ns.HeadPlace(r.zone)) -- r.place: a group's
end

-- Its name, count and arrow where a "Simple" heading has them, or where the others do. With the sizes (K.DressRow), and as the row's
-- heading is another; the sort panel's groups stay as they were made.
function K.PlaceHeading(row, simple)
	local Z = L.zone
	ns.SetFontSize(row.count, simple and Z.font or Z.countFont)
	if not (simple or row.simple) then
		return
	end
	K.LightSimple(row, 0) -- as it was till now: its painting's light goes with it
	local other = (row.simple or false) ~= simple
	row.simple, row.bare, row.hereAt, row.foldUp = simple, {}, nil, nil -- bare: what FillSimple placed last
	row.name:SetPoint("LEFT", row, "LEFT", U(simple and S.x or Z.x), simple and -U(S.drop) or 0)
	if other then
		row.count:ClearAllPoints()
	end
	row.count:SetShown(row.kind == "zone")
	for i, t in ipairs({ row.fold, row.foldShade }) do
		local z = U(simple and S.arrow or Z.arrow)
		t:SetSize(z, z)
		if other then
			t:ClearAllPoints()
		end
		if not simple then
			t:SetPoint("LEFT", row, "LEFT", U(Z.padL), i == 2 and -U(L.softBox.shade) or 0)
		end
	end
	K.PaintArrow(row, simple and 0 or 1) -- RowArt.lua
	if row.over then
		row.over:Hide()
	end
	if not simple then
		row.count:SetPoint("CENTER", row, "RIGHT", -U(L.quest.padR + L.quest.box.w / 2), 0)
	end
end

-- Where row takes the mouse as heading r (nil: a quest): as far as its map reaches past it, so no strip between two takes none; a
-- list of "Simple" ones only down to its first quest, which starts inside its row.
function K.FitMouse(row, r)
	local over, under = 0, 0
	if r and (r.place or not L.zone.simple) then
		over, under = U(L.headMap.over), U(L.headMap.over)
	elseif r and r.open then
		under = min(0, U(L.zone.below))
	end
	if row.past ~= over or row.under ~= under then
		row.past, row.under = over, under
		row:SetHitRectInsets(0, 0, -over, -under)
	end
end

-- Row is of another kind now: nothing of a heading's is left on it.
function K.ClearHeading(row)
	K.FitMouse(row, nil)
	K.PutMark(row, nil) -- HeadMark.lua
	if row.over then
		row.over:Hide()
	end
	if row.bare then
		row.bare.memo = nil
	end
end

----------------------------------------
-- What a heading says
----------------------------------------
-- The line over it, the last of the zone before's pixels: the name's capitals are midway between two of them.
local function lineOver(row, on)
	local t = row.over
	if on and not t then
		t = row:CreateTexture(nil, "ARTWORK")
		row.over = t
		ns.PaintSolid(t, C.boxLip, S.lineA)
	end
	if t then
		local high, up = ns.Thick(S.line), 0
		if not L.zone.simple then -- the first pixels of its band, where a map's own line is
			up = L.zone.over - high
		end
		t:SetShown(on)
		if t.high ~= U(high) or t.up ~= U(up) then
			t.high, t.up = U(high), U(up)
			t:SetHeight(t.high)
			t:SetPoint("BOTTOMLEFT", row, "TOPLEFT", U(S.x), t.up)
			t:SetPoint("BOTTOMRIGHT", row, "TOPRIGHT", -U(L.quest.padR), t.up)
		end
	end
end

-- Heading r's count, mark and arrow after its name, and the line over it. The number comes before a word by the name: "Dungeon 4" reads
-- as a name.
local MEMO = { "zone", "open", "count", "kind", "as", "at", "over" }
function K.FillSimple(row, r)
	local kind, as, at = ns.HeadKind(r.zone), ns.Setting("headMark"), ns.Setting("headMarkAt")
	local over = not r.here and (row.idx or 1) > (K.flow and not row.still and K.mine or 0) + 1 -- not the first, nor the one under your card
	if K.MemoSame(row.bare, MEMO, r.zone, r.open or false, r.count or -1, kind or 0, as, at, over) then
		return
	end
	local word, count = as == "word" and at == "name", r.count and not r.open or false
	local x = S.x + row.name:GetStringWidth() / L.k
	if not word then
		x = K.PutMark(row, kind, x, 0)
	end
	row.count:SetShown(count)
	if count then
		row.count:SetPoint("LEFT", row, "LEFT", U(x + S.count), -U(S.drop))
		x = x + S.count + row.count:GetStringWidth() / L.k
	end
	if word then
		x = K.PutMark(row, kind, kind and count and x + S.after or x, 0)
	end
	local mid = x + S.turn + S.arrow / 2
	row.fold:SetPoint("CENTER", row, "LEFT", U(mid), 0)
	row.foldShade:SetPoint("CENTER", row, "LEFT", U(mid), -U(L.softBox.shade))
	row.headEnd = mid + S.arrow / 2
	lineOver(row, over)
end

----------------------------------------
-- Behind a dungeon's, a raid's or a battleground's
----------------------------------------
-- Piece p of a painting on bed b in its own colours, a little brighter with the pointer's light on its heading (b.hot, 0 to 1).
local function own(b, p)
	ns.HeadArt.across(p[1], C.white, min(1, p[2] * (1 + S.pic.hot * b.hot)), p[3], p[4])
end

local drawn = {} -- by zone: the bed its painting is on

-- Bed b's painting in `v` of the light.
local function heat(b, v)
	if b.hot ~= v then
		b.hot = v
		for _, p in ipairs(b.m.maps) do
			if p[5] == own then
				own(b, p)
			end
		end
	end
end

-- `v` of the pointer's light on heading row (0 to 1; RowInput.lua): its arrow comes with it, and its painting is a little brighter. Any
-- other heading's arrow is always there, its map lit by itself (HeadMap.lua). A row whose heading has scrolled away under it, a
-- quest's or nobody's now: 0, and the painting it lit (row.lit, its bed) goes out too, if no other row has lit it since (b.by).
function K.LightSimple(row, v)
	if not row.simple then
		return
	end
	if row.arrow ~= v then
		K.PaintArrow(row, v)
	end
	local was, b = row.lit, v > 0 and drawn[row.data.zone] or nil
	if b and b.zone ~= row.data.zone then
		b = nil
	end
	if was and was ~= b and was.by == row then
		heat(was, 0)
	end
	row.lit = b
	if b then
		b.by = row
		heat(b, v)
	end
end

-- The list's plain stone, as bright as the list.
local function stone(_, p)
	ns.HeadArt.across(p[1], Logic.TileTint(L.tex.tile.coll, ns.SurfaceArt.Tones(), Logic.ListLight(ns.Setting("texListDark"))), 1, p[3], p[4])
end

-- Its small painting `pic` (L.headPlace.at) on bed b (OpenZone.lua), w x h, `strong` percent: at the right end, the slice its other headings
-- show in the middle; under one of those (a battleground's) in the drawings' brown. bare: the list's own picture lies there too; it goes
-- under plain stone, coming in before the painting does. Returns how far down it goes and, where it ends before the quests do, from
-- how far down it fades.
function K.SmallPainting(b, pic, w, h, strong, sub, bare)
	local P, T, m, piece = S.pic, L.tex.tile, b.m, ns.HeadArt.piece
	local A = L.headPlace.art[pic.art]
	local strip, k, x0 = pic.art == "strip", P.w / A[3], w - P.w
	local tall = strip and A[4] / 8 or A[4] -- (eight of them in the one file)
	local deep = min(h, tall * k)
	local mid = (strip and 0 or A[2]) + pic.y * A[4]
	local top = strip and mid - tall / 2 or A[2]
	top = max(top, min(top + tall - deep / k, mid - deep / k / 2))
	if bare then
		for _, p in ipairs(Logic.FadeParts({ { x0, 0 }, { x0 + P.stone * P.w, 1 } }, x0, w)) do
			local t = piece(m, ns.MEDIA .. T.coll.file, sub - 1, p[1], 0, p[2] - p[1], deep, p[1] / T.size, p[2] / T.size, 0, deep / T.size, "REPEAT")
			m.maps[#m.maps + 1] = { t, 1, p[3], p[4], stone }
		end
	end
	local a, lit, u = min(1, P.a * strong / 100), min(1, P.lit * pic.lit), A[3] * P.inner / P.w
	for _, p in ipairs(Logic.FadeParts({ { x0, 0 }, { x0 + P.come * P.w, a } }, x0, w)) do
		local t = piece(m, pic.file or ns.MEDIA .. pic.media, sub, p[1], 0, p[2] - p[1], deep, (A[1] + (p[1] - x0) * u) / A[5],
			(A[1] + (p[2] - x0) * u) / A[5], top / A[6], (top + deep / k) / A[6], nil, not L.zone.simple and 1 or nil)
		m.maps[#m.maps + 1] = { t, lit, p[3], p[4], L.zone.simple and own or nil }
	end
	if b.hotZone ~= b.zone then -- (opened under the pointer: as bright as it was)
		b.hotZone, b.hot, b.by = b.zone, 0, nil
	end
	if not b.still then -- (a settings picture's: ListPiece.lua)
		drawn[b.zone] = b
	end
	return deep, deep * P.fade
end
