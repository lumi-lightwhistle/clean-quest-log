-- Clean Quest Log: the quest chain drawer's frame (PLAN.md 4.8): a box under the window's opaque face that slides
-- +250 to the right (UI/Drawer/DrawerSlide.lua), its stone, strips and inner panel, the vertical tab with its
-- rotated text and wax seal, and the drawer's stone idea. Creates ns.DrawerKit, the helpers the UI/Drawer files
-- share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"
local TAB = "Interface\\QuestFrame\\UI-QuestLogSortTab-"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

local K = {}
ns.DrawerKit = K

------------------------------------------------------------------------------------------------------------------------
-- Building: the box, stone, strips, inner panel, tab and seal
------------------------------------------------------------------------------------------------------------------------
local function gradient(t, orient, a, b)
	local ok = CreateColor and pcall(t.SetGradient, t, orient, CreateColor(a[1], a[2], a[3], a[4]),
		CreateColor(b[1], b[2], b[3], b[4]))
	if not ok then
		pcall(t.SetGradientAlpha, t, orient, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
	end
end
K.Gradient = gradient

-- The window's NineSlice layout pieces (the drawer's strips and edge reuse them).
local function layoutPiece(key)
	local f = ns.frame
	local nine = f and f.NineSlice
	if not (nine and NineSliceUtil and NineSliceUtil.GetLayout) then
		return nil
	end
	local ok, layout = pcall(NineSliceUtil.GetLayout, nine.layoutType or "ButtonFrameTemplateNoPortrait")
	local piece = ok and type(layout) == "table" and layout[key]
	return type(piece) == "table" and piece.atlas or nil
end

local function atlasSize(atlas)
	local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	if info and info.width and info.height then
		return info.width, info.height
	end
	return nil
end

-- A strip along the top or bottom of the drawer: the window's BottomEdge with its BottomRightCorner at the right end,
-- flipped vertically for the top (the mock's .dbox::before / ::after, cut from the window's own bottom art).
local function strip(body, top)
	local out = {}
	local edgeA, cornerA = layoutPiece("BottomEdge"), layoutPiece("BottomRightCorner")
	local _, eh = atlasSize(edgeA)
	local cw, ch = atlasSize(cornerA)
	local h = eh or U(L.drawer.strip)
	local corner = body:CreateTexture(nil, "ARTWORK", nil, 2)
	if cornerA then
		corner:SetAtlas(cornerA)
	end
	corner:SetSize(cw or U(L.drawer.strip), ch or h)
	local edge = body:CreateTexture(nil, "ARTWORK", nil, 1)
	if edgeA then
		edge:SetAtlas(edgeA)
		edge:SetHorizTile(true)
	end
	edge:SetHeight(h)
	local y = U(L.drawer.stripOut)
	if top then
		corner:SetPoint("TOPRIGHT", body, "TOPRIGHT", U(1), y)
		edge:SetPoint("TOPLEFT", body, "TOPLEFT", 0, y)
		edge:SetPoint("TOPRIGHT", corner, "TOPLEFT", 0, 0)
		corner:SetTexCoord(0, 1, 1, 0)
		edge:SetTexCoord(0, 1, 1, 0)
	else
		corner:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", U(1), -y)
		edge:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 0, -y)
		edge:SetPoint("BOTTOMRIGHT", corner, "BOTTOMLEFT", 0, 0)
	end
	out[1], out[2] = edge, corner
	return out
end

