-- Clean Quest Log: the smooth surface of the dark panels (the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md): one soft vertical gradient (C.surfTop, surfMid at L.surf.mid of the height, surfFoot) with
-- a low light at the top (C.surfGlow, Media/SurfGlow) and, on the list, a soft shade inside its sides
-- (Media/SurfEdge). The list (UI/List/ListPane.lua), the chain pane (UI/Drawer/Pane/DrawerFrame.lua) and the rewards'
-- plate (UI/Page/PagePlate.lua) are each one surface; a part of one can be drawn again over what scrolls on it (the
-- list's fades and its held panel), and joins it without a seam. The look's colours: ns.Paint. The texture over it and the
-- art at its foot (Settings > Textures): UI/Frame/SurfaceArt.lua and FootArt.lua, under the shade inside its sides.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local SA = ns.SurfaceArt
local put, hide, LEVEL = SA.Put, SA.Hide, SA.LEVEL

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- The colour and the light at a height
----------------------------------------
local function mix(a, b, t)
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local function at(share)
	local m = L.surf.mid
	if share <= m then
		return mix(C.surfTop, C.surfMid, share / m)
	end
	return mix(C.surfMid, C.surfFoot, math.min(1, (share - m) / (1 - m)))
end

----------------------------------------
-- Drawing: the slice (x, w, y0, y1) of a W x H surface
----------------------------------------
-- A band of the gradient from y0 to y1, its alpha a0 at y0 to a1 at y1.
local function band(s, key, y0, y1, a0, a1)
	local t = SA.Get(s, key, LEVEL.colour)
	put(t, s, 0, y0 - s.y0, s.w, y1 - y0)
	local k = s.lift or 1
	local r0, g0, b0 = at(y0 / s.H)
	local r1, g1, b1 = at(y1 / s.H)
	ns.Gradient(t, "VERTICAL", r1 * k, g1 * k, b1 * k, a1, r0 * k, g0 * k, b0 * k, a0)
end

local function light(s, a0, a1)
	local S = L.surf
	local foot = math.min(s.y1, S.glowH)
	if s.y0 >= foot then
		hide(s.glow)
		return
	end
	local t = SA.Get(s, "glow", LEVEL.glow, "SurfGlow")
	put(t, s, 0, 0, s.w, foot - s.y0)
	t:SetTexCoord(s.x / s.W, (s.x + s.w) / s.W, s.y0 / S.glowH, foot / S.glowH)
	local c, a2 = C.surfGlow, a0 + (a1 - a0) * (foot - s.y0) / (s.y1 - s.y0)
	ns.Gradient(t, "VERTICAL", c[1], c[2], c[3], S.light * a2, c[1], c[2], c[3], S.light * a0)
end

-- The shade inside a side: what of it the slice covers.
local function side(s, key, right, a0, a1)
	local S = L.surf
	local x0 = right and math.max(s.x, s.W - S.edgeW) or s.x
	local x1 = right and s.x + s.w or math.min(s.x + s.w, S.edgeW)
	if x1 <= x0 then
		hide(s[key])
		return
	end
	local t = SA.Get(s, key, LEVEL.side, "SurfEdge")
	put(t, s, x0 - s.x, 0, x1 - x0, s.y1 - s.y0)
	local function u(x)
		return (right and s.W - x or x) / S.edgeW
	end
	t:SetTexCoord(u(x0), u(x1), 0, 1)
	ns.Gradient(t, "VERTICAL", 0, 0, 0, S.edge * a1, 0, 0, 0, S.edge * a0)
end

-- What a panel wears, as picked: its texture and the art at its foot (no plate has any).
local FOOT_OF = { list = "listFoot", chain = "chainFoot" }

local function picks(panel)
	local Tex, foot = ns.Tex, FOOT_OF[panel]
	local p = { look = Tex(panel, "look"), strong = Tex(panel, "strong"), dark = Tex(panel, "dark") }
	if foot then
		p.foot, p.finish, p.shade = Tex(foot, "look"), Tex(foot, "finish"), Tex(foot, "shade")
		p.footStrong = Tex(foot, "strong")
	end
	return p
end

local function draw(s)
	if not s.H then
		return
	end
	local a0, a1 = s.a0, s.a1
	local m = L.surf.mid * s.H
	if s.y0 < m and s.y1 > m and a0 == a1 then
		band(s, "top", s.y0, m, a0, a0)
		band(s, "foot", m, s.y1, a0, a0)
	else -- one side of the middle (a fade's few units over it: one gradient, no eye tells)
		band(s, "top", s.y0, s.y1, a0, a1)
		hide(s.foot)
	end
	light(s, a0, a1)
	SA.Draw(s, s.pick or picks(s.panel))
	if s.panel == "list" then
		side(s, "left", false, a0, a1)
		side(s, "right", true, a0, a1)
	end
end

----------------------------------------
-- The surface
----------------------------------------
local all = {}

-- A surface's textures on `on` (layer, and eight sublevels from `sub`: SA.LEVEL), its top left at rel's (default `on`). panel:
-- whose it is, "list" (shaded inside its sides), "chain" or "plate". s.pick: what it wears whatever is picked, set and drawn
-- by its owner (the settings' tiles, OptionsTexture.lua); s.still: no rows ever lie over it (its picture of the log).
function ns.Surface(on, layer, sub, panel, rel)
	local s = { on = on, rel = rel or on, layer = layer, sub = sub, panel = panel, keys = {} }
	all[#all + 1] = s
	ns.Paint(function()
		draw(s)
	end)
	return s
end

-- Another texture, foot, strength or darkness picked (Settings/Textures.lua), or the art at `panel`'s foot changed
-- (FootArt.lua): the surfaces shown, again.
function ns.RenderPanelArt(panel)
	for _, s in ipairs(all) do
		if s.k and not s.pick and (not panel or s.panel == panel) then
			draw(s)
		end
	end
end

-- Draws the surface W x H units; or of such a one the slice y0 to y1 down, w wide from x, a0 to a1 strong.
-- As it already is: nothing (a new look draws it by its painter; another window size by L.k).
function ns.PlaceSurface(s, W, H, x, w, y0, y1, a0, a1)
	x, w, y0, y1, a0, a1 = x or 0, w or W, y0 or 0, y1 or H, a0 or 1, a1 or 1
	if s.k == L.k and s.W == W and s.H == H and s.x == x and s.w == w and s.y0 == y0 and s.y1 == y1 and s.a0 == a0
		and s.a1 == a1 then
		return
	end
	s.k, s.W, s.H, s.x, s.w, s.y0, s.y1, s.a0, s.a1 = L.k, W, H, x, w, y0, y1, a0, a1
	draw(s)
end

-- Every texture it has, shown or hidden.
function ns.ShowSurface(s, on)
	if on then
		draw(s)
		return
	end
	s.k = nil
	for _, key in ipairs(s.keys) do
		hide(s[key])
	end
end

-- An upright metal edge `w` units wide down a panel's side (C.edgeTop to edgeMid to edgeFoot), as two textures.
function ns.MetalEdge(on, layer, sub)
	local e = { on:CreateTexture(nil, layer, nil, sub), on:CreateTexture(nil, layer, nil, sub) }
	e[1]:SetTexture(WHITE)
	e[2]:SetTexture(WHITE)
	ns.Paint(function()
		ns.SetGradient(e[1], C.edgeTop, C.edgeMid)
		ns.SetGradient(e[2], C.edgeMid, C.edgeFoot)
	end)
	return e
end
