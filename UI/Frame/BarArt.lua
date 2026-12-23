-- Clean Quest Log: the stone on the window's two bars (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md;
-- Settings > Textures): the title bar's, laid inside the metal round it, and the path row's, one stone running on under the
-- path, the search and the tabs, over each header's own fill. The Collections window's stone or the help window's
-- sandstone, in the look's colours, darkened as picked; Plain (the title bar's): the metal as it is. Sizes: L.tex.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local U = ns.U

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- A stone and the shade inside its edge
----------------------------------------
-- t shows a bar's stone over w x h, x from its left; `lit`: how bright; look: that one, whatever is picked. Nothing for a
-- plain one.
local function stone(t, part, x, w, h, lit, look)
	local T = L.tex.tile
	local tile = T[look or ns.Tex(part, "look")]
	t:SetShown(tile ~= nil)
	if not tile then
		return false
	end
	local at = T.at[part]
	local u, v = (at[1] + x) / T.size, at[2] / T.size
	t:SetTexture(ns.MEDIA .. tile.file, "REPEAT", "REPEAT")
	t:SetTexCoord(u, u + w / T.size, v, v + h / T.size)
	local c = Logic.TileTint(tile, ns.SurfaceArt.Tones(), lit)
	local strong = ns.Tex(part, "strong") / 100
	t:SetVertexColor(c[1], c[2], c[3], strong)
	return true
end

-- A soft black shade from a at an edge to nothing.
local function shade(t, a, up)
	t:SetTexture(WHITE)
	ns.Gradient(t, "VERTICAL", 0, 0, 0, up and a or 0, 0, 0, 0, up and 0 or a)
end

----------------------------------------
-- The title bar
----------------------------------------
-- In two pieces, one stone running on: over the metal's own strip (ns.ApplyLevels), under the title and the buttons; and its
-- start, over the bit of bar that is part of the ring's own picture (it hid the stone there; the user, 23 Dec 2026).
local function drawPiece(t, x, w)
	local S = L.tex.title
	ns.Place(t, ns.frame, x, S.y, w, S.h)
	local on = stone(t.stone, "title", x - S.cap, w, S.h, 1 - Logic.TexDark(ns.Tex("title", "dark")))
	t:SetShown(on)
	if on then
		local k = ns.Tex("title", "strong") / 100
		shade(t.top, S.top.a * k)
		shade(t.foot, S.foot.a * k, true)
	end
end

local function drawTitle()
	local S = L.tex.title
	if F.titleArt then
		drawPiece(F.titleArt, S.x, L.win.w - S.x - S.right)
	end
	if F.titleCap then
		drawPiece(F.titleCap, S.cap, S.x - S.cap)
	end
end
ns.PlaceTitleArt = drawTitle

local function newPiece(on)
	local S = L.tex.title
	local t = CreateFrame("Frame", nil, on)
	t:EnableMouse(false)
	t.stone = t:CreateTexture(nil, "BACKGROUND")
	t.stone:SetAllPoints(t)
	t.top, t.foot = t:CreateTexture(nil, "BORDER"), t:CreateTexture(nil, "BORDER")
	t.top:SetPoint("TOPLEFT", t, "TOPLEFT", 0, 0)
	t.top:SetPoint("TOPRIGHT", t, "TOPRIGHT", 0, 0)
	t.top:SetHeight(U(S.top.h))
	t.foot:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 0, 0)
	t.foot:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 0, 0)
	t.foot:SetHeight(U(S.foot.h))
	return t
end

function ns.BuildTitleArt(f)
	F.titleArt = newPiece(f)
	ns.Paint(drawTitle)
end

-- Its start, on the ring's own frame `metal` (ns.BuildRing), cut along the ring so that it lies under it.
function ns.BuildTitleCap(metal)
	local t, R = newPiece(metal), L.tex.title.ring
	F.titleCap = t
	local mask = t:CreateMaskTexture()
	t.mask = mask
	mask:SetTexture(ns.MEDIA .. "TitleRing", "CLAMP", "CLAMP")
	ns.Place(mask, ns.frame, R[1], R[2], R[3], R[4])
	for _, piece in ipairs({ t.stone, t.top, t.foot }) do
		piece:AddMaskTexture(mask)
	end
	drawTitle()
end

----------------------------------------
-- The path row's pieces: the headers (ns.Header) and their join (Sections.lua)
----------------------------------------
local bars = {}

local function drawBar(b)
	if not b.w then
		return
	end
	local dark = Logic.TexDark(ns.Tex("path", "dark"))
	if stone(b.stone, "path", b.x - L.sec.xl, b.w, b.h, 1) then
		shade(b.top, L.tex.path.top.a * ns.Tex("path", "strong") / 100)
	end
	b.dark:SetColorTexture(0, 0, 0, dark) -- the bar's own fill too
end

-- The stone over header h's fill.
function ns.BarArt(h)
	local b = { on = h }
	bars[#bars + 1] = b
	h.art = b
	for i, key in ipairs({ "stone", "top", "dark" }) do
		b[key] = h:CreateTexture(nil, "BACKGROUND", nil, i)
	end
	ns.Paint(function()
		drawBar(b)
	end)
end

-- Header h's fill lies x in the window, w wide and `cap` high.
function ns.PlaceBarArt(h, x, w, cap)
	local b = h.art
	b.x, b.w, b.h = x, w, cap
	ns.Place(b.stone, h, 0, 0, w, cap)
	ns.Place(b.top, h, 0, 0, w, L.tex.path.top.h)
	ns.Place(b.dark, h, 0, 0, w, cap)
	drawBar(b)
end

-- A settings picture of a bar on frame `on`: art:Draw(w, h) draws it as picked, or in `look` (UI/Options/OptionsTexture.lua).
function ns.BarPicture(on, part, look)
	local art = {}
	for i, key in ipairs({ "stone", "top", "dark" }) do
		art[key] = on:CreateTexture(nil, "BACKGROUND", nil, i)
	end
	function art:Draw(w, h)
		local dark, title = Logic.TexDark(ns.Tex(part, "dark")), part == "title"
		self.w, self.h = w, h
		ns.Place(self.stone, on, 0, 0, w, h)
		ns.Place(self.top, on, 0, 0, w, L.tex.path.top.h)
		ns.Place(self.dark, on, 0, 0, w, h)
		local there = stone(self.stone, part, 0, w, h, title and 1 - dark or 1, look)
		self.top:SetShown(there)
		if there then
			shade(self.top, L.tex[part].top.a * ns.Tex(part, "strong") / 100)
		end
		self.dark:SetColorTexture(0, 0, 0, title and 0 or dark)
	end
	ns.Paint(function()
		if art.w then
			art:Draw(art.w, art.h)
		end
	end)
	return art
end

-- The title bar's own metal in the worn look, r, g, b, for those pictures: under its gild, tinted with it (FrameArt.lua).
local GILDED = 1.34 -- how much brighter the gild makes it (Core/LookColors.lua's metal)
function ns.TitleMetal()
	local c, m = ns.C.titleMetal, ns.C.art.metal
	if not m then
		return c[1], c[2], c[3]
	end
	local g, tint, gild = Logic.Grey(c) / GILDED, m[1], m[2]
	return g * (tint[1] + gild[1]), g * (tint[2] + gild[2]), g * (tint[3] + gild[3])
end

-- Another stone, strength or darkness picked (Settings/Textures.lua).
function ns.RenderBars()
	drawTitle()
	for _, b in ipairs(bars) do
		drawBar(b)
	end
end
