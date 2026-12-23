-- Clean Quest Log: the settings window's look tiles (Options > Colours; the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md): the ten looks and "My mix", each a small picture of the window made of plain blocks in the
-- look's own colours. A click wears it (Settings/Looks.lua). An empty My mix is a dashed box with a "+". A row kind of
-- its own (K.BUILD.looks), drawn with OptionsKit's helpers. The tiles themselves (K.Tile, K.DressTile, K.TileGrid) are
-- the texture tiles' too (OptionsTexture.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt
local Logic = ns.Logic
local WHITE = C.white

local function hex(h)
	return Logic.HexRGB(h)
end

----------------------------------------
-- The picture: 172 x 104 of its own parts, scaled to the tile
----------------------------------------
local PIC = { w = 172, h = 104 }

-- What a quest's name shows for each "names" choice: an even one, a hard one, an easy one.
local soft = Logic.SOFT_TONES
local NAMES = { game = { hex("ffd100"), hex("ff8040"), hex("4cbc4c") }, soft = { soft.normal, soft.hard, soft.easy },
	level = { Logic.NAME_CREAM, soft.hard, soft.easy }, gold = { nil, soft.hard, soft.easy } }

-- The picks' three name colours (the picked gold where they say so); the Colours page's swatches show them too.
function K.NameTones(o, J)
	local n = NAMES[o.names]
	return n[1] or J.gold, n[2], n[3]
end

K.PAGE_INK = hex("140b03") -- the page's own headings
local INK, SAND = hex("4a3014"), hex("d9a55c")

-- The blocks, back to front: x, y, w, h, the colour (a job of Logic.LookJobs, or a fixed one), its alpha.
local BLOCKS = {
	{ 0, 0, 172, 104, "line" }, { 3, 3, 166, 98, "panel" }, { 66, 8, 40, 5, "gold" }, { 152, 5, 13, 11, "btn" },
	{ 156, 8.5, 5, 4, "gold" }, { 3, 18.5, 166, 1.8, "line" },
	-- the map: land, and a paler road over it
	{ 3, 20, 34, 81, hex("6d3f1e") }, { 3, 42, 8.5, 31.5, hex("a7825a") }, { 11.5, 40, 8.5, 29.7, hex("a7825a") },
	{ 20, 40.3, 8.5, 28.7, hex("a7825a") }, { 28.5, 44, 8.5, 26.6, hex("a7825a") },
	-- the chain: three names, your step lit, a done step
	{ 37, 20, 67, 81, "side" }, { 36, 20, 1.8, 81, "line" }, { 43, 27, 38, 5, "name1" }, { 43, 37, 46, 5, "ready" },
	{ 43, 47, 34, 5, "name2" }, { 39.5, 56, 62, 15, "gold", 0.26 }, { 42.5, 60.5, 6, 6, "gold" },
	{ 52, 61, 41, 5, hex("f3ead6") }, { 43, 77, 43, 5, "done" }, { 43, 87, 30, 5, hex("a99d84") },
	-- the page, its foot's buttons
	{ 104, 20, 65, 69, SAND }, { 103, 20, 1.8, 81, "line" }, { 111, 27, 39, 5, "heads" }, { 111, 39, 50, 4, INK },
	{ 111, 47, 30, 4, "link" }, { 111, 57, 48, 4, INK }, { 111, 65, 42, 4, INK }, { 105, 89, 31, 12, "btn" },
	{ 137, 89, 32, 12, "btn" }, { 112, 93, 17, 4, "gold" }, { 144, 93, 17, 4, "gold" },
}

local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK" }

local function jobs(o)
	local J = Logic.LookJobs(o)
	local pL, pC, pH = Logic.ToLCH(J.panel)
	J.side = Logic.FromLCH(pL * 1.18, pC * 1.25, pH) -- the lists, a step lighter than the frame's inside
	J.name1, J.name2 = K.NameTones(o, J)
	J.heads = J.heads or K.PAGE_INK
	return J
