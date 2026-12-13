-- Clean Quest Log: the parchment page's pane (PLAN.md 4.6): QuestDetailsBackgrounds, inner line, edge burn,
-- corner guards, trim rings, the scroll area with its fade and thumb, the page's text specs (ns.PageText) and its
-- block strings, scrolling, and the page ideas. Creates ns.PageKit, the helpers the UI/Page files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local WHEEL = 49.5 -- three reading lines (L.type.adv.reading, 16.5) per wheel notch

-- The page's text in the type scale (Core/Layout.lua L.type, 13 Dec 2026; was the mock's CSS: .ps 14 / 1.25, h2 19 /
-- 1.15, h3 16 / 1.1, chips 13, goals 13.5, meta 13): the title, the heads, reading for the text and the goals, body for
-- the second lines (chips, the turn-in line, the chain link, the rewards' labels and plates).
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
K.MAP_ICON = "Interface\\AddOns\\Questie\\Icons\\map_scroll.png" -- Questie's own map icon (the header's Map button's)

------------------------------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------------------------------
local function para(parent, spec, color, family)
	local fs = ns.Text(parent, spec.size, color, family, "OVERLAY", false)
	fs:SetWordWrap(true)
	fs:SetJustifyV("TOP")
	fs:SetSpacing(U(spec.lh - spec.size))
	return fs
end
K.Para = para

-- Height of a wrapped block in CSS line boxes, the font string placed half a leading down from the block's top.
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

-- The page's pools, in the order a render hides their unused members: each a list in F.pageBlocks whose members
-- K.MAKE[name](content) makes on demand (the files that draw them add their maker). A render counts what it uses
-- in its context (ctx.used), so no closures are made per render.
local POOLS = { "chips", "goals", "heads", "paras", "labels", "cells", "plates", "headRules" }
K.MAKE = {}

-- The next free member of pool `name` for the render ctx.
function K.Next(ctx, name)
	local list = ctx.B[name]
	local i = (ctx.used[name] or 0) + 1
	ctx.used[name] = i
	if not list[i] then
		list[i] = K.MAKE[name](ctx.content)
	end
	return list[i]
end

-- Hides every member the render ctx didn't use.
function K.EndPools(ctx)
	for _, name in ipairs(POOLS) do
		local list = ctx.B[name]
		for n = (ctx.used[name] or 0) + 1, #list do
			list[n]:Hide()
		end
	end
end

function ns.BuildPage()
	local f = ns.frame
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
	-- Edge burn: a vignette on MOD over the parchment, under the text.
	local burn = pane:CreateTexture(nil, "BACKGROUND", nil, -5)
	F.pageBurn = burn
	ns.Media(burn, "PageBurn")
	burn:SetBlendMode("MOD")
	burn:SetAllPoints(pane)
	F.pageLine = ns.InnerLine(pane, 0, 0, 0, 0.6, "OVERLAY", 6)
	F.pageTrim = ns.TrimRings(pane, "right") -- none over the frame's right border (or C2's seam)
	-- Corner guards: one texture, flipped for the other three corners, 20 x 20 one unit outside.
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

	-- The scroll area (.ps): inset 0 / 2 / 8 / 0, clipping a content frame moved by the scroll offset.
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
	-- Track and thumb (scrollbar-color rgba(64,36,8,.72) rgba(64,36,8,.12)), shown when the page overflows.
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
		return F.pageHeight or L.ps.h, L.ps.h
	end)
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		ns.Glide("page", K.PageOff, K.SetPageOff, -delta * WHEEL, math.max(0, (F.pageHeight or L.ps.h) - L.ps.h))
	end)

	-- Blocks
	local B = {}
	F.pageBlocks = B
	B.title = para(content, P.title, C.title, ns.MORPHEUS)
	B.objective = para(content, P.body, C.ink)
	local link = CreateFrame("Button", nil, content)
	B.link = link
	link.icon = link:CreateTexture(nil, "ARTWORK")
	ns.Media(link.icon, "ChainLink")
	link.icon:SetSize(U(L.link.icon), U(L.link.icon))
	link.text = ns.Text(link, P.small.size, C.link, nil, "OVERLAY", false)
	link.under = link:CreateTexture(nil, "OVERLAY")
	link.under:SetColorTexture(C.link[1], C.link[2], C.link[3], 1)
	link.under:SetHeight(U(1))
	link.under:SetPoint("TOPLEFT", link.text, "BOTTOMLEFT", 0, -U(1))
	link.under:SetPoint("TOPRIGHT", link.text, "BOTTOMRIGHT", 0, -U(1))
	link.under:Hide()
	link:SetScript("OnEnter", function(self)
		self.under:Show()
	end)
	link:SetScript("OnLeave", function(self)
		self.under:Hide()
	end)
	link:SetScript("OnClick", function()
		if ns.PaneCan() then -- as the Map button: Questie itself ready (build 2)
			ns.SetDrawer(true)
		end
	end)
	-- The turn-in line (.meta): "Turn in" (#6e5434), 5 units, then "NPC · zone x, y" (#2e1d0a); one wrapping string
	-- in the key's colour codes takes over when the value would not fit on the line.
	B.metaKey = ns.Text(content, P.small.size, C.metaKey, nil, "OVERLAY", false)
	B.metaKey:SetText("Turn in")
	B.metaVal = ns.Text(content, P.small.size, C.meta, nil, "OVERLAY", false)
	B.metaWrap = para(content, P.small, C.meta)
	-- The turn-in line's map icon (build 3, the mock's .plink .ic, 10 square, 4 after the place): the line is a link
	-- that opens the map with the turn-in picked (ns.PickTurnin), dark red under the pointer.
	B.metaIcon = content:CreateTexture(nil, "OVERLAY")
	B.metaIcon:SetSize(U(L.meta.icon), U(L.meta.icon))
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie") then
		B.metaIcon:SetTexture(K.MAP_ICON)
	else
		ns.Media(B.metaIcon, "ChainLink")
	end
	B.metaBtn = CreateFrame("Button", nil, content)
	B.metaBtn:SetScript("OnEnter", function(self)
		local c = C.pageLinkHot
		B.metaVal:SetTextColor(c[1], c[2], c[3])
		B.metaWrap:SetTextColor(c[1], c[2], c[3])
		ns.Tip(self, "Show on the map")
	end)
	B.metaBtn:SetScript("OnLeave", function()
		B.metaVal:SetTextColor(C.meta[1], C.meta[2], C.meta[3])
		B.metaWrap:SetTextColor(C.meta[1], C.meta[2], C.meta[3])
		GameTooltip_Hide()
	end)
	B.metaBtn:SetScript("OnClick", function()
		ns.PickTurnin() -- UI/Drawer/DrawerSlide.lua
	end)
	B.metaIcon:Hide()
	B.metaBtn:Hide()
	-- Ink rules under the title (rules idea): a line each side of the knot.
	local R = L.rules
	B.rule = {
		left = ns.Solid(content, "ARTWORK", C.rule[1], C.rule[2], C.rule[3], 1),
		right = ns.Solid(content, "ARTWORK", C.rule[1], C.rule[2], C.rule[3], 1),
		knot = content:CreateTexture(nil, "ARTWORK", nil, 1),
	}
	ns.Media(B.rule.knot, "RuleKnot")
	B.rule.knot:SetSize(U(R.knot.w), U(R.knot.h))
	B.rule.left:SetHeight(U(R.line))
	B.rule.right:SetHeight(U(R.line))
	for _, t in pairs(B.rule) do
		t:Hide()
	end
	-- Drop cap (dropcap idea): the letter, the two lines beside it, the rest, and a hidden body-font string that
	-- measures words.
	B.cap = ns.Text(content, TY.reading, C.link, ns.MORPHEUS, "OVERLAY", false)
	B.cap:SetJustifyV("TOP")
	B.capLines = { ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false),
		ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false) }
	B.capRest = para(content, P.body, C.ink)
	B.measure = ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false)
	B.cap:Hide()
	B.capLines[1]:Hide()
	B.capLines[2]:Hide()
	B.capRest:Hide()
	B.measure:Hide()
	B.chips, B.goals, B.heads, B.paras, B.labels, B.cells, B.plates, B.headRules = {}, {}, {}, {}, {}, {}, {}, {}
	return pane
end

------------------------------------------------------------------------------------------------------------------------
-- Scrolling
------------------------------------------------------------------------------------------------------------------------
-- The page's slim scroll (ns.SlimScroll): the page area's height, the stacked page's height, track and thumb.
local function drawScroll()
	local S = ns.S
	local H = L.ps.h
	S.pageOff = ns.SlimScroll(F.pageContent, F.pageArea, F.pageThumb, F.pageTrack, S.pageOff, F.pageHeight or H, H)
end

function ns.ScrollPage(d)
	ns.S.pageOff = (ns.S.pageOff or 0) + d
	drawScroll()
end
K.DrawScroll = drawScroll

-- The wheel's glide reads and sets the offset (ns.Glide).
function K.PageOff()
	return ns.S.pageOff or 0
end

function K.SetPageOff(v)
	ns.S.pageOff = v
	drawScroll()
	return ns.S.pageOff
end

------------------------------------------------------------------------------------------------------------------------
-- Page ideas (PLAN.md 4.10): burn, trim
------------------------------------------------------------------------------------------------------------------------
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
