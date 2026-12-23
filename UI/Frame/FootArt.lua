-- Clean Quest Log: the art at the foot of the quest list and of the quest chain (the textures round, 23 Dec 2026,
-- docs/decisions/panel-texture.md; Settings > Textures): an old scroll, cobwebs, a corner from one of the game's windows,
-- worked into the panel: part of it, under every row, however long the list. Each shape is four maps in one picture
-- (tools/foot_art.py), coloured by its finish and shade (Logic.FootTones). Drawn with each surface (SurfaceArt.lua), so it
-- fades with the list's ends; the chain's stands on the final reward's bar.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local SA = ns.SurfaceArt
local LEVEL = SA.LEVEL

----------------------------------------
-- What a panel's foot has on it: rows lying over the art (its light parts quieten then), and how far up the art stands
----------------------------------------
local CLEAR = { under = false, up = 0 } -- a settings picture's
local state = { list = { under = false, up = 0 }, chain = { under = false, up = 0 } }

-- content: where the panel's rows end, H high, the art `up` over its foot. Drawn again only when that changes something.
function ns.SetFoot(panel, W, H, content, up)
	local st, room = state[panel], L.foots.room * W / L.tex.wide
	local under = content > H - up - room
	if st.under ~= under or st.up ~= up then
		st.under, st.up = under, up
		ns.RenderPanelArt(panel)
	end
end

-- The chain's panel is as high as its steps, so its picture has this much under them (none picked: nothing).
function ns.ChainFootRoom()
	return ns.Tex("chainFoot", "look") == "none" and 0 or L.foots.room * L.wing.w / L.tex.wide
end

-- Settings > Textures' picture at the chain's foot: the panel takes its room, or gives it back.
function ns.RenderChainFoot()
	ns.RenderPanelArt("chain")
	ns.RenderTray()
end

----------------------------------------
-- Drawing
----------------------------------------
-- The maps' places in the picture, two by two, and where each lies.
local MAPS = { { "cast", 1, 1, LEVEL.cast }, { "shape", 0, 0, LEVEL.shape }, { "up", 1, 0, LEVEL.slope },
	{ "down", 0, 1, LEVEL.slope } }
local IN = 0.5 / 512 -- half a pixel in from a map's edge: its neighbour never shows
local KEYS = {}
for _, m in ipairs(MAPS) do
	KEYS[m[1]] = { "foot_" .. m[1] .. 1, "foot_" .. m[1] .. 2 }
end

-- p: { foot, finish, shade, footStrong } beside the texture's own picks (nil: none there).
function SA.Foot(s, p)
	local A = p.foot and L.foots[p.foot]
	local st = not (s.pick or s.still) and state[s.panel] or CLEAR
	local tones = A and Logic.FootTones(p.finish, p.shade, SA.Tones(), st.under)
	-- as big as on the approved list: by the panel's width
	local grow = (s.W - L.foots.inset * s.W / L.tex.wide) / L.tex.wide
	local wide, base = L.tex.wide * grow, s.H - st.up
	for _, m in ipairs(MAPS) do
		local tone, keys = tones and tones[m[1]], KEYS[m[1]]
		if not tone then
			SA.Hide(s[keys[1]])
			SA.Hide(s[keys[2]])
		else
			local c, k = tone[1], tone[2] * p.footStrong / 100
			local u, v = m[2] / 2, m[3] / 2
			local w, h = (A.x1 - A.x0) * grow, A.h * grow
			local y = base - (A.up + A.h) * grow
			local u0, u1, v0, v1 = u + IN, u + 0.5 - IN, v + IN, v + 0.5 - IN
			if A.other then -- the cobwebs' two corners, side by side in the picture
				local half = u + 0.25
				SA.Piece(s, keys[1], m[4], A.file, A.x0 * grow, y, w, h, u0, half, v0, v1, c, k)
				SA.Piece(s, keys[2], m[4], A.file, A.other[1] * grow, y, (A.other[2] - A.other[1]) * grow, h, half, u1, v0, v1, c, k)
			else
				SA.Piece(s, keys[1], m[4], A.file, A.x0 * grow, y, w, h, u0, u1, v0, v1, c, k)
				SA.Piece(s, keys[2], m[4], A.file, wide - A.x1 * grow, y, w, h, u1, u0, v0, v1, c, k)
			end
		end
	end
end
