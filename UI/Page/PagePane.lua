-- Clean Quest Log: the parchment page's pane: backgrounds, edge burn, corner guards, the scroll area, text specs
-- (ns.PageText) and block strings. Creates ns.PageKit, the helpers the UI/Page files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

-- The page's text in the type scale (Core/Layout.lua L.type): title (Morpheus at the title size, Blizzard's QuestTitleFont:
-- the user, 14 Dec 2026, after a day in Friz),
-- heads (as written, L.rules.head), reading (text, goals), body (second lines).
local TY = L.type
local P = {
	title = { size = TY.title, lh = TY.adv.title }, body = { size = TY.reading, lh = TY.adv.reading },
	chip = { size = TY.body, lh = TY.adv.body }, goal = { size = TY.reading, lh = TY.adv.reading },
	small = { size = TY.body, lh = TY.adv.body }, head = { size = TY.reading, lh = L.rules.head.lh },
	chipGap = { x = 14, y = 3, icon = 4 },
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
local POOLS = { "chips", "goals", "heads", "paras", "headRules", "caps", "inks", "medals", "hollows", "rwIcons", "wells" }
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
		local list = ctx.B[name] -- the pinned rewards' frame keeps only its own (UI/Page/PageRewardsPin.lua)
		for n = (ctx.used[name] or 0) + 1, list and #list or 0 do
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

-- The pane: parchment, edge burn, inner line and corner guards.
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
	F.pageLine[2]:Hide() -- the foot: the button bar's edge meets the rewards' plate there (round 39, the user, 21 Dec)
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
	F.pageFade.alpha = fade -- its time: K.FadeIn
	fade:SetFromAlpha(0.35)
	fade:SetToAlpha(1)
	fade:SetDuration(L.chainStep.quest)
	fade:SetSmoothing("OUT")
	return area, content
end

-- The slim scroll's bar (L.ps.bar; dragged through ns.ThumbDrag, its hit area wider), no track, and the wheel's glide
-- (L.ps.wheel a notch).
local function buildScroll(pane, area)
	local B = L.ps.bar
	local thumb = area:CreateTexture(nil, "OVERLAY", nil, 2)
	F.pageThumb = thumb
	thumb:SetColorTexture(C.pageThumb[1], C.pageThumb[2], C.pageThumb[3], 0.65) -- alpha
	thumb:SetWidth(U(B.w))
	F.pageGrip = ns.ThumbDrag(area, thumb, "page", function()
		return K.PageOff()
	end, function(v)
		return K.SetPageOff(v)
	end, function()
		return F.pageHeight or K.ViewH(), K.ViewH()
	end)
	F.pageGrip:SetHitRectInsets(-U(B.hit), -U(B.hit), 0, 0)
	ns.HoverThumb(pane, thumb)
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		local wheel = L.ps.wheel
		local H = K.ViewH()
		ns.Glide("page", K.PageOff, K.SetPageOff, -delta * wheel, math.max(0, (F.pageHeight or H) - H))
	end)
end

-- The page review's "Soft fade" (14 Dec 2026): the scroll area's last L.ps.fade units fade into the parchment while
-- there is more below. A copy of the pane's own art (parchment, burn, the two lower corner guards) cut to that strip,
-- clear at its top and whole at its foot, in a frame over the text; it stops short of the scroll bar's margin.
local function buildFade(pane, area)
	local fr = CreateFrame("Frame", nil, area)
	F.pageFadeFrame = fr
	fr.raise = 3 -- over the text (+1) and its buttons (+2), under the grip (+4); kept by ns.SetTreeLevel
	fr:SetFrameLevel(area:GetFrameLevel() + fr.raise)
	fr.parch = fr:CreateTexture(nil, "BACKGROUND")
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestDetailsBackgrounds")
	if info and (info.file or info.filename) and info.leftTexCoord and info.rightTexCoord and info.topTexCoord
		and info.bottomTexCoord then
		fr.parch:SetTexture(info.file or info.filename)
		fr.atlas = { info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord }
	else
		fr.parch:SetColorTexture(C.parchment[1], C.parchment[2], C.parchment[3], 1)
	end
	fr.parch:SetAllPoints(fr)
	fr.burn = fr:CreateTexture(nil, "BORDER")
	ns.Media(fr.burn, "PageBurn")
	fr.burn:SetBlendMode("MOD")
	fr.burn:SetAllPoints(fr)
	fr.corners = {}
	local s, o = L.corner.size, L.corner.out
	for i, c in ipairs({ { "BOTTOMLEFT", -o, 0, 1 }, { "BOTTOMRIGHT", o, 1, 0 } }) do
		local t = fr:CreateTexture(nil, "ARTWORK")
		ns.Media(t, "CornerGuard")
		t:SetSize(U(s), U(s))
		t:SetPoint(c[1], pane, c[1], U(c[2]), -U(o))
		t:SetTexCoord(c[3], c[4], 1, 0)
		fr.corners[i] = t
	end
	for _, t in ipairs({ fr.parch, fr.corners[1], fr.corners[2] }) do
		ns.Gradient(t, "VERTICAL", 1, 1, 1, 1, 1, 1, 1, 0)
	end
	fr:Hide()