function ns.BuildDrawer()
	local f = ns.frame
	local D = { progress = 0, target = 0 }
	F.drawerState = D

	local dr = CreateFrame("Frame", nil, f)
	F.drawer = dr
	dr:EnableMouse(false)
	dr:SetSize(U(L.drawer.w), U(L.drawer.h))
	dr:SetPoint("TOPLEFT", f, "TOPLEFT", U(L.drawer.x), -U(L.drawer.y))

	-- Body: everything but the tab; hidden when a closing slide ends, so a closed drawer draws nothing and takes no
	-- clicks anywhere.
	local body = CreateFrame("Frame", nil, dr)
	F.drawerBody = body
	body:SetAllPoints(dr)
	body:EnableMouse(true)
	body:Hide()
	local rock = body:CreateTexture(nil, "BACKGROUND")
	F.drawerRock = rock
	rock:SetTexture(ROCK, "REPEAT", "REPEAT")
	rock:SetHorizTile(true)
	rock:SetVertTile(true)
	rock:SetAllPoints(body)
	F.drawerStrips = { strip(body, true), strip(body, false) }
	local edgeA = layoutPiece("RightEdge")
	local ew = atlasSize(edgeA)
	local redge = body:CreateTexture(nil, "ARTWORK", nil, 1)
	if edgeA then
		redge:SetAtlas(edgeA)
		redge:SetVertTile(true)
	end
	redge:SetWidth(ew or U(L.drawer.edgeW))
	redge:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -U(L.drawer.edgeIn))
	redge:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, U(L.drawer.edgeIn))
	F.drawerEdge = redge

	-- Inner panel (.din): padding 9 / 12 / 9 / 17, gradient #15120f -> #0c0a08, black inner line, soft inner shade.
	local pad = L.drawer.pad
	local inner = CreateFrame("Frame", nil, body)
	F.drawerInner = inner
	inner:SetPoint("TOPLEFT", body, "TOPLEFT", U(pad.l), -U(pad.t))
	inner:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -U(pad.r), U(pad.b))
	local g = inner:CreateTexture(nil, "BACKGROUND")
	g:SetTexture("Interface\\Buttons\\WHITE8X8")
	g:SetAllPoints(inner)
	local ok = CreateColor and pcall(g.SetGradient, g, "VERTICAL", CreateColor(C.drawerBottom[1], C.drawerBottom[2],
		C.drawerBottom[3], 1), CreateColor(C.drawerTop[1], C.drawerTop[2], C.drawerTop[3], 1))
	if not ok then
		pcall(g.SetGradient, g, "VERTICAL", C.drawerBottom[1], C.drawerBottom[2], C.drawerBottom[3], C.drawerTop[1],
			C.drawerTop[2], C.drawerTop[3])
	end
	ns.InnerLine(inner, 0, 0, 0, 0.85, "BORDER", 1)
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local t = inner:CreateTexture(nil, "BORDER")
		t:SetTexture("Interface\\Buttons\\WHITE8X8")
		local horiz = side == "TOP" or side == "BOTTOM"
		if horiz then
			t:SetPoint(side .. "LEFT")
			t:SetPoint(side .. "RIGHT")
			t:SetHeight(U(L.drawer.shade))
		else
			t:SetPoint("TOP" .. side)
			t:SetPoint("BOTTOM" .. side)
			t:SetWidth(U(L.drawer.shade))
		end
		local dark, clear = { 0, 0, 0, 0.3 }, { 0, 0, 0, 0 }
		local orient = horiz and "VERTICAL" or "HORIZONTAL"
		local a, b = clear, dark -- min (bottom / left), max (top / right)
		if side == "BOTTOM" or side == "LEFT" then
			a, b = dark, clear
		end
		local ok2 = CreateColor and pcall(t.SetGradient, t, orient, CreateColor(unpack(a)), CreateColor(unpack(b)))
		if not ok2 then
			pcall(t.SetGradientAlpha, t, orient, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
		end
	end

	-- The chain: a scroll area over the inner panel (max height 404, scrolls beyond) clipping a content frame. The
	-- area is a child of the panel, so every row sits a frame level above the panel's gradient and shade.
	local area = CreateFrame("Frame", nil, inner)
	F.drawerArea = area
	area:SetAllPoints(inner)
	area:SetClipsChildren(true)
	local content = CreateFrame("Frame", nil, area)
	F.drawerContent = content
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	content:SetSize(U(L.drawer.w - pad.l - pad.r), U(L.drawer.innerMax))
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.drawerThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.thumb.w))
	thumb:Hide()
	local CH = L.chain
	local head = {}
	F.chainHead = head
	head.title = ns.Text(content, CH.head.font, C.gold)
	head.title:SetText("Quest Chain")
	head.step = ns.Text(content, CH.step.font, C.chainStep)
	head.step:SetJustifyH("RIGHT")
	head.sum = ns.Text(content, CH.sum.font, C.chainSum)
	head.rule = content:CreateTexture(nil, "ARTWORK")
	head.rule:SetTexture(WHITE)
	gradient(head.rule, "HORIZONTAL", { 1, 209 / 255, 0, 0.4 }, { 1, 209 / 255, 0, 0 })
	F.chainRows = {}
	F.chainDetail = ns.MakeChainDetail(content)
	body:EnableMouseWheel(true)
	body:SetScript("OnMouseWheel", function(_, delta)
		ns.ScrollDrawer(-delta * CH.wheel)
	end)

	-- Tab: 26 x 124 at the drawer's right edge (-2), 12 down; the sort-tab 3-slice turned a quarter clockwise.
	local tab = CreateFrame("Button", nil, dr)
	F.tab = tab
	ns.Place(tab, dr, L.tab.x, L.tab.y, L.tab.w, L.tab.h)
	local function piece(name)
		local t = tab:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(TAB .. name)
		t:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0) -- rotated 90 degrees clockwise: the open side faces left
		return t
	end
	local top, mid, bot = piece("Left"), piece("Middle"), piece("Right")
	top:SetPoint("TOPLEFT")
	top:SetPoint("TOPRIGHT")
	top:SetHeight(U(L.tab.capT))
	bot:SetPoint("BOTTOMLEFT")
	bot:SetPoint("BOTTOMRIGHT")
	bot:SetHeight(U(L.tab.capT))
	mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
	mid:SetPoint("BOTTOMRIGHT", bot, "TOPRIGHT")
	local hl = tab:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(tab)
	hl:SetColorTexture(1, 1, 1, 0.08) -- alpha: the tab's hover light
	hl:SetBlendMode("ADD")
	local chev = tab:CreateTexture(nil, "ARTWORK")
	tab.chevron = chev
	ns.Media(chev, "Chevron")
	chev:SetSize(U(L.tab.chevron.w), U(L.tab.chevron.h))
	local text = ns.Text(tab, L.tab.font, C.gold)
	tab.text = text
	text:SetText("Quest Chain")
	ns.RotateText(text, tab)
	local seal = tab:CreateTexture(nil, "ARTWORK")
	tab.seal = seal
	ns.Media(seal, "Seal")
	seal:SetSize(U(L.tab.seal.w), U(L.tab.seal.h))
	seal:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -U(L.tab.seal.y))
	local stamp = seal:CreateAnimationGroup()
	tab.stamp = stamp
	local sc = stamp:CreateAnimation("Scale")
	sc:SetScaleFrom(1.45, 1.45)
	sc:SetScaleTo(1, 1)
	sc:SetDuration(0.22)
	sc:SetSmoothing("OUT")
	sc:SetOrigin("CENTER", 0, -U(L.tab.seal.h * 0.1))
	local al = stamp:CreateAnimation("Alpha")
	al:SetFromAlpha(0)
	al:SetToAlpha(1)
	al:SetDuration(0.22)
	al:SetSmoothing("OUT")
	tab:SetScript("OnClick", function()
		if ns.HasChain and ns.HasChain() then
			ns.SetDrawer(not (D.target > 0))
		end
	end)
	tab:SetScript("OnEnter", function(self)
		if not (ns.HasChain and ns.HasChain()) then
			ns.Tip(self, "Quest Chain", { { key = "This quest is not part of a chain", dim = true } })
		end
	end)
	tab:SetScript("OnLeave", GameTooltip_Hide)

	dr:SetScript("OnUpdate", nil)
	ns.PlaceTabParts()
