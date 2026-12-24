-- Clean Quest Log: the stone on the window's two bars (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md): the
-- title bar's, laid inside the metal round it, and the path row's, one stone running on under the path, the search and the
-- tabs, over each header's own fill. The help window's sandstone in the look's colours, the title bar's darker (the user's
-- own pick, everyone's since round 66: docs/decisions/settings.md). Sizes: L.tex.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local U = ns.U

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- A stone and the shade inside its edge
----------------------------------------
-- t shows a bar's stone over w x h, x from its left; `lit`: how bright.
local function stone(t, part, x, w, h, lit)
	local T = L.tex.tile
	local tile, at = T.sand, T.at[part]
	local u, v = (at[1] + x) / T.size, at[2] / T.size
	t:SetTexture(ns.MEDIA .. tile.file, "REPEAT", "REPEAT")
	t:SetTexCoord(u, u + w / T.size, v, v + h / T.size)
	local c = Logic.TileTint(tile, ns.SurfaceArt.Tones(), lit)
	t:SetVertexColor(c[1], c[2], c[3], 1)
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
-- `f`: the window, or a picture of it (the settings' theme tiles).
local function drawPiece(t, x, w, f)
	local S = L.tex.title
	ns.Place(t, f or ns.frame, x, S.y, w, S.h)
	stone(t.stone, "title", x - S.cap, w, S.h, 1 - Logic.TexDark(ns.Tex("title", "dark")))
	shade(t.top, S.top.a)
	shade(t.foot, S.foot.a, true)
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

-- The same on `on`, from x to the window's end, in a picture `f` of the window (UI/Options/ThemeCorner.lua).
function ns.TitlePicture(on, f, x)
	local t = newPiece(on)
	ns.Paint(function()
		drawPiece(t, x, L.win.w - x - L.tex.title.right, f)
	end)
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
local function drawBar(b)
	if b.w then
		stone(b.stone, "path", b.x - L.sec.xl, b.w, b.h, 1)
		shade(b.top, L.tex.path.top.a)
	end
end

-- The stone over header h's fill.
function ns.BarArt(h)
	local b = { on = h }
	h.art = b
	for i, key in ipairs({ "stone", "top" }) do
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
	drawBar(b)
end
