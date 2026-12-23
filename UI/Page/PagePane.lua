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
	goal = { size = TY.reading, lh = TY.adv.reading },
	small = { size = TY.body, lh = TY.adv.body }, head = { size = TY.reading, lh = L.rules.head.lh },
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
local POOLS = { "goals", "heads", "paras", "headRules", "caps", "slots", "medals", "groups", "rwIcons" }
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

----------------------------------------
-- The paper (round 57, docs/decisions/page.md, "The paper")
----------------------------------------
-- The file a paper of L.page's is in, and where in it the part that shows lies; nil: not in this client.
local function find(spec)
	local i = ns.HasAtlas(spec.atlas) and C_Texture.GetAtlasInfo(spec.atlas) or {}
	local l, r, t, b, file = i.leftTexCoord, i.rightTexCoord, i.topTexCoord, i.bottomTexCoord, i.file or i.filename
	if not (l and r and t and b and file) then
		return nil
	end
	local c = spec.cut
	return file, { l + (r - l) * c[1], l + (r - l) * c[2], t + (b - t) * c[3], t + (b - t) * c[4] }
end

-- The paper as textures of fr, from sublevel `sub` up: the game's Spellbook page, that page again added to itself (more to
-- the right, C.paperLift) and a soft brown over its bright middle (Media/PageShade). Without that page in the client, the
-- quest log's own paper alone, else a plain colour. layPaper says which part of it shows, K.TonePaper how pale it is.
local function buildPaper(fr, sub)
	local p = { spec = L.page.paper, grey = 0, bright = 1, u0 = 0, u1 = 1 }
	local file, at = find(p.spec)
	p[1] = fr:CreateTexture(nil, "BACKGROUND", nil, sub)
	if file then
		p[2] = fr:CreateTexture(nil, "BACKGROUND", nil, sub + 1)
		p[2]:SetTexture(file)
		p[2]:SetBlendMode("ADD")
		p[3] = fr:CreateTexture(nil, "BACKGROUND", nil, sub + 2)
		ns.Media(p[3], "PageShade")
	else
		p.spec = L.page.old
		file, at = find(p.spec)
	end
	p.at = at
	if file then
		p[1]:SetTexture(file)
	else
		p[1]:SetColorTexture(C.parchment[1], C.parchment[2], C.parchment[3], 1)
		ns.Atlas(p[1], p.spec.atlas)
	end
	return p
end

-- A colour of the added page, `u` of the way across the paper.
local function lift(p, i, u)
	local a, b = C.paperLift.left[i], C.paperLift.right[i]
	return (a + (b - a) * u) * p.bright
end

-- How grey (0 to 1) and how bright a paper is, on top of its own.
function K.TonePaper(p, grey, bright)
	p.grey, p.bright = grey, bright
	local own = 1 - (1 - p.spec.grey) * (1 - grey)
	p[1]:SetDesaturation(own)
	p[1]:SetVertexColor(bright, bright, bright)
	if p[2] then
		local u, v = p.u0, p.u1 -- (its own slope: it takes no vertex colour)
		p[2]:SetDesaturation(own)
		ns.Gradient(p[2], "HORIZONTAL", lift(p, 1, u), lift(p, 2, u), lift(p, 3, u), 1, lift(p, 1, v), lift(p, 2, v), lift(p, 3, v), 1)
		p[3]:SetDesaturation(grey)
		p[3]:SetVertexColor(bright, bright, bright)
	end
end

-- The part of the paper that shows, in shares of its width and height.
local function layPaper(p, u0, u1, v0, v1)
	p.u0, p.u1 = u0, u1
	local a = p.at
	for i, t in ipairs(a and p or {}) do
		if i == 3 then -- a picture of the part that shows
			t:SetTexCoord(u0, u1, v0, v1)
		else
			local w, h = a[2] - a[1], a[4] - a[3]
			t:SetTexCoord(a[1] + u0 * w, a[1] + u1 * w, a[3] + v0 * h, a[3] + v1 * h)
		end
	end
	K.TonePaper(p, p.grey, p.bright)
end