end

-- The vertical tab text: FontString:SetRotation when the client has it, else a held Rotation animation.
function ns.RotateText(fs, holder)
	if fs.SetRotation then
		local ok = pcall(fs.SetRotation, fs, -math.pi / 2)
		if ok then
			ns.rotation = "SetRotation"
			return
		end
	end
	local ag = fs:CreateAnimationGroup()
	local rot = ag:CreateAnimation("Rotation")
	rot:SetDegrees(-90)
	rot:SetDuration(0.001)
	rot:SetEndDelay(86400 * 365)
	ag:SetScript("OnFinished", function()
		ag:Play()
	end)
	holder:HookScript("OnShow", function()
		ag:Play()
	end)
	ag:Play()
	ns.rotation = "animation"
	fs.rotationAnim = ag
end

-- Chevron and text placed down the tab's centre column (the mock's flex column: chevron, 5 gap, text).
function ns.PlaceTabParts()
	local tab = F.tab
	local text = tab.text
	local len = text:GetStringWidth() / L.k
	local inner = L.tab.h - 2 * L.tab.capT
	local col = L.tab.chevron.h + 5 + len
	local y0 = L.tab.capT + (inner - col) / 2
	local cx = L.tab.cx
	tab.chevron:ClearAllPoints()
	tab.chevron:SetPoint("TOPLEFT", tab, "TOPLEFT", U(cx - L.tab.chevron.w / 2), -U(y0))
	text:ClearAllPoints()
	local top = y0 + L.tab.chevron.h + 5
	if ns.rotation == "SetRotation" then
		-- This client turns a font string about its top-left corner (seen in game, M1): turned a quarter clockwise, the
		-- text runs down from that corner and lies to its left, one line high. So the corner goes half a line right of
		-- the column's centre, at the top of the text.
		local lineH = text:GetStringHeight() / L.k
		text:SetPoint("TOPLEFT", tab, "TOPLEFT", U(cx + lineH / 2), -U(top))
	else
		text:SetPoint("CENTER", tab, "TOPLEFT", U(cx), -U(top + len / 2))
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The drawer's stone (warm / shade ideas)
------------------------------------------------------------------------------------------------------------------------
function ns.ApplyDrawerStone()
	local w = ns.Idea("warm") and C.warm or { 1, 1, 1 }
	local s = ns.Idea("shade") and 0.8 or 1
	F.drawerRock:SetVertexColor(w[1] * s, w[2] * s, w[3] * s, 1)
end