end

-- A picture w units wide on its own frame; pic:Paint(picks) colours it.
local function picture(parent, w)
	local k = w / PIC.w
	local pic = CreateFrame("Frame", nil, parent)
	pic:SetSize(U(w), U(PIC.h * k))
	local parts = {}
	for i, b in ipairs(BLOCKS) do -- each on a level of its own: the game draws those of one level in any order
		local t = pic:CreateTexture(nil, LAYERS[math.floor((i - 1) / 16) + 1], nil, (i - 1) % 16 - 8)
		t:SetPoint("TOPLEFT", U(b[1] * k), -U(b[2] * k))
		t:SetSize(U(b[3] * k), U(b[4] * k))
		parts[i] = t
	end
	function pic:Paint(o)
		local J = jobs(o)
		for i, b in ipairs(BLOCKS) do
			local c = J[b[5]] or b[5]
			parts[i]:SetColorTexture(c[1], c[2], c[3], b[6] or 1)
		end
	end
	return pic
end

----------------------------------------
-- A tile: the picture over its name
----------------------------------------
-- A frame's dashed outline (Media/PathDash, 3 on and 2 off in 5 units), the four sides.
local function dashes(frame, w, h, a)
	local D = O.look.dash
	for i = 1, 4 do
		local flat = i < 3
		local n = (flat and w or h) / D
		local t = frame:CreateTexture(nil, "BORDER")
		t:SetTexture(ns.MEDIA .. "PathDash", "REPEAT", "REPEAT")
		t:SetVertexColor(1, 1, 1, a)
		t:SetSize(U(flat and w or 1), U(flat and 1 or h))
		t:SetPoint(i == 1 and "TOPLEFT" or i == 2 and "BOTTOMLEFT" or i == 3 and "TOPLEFT" or "TOPRIGHT")
		if flat then
			t:SetTexCoord(0, 0, 1, 0, 0, n, 1, n) -- turned: the dashes run along it
		else
			t:SetTexCoord(0, 1, 0, n)
		end
		frame.dash[i] = t
	end
end

local TIPS = { copper = { "Copper", "Today's colours" }, mix = { "My mix", "Change any part below and it is kept here" } }

-- The tooltip over a tile or a swatch: its name, then a line or two in grey.
function K.ColourTip(owner, title, ...)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title, 1, 1, 1, 1, true)
	for i = 1, select("#", ...) do
		local line = select(i, ...)
		if line then
			GameTooltip:AddLine(line, OC.tip[1], OC.tip[2], OC.tip[3], true)
		end
	end
	GameTooltip:Show()
end

-- A tile's button, w x h, without its picture (`pad` in from its top left).
function K.Tile(parent, key, name, w, h)
	local b = CreateFrame("Button", nil, parent)
	b.key = key
	b:SetSize(U(w), U(h))
	b.fill = K.Solid(b, "BACKGROUND", WHITE, 1)
	b.fill:SetAllPoints()
	b.edges = K.Outline(b, WHITE, A.lookEdge)
	b.name = K.Text(b, O.font.look, A.lookName)
	b.name:SetPoint("CENTER", b, "BOTTOM", 0, U(O.look.name / 2 + 0.5))
	b.name:SetText(name)
	return b
end

-- As it stands: the one worn (on), under the pointer (hot), or an empty box (none).
function K.DressTile(b, on, hot, none)
	local c = (on or hot) and OC.accent or WHITE
	K.Recolor(b.edges, c, none and 0 or on and 1 or hot and A.lookHot or A.lookEdge)
	for i, e in ipairs(b.edges) do -- the worn one's edge is thicker
		if i < 3 then
			e:SetHeight(U(on and O.look.on or 1))
		else
			e:SetWidth(U(on and O.look.on or 1))
		end
	end
	local f = on and OC.accent or { 0, 0, 0 }
	b.fill:SetColorTexture(f[1], f[2], f[3], none and 0 or on and A.lookOn or A.look)
	local n = on and OC.accent or WHITE
	b.name:SetTextColor(n[1], n[2], n[3], on and 1 or none and OC.label or hot and OC.text or A.lookName)
