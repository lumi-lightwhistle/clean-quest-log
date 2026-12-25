-- Clean Quest Log: the smooth surface of the dark panels (the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md): one soft vertical gradient (C.surfTop, surfMid at L.surf.mid of the height, surfFoot) with
-- a low light at the top (C.surfGlow, Media/SurfGlow) and, on the list, a soft shade inside its sides
-- (Media/SurfEdge). The list (UI/List/ListPane.lua), the chain pane (UI/Drawer/Pane/DrawerFrame.lua) and the rewards'
-- plate (UI/Page/PagePlate.lua) are each one surface; a part of one can be drawn again over what scrolls on it (the
-- list's fades and its held panel), and joins it without a seam. The look's colours: ns.Paint. The texture over it
-- (Settings > Quest list): UI/Frame/SurfaceArt.lua, under the shade inside its sides.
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
	local k = s.lift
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
	local c, a2, k = C.surfGlow, a0 + (a1 - a0) * (foot - s.y0) / (s.y1 - s.y0), s.lift
	local r, g, b = math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k)
	ns.Gradient(t, "VERTICAL", r, g, b, S.light * a2, r, g, b, S.light * a0)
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

-- What a panel wears: its texture, how strong and how bright, as picked.
local function picks(panel)
	local Tex, dark = ns.Tex, ns.Tex(panel, "dark")
	return { look = Tex(panel, "look"), strong = Tex(panel, "strong"),
		light = panel == "list" and ns.Logic.ListLight(dark) or 1 - ns.Logic.TexDark(dark) }
end

-- One look of the list going over into the next (UI/Frame/Blend.lua): what the panel wears between them.
local way -- { stone, art, file, from, light } it wore, k: how far on it is

-- What it wears now, as such a table.
local function wears()
	local p, mix = picks("list"), ns.Mix
	local file, k = ns.Logic.TEX_ART[p.look], p.strong / 100
	local b = { stone = (file or p.look == "coll") and k or 0, art = file and k or 0, file = file, from = SA.ShowsFrom(), light = p.light }
	local a = way
	if not a then
		return b
	end
	k = a.k
	local out = { stone = mix(a.stone, b.stone, k), art = mix(a.art, b.art, k), light = mix(a.light, b.light, k), file = file or a.file,
		from = file and b.from or a.from }
	if a.file and file then
		out.from = mix(a.from, b.from, k)
		if a.file ~= file then -- one picture goes, then the other comes
			out.file, out.art = k < 0.5 and a.file or file, k < 0.5 and a.art * (1 - 2 * k) or b.art * (2 * k - 1)
		end
	end
	return out
end

-- The panel's look from here on goes over into the one picked: 0, then on to 1; nil: there.
function ns.SurfaceWay(k)
	if k == 0 then
		way = wears()
	end
	if way then
		way.k = k
		way = k and way or nil
		ns.RenderPanelArt("list")
	end
end

local function draw(s)
	if not s.H then
		return
	end
	local a0, a1, p = s.a0, s.a1, s.pick or picks(s.panel)
	if way and s.panel == "list" and not s.pick then
		p.way = wears()
		p.light = p.way.light
	end
	local m = L.surf.mid * s.H
	s.lift = math.max(1, p.light)
	if s.y0 < m and s.y1 > m and a0 == a1 then
		band(s, "top", s.y0, m, a0, a0)
		band(s, "foot", m, s.y1, a0, a0)
	else -- one side of the middle (a fade's few units over it: one gradient, no eye tells)
		band(s, "top", s.y0, s.y1, a0, a1)
		hide(s.foot)
	end
	light(s, a0, a1)
	SA.Draw(s, p)
	if s.panel == "list" then
		side(s, "left", false, a0, a1)
		side(s, "right", true, a0, a1)
	end
end

----------------------------------------
-- The surface
----------------------------------------
local all = {}

-- A settings' picture (s.still) is drawn afresh as its page comes: not while nobody sees it.
local function seen(s)
	return not s.still or s.on:IsVisible()
end

-- A surface's textures on `on` (layer, and seven sublevels from `sub`: SA.LEVEL), its top left at rel's (default `on`). panel:
-- whose it is, "list" (shaded inside its sides), "chain" or "plate". s.pick: what it wears whatever is picked, set and drawn
-- by its owner (the settings' tiles, UI/Options/ListTiles.lua).
function ns.Surface(on, layer, sub, panel, rel)
	local s = { on = on, rel = rel or on, layer = layer, sub = sub, panel = panel, keys = {} }
	all[#all + 1] = s
	ns.Paint(function()
		if seen(s) then
			draw(s)
		end
	end)
	return s
end

-- Another texture or darkness picked (Settings/Textures.lua): the surfaces shown, again.
function ns.RenderPanelArt(panel)
	for _, s in ipairs(all) do
		if s.k and not s.pick and (not panel or s.panel == panel) and seen(s) then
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

-- Its textures on another frame, where they lie: the list's slate on its own while Swap moves (UI/Frame/SwapGlide.lua).
function ns.MoveSurface(s, on)
	s.on = on
	for _, key in ipairs(s.keys) do
		s[key]:SetParent(on)
	end
end

-- How many whole pictures lie on each other in it: the colour, the stone as strong as picked, the black over it.
function ns.SurfaceDepth(s)
	local p = s.pick or picks(s.panel)
	return 2 - math.min(1, p.light) + (s.tile and not s.tile.off and p.strong / 100 or 0)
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
