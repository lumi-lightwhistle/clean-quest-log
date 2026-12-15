-- Clean Quest Log: the window's sections: the gold seams between the list, the page, the page's button strip and the
-- XP footer; over C1 in the headers' row, their join (a grey groove); the frame plate under its shade (the footer's; the chain pane's
-- and the selection panel's via ns.PlateSection); the strip's dark fill. The boxes are Layout §Sections.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local W8 = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

----------------------------------------
-- Helpers: a black shade fading between two alphas; a seam
----------------------------------------
local function shade(tex, topA, bottomA)
	tex:SetTexture(W8)
	local ok = false
	if CreateColor then
		ok = pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(0, 0, 0, bottomA), CreateColor(0, 0, 0, topA))
	end
	if not ok and tex.SetGradientAlpha then
		pcall(tex.SetGradientAlpha, tex, "VERTICAL", 0, 0, 0, bottomA, 0, 0, 0, topA)
	end
end

-- One gold seam over the box (x0, y0)-(x1, y1) in window units; the GoldSeam profile is turned for a horizontal one.
local function seam(parent, x0, y0, x1, y1, horizontal)
	local t = parent:CreateTexture(nil, "OVERLAY")
	ns.Media(t, "GoldSeam")
	ns.Place(t, ns.frame, x0, y0, x1 - x0, y1 - y0)
	if horizontal then
		t:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	end
	return t
end

-- The frame plate on a section w x h units, cropped at its own scale from its top-left, under a black shade (30 % at
-- the top to 42 % at the foot). Returns the plate and the shade.
function ns.PlateSection(frame, w, h)
	local P = L.plate
	local plate = frame:CreateTexture(nil, "BACKGROUND")
	ns.Media(plate, "SectionPlate")
	plate:SetAllPoints(frame)
	plate:SetTexCoord(L.PlateCoords(w, h))
	local dark = frame:CreateTexture(nil, "BORDER")
	dark:SetAllPoints(frame)
	shade(dark, P.shadeTop, P.shadeBottom)
	return plate, dark
end

----------------------------------------
-- The headers' join over C1: the header's fill and foot line, a grey groove down it (Layout mm.join)
----------------------------------------
-- One upright line of the groove in colour c: full down the middle, fading to nothing at each end.
local function grooveLine(j, c)
	local parts = {}
	for i = 1, 3 do
		local t = j:CreateTexture(nil, "ARTWORK")
		t:SetTexture(W8)
		local top, bottom = i == 1 and 0 or c[4], i == 3 and 0 or c[4]
		local ok = CreateColor and pcall(t.SetGradient, t, "VERTICAL", CreateColor(c[1], c[2], c[3], bottom),
			CreateColor(c[1], c[2], c[3], top))
		if not ok then
			pcall(t.SetGradientAlpha, t, "VERTICAL", c[1], c[2], c[3], bottom, c[1], c[2], c[3], top)
		end
		parts[i] = t
	end
	return parts
end

local function buildJoin(parent)
	local j = CreateFrame("Frame", nil, parent)
	j.fill = j:CreateTexture(nil, "BACKGROUND")
	j.fill:SetTexture(W8)
	ns.SetGradient(j.fill, C.headTop, C.headBottom)
	j.line = j:CreateTexture(nil, "BORDER")
	ns.Media(j.line, "CapLine")
	j.groove, j.lip = grooveLine(j, C.headGroove), grooveLine(j, C.headLip)
	return j
end

-- A line's three parts from x in, w wide, down the fill (h), its ends `gf` of h.
local function placeLine(j, parts, x, w, h, gf)
	local e, y = h * gf, 0
	for i, t in ipairs(parts) do
		local th = i == 2 and h - 2 * e or e
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", j, "TOPLEFT", U(x), -U(y))
		t:SetSize(U(w), U(th))
		y = y + th
	end
end

-- Placed again only when C1 or the headers' row moved (the grip's drag and the drawer's glide re-place the seams).
local function placeJoin(j)
	local S, H, J = L.sec, L.head, L.mm.join
	local w = S.seam
	local key = S.c1 .. "|" .. H.y .. "|" .. H.cap
	if j.key == key then
		return
	end
	j.key = key
	ns.Place(j, ns.frame, S.c1 - w / 2, H.y, w, H.cap + H.line)
	ns.Place(j.fill, j, 0, 0, w, H.cap)
	ns.Place(j.line, j, 0, H.cap, w, H.line)
	local x = (w - J.gw - J.lip) / 2
	placeLine(j, j.groove, x, J.gw, H.cap, J.gf)
	placeLine(j, j.lip, x + J.gw, J.lip, H.cap, J.gf)
end

----------------------------------------
-- Building (after the panes, before the bar and the buttons)
----------------------------------------
function ns.BuildSections()
	local f = ns.frame
	local S = L.sec
	local w = S.seam

	-- The footer: the frame plate under the shade.
	local foot = CreateFrame("Frame", nil, f)
	F.footer = foot
	ns.PlaceBox(foot, f, L.foot)
	foot:EnableMouse(true)
	F.footerPlate, F.footerShade = ns.PlateSection(foot, L.foot.w, L.foot.h)

	-- The page's button strip: #1c150e to #0f0b08, a black shade over its top 40 %.
	local B = L.strip
	local strip = CreateFrame("Frame", nil, f)
	F.pageStrip = strip
	ns.PlaceBox(strip, f, B)
	strip:EnableMouse(true)
	local fill = strip:CreateTexture(nil, "BACKGROUND")
	fill:SetTexture(W8)
	fill:SetAllPoints(strip)
	ns.SetGradient(fill, C.stripTop, C.stripBottom)
	local top = strip:CreateTexture(nil, "BORDER")
	top:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, 0)
	top:SetHeight(U(B.h * B.shadeH))
	shade(top, B.shade, 0)

	-- The seams, on their own frame above the panes (ns.ApplyLevels): C1 (under the headers' row, its join over it),
	-- the footer's top, the strip's top.
	local seams = CreateFrame("Frame", nil, f)
	F.seams = seams
	seams:SetAllPoints(f)
	seams:EnableMouse(false)
	F.seamParts = {
		seam(seams, S.c1 - w / 2, S.top, S.c1 + w / 2, S.bot),
		seam(seams, S.xl, S.bot, S.xr, S.foot, true),
		seam(seams, B.x, B.y - w, B.x + B.w, B.y, true),
	}
	F.headJoin = buildJoin(seams)
	ns.PlaceSeams()
end

function ns.PlaceSeams()
	local S = L.sec
	local parts = F.seamParts
	if not parts then
		return
	end
	local w, B, H = S.seam, L.strip, L.head
	local top = H.y + H.cap + H.line
	ns.Place(parts[1], ns.frame, S.c1 - w / 2, top, w, S.bot - top)
	placeJoin(F.headJoin)
	ns.Place(parts[3], ns.frame, B.x, B.y - w, B.w, w)
	-- The footer's seam spans the bar (sec.xl to c2) and runs `tuck` under the window's border each side, which
	-- draws over it (ns.ApplyLevels)
	local k = L.xpf.tuck
	ns.Place(parts[2], ns.frame, S.xl - k, S.bot, S.c2 - S.xl + 2 * k, math.max(S.foot - S.bot, S.seam))
	parts[2]:SetShown(ns.XPShow())
end