end

-- A page's grid of tiles, one for each key: make(grid, key, w, h) builds one, look(b) dresses it, click(key) is its
-- click and tip(b) shows its tooltip, if it has one. size: { cols, h } how many a row and how high their pictures (else the
-- looks').
function K.TileGrid(page, keys, make, look, click, tip, size)
	local S = O.look
	local cols = size and size.cols or S.cols
	local w = (K.pageW - (cols - 1) * S.gapX) / cols
	local h = S.pad + (size and size.h or (w - 2 * S.pad) * PIC.h / PIC.w) + S.name
	local grid = CreateFrame("Frame", nil, page)
	grid:SetPoint("TOPLEFT", 0, -U(page.y))
	grid.tiles = {}
	for i, key in ipairs(keys) do
		local b = make(grid, key, w, h)
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		b:SetPoint("TOPLEFT", U(col * (w + S.gapX)), -U(row * (h + S.gapY)))
		b:SetScript("OnClick", function(self)
			click(self.key)
		end)
		b:SetScript("OnEnter", function(self)
			self.hot = true
			look(self)
			tip(self)
		end)
		b:SetScript("OnLeave", function(self)
			self.hot = nil
			look(self)
			GameTooltip_Hide()
		end)
		grid.tiles[i] = b
	end
	local rows = math.ceil(#keys / cols)
	local H = rows * h + (rows - 1) * S.gapY
	grid:SetSize(U(K.pageW), U(H))
	page.y = page.y + H
	page.list = nil
	function grid:Refresh()
		for _, b in ipairs(self.tiles) do
			look(b)
		end
	end
	return grid
end

----------------------------------------
-- The looks' tiles
----------------------------------------
local function tile(parent, key, w, h)
	local S = O.look
	local b = K.Tile(parent, key, Logic.LookName(key), w, h)
	b.pic = picture(b, w - 2 * S.pad)
	b.pic:SetPoint("TOPLEFT", U(S.pad), -U(S.pad))
	if key == "mix" then
		b.plus = K.Text(b, S.plus, A.lookPlus)
		b.plus:SetPoint("CENTER", b.pic)
		b.plus:SetText("+")
		b.dash = {}
		dashes(b, w, h, A.lookNone)
	else
		b.pic:Paint(Logic.LookPicks(key))
	end
	return b
end

-- One tile as it stands: worn, under the pointer, or the empty mix.
local function look(b)
	local none = b.key == "mix" and not ns.LookMix()
	K.DressTile(b, b.key == ns.Look(), b.hot and not none, none)
	if b.plus then
		b.plus:SetShown(none)
		for _, t in ipairs(b.dash) do
			t:SetShown(none)
		end
		local mix = ns.LookMix()
		b.pic:SetShown(mix ~= nil)
		if mix and b.drawn ~= mix then -- a mix's table is new at every change (Settings/Looks.lua)
			b.drawn = mix
			b.pic:Paint(mix)
		end
	end
end

-- The grid: every look, then My mix.
local function looks(page)
	local keys = {}
	for i, l in ipairs(Logic.LOOKS) do
		keys[i] = l[1]
	end
	keys[#keys + 1] = "mix"
	return K.TileGrid(page, keys, tile, look, function(key)
		if key == "mix" and not ns.LookMix() then
			return
		end
		K.CloseColourPicker()
		ns.SetLook(key)
		K.Refresh()
	end, function(b)
		local tip = TIPS[b.key]
		if tip and not (b.key == "mix" and ns.LookMix()) then
			K.ColourTip(b, tip[1], tip[2])
		end
	end)
end

K.BUILD.looks = looks
