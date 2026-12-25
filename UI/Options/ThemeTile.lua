-- Clean Quest Log: a theme's picture on Settings > Theme (round 82, 25 Dec 2026, docs/decisions/settings.md): a piece of the window's own title
-- bar, its gilded metal over and under its stone, the theme's name on it and one of its buttons, in that theme's colours with what the
-- player changed in it. Nothing in it takes the mouse.
local _, ns = ...
local L, C = ns.Layout, ns.C
local K = ns.Opt
local U, px = ns.U, ns.Px
local T = L.opt.theme

----------------------------------------
-- Its parts
----------------------------------------
-- The metal along the window's top, gilded as the window's (UI/Frame/FrameArt.lua).
local function metal(win)
	local nine = ns.frame.NineSlice
	local from, corner = nine and nine.TopEdge, nine and nine.TopRightCorner
	if not (from and corner) then
		return
	end
	local on = CreateFrame("Frame", nil, win)
	on:SetAllPoints(win)
	local pair = {}
	for i, layer in ipairs({ "BORDER", "OVERLAY" }) do
		local t = on:CreateTexture(nil, layer)
		ns.CopyArt(t, from)
		t:SetHeight(from:GetHeight())
		pair[i] = t
	end
	if from.GetHorizTile then -- it repeats along its length
		pair[1]:SetHorizTile(from:GetHorizTile())
	end
	local _, _, _, _, y = corner:GetPoint(1)
	pair[1]:SetPoint("TOPLEFT", win, "TOPLEFT", U(px(T.from)), y or 0)
	pair[1]:SetWidth(U(px(T.w)))
	pair[2]:SetBlendMode("ADD")
	pair[2]:SetAllPoints(pair[1])
	ns.PaintMetal(pair[1], pair[2])
end

-- Nothing in f takes the mouse: the tile it is on does.
function K.Quiet(f)
	f:EnableMouse(false)
	for _, child in ipairs({ f:GetChildren() }) do
		K.Quiet(child)
	end
end

-- In frame `pic` (cut to the tile), in the colours worn now (ns.InLook): theme `name`'s.
function K.ThemeTile(pic, name)
	local win = CreateFrame("Frame", nil, pic)
	win:SetSize(U(L.win.w), U(L.win.h))
	win:SetPoint("TOPLEFT", pic, "TOPLEFT", -U(px(T.from)), 0)
	metal(win)
	local bar = CreateFrame("Frame", nil, win)
	bar.raise = 2
	bar:SetAllPoints(win)
	ns.TitlePicture(bar, win, px(T.from))
	local on = CreateFrame("Frame", nil, win)
	on.raise = 4
	on:SetAllPoints(pic)
	local words = ns.Text(on, L.opt.font.theme, C.gold)
	words:SetPoint("LEFT", on, "TOPLEFT", U(px(T.name[1])), -U(px(T.name[2])))
	words:SetText(name)
	local B = T.btn
	K.Put(ns.RedButton(on, px(B[3]), px(B[4]), ""), on, unpack(B))
	K.Quiet(win)
end
