-- Clean Quest Log: the smooth surface of the dark panels (the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md): one soft vertical gradient (C.surfTop, surfMid at L.surf.mid of the height, surfFoot) with
-- a low light at the top (C.surfGlow, Media/SurfGlow) and, on the list, a soft shade inside its sides
-- (Media/SurfEdge). The list (UI/List/ListPane.lua), the chain pane (UI/Drawer/Pane/DrawerFrame.lua) and the rewards'
-- plate (UI/Page/PagePlate.lua) are each one surface; a part of one can be drawn again over what scrolls on it (the
-- list's fades and its held panel), and joins it without a seam. The look's colours: ns.Paint.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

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

-- A part's texture, made as it is first needed.
local function part(s, key, layer, sub, file)
	local t = s[key]
	if not t then
		t = s.on:CreateTexture(nil, layer, nil, sub)
		if file then
			ns.Media(t, file)
		else
			t:SetTexture(WHITE)
		end
		s[key] = t
	end
	return t
end

local function hide(t)
	if t and not t.off then
		t.off = true
		t:Hide()
	end
end

local function put(t, s, x, y, w, h)
	t:SetPoint("TOPLEFT", s.rel, "TOPLEFT", U(x), -U(y))
	t:SetSize(U(w), U(h))
	if t.off then
		t.off = nil
		t:Show()
	end
end

----------------------------------------
-- Drawing: the slice (x, w, y0, y1) of a W x H surface
----------------------------------------
-- A band of the gradient from y0 to y1, its alpha a0 at y0 to a1 at y1.
local function band(s, key, y0, y1, a0, a1)
	local t = part(s, key, s.layer, s.sub)
	put(t, s, 0, y0 - s.y0, s.w, y1 - y0)
	local r0, g0, b0 = at(y0 / s.H)
	local r1, g1, b1 = at(y1 / s.H)
	ns.Gradient(t, "VERTICAL", r1, g1, b1, a1, r0, g0, b0, a0)
end

local function light(s, a0, a1)
	local S = L.surf
	local foot = math.min(s.y1, S.glowH)
	if s.y0 >= foot then
		hide(s.glow)
		return
	end
	local t = part(s, "glow", s.layer, s.sub + 1, "SurfGlow")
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
	local t = part(s, key, s.layer, s.sub + 2, "SurfEdge")
	put(t, s, x0 - s.x, 0, x1 - x0, s.y1 - s.y0)
	local function u(x)
		return (right and s.W - x or x) / S.edgeW
	end
	t:SetTexCoord(u(x0), u(x1), 0, 1)
	ns.Gradient(t, "VERTICAL", 0, 0, 0, S.edge * a1, 0, 0, 0, S.edge * a0)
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
	if s.edged then
		side(s, "left", false, a0, a1)
		side(s, "right", true, a0, a1)
	end
end

----------------------------------------
-- The surface
----------------------------------------
-- A surface's textures on `on` (layer, and three sublevels from `sub`), its top left at rel's (default `on`); edged: the
-- shade inside its sides.
function ns.Surface(on, layer, sub, edged, rel)
	local s = { on = on, rel = rel or on, layer = layer, sub = sub, edged = edged }
	ns.Paint(function()
		draw(s)
	end)
	return s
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
	for _, key in ipairs({ "top", "foot", "glow", "left", "right" }) do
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
