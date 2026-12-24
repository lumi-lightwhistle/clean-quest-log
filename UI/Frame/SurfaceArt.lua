-- Clean Quest Log: the texture on the smooth dark panels (the textures round, 23 Dec 2026,
-- docs/decisions/panel-texture.md; Settings > Quest list): the game's Collections stone with that window's soft shadow round
-- it, and on the list a picture worked into that stone, in the look's own colours, darkened as picked. UI/Frame/Surface.lua draws
-- it with each surface. Everything is placed by the whole panel's own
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

-- What lies over what in a surface, from its lowest sublevel up (UI/Frame/Surface.lua): seven in all.
SA.LEVEL = { colour = 0, glow = 1, tile = 2, shade = 3, art = 4, dark = 5, side = 6 }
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
-- slice, fading as the slice does. s.lift: how much brighter than its colour.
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
local held, heldIn
function SA.Tones()
	if heldIn ~= C.worn then
		held, heldIn = Logic.TexTones(C.surfMid, C.art.warm), C.worn
	end
	return held
end

----------------------------------------
-- Collections: the stone, its shadow round the panel's inside
----------------------------------------
local STONE = { "tile", "shadeTop", "shadeMid", "shadeFoot" }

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
end

----------------------------------------
-- The picture worked into the list's stone (round 67, the user's picks): the old book, a faction's sign worn into the rock
----------------------------------------
-- One size and one place, however long the list is: the quests cover it, never move it. It shows from `showsFrom` down the
-- panel (UI/List/OpenZone.lua: K.PlaceArt); in a settings' tile, whole.
local showsFrom = 0

function SA.ShowArtFrom(y)
	if showsFrom ~= y then
		showsFrom = y
		if Logic.TEX_ART[ns.Tex("list", "look")] then
			ns.RenderPanelArt("list")
		end
	end
end

-- Where it shows from now: on its way there too (ns.SurfaceWay, UI/Frame/Surface.lua).
function SA.ShowsFrom()
	return showsFrom
end

local function picture(s, file, k, from)
	local y = s.pick and 0 or from or showsFrom
	piece(s, "art", LEVEL.art, file, 0, y, s.W, s.H - y, 0, 1, y / s.H, 1, SA.Tones().light, k)
end

----------------------------------------
-- The texture of a slice
----------------------------------------
-- p: { look, strong (percent), light } as picked for its panel, or a settings tile's. light: how bright its ground is, 1 the
-- art as it is; under it black lies over all of it, over it the art itself is lit more (s.lift: Surface.lua). way: one look going over
-- into another: its file, and how strong it (`art`) and the stone (`stone`) are by then, 0 to 1, and where it shows from.
function SA.Draw(s, p)
	local way, dark = p.way, 1 - min(1, p.light)
	local k, file = way and way.stone or p.strong / 100, Logic.TEX_ART[p.look]
	if way then
		file = way.file
	end
	if file or p.look == "coll" or way and k > 0 then
		collections(s, k)
	else
		for _, key in ipairs(STONE) do
			hide(s[key])
		end
	end
	if file then
		picture(s, file, way and way.art or k, way and way.from)
	else
		hide(s.art)
	end
	piece(s, "over", LEVEL.dark, nil, 0, 0, s.W, s.H, 0, 1, 0, 1, BLACK, dark)
end
