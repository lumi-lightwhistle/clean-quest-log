-- Clean Quest Log: the texture on the smooth dark panels (the textures round, 23 Dec 2026,
-- docs/decisions/panel-texture.md; Settings > Textures): the game's Collections stone with that window's soft shadow round
-- it, or its closed book pressed into the panel, in the look's own colours, darkened as picked. UI/Frame/Surface.lua draws
-- it with each surface, UI/Frame/FootArt.lua the art at the foot over it. Everything is placed by the whole panel's own
-- units and cut to the slice, so a slice drawn over what scrolls joins its panel without a seam.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local U = ns.U
local max, min = math.max, math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BLACK = { 0, 0, 0 }

local SA = {}
ns.SurfaceArt = SA

-- What lies over what in a surface, from its lowest sublevel up (UI/Frame/Surface.lua): eight in all.
SA.LEVEL = { colour = 0, glow = 1, tile = 2, shade = 3, dark = 4, cast = 4, shape = 5, slope = 6, side = 7 }
local LEVEL = SA.LEVEL

----------------------------------------
-- A surface's textures
----------------------------------------
-- One hidden, or put in its slice at x, y (from the slice's top left), w x h, and shown. Where it already is so: no call (a
-- quest opened draws the rewards' plate again).
function SA.Hide(t)
	if t and not t.off then
		t.off = true
		t:Hide()
	end
end

function SA.Put(t, s, x, y, w, h)
	x, y, w, h = U(x), U(y), U(w), U(h)
	if t.atX ~= x or t.atY ~= y then
		t.atX, t.atY = x, y
		t:SetPoint("TOPLEFT", s.rel, "TOPLEFT", x, -y)
	end
	if t.wide ~= w or t.high ~= h then
		t.wide, t.high = w, h
		t:SetSize(w, h)
	end
	if t.off then
		t.off = nil
		t:Show()
	end
end
local put, hide = SA.Put, SA.Hide

-- The texture `key` of surface s, made as it is first needed, showing Media's `file` (nil: plain white); tiled: repeated.
function SA.Get(s, key, level, file, tiled)
	local t = s[key]
	if not t then
		t = s.on:CreateTexture(nil, s.layer, nil, s.sub + level)
		s[key] = t
		s.keys[#s.keys + 1] = key
	end
	if t.file ~= (file or WHITE) then
		t.file = file or WHITE
		if tiled then
			t:SetTexture(ns.MEDIA .. file, "REPEAT", "REPEAT")
		elseif file then
			ns.Media(t, file)
		else
			t:SetTexture(WHITE)
		end
	end
	return t
end

-- A picture over the panel's x, y, w, h (its u0 to u1 across, v0 to v1 down) in colour c, k strong: what of it lies in the
-- slice, fading as the slice does. s.lift: a settings tile's, brighter so it reads that small.
function SA.Piece(s, key, level, file, x, y, w, h, u0, u1, v0, v1, c, k, tiled)
	local left, right = max(x, s.x), min(x + w, s.x + s.w)
	local top, foot = max(y, s.y0), min(y + h, s.y1)
	if k <= 0 or right - left < 0.01 or foot - top < 0.01 then
		hide(s[key])
		return
	end
	local t = SA.Get(s, key, level, file, tiled)
	put(t, s, left - s.x, top - s.y0, right - left, foot - top)
	local du, dv = (u1 - u0) / w, (v1 - v0) / h
	t:SetTexCoord(u0 + (left - x) * du, u0 + (right - x) * du, v0 + (top - y) * dv, v0 + (foot - y) * dv)
	local fade, lift = (s.a1 - s.a0) / (s.y1 - s.y0), s.lift or 1
	local r, g, b = min(1, c[1] * lift), min(1, c[2] * lift), min(1, c[3] * lift)
	ns.Gradient(t, "VERTICAL", r, g, b, k * (s.a0 + fade * (foot - s.y0)), r, g, b, k * (s.a0 + fade * (top - s.y0)))
end
local piece = SA.Piece

----------------------------------------
-- The look's colours for them (Logic.TexTones), worked out once a look
----------------------------------------
local held
ns.Paint(function()
	held = nil
end)

function SA.Tones()
	held = held or Logic.TexTones(C.surfMid, C.gold)
	return held
end

----------------------------------------
-- Collections: the stone, its shadow round the panel's inside
----------------------------------------
local SHADES = { "shadeTop", "shadeMid", "shadeFoot" }

local function collections(s, k)
	local T = L.tex
	local tile, at, W, H = T.tile, T.tile.at[s.panel], s.W, s.H
	local u, v = at[1] / tile.size, at[2] / tile.size
	piece(s, "tile", LEVEL.tile, tile.coll.file, 0, 0, W, H, u, u + W / tile.size, v, v + H / tile.size,
		Logic.TileTint(tile.coll, SA.Tones(), tile.lit[s.panel]), k, true)
	-- a half of its picture is a corner's height; the middle, one row of it
	local h = min(H / 2, s.panel == "plate" and T.shade.plateH or T.shade.h)
	local file = W < T.narrow and "CornerShadeChain" or "CornerShade"
	piece(s, "shadeTop", LEVEL.shade, file, 0, 0, W, h, 0, 1, 0, 0.5, BLACK, k)
	piece(s, "shadeMid", LEVEL.shade, file, 0, h, W, H - 2 * h, 0, 1, 0.5, 0.5, BLACK, k)
	piece(s, "shadeFoot", LEVEL.shade, file, 0, H - h, W, h, 0, 1, 0.5, 1, BLACK, k)
	hide(s.ground)
	hide(s.book)
end

----------------------------------------
-- Deep book: the game's closed book, only ever darker than its ground
----------------------------------------
local function book(s, k)
	local T, B = L.tex, L.tex.book
	local W, H, tones = s.W, s.H, SA.Tones()
	local narrow = s.panel == "chain" and W < T.narrow
	local from = B.from[s.panel]
	-- as big as on the approved panel, or grown when this one would reach past the picture's end
	local grow = max(W / (narrow and T.chain or T.wide), H / (B.high * (from and 1 - from or B.foot)))
	local v = H / (B.high * grow)
	local v0 = from or B.foot - v
	local lit = B.lit[s.panel] or 1
	local g = tones.ground
	piece(s, "ground", LEVEL.tile, nil, 0, 0, W, H, 0, 1, 0, 1, { g[1] * lit, g[2] * lit, g[3] * lit }, k * (B.share[s.panel] or 1))
	piece(s, "book", LEVEL.shade, "BookMap", 0, 0, W, H, 0, W / (T.wide * grow), v0, v0 + v, tones.dark, k)
	hide(s.tile)
	for _, key in ipairs(SHADES) do
		hide(s[key])
	end
end

----------------------------------------
-- The texture of a slice
----------------------------------------
-- p: { look, strong, dark } (percent), as picked for its panel, or a settings tile's.
function SA.Draw(s, p)
	local k, dark = p.strong / 100, Logic.TexDark(p.dark)
	if p.look == "coll" then
		collections(s, k)
	elseif p.look == "book" then
		book(s, k)
		dark = 1 - (1 - dark) * (1 - k * (L.tex.book.dim[s.panel] or 0))
	else
		for _, key in ipairs({ "tile", "ground", "book" }) do
			hide(s[key])
		end
		for _, key in ipairs(SHADES) do
			hide(s[key])
		end
	end
	piece(s, "over", LEVEL.dark, nil, 0, 0, s.W, s.H, 0, 1, 0, 1, BLACK, dark)
	SA.Foot(s, p) -- UI/Frame/FootArt.lua
end
