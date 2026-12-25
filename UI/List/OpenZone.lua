-- Clean Quest Log: what lies behind an opened zone's quests in the list, so they read as that zone's own (the user's pick, 23 Dec 2026,
-- docs/decisions/open-zone.md): the list set in a little, darker, from under the heading to just below the last quest; on it, faint and in
-- brown, the zone's map on from where its heading's slice of it ends, or a dungeon's or raid's big painting. Settings > Quest list >
-- Background, "Open zones": which of the two are drawn, how strong, how dark the ground. Under the last row: ListFoot.lua. A heading with
-- no picture of its own (a class, a profession): the ground alone. "Simple" headings have no ground: the picture alone, from the line over
-- the zone's name to the one under its last quest, a folded dungeon's too (Simple.lua). Your zone lies on its own card (HereMap.lua). The
-- picture the list's stone may wear shows here only while the zones' maps are off. Under the rows, moving with them (ListPane.lua). Sizes:
-- L.openZone; how a map is cut and drawn: HeadMap.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local Logic, U = ns.Logic, ns.U
local K = ns.ListKit
local max, min = math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"
local GROUND, MAP, SHADE, LIP = -8, -7, -3, -2 -- sublevels: a map's explored parts up to 2 over MAP

local A = ns.HeadArt
local O = L.openZone
local beds, roll = {}, nil -- one for each opened zone the list has had in view at once; what they lie on, moving with the rows
F.openBeds = beds

----------------------------------------
-- One zone's
----------------------------------------
-- On `on`, under its rows.
local function new(on)
	local b = CreateFrame("Frame", nil, on)
	b.raise = 0 -- at the level of what it lies on (kept by ns.SetTreeLevel)
	b:SetFrameLevel(on:GetFrameLevel())
	b.m = { row = b, pool = {}, maps = {}, x = 0, top = 0 } -- maps: each piece shown, how bright, how strong at its two ends
	for name, sub in pairs({ base = GROUND, under = SHADE, left = SHADE, right = SHADE, lip = LIP }) do
		b[name] = b:CreateTexture(nil, "BACKGROUND", nil, sub)
		b[name]:SetTexture(WHITE)
	end
	return b
end

-- What the zone's ground is made of: as bright as picked (Logic.OpenLight) whatever the list round it is. Darker than the list:
-- black over it; lighter (the list picked very dark): its own stone, or for a smooth list its plain ground.
local function base(b, w, h)
	local open, list = Logic.OpenLight(b.dark), Logic.ListLight(b.list)
	local t, tile = b.base, L.tex.tile
	b.base:SetAllPoints()
	if open <= list then
		t:SetTexture(WHITE)
		t:SetTexCoord(0, 1, 0, 1)
		t:SetVertexColor(0, 0, 0, 1 - open / list)
	elseif b.on ~= "smooth" then
		local c, at = Logic.TileTint(tile.coll, ns.SurfaceArt.Tones(), open), tile.at.list
		local u, v = at[1] / tile.size, at[2] / tile.size
		t:SetTexture(ns.MEDIA .. tile.coll.file, "REPEAT", "REPEAT")
		t:SetTexCoord(u, u + w / tile.size, v, v + h / tile.size)
		t:SetVertexColor(c[1], c[2], c[3], 1)
	else
		local g = C.surfMid
		t:SetTexture(WHITE)
		t:SetTexCoord(0, 1, 0, 1)
		t:SetVertexColor(g[1] * open, g[2] * open, g[3] * open, 1)
	end
end

-- Its shades, the light at its foot. Hung on b's own sides, so a zone with more or fewer quests only changes b's height.
local function shades(b)
	local top, side = O.top, O.side
	local a, s = Logic.OpenDark(top[2], b.dark), Logic.OpenDark(side[2], b.dark)
	b.under:SetPoint("TOPLEFT")
	b.under:SetPoint("TOPRIGHT")
	b.under:SetHeight(U(top[1]))
	ns.Gradient(b.under, "VERTICAL", 0, 0, 0, 0, 0, 0, 0, a)
	b.left:SetPoint("TOPLEFT")
	b.left:SetPoint("BOTTOMLEFT")
	b.left:SetWidth(U(side[1]))
	ns.Gradient(b.left, "HORIZONTAL", 0, 0, 0, s, 0, 0, 0, 0)
	b.right:SetPoint("TOPRIGHT")
	b.right:SetPoint("BOTTOMRIGHT")
	b.right:SetWidth(U(side[1]))
	ns.Gradient(b.right, "HORIZONTAL", 0, 0, 0, 0, 0, 0, 0, s)
	b.lip:SetPoint("BOTTOMLEFT")
	b.lip:SetPoint("BOTTOMRIGHT")
	b.lip:SetHeight(U(O.lip))
