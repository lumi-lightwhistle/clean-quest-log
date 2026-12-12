-- Clean Quest Log: the window's sections (the picked panes design "P · C0 on frame plate", 11 Dec 2026,
-- ..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md sections 1-2): the gold seams between the list, the page,
-- the page's button strip and the XP footer, and C2 (between the page and the chain pane, while the window is wide:
-- build 2); the frame plate under its shade (the footer's, and through ns.PlateSection the chain pane's and the
-- tray's); the strip's dark fill. The boxes are Layout §Sections; the panes themselves are UI/List and UI/Page, the
-- bar UI/Footer, the chain pane and the tray UI/Drawer.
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

-- The frame plate on a section w x h units: the texture cropped at its own scale from its top-left (BUILD-BRIEF
-- section 2), under the black shade 30 % at the top to 42 % at the foot. Returns the plate and the shade.
function ns.PlateSection(frame, w, h)
	local P = L.plate
	local plate = frame:CreateTexture(nil, "BACKGROUND")
	ns.Media(plate, "SectionPlate")
	plate:SetAllPoints(frame)
	plate:SetTexCoord(0, w / P.w, 0, h / P.h)
	local dark = frame:CreateTexture(nil, "BORDER")
	dark:SetAllPoints(frame)
	shade(dark, P.shadeTop, P.shadeBottom)
	return plate, dark
end

------------------------------------------------------------------------------------------------------------------------
-- Building (after the panes, before the bar and the buttons, which sit on the footer and the strip)
------------------------------------------------------------------------------------------------------------------------
function ns.BuildSections()
	local f = ns.frame
	local S = L.sec
	local w = S.seam

	-- The footer: the frame plate cropped at its own scale from its top-left, under the shade.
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

	-- The seams, on their own frame above the panes (ns.ApplyLevels): C1 down the panes, the footer's top across the
	-- window, the strip's top across the page, and C2 from the panes' top to the lip (wide only; ns.PlaceSeams).
	local seams = CreateFrame("Frame", nil, f)
	F.seams = seams
	seams:SetAllPoints(f)
	seams:EnableMouse(false)
	F.seamParts = {
		seam(seams, S.c1 - w / 2, S.top, S.c1 + w / 2, S.bot),
		seam(seams, S.xl, S.bot, S.xr, S.foot, true),
		seam(seams, B.x, B.y - w, B.x + B.w, B.y, true),
		seam(seams, S.c2 - w / 2, S.top, S.c2 + w / 2, S.b0),
	}
	ns.PlaceSeams()
end

-- The window's width decides two seams (build 2): the footer's runs to the right edge, past the tray when wide; C2
-- shows only while the window is wide.
function ns.PlaceSeams()
	local S = L.sec
	local parts = F.seamParts
	if not parts then
		return
	end
	local xr = S.xr + (ns.IsWide() and L.wide.dx or 0)
	ns.Place(parts[2], ns.frame, S.xl, S.bot, xr - S.xl, S.foot - S.bot)
	parts[4]:SetShown(ns.IsWide())
end
