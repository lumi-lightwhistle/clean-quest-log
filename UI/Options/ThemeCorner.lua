-- Clean Quest Log: a theme's picture on Settings > Theme (the user's pick "Real corners", 23 Dec 2026; smaller and calmer, 24
-- Dec; docs/decisions/settings.md): the window's own top right corner, made of its own pieces (its metal and stone, its buttons, the
-- list's header with All lit) in that theme's colours, with what the player changed in it. Nothing in it takes the mouse.
local _, ns = ...
local L, C = ns.Layout, ns.C
local U = ns.U
local px = ns.Px
local K = ns.Opt
local A = ns.HeadBox
local T = L.opt.theme

----------------------------------------
-- The pieces
----------------------------------------
-- The metal's corner and the starts of its two edges, gilded as the window's (UI/Frame/FrameArt.lua).
local function metal(win)
	local nine = ns.frame.NineSlice
	local on = CreateFrame("Frame", nil, win)
	on:SetAllPoints(win)
	local made = {}
	for _, key in ipairs({ "TopRightCorner", "TopEdge", "RightEdge" }) do
		local from = nine and nine[key]
		if from then
			local pair = {}
			for i, layer in ipairs({ "BORDER", "OVERLAY" }) do
				local t = on:CreateTexture(nil, layer)
				ns.CopyArt(t, from)
				t:SetSize(from:GetSize())
				pair[i] = t
			end
			if from.GetHorizTile then -- the edges repeat along their length
				pair[1]:SetHorizTile(from:GetHorizTile())
				pair[1]:SetVertTile(from:GetVertTile())
			end
			pair[2]:SetBlendMode("ADD")
			pair[2]:SetAllPoints(pair[1])
			ns.PaintMetal(pair[1], pair[2])
			made[key] = pair[1]
		end
	end
	local corner = made.TopRightCorner
	if not corner then
		return
	end
	local _, _, _, x, y = nine.TopRightCorner:GetPoint(1)
	corner:SetPoint("TOPRIGHT", win, "TOPRIGHT", x or 0, y or 0)
	made.TopEdge:SetPoint("TOPRIGHT", corner, "TOPLEFT")
	made.TopEdge:SetWidth(U(px(T.w)))
	made.RightEdge:SetPoint("TOPRIGHT", corner, "BOTTOMRIGHT")
	made.RightEdge:SetHeight(U(px(T.h)))
end

-- The lock, the maximise button, the close box, as they stand in the title bar.
local function squares(bar)
	local X, step = L.close, L.close.w + L.mm.max.gap
	for i, b in ipairs({ { "GlyphClose", X.glyph }, { "GlyphMax", L.mm.max.glyph }, { "GlyphLock", L.lock.glyph } }) do
		local f = CreateFrame("Frame", nil, bar)
		A.TitleArt(f, b[1], b[2])
		ns.Place(f, bar, X.x - (i - 1) * step, X.y)
	end
end

-- All, lit, its right edge `x` in from the header's left.
local function all(h, x)
	local H = L.head
	local f = CreateFrame("Frame", nil, h)
	A.Field(f)
	A.Lit(f, H.tab.light):SetAllPoints(f)
	local on = CreateFrame("Frame", nil, f)
	on.raise = 2
	on:SetAllPoints(f)
	local label = ns.Text(on, H.font, C.gold)
	label:SetText("All")
	local count = ns.Text(on, H.sec, C.headSec)
	count:SetText(ns.F.all.count:GetText())
	local after = H.tab.pad + label:GetStringWidth() / L.k + H.gap
	ns.Anchor(label, "LEFT", on, "LEFT", U(H.tab.pad), -U(H.ink * H.font))
	ns.Anchor(count, "LEFT", on, "LEFT", U(after), -U(H.ink * H.sec))
	local w = ns.Whole(after + count:GetStringWidth() / L.k + H.tab.pad)
	f:SetSize(U(w), U(H.ctl))
	ns.HeadAt(f, h, x - w)
end

-- The list's header, as it is with the map on its left.
local function header(win, from)
	local h = ns.Header(from, L.sec.xr - from, win)
	h.raise = 3
	ns.Place(h, win, from, L.head.y, L.sec.xr - from, L.head.cap + L.head.line)
	local line = h:CreateTexture(nil, "BORDER")
	ns.Media(line, "CapLine")
	ns.PaintVertex(line, C.capLine)
	ns.Place(line, win, from, L.head.topLine, L.sec.xr - from, L.head.line)
	all(h, L.close.x + L.close.w - from)
end

----------------------------------------
-- The corner
----------------------------------------
-- Nothing in f takes the mouse: the tile it is on does.
function K.Quiet(f)
	f:EnableMouse(false)
	for _, child in ipairs({ f:GetChildren() }) do
		K.Quiet(child)
	end
end

-- In frame `pic` (cut to the tile), in the colours worn now (ns.InLook).
function K.ThemeCorner(pic)
	local win = CreateFrame("Frame", nil, pic)
	win:SetSize(U(L.win.w), U(L.win.h))
	win:SetPoint("TOPRIGHT", pic, "TOPRIGHT", 0, -K.P(T.top))
	local from = L.win.w - px(T.w + 40) -- a little before the tile's left edge
	local rock = win:CreateTexture(nil, "BACKGROUND")
	ns.PlaceBox(rock, win, { x = from, y = L.fbg.y, w = L.win.w - L.fbg.x - from, h = L.win.h - L.fbg.y - L.fbg.foot })
	ns.PaintSolid(rock, C.surfFoot)
	metal(win)
	local bar = CreateFrame("Frame", nil, win)
	bar.raise = 2
	bar:SetAllPoints(win)
	ns.TitlePicture(bar, win, from)
	squares(bar)
	header(win, from)
	K.Quiet(win)
	return win
end