end

-- Whether the list's own picture (round 67, UI/Frame/SurfaceArt.lua) lies on the panel behind every row: no zone has a picture behind its
-- quests, and the headings have none; "Simple" ones: the zones' maps are off. Under headings that are pictures too, only behind the
-- quests, on their ground.
function K.ArtThroughout()
	if L.zone.simple then
		return not ns.Setting("openMaps")
	end
	return ns.OpenStrong() == 0 and not ns.HeadPictures()
end

-- That picture on b's ground, while the zones' maps are off: file, or nil (none, or the panel's shows through the ground).
local function picture(b, file)
	b.file = file
	if file and not b.art then
		b.art = b:CreateTexture(nil, "BACKGROUND", nil, MAP)
		b.art:SetAllPoints()
	end
	if file and b.art.file ~= file then
		b.art.file = file
		ns.Media(b.art, file)
	end
	if b.art then
		b.art:SetShown(file ~= nil)
	end
end

-- Where the panel has it under b, whose top is `b.top` down the rows, `up` by: it stays put as they scroll.
local function placePicture(b, up)
	if b.file then
		local y, H = U(L.ls.y - L.list.y + b.top) - up, U(L.list.h)
		b.art:SetTexCoord(0, 1, y / H, (y + U(b.h)) / H)
	end
end

-- What the look colours: the drawing's brown, the light at the ground's foot.
local function colour(b)
	local ink, lip = Logic.CardInk(ns.SurfaceArt.Tones(), true), C.boxLip
	for _, p in ipairs(b.m.maps) do
		if p[5] then -- a "Simple" painting's own colours (Simple.lua)
			p[5](b, p)
		else
			A.across(p[1], ink, p[2], p[3], p[4])
		end
	end
	b.lip:SetVertexColor(lip[1], lip[2], lip[3], O.lipA)
	if b.file then -- as bright as the ground
		local c, k = ns.SurfaceArt.Tones().light, Logic.OpenLight(b.dark)
		b.art:SetVertexColor(c[1] * k, c[2] * k, c[3] * k, 1)
	end
	base(b, b.w, b.h)
end

-- How bright a picture is drawn whose own light there is `light`: all as light as one of O.even.
local function litFor(light)
	return O.lit * min(O.most, O.even / light)
end

-- Zone map p's part under its heading's slice `cut`, `a` strong; how far down it goes, or nil: no room.
local function map(b, p, cut, w, h, a)
	local M, m = L.headMap, b.m
	local top = cut.y + cut.h -- where the slice ends on the map
	local deep = min(h, O.down, (cut.mh - M.torn - top) * cut.k)
	if deep < O.least then
		return nil
	end
	local pieces = Logic.CutMap(cut.files, cut.x, top, cut.w, deep / cut.k)
	local stops, lit = Logic.FadeAcross(O.shares, w, cut.from, O.clear), litFor(O.at[p.ui] or O.plain)
	if not Logic.Explored(pieces) then
		stops = Logic.FadeOnce(stops, a) -- what you explored lies over the bare map; where nothing does: as strong as the two
	end
	for _, f in ipairs(pieces) do
		local x, fw = f.x * cut.k, f.w * cut.k
		local s = (f.u1 - f.u0) / fw
		for _, part in ipairs(Logic.FadeParts(stops, x, x + fw)) do
			local t = A.piece(m, f.file, MAP + f.sub, part[1], f.y * cut.k, part[2] - part[1], f.h * cut.k,
				f.u0 + (part[1] - x) * s, f.u0 + (part[2] - x) * s, f.v0, f.v1, nil, 1)
			m.maps[#m.maps + 1] = { t, lit, part[3] * a, part[4] * a }
		end
	end
	return deep
end

-- A dungeon's or raid's big painting (its file), its landmark near the right end, `a` strong, laid as a map's two are; how far down it goes.
local function painting(b, file, w, h, a)
	local B, Z, m = L.headPlace.big, O.big, b.m
	local cut, at = B.art, Z.at[file:match("LOREBG%-(%w+)$")] or Z.plain
	local x0 = max(w - Z.x - at[1] * B.k, w - cut[3] * B.k)
	local deep = min(h, (cut[4] - at[2]) * B.k)
	local v0 = (cut[2] + at[2]) / cut[6]
	a = 1 - (1 - a) ^ 2
	for _, part in ipairs(Logic.FadeParts({ { x0, 0 }, { x0 + Z.come, 1 } }, x0, w)) do
		local t = A.piece(m, file, MAP, part[1], 0, part[2] - part[1], deep, (cut[1] + (part[1] - x0) / B.k) / cut[5],
			(cut[1] + (part[2] - x0) / B.k) / cut[5], v0, v0 + deep / B.k / cut[6], nil, 1)
		m.maps[#m.maps + 1] = { t, litFor(at[3]), part[3] * a, part[4] * a }
	end
	return deep
end

-- The drawing's pieces gone softly at its foot, `deep` down, where the picture ends before the quests do (else cut off there with
-- the ground: the mask cuts nothing). from: how far down it starts to go (nil: at its top).
local function fade(b, w, deep, short, from)
	local m = b.m
	if not m.fade then
		m.fade = b:CreateMaskTexture()
	end
	from = short and from or 0
	m.fade:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -U(from))
	local art = short and ns.MEDIA .. "HereFade" or WHITE
	if m.art ~= art then
		m.art = art
		m.fade:SetTexture(art, "CLAMP", "CLAMP")
	end
	m.fade:SetSize(U(w), U(deep - from))
	for i = 1, m.n do
		local t = m.pool[i]
		if not t.fades then
			t.fades = true
			t:AddMaskTexture(m.fade)
		end
	end
end

-- b's own ground and shades, or (simple) none: at its foot a line as between two zones, where `line` says one ends the list.
local function dress(b, simple, line)
	for _, t in ipairs({ b.base, b.under, b.left, b.right }) do
		t:SetShown(not simple)
	end
	b.lip:SetShown(not simple or line)
	if simple then
		b.lip:SetPoint("BOTTOMLEFT", U(L.simple.x), 0)
		b.lip:SetPoint("BOTTOMRIGHT", -U(L.ls.w - L.row.wScroll + L.quest.padR), 0)
		b.lip:SetHeight(U(ns.Thick(L.simple.line)))
	elseif b.simple then
		shades(b)
	end
	b.simple, b.line = simple, line
end

-- b under heading r, w x h; nothing where it already is so (a search lays the list out at every letter). last: no zone is under it.
local function draw(b, r, w, h, last)
	local m, strong, dark, list, on = b.m, ns.OpenStrong(r.zone), ns.Setting("texOpenDark"), ns.Setting("texListDark"), ns.Setting("texList")
	local simple, whole = L.zone.simple, K.ArtThroughout()
	local file = strong == 0 and not simple and (not whole or Logic.OpenLight(dark) > Logic.ListLight(list)) and Logic.TEX_ART[on] or nil
	local p = strong > 0 and b.CreateMaskTexture and ns.HeadPlace(r.zone) or nil
	local cut = p and p.ui and A.slice(p, w, r) or nil
	local big = p and p.pic and p.pic.big and p.pic.big.file or nil
	local bare = simple and p and p.pic or nil
	local line = simple and last and (cut or bare) ~= nil or false
	local key = table.concat({ r.zone, h, w, strong, dark, list, on, L.k, ns.Pixel(), big or "", file or "", simple and 1 or 0, whole and 1 or 0 }, "/")
	if b.key == key and b.cut == cut and b.line == line and b.worn == C.worn then
		return
	end
	b.key, b.cut, m.n, m.maps = nil, cut, 0, {}
	b:SetSize(U(w), U(h))
	b.w, b.h, b.list, b.on, b.worn = w, h, list, on, C.worn
	if b.dark ~= dark or b.k ~= L.k then
		b.dark, b.k = dark, L.k
		shades(b)
	end
	if b.simple ~= simple or b.line ~= line or simple then
		dress(b, simple, line)
	end
	local a, deep, from = min(1, O.a * strong / 100), nil, nil
	if cut then
		deep = map(b, p, cut, w, h, a)
	elseif big and not bare then
		deep = painting(b, big, w, h, a)
	elseif p and p.pic then -- a battleground has no big one
		deep, from = K.SmallPainting(b, p.pic, w, h, strong, MAP, whole and Logic.TEX_ART[on] ~= nil)
	end
	if deep then
		fade(b, w, deep, h - deep > 0.5, from)
	end
	picture(b, file)
	colour(b)
	for i = m.n + 1, #m.pool do
		A.up(m.pool[i], false)
	end
	b.key = key
end

----------------------------------------
-- The list's
----------------------------------------
-- Whether the drawing is picked for `zone`: then a dim quest's name is a little brighter on it, as on your card (K.FillQuest).
function K.OpenDrawn(zone)
	return ns.OpenStrong(zone) > 0
end

-- Each zone in `rows` (which lie at `tops`), those from `from` on, with its quests showing, from the top: its heading, where its ground
-- starts and how high it is. Under a "Simple" heading it starts at the row's own top, and a folded dungeon with a picture has one.
local function blocksOf(rows, tops, from)
	local out, simple, open = {}, L.zone.simple, nil
	for i = from, #rows do
		local r = rows[i]
		if r.kind == "zone" then
			if simple and open and open.h then
				open.h = tops[i] - open.y -- to the line itself
			end
			open = { r = r, y = simple and tops[i] or tops[i] + L.zone.h + L.zone.over }
			if simple and not r.open and ns.HeadKind(r.zone) and ns.OpenStrong(r.zone) > 0 then
				open.h, out[#out + 1] = L.zone.h, open
			end
		elseif r.kind == "quest" and open then
			if not open.h then
				out[#out + 1] = open
			end
			open.h = tops[i] + K.RowH(r) + O.under - open.y
		end
	end
	if open then
		open.last, open.h = true, open.h and Logic.Snap(open.y + open.h, L.zone.snap) - open.y
	end
	return out
end
K.Bed = { new = new, draw = draw, picture = placePicture, blocks = blocksOf } -- (ListPiece.lua)

local blocks = {} -- (your zone's has its card)
local laid, laidK, first, last
K.Trade(function(o, n) -- ListTwin.lua
	o.beds, o.roll, beds, roll, laid = beds, roll, n.beds or {}, n.roll, nil
	F.openBeds = beds
end)

local function layOut()
	laid, laidK, first, last = K.tops, L.k, nil, nil
	blocks = blocksOf(K.scroll or {}, K.tops or {}, (K.flow and K.mine or 0) + 1)
end

-- A bed for each of the blocks `first` to `last`: the one its zone had, else one not in use.
local function fill(on)
	local free, had = {}, {}
	for _, b in ipairs(beds) do
		had[b.zone] = b
	end
	for i = first, last do
		local z = blocks[i]
		z.bed, had[z.r.zone] = had[z.r.zone], nil
	end
	for _, b in ipairs(beds) do
		if had[b.zone] == b then
			free[#free + 1] = b
		end
	end
	for i = first, last do
		local z = blocks[i]
		local b = z.bed or table.remove(free)
		if not b then
			b = new(on)
			beds[#beds + 1] = b
		end
		b.zone, b.top, z.on = z.r.zone, z.y, b
		draw(b, z.r, L.ls.w, z.h, z.last or false)
		ns.Place(b, on, 0, z.y, nil, nil)
		b:Show()
	end
	for _, b in ipairs(free) do
		b:Hide()
	end
end

-- What lies behind the opened zones in view, with the list `pos` units scrolled (ListPane's placeRows): all on one frame, which
-- alone moves as it scrolls; laid out anew only when the rows were (K.Hold), filled when another zone comes into view.
function K.PlaceBeds(pos)
	if not roll then
		roll = CreateFrame("Frame", nil, F.listArea)
		roll.raise = 0
		roll:SetFrameLevel(F.listArea:GetFrameLevel())
		roll:SetSize(1, 1)
	end
	if laid ~= K.tops or laidK ~= L.k then
		layOut()
	end
	local from, to = 1, #blocks
	while from <= to and blocks[from].y + blocks[from].h <= pos do
		from = from + 1
	end
	while to >= from and blocks[to].y >= pos + L.ls.h - K.heldH do
		to = to - 1
	end
	local y, anew = U(pos - K.heldH), from ~= first or to ~= last
	if anew then
		first, last = from, to
		fill(roll)
	end
	if roll.y ~= y then
		roll.y, anew = y, true
		roll:SetPoint("TOPLEFT", F.listArea, "TOPLEFT", 0, y)
	end
	if anew then
		for i = first, last do
			placePicture(blocks[i].on, y)
		end
	end
end

-- Another darkness, strength or switch (Settings/Textures.lua), or another look of the list, which the ground is told apart from.
function ns.RenderOpenZones()
	laid = nil
	K.RenderDowns() -- HereMap.lua
	if ns.frame and ns.frame:IsShown() and ns.M then
		ns.DrawRows()
	end
end

function ns.RenderListArt()
	ns.RenderPanelArt("list")
	ns.RenderOpenZones()
end

-- Another look's colours: on every one, in view or not.
ns.Paint(function()
	for _, b in ipairs(beds) do
		colour(b)
	end
end)
