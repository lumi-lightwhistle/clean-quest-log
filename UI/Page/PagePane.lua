-- Clean Quest Log: the parchment page's pane: backgrounds, edge burn, corner guards, trim rings, the scroll area, text
-- specs (ns.PageText), block strings and the page ideas. Creates ns.PageKit, the helpers the UI/Page files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

-- The page's text in the type scale (Core/Layout.lua L.type): title, heads, reading (text, goals), body (second lines).
local TY = L.type
local P = {
	title = { size = TY.title, lh = TY.adv.title }, body = { size = TY.reading, lh = TY.adv.reading },
	chip = { size = TY.body, lh = TY.adv.body }, goal = { size = TY.reading, lh = TY.adv.reading },
	small = { size = TY.body, lh = TY.adv.body }, head = { size = TY.heading, lh = TY.adv.heading },
	chipGap = { x = 14, y = 3, icon = 4 }, cell = { w = 148.3, h = 38.9, gx = 6, gy = 5 },
	plate = { icon = 39.4, pad = 4, font = TY.body },
}
ns.PageText = P

local U = ns.U

local K = {}
ns.PageKit = K
K.MAP_ICON = "Interface\\AddOns\\Questie\\Icons\\map_scroll.png"

----------------------------------------
-- Building
----------------------------------------
local function para(parent, spec, color, family)
	local fs = ns.Text(parent, spec.size, color, family, "OVERLAY", false)
	fs:SetWordWrap(true)
	fs:SetJustifyV("TOP")
	fs:SetSpacing(U(spec.lh - spec.size))
	return fs
end
K.Para = para

-- Height of a wrapped block in CSS line boxes: the font string sits half a leading down.
local function placePara(fs, spec, x, top, w, text)
	fs:SetWidth(U(w))
	fs:SetText(text)
	local lines = (fs.GetNumLines and fs:GetNumLines()) or 1
	if not lines or lines < 1 then
		lines = 1
	end
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", F.pageContent, "TOPLEFT", U(x), -U(top + (spec.lh - spec.size) / 2))
	fs:Show()
	return lines * spec.lh
end
K.PlacePara = placePara

-- The page's pools (lists in F.pageBlocks), in the order a render hides their unused members: K.MAKE[name](content)
-- makes a member on demand; a render counts its use in ctx.used, so it makes no closures.
local POOLS = { "chips", "goals", "heads", "paras", "labels", "cells", "plates", "headRules" }
K.MAKE = {}

function K.Next(ctx, name)
	local list = ctx.B[name]
	local i = (ctx.used[name] or 0) + 1
	ctx.used[name] = i
	if not list[i] then
		list[i] = K.MAKE[name](ctx.content)
	end
	return list[i]
end

function K.EndPools(ctx)
	for _, name in ipairs(POOLS) do
		local list = ctx.B[name]
		for n = (ctx.used[name] or 0) + 1, #list do
			list[n]:Hide()
		end
	end
end

-- Corner guards: one texture flipped for the other corners, 20 x 20 one unit outside.
local function buildCorners(pane)
	F.corners = {}
	local s, o = L.corner.size, L.corner.out
	local specs = {
		{ "TOPLEFT", -o, o, 0, 1, 0, 1 },
		{ "TOPRIGHT", o, o, 1, 0, 0, 1 },
		{ "BOTTOMLEFT", -o, -o, 0, 1, 1, 0 },
		{ "BOTTOMRIGHT", o, -o, 1, 0, 1, 0 },
	}
	for _, c in ipairs(specs) do
		local t = pane:CreateTexture(nil, "OVERLAY", nil, 7)
		ns.Media(t, "CornerGuard")
		t:SetSize(U(s), U(s))
		t:SetPoint(c[1], pane, c[1], U(c[2]), U(c[3]))
		t:SetTexCoord(c[4], c[5], c[6], c[7])
		F.corners[#F.corners + 1] = t
	end
end

-- The pane: parchment, edge burn, inner line, trim rings and corner guards.
local function buildPane(f)
	local pane = CreateFrame("Frame", nil, f)
	F.page = pane
	ns.PlaceBox(pane, f, L.page)
	pane:EnableMouse(true)
	local art = pane:CreateTexture(nil, "BACKGROUND", nil, -6)
	F.pageArt = art
	art:SetAllPoints(pane)
	if not ns.Atlas(art, "QuestDetailsBackgrounds") then
		art:SetColorTexture(C.parchment[1], C.parchment[2], C.parchment[3], 1)
	end
	local burn = pane:CreateTexture(nil, "BACKGROUND", nil, -5)
	F.pageBurn = burn
	ns.Media(burn, "PageBurn")
	burn:SetBlendMode("MOD")
	burn:SetAllPoints(pane)
	F.pageLine = ns.InnerLine(pane, 0, 0, 0, 0.6, "OVERLAY", 6)
	F.pageTrim = ns.TrimRings(pane, "right") -- none over the frame's right border (or C2's seam)
	buildCorners(pane)
	return pane
