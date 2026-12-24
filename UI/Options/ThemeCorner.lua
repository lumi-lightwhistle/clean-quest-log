-- Clean Quest Log: a theme's tile on Settings > Theme (round 66, the user's pick "Real corners", 23 Dec 2026,
-- docs/decisions/settings.md): the window's own top right corner, made of its own pieces (its metal and stone, the title bar's
-- buttons, the list's header) in that theme's colours, with what the player changed in it. Nothing in it takes the mouse.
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

-- The title bar's four buttons.
local function buttons(win)
	local on = CreateFrame("Frame", nil, win)
	on.raise = 4
	on:SetAllPoints(win)
	local X = L.mm.max
	for glyph, box in pairs({ GlyphCog = L.cog, GlyphLock = L.lock, GlyphClose = L.close,
		GlyphMax = { x = X.x, y = L.close.y, w = X.w, h = X.h, glyph = X.glyph } }) do
		local b = CreateFrame("Button", nil, on)
		A.TitleArt(b, glyph, box.glyph)
		ns.PlaceBox(b, win, box)
	end
end

-- One of the header's squares, `x` its right edge in from the header's left; its icon.
local function square(h, x, lit, icon, size)
	local b = CreateFrame("Button", nil, h)
	A.Square(b)
	ns.HeadAt(b, h, x - L.head.ctl)
	if icon then
		b.icon = b:CreateTexture(nil, "ARTWORK")
		ns.Media(b.icon, icon)
		b.icon:SetSize(U(size), U(size))
	else
		b.icon = ns.HerePin(b, size)
	end
	ns.Paint(function()
		A.PaintSquare(b, lit, true)
		A.PaintIcon(b, b.icon)
	end)
	return x - L.head.ctl - L.listHead.foldGap
end

-- All (lit) and Ready, their right edge at x; the player's own counts.
local function tabs(h, x)
	local H, M = L.head, ns.M
	local f = CreateFrame("Frame", nil, h)
	A.Field(f)
	local lit = A.Lit(f, H.tab.light)
	local parts, w = {}, 0
	for i, p in ipairs({ { "All", M and M.count .. "/" .. M.max or "0/0" }, { "Ready", tostring(M and M.readyN or 0) } }) do
		local on = CreateFrame("Frame", nil, f)
		on.raise = 2
		local label = ns.Text(on, H.font, i == 1 and C.gold or C.headLabel)
		label:SetText(p[1])
		label:SetPoint("LEFT", on, "LEFT", U(H.tab.pad), -U(H.ink * H.font))
		local count = ns.Text(on, H.sec, C.headSec)
		count:SetText(p[2])
		local cx = H.tab.pad + label:GetStringWidth() / L.k + H.gap
		count:SetPoint("LEFT", on, "LEFT", U(cx), -U(H.ink * H.sec))
		parts[i] = { on, w, A.Whole(cx + count:GetStringWidth() / L.k + H.tab.pad) }
		w = w + parts[i][3]
	end
	f:SetSize(U(w), U(H.ctl))
	ns.HeadAt(f, h, x - w)
	for _, p in ipairs(parts) do
		ns.Place(p[1], f, p[2], 0, p[3], H.ctl)
	end
	lit:SetAllPoints(parts[1][1])
end

-- The list's header as it is with the map on its left.
local function header(win, from)
	local h = ns.Header(from, L.sec.xr - from, win)
	h.raise = 3
	ns.Place(h, win, from, L.head.y, L.sec.xr - from, L.head.cap + L.head.line)
	local line = h:CreateTexture(nil, "BORDER")
	ns.Media(line, "CapLine")
	ns.PaintVertex(line, C.capLine)
	ns.Place(line, win, from, L.head.topLine, L.sec.xr - from, L.head.line)
	local X, B, I = L.close, L.here.btn, L.sort.icon
	local x = X.x + X.w - from
	x = square(h, x, false, "GlyphPlus", I)
	x = square(h, x, true, "SortIcon", I)
	x = square(h, x, false, nil, B.pin)
	tabs(h, x)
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
	ns.PlaceBox(rock, win, { x = from, y = L.fbg.y, w = L.fbg.x + L.fbg.w - from, h = L.fbg.h })
	ns.PaintSolid(rock, C.surfFoot)
	metal(win)
	local bar = CreateFrame("Frame", nil, win)
	bar.raise = 2
	bar:SetAllPoints(win)
	ns.TitlePicture(bar, win, from)
	header(win, from)
	buttons(win)
	K.Quiet(win)
	return win
end
