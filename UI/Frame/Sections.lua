-- Clean Quest Log: the window's sections (the picked panes design "P · C0 on frame plate", 11 Dec 2026,
-- ..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md sections 1-2): the gold seams between the list, the page,
-- the page's button strip and the XP footer; the footer's frame plate under its shade; the strip's dark fill.
-- The boxes are Layout §Sections; the panes themselves are UI/List and UI/Page, the bar UI/Footer.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local W8 = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Helpers: a black shade fading from one alpha at the top to another at the foot; a seam
------------------------------------------------------------------------------------------------------------------------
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

-- One gold seam over the box (x0, y0)-(x1, y1) in window units: the GoldSeam profile runs across a vertical seam's
-- width, and is turned to run down a horizontal one's height.
local function seam(parent, x0, y0, x1, y1, horizontal)
	local t = parent:CreateTexture(nil, "OVERLAY")
	ns.Media(t, "GoldSeam")
	ns.Place(t, ns.frame, x0, y0, x1 - x0, y1 - y0)
	if horizontal then
		t:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	end
	return t
end

------------------------------------------------------------------------------------------------------------------------
-- Building (after the panes, before the bar and the buttons, which sit on the footer and the strip)
------------------------------------------------------------------------------------------------------------------------
function ns.BuildSections()
	local f = ns.frame
	local S, P = L.sec, L.plate
	local w = S.seam

	-- The footer: the frame plate cropped at its own scale from its top-left, under the shade.
	local foot = CreateFrame("Frame", nil, f)
	F.footer = foot
	ns.PlaceBox(foot, f, L.foot)
	foot:EnableMouse(true)
	local plate = foot:CreateTexture(nil, "BACKGROUND")
	F.footerPlate = plate
	ns.Media(plate, "SectionPlate")
	plate:SetAllPoints(foot)
	plate:SetTexCoord(0, L.foot.w / P.w, 0, L.foot.h / P.h)
	local dark = foot:CreateTexture(nil, "BORDER")
	F.footerShade = dark
	dark:SetAllPoints(foot)
	shade(dark, P.shadeTop, P.shadeBottom)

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

	-- The seams, on their own frame above the panes (ns.ApplyLevels): C1 down the panes, the footer's top across the
	-- window, the strip's top across the page.
	local seams = CreateFrame("Frame", nil, f)
	F.seams = seams
	seams:SetAllPoints(f)
	seams:EnableMouse(false)
	F.seamParts = {
		seam(seams, S.c1 - w / 2, S.top, S.c1 + w / 2, S.bot),
		seam(seams, S.xl, S.bot, S.xr, S.foot, true),
		seam(seams, B.x, B.y - w, B.x + B.w, B.y, true),
	}
end