end

-- The scroll area: inset 0 / 2 / 8 / 0, clipping a content frame moved by the scroll offset; the fade-in.
local function buildArea(f, pane)
	local area = CreateFrame("Frame", nil, pane)
	F.pageArea = area
	ns.Place(area, f, L.ps.x, L.ps.y, L.ps.w, L.ps.h)
	area:SetClipsChildren(true)
	local content = CreateFrame("Frame", nil, area)
	F.pageContent = content
	content:SetWidth(U(L.ps.w))
	content:SetHeight(U(L.ps.h))
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	F.pageFade = content:CreateAnimationGroup()
	local fade = F.pageFade:CreateAnimation("Alpha")
	fade:SetFromAlpha(0.35)
	fade:SetToAlpha(1)
	fade:SetDuration(0.24)
	fade:SetSmoothing("OUT")
	return area, content
end

-- The slim scroll's track and thumb (dragged through ns.ThumbDrag) and the wheel's glide (L.ps.wheel a notch).
local function buildScroll(pane, area)
	local track = area:CreateTexture(nil, "OVERLAY", nil, 1)
	F.pageTrack = track
	track:SetColorTexture(C.pageThumb[1], C.pageThumb[2], C.pageThumb[3], 0.12) -- alpha
	track:SetPoint("TOPRIGHT", area, "TOPRIGHT", 0, 0)
	track:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", 0, 0)
	track:SetWidth(U(L.thumb.w))
	local thumb = area:CreateTexture(nil, "OVERLAY", nil, 2)
	F.pageThumb = thumb
	thumb:SetColorTexture(C.pageThumb[1], C.pageThumb[2], C.pageThumb[3], 0.72) -- alpha
	thumb:SetWidth(U(L.thumb.w))
	F.pageGrip = ns.ThumbDrag(area, thumb, "page", function()
		return K.PageOff()
	end, function(v)
		return K.SetPageOff(v)
	end, function()
		return F.pageHeight or K.ViewH(), K.ViewH()
	end)
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		local wheel = L.ps.wheel
		local H = K.ViewH()
		ns.Glide("page", K.PageOff, K.SetPageOff, -delta * wheel, math.max(0, (F.pageHeight or H) - H))
	end)
end

-- The fixed blocks (F.pageBlocks), each built beside its place function: chain link and turn-in line in
-- PageBlocks.lua, ink rules and drop cap in PageInk.lua; then the pools' empty lists.
local function buildBlocks(content)
	local B = {}
	F.pageBlocks = B
	B.title = para(content, P.title, C.title, ns.MORPHEUS)
	B.objective = para(content, P.body, C.ink)
	K.BuildLink(B, content)
	K.BuildTurnin(B, content)
	K.BuildRules(B, content)
	K.BuildDropCap(B, content)
	B.chips, B.goals, B.heads, B.paras, B.labels, B.cells, B.plates, B.headRules = {}, {}, {}, {}, {}, {}, {}, {}
end

function ns.BuildPage()
	local f = ns.frame
	local pane = buildPane(f)
	local area, content = buildArea(f, pane)
	buildScroll(pane, area)
	buildBlocks(content)
	return pane
end

----------------------------------------
-- Scrolling
----------------------------------------
-- The scroll area's height: L.ps.h, less what a pinned rewards block (UI/Page/PageRewardsBz.lua) takes: then the area
-- ends at the block's top, which sits on the strip's seam.
function K.ViewH()
	local pin = F.pagePin or 0
	if pin > 0 then
		return L.page.y + L.page.h - pin - L.ps.y
	end
	return L.ps.h
end

-- Re-places the scroll area for a pinned block `pin` units high (0: none); ns.Place skips it when unchanged.
function K.PlaceArea(pin)
	F.pagePin = pin
	ns.Place(F.pageArea, ns.frame, L.ps.x, L.ps.y, L.ps.w, K.ViewH())
end

-- The page's slim scroll (ns.SlimScroll): area height, page height, track and thumb.
local function drawScroll()
	local S = ns.S
	local H = K.ViewH()
	S.pageOff = ns.SlimScroll(F.pageContent, F.pageArea, F.pageThumb, F.pageTrack, S.pageOff, F.pageHeight or H, H)
end

function ns.ScrollPage(d)
	ns.S.pageOff = (ns.S.pageOff or 0) + d
	drawScroll()
end
K.DrawScroll = drawScroll

function K.PageOff()
	return ns.S.pageOff or 0
end

function K.SetPageOff(v)
	ns.S.pageOff = v
	drawScroll()
	return ns.S.pageOff
end

----------------------------------------
-- Page ideas: burn, trim
----------------------------------------
function ns.ApplyPageIdeas()
	F.pageBurn:SetShown(ns.Idea("burn"))
	local trim = ns.Idea("trim")
	for _, t in ipairs(F.pageTrim) do
		t:SetShown(trim)
	end
	for _, t in ipairs(F.corners) do
		t:SetShown(trim)
	end
end