end

-- Places the fade for a scroll area H high (its strip's texture cut from the pane's art); shown while `more` is below.
local function placeFade(H, more)
	local fr = F.pageFadeFrame
	if not fr then
		return
	end
	if not more then
		fr:Hide()
		return
	end
	local ps, pg, fade = L.ps, L.page, L.ps.fade
	local x0, x1 = ps.x - pg.x + 2, ps.x - pg.x + ps.w - ps.padR / 2 - ps.bar.w / 2 - ps.bar.hit
	local y1 = K.ViewY() - pg.y + H
	local y0 = y1 - fade
	local key = y1 .. "/" .. x1
	if fr.key ~= key then
		fr.key = key
		fr:ClearAllPoints()
		fr:SetPoint("BOTTOMLEFT", F.pageArea, "BOTTOMLEFT", U(x0 - (ps.x - pg.x)), 0)
		fr:SetSize(U(x1 - x0), U(fade))
		local u0, u1, v0, v1 = x0 / pg.w, x1 / pg.w, y0 / pg.h, y1 / pg.h
		fr.burn:SetTexCoord(u0, u1, v0, v1)
		local a = fr.atlas
		if a then
			fr.parch:SetTexCoord(a[1] + u0 * (a[2] - a[1]), a[1] + u1 * (a[2] - a[1]), a[3] + v0 * (a[4] - a[3]),
				a[3] + v1 * (a[4] - a[3]))
		end
	end
	fr:Show()
end

-- The fixed blocks (F.pageBlocks), each built beside its place function: the turn-in and giver links in PageLinks.lua, a
-- chain step's line in PageStep.lua, ink rules and drop cap in PageInk.lua; then the pools' empty lists.
local function buildBlocks(content)
	local B = {}
	F.pageBlocks = B
	B.title = para(content, P.title, C.title, ns.MORPHEUS) -- Blizzard's QuestTitleFont (the user, 14 Dec 2026)
	B.objective = para(content, P.body, C.ink)
	K.BuildTurnin(B, content)
	K.BuildStep(B, content)
	K.BuildRules(B, content)
	K.BuildDropCap(B, content)
	B.chips, B.goals, B.heads, B.paras, B.headRules = {}, {}, {}, {}, {}
	B.caps, B.inks, B.medals, B.hollows, B.rwIcons = {}, {}, {}, {}, {} -- the rewards block (UI/Page/PageRewards.lua)
end

function ns.BuildPage()
	local f = ns.frame
	local pane = buildPane(f)
	local area, content = buildArea(f, pane)
	buildScroll(pane, area)
	buildFade(pane, area)
	buildBlocks(content)
	K.BuildBar(pane) -- the quest chain's header (UI/Page/PageChain.lua)
	return pane
end

----------------------------------------
-- Scrolling
----------------------------------------
-- Where the scroll area starts: L.ps.y, under the quest chain's header when there is one (F.pageBar, PageChain.lua).
function K.ViewY()
	return L.ps.y + (F.pageBar or 0)
end

-- The scroll area's height: down to L.ps's foot, less what the pinned rewards block (UI/Page/PageRewardsPin.lua) takes:
-- then the area ends at the block's top, which sits on the button bar.
function K.ViewH()
	local pin = F.pagePin or 0
	if pin > 0 then
		return L.page.y + L.page.h - pin - K.ViewY()
	end
	return L.ps.y + L.ps.h - K.ViewY()
end

-- Re-places the scroll area for a pinned block `pin` units high (0: none); ns.Place skips it when unchanged.
function K.PlaceArea(pin)
	F.pagePin = pin
	ns.Place(F.pageArea, ns.frame, L.ps.x, K.ViewY(), L.ps.w, K.ViewH())
end

-- The page's words fade in: a new quest's (dur nil) or, quicker, a chain step's.
function K.FadeIn(dur)
	F.pageFade:Stop()
	F.pageFade.alpha:SetDuration(dur or L.chainStep.quest)
	F.pageFade:Play()
end

-- The page's slim scroll (ns.SlimScroll): area height, page height and the bar, moved into the right margin's middle;
-- then the foot's fade.
local function drawScroll()
	local S = ns.S
	local H = K.ViewH()
	local total = F.pageHeight or H
	S.pageOff = ns.SlimScroll(F.pageContent, F.pageArea, F.pageThumb, nil, S.pageOff, total, H)
	local thumb = F.pageThumb
	if thumb:IsShown() then
		local p, rel, rp, _, y = thumb:GetPoint(1)
		thumb:SetPoint(p, rel, rp, -U(L.ps.padR / 2 - L.ps.bar.w / 2), y)
	end
	placeFade(H, total - H - S.pageOff > 0.5)
end

function ns.ScrollPage(d) -- test hook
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