-- The pane: parchment, edge burn, the line at its top and corner guards. The paper goes right up to the gold line at both
-- sides (the user, 23 Dec 2026).
local function buildPane(f)
	local pane = CreateFrame("Frame", nil, f)
	F.page = pane
	ns.PlaceBox(pane, f, L.page)
	pane:EnableMouse(true)
	F.pagePaper = buildPaper(pane, -8)
	F.pageArt = F.pagePaper[1]
	for _, t in ipairs(F.pagePaper) do
		t:SetPoint("TOPLEFT", pane, "TOPLEFT", -U(L.page.tuck), 0)
		t:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", U(L.page.tuck), 0)
	end
	layPaper(F.pagePaper, 0, 1, 0, 1)
	local burn = pane:CreateTexture(nil, "BACKGROUND", nil, -5)
	F.pageBurn = burn
	ns.Media(burn, "PageBurn")
	burn:SetBlendMode("MOD")
	burn:SetAllPoints(pane)
	F.pageLine = ns.InnerLine(pane, 0, 0, 0, 0.6, "OVERLAY", 6)
	for i = 2, 4 do -- its top alone: at the foot the button bar's edge meets the rewards' plate (round 39, the user, 21 Dec)
		F.pageLine[i]:Hide()
	end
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
		local H = K.ViewH()
		return F.pageHeight or H, H, nil, H - B.top - B.foot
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
-- clear at its top and whole at its foot (the paper by a mask, Media/PageFoot: its colours slope the other way), in a
-- frame over the text; it stops short of the scroll bar's margin.
local function buildFade(pane, area)
	local fr = CreateFrame("Frame", nil, area)
	F.pageFadeFrame = fr
	fr.raise = 3 -- over the text (+1) and its buttons (+2), under the grip (+4); kept by ns.SetTreeLevel
	fr:SetFrameLevel(area:GetFrameLevel() + fr.raise)
	fr.paper = buildPaper(fr, 0)
	fr.mask = fr:CreateMaskTexture()
	fr.mask:SetTexture(ns.MEDIA .. "PageFoot", "CLAMP", "CLAMP")
	fr.mask:SetAllPoints(fr)
	for _, t in ipairs(fr.paper) do
		t:SetAllPoints(fr)
		t:AddMaskTexture(fr.mask)
	end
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
	for _, t in ipairs(fr.corners) do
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
	local x0, x1 = ps.x - pg.x + 2, ps.x - pg.x + ps.w - ps.bar.right - ps.bar.w - ps.bar.hit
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
		local w = pg.w + 2 * pg.tuck -- the paper starts `tuck` before the pane
		layPaper(fr.paper, (x0 + pg.tuck) / w, (x1 + pg.tuck) / w, v0, v1)
	end
	fr:Show()
end

-- The fixed blocks (F.pageBlocks), each built beside its place function: the line under the title in PageBlocks.lua, the
-- goals' in PageGoals.lua, the turn-in and giver links in PageLinks.lua, ink rules and drop cap in PageInk.lua; then the
-- pools' empty lists.
local function buildBlocks(content)
	local B = {}
	F.pageBlocks = B
	B.title = para(content, P.title, C.title, ns.MORPHEUS) -- Blizzard's QuestTitleFont (the user, 14 Dec 2026)
	B.objective = para(content, P.body, C.ink)
	K.BuildLevel(B, content)
	K.BuildGoals(B, content)
	K.BuildTurnin(B, content)
	K.BuildRules(B, content)
	K.BuildDropCap(B, content)
	B.goals, B.heads, B.paras, B.headRules = {}, {}, {}, {}
	B.caps, B.slots, B.medals, B.groups, B.rwIcons = {}, {}, {}, {}, {} -- the rewards (PageRewards.lua, PageSlots.lua)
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

-- The page's slim scroll (ns.SlimScroll), its bar moved to its own place (L.ps.bar); then the foot's fade.
local function drawScroll()
	local S, H = ns.S, K.ViewH()
	local total = F.pageHeight or H
	S.pageOff = ns.SlimScroll(F.pageContent, F.pageArea, F.pageThumb, nil, S.pageOff, total, H)
	if F.pageThumb:IsShown() then
		local B = L.ps.bar
		local run = H - B.top - B.foot
		local th = math.max(L.thumb.minH, run * H / total)
		F.pageThumb:SetHeight(U(th))
		F.pageThumb:SetPoint("TOPRIGHT", F.pageArea, "TOPRIGHT", -U(B.right), -U(B.top + S.pageOff / (total - H) * (run - th)))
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
