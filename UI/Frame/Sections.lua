-- Clean Quest Log: the window's sections: the gold seams between the list, the page, the page's button strip and the
-- XP footer; the frame plate under its shade (the footer's; the chain pane's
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

	-- The seams, on their own frame above the panes (ns.ApplyLevels): C1, the footer's top, the strip's top.
	local seams = CreateFrame("Frame", nil, f)
	F.seams = seams
	seams:SetAllPoints(f)
	seams:EnableMouse(false)
	F.seamParts = {
		seam(seams, S.c1 - w / 2, S.top, S.c1 + w / 2, S.bot),
		seam(seams, S.xl, S.bot, S.xr, S.foot, true),
		seam(seams, B.x, B.y - w, B.x + B.w, B.y, true),
	}
	ns.PlaceSeams()
end

function ns.PlaceSeams()
	local S = L.sec
	local parts = F.seamParts
	if not parts then
		return
	end
	local w, B = S.seam, L.strip
	ns.Place(parts[1], ns.frame, S.c1 - w / 2, S.top, w, S.bot - S.top)
	ns.Place(parts[3], ns.frame, B.x, B.y - w, B.w, w)
	ns.Place(parts[2], ns.frame, S.xl, S.bot, S.xr - S.xl, S.foot - S.bot)
end
