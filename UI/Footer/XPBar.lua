-- Clean Quest Log: the XP bar, the window's only one, inlaid in the footer: the fill runs from the frame's left edge
-- to the crest (centred on the C2 border), with the game's XP bar's posts between segments. Tooltip: XPTips.lua;
-- numbers: XPRules.lua; boxes: Layout.xpf; art: Media/Themes/default/.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"
local DIR = ns.MEDIA .. "Themes\\default\\"

local U = ns.U

----------------------------------------
-- Building
----------------------------------------
local function tex(parent, layer, sub)
	return parent:CreateTexture(nil, layer, nil, sub)
end

local function hgrad(t, a, b)
	t:SetTexture(W8)
	local ok = CreateColor and pcall(t.SetGradient, t, "HORIZONTAL", CreateColor(a[1], a[2], a[3], a[4]),
		CreateColor(b[1], b[2], b[3], b[4]))
	if not ok and t.SetGradientAlpha then
		pcall(t.SetGradientAlpha, t, "HORIZONTAL", a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
	end
end

-- Places a region by fill-box units (x from the channel's left end, y down from its top).
local function inFill(region, x, y, w, h)
	local P = L.xpf.fill
	ns.Place(region, ns.frame, P.x + x, P.y + y, w, h)
	region:Show()
end

local function showText(Y)
	Y.text:SetShown(Y.hover and true or false)
end

-- Places what follows the length: channel, marks (two teeth, from the seam above and the frame's rail below), crest,
-- glows, text, hit frame. Y.bw runs to where the crest's diamond crosses the middle of a top tooth's part in the
-- fill, so the last segment looks as long as the others; the fill past it stays under the crest's side.
local function place(Y)
	local f, P, X, Wl = ns.frame, L.xpf.fill, L.xpf, L.xpf.well
	local cx = X.crest.x
	local px = ns.XPPixel()
	local T = X.post
	local pw = T.px * px
	local mid = Wl.y + (T.reach - T.top) * px / 2
	local bw = P.bw + math.abs(X.crest.y - mid)
	Y.bw, Y.cx = bw, cx
	ns.Place(Y.channel, f, P.x, Wl.y, cx - P.x, Wl.h)
	for i, post in ipairs(Y.posts) do
		local x = P.x + bw * i / X.segs - pw / 2
		ns.Place(post.top, f, x, Wl.y - T.top * px, pw, pw)
		ns.Place(post.bot, f, x, Wl.y + Wl.h + T.bot * px - pw, pw, pw)
	end
	for _, c in ipairs({ { Y.halo, X.halo }, { Y.crest, X.crest.size }, { Y.diamondFill, X.diamond }, { Y.core, X.core },
		{ Y.pulse, X.pulse } }) do
		local shown = c[1]:IsShown()
		ns.Place(c[1], f, cx - c[2] / 2, X.crest.y - c[2] / 2, c[2], c[2])
		c[1]:SetShown(shown)
	end
	Y.text:ClearAllPoints()
	Y.text:SetPoint("CENTER", f, "TOPLEFT", U(P.x + bw / 2), -U(P.y + P.f / 2))
	ns.Place(Y.hit, f, P.x, P.y - 3, cx + X.crest.size / 2 - P.x, P.f + 6)
end

-- The fill's layers on root, bottom up: channel, the purple and blue parts, ghost, glint and sweep, dashes, sparks,
-- stone.
local function buildFill(Y, root)
	Y.channel = tex(root, "BACKGROUND", 0)
	Y.channel:SetColorTexture(C.xpfChannel[1], C.xpfChannel[2], C.xpfChannel[3], 1)
	Y.purple = tex(root, "BORDER", 0)
	Y.blue = tex(root, "BORDER", 1)
	Y.ghost = tex(root, "ARTWORK", 0)
	-- Glint and level sweep (xp_glint band, tinted), clipped to the part; over the fill, under the dashes
	Y.glint = tex(root, "BORDER", 2)
	Y.glint:SetBlendMode("ADD")
	Y.sweep = tex(root, "BORDER", 2)
	Y.sweep:SetBlendMode("ADD")
	Y.dash = {}
	Y.sparkL = tex(root, "ARTWORK", 2)
	Y.sparkR = tex(root, "ARTWORK", 2)
	local sp, clear = C.xpfSpark, { C.xpfSpark[1], C.xpfSpark[2], C.xpfSpark[3], 0 }
	hgrad(Y.sparkL, clear, sp)
	hgrad(Y.sparkR, sp, clear)
	Y.stone = tex(root, "ARTWORK", 3)
end

-- Over the fill on top: the posts, the crest's layers and the centre text (outlined).
local function buildCrest(Y, top)
	local X = L.xpf
	Y.posts = {}
	for i = 1, L.xpf.segs - 1 do
		local post = { top = tex(top, "BACKGROUND", 1), bot = tex(top, "BACKGROUND", 1) }
		post.top:SetTexture(DIR .. "xp_tooth_seam")
		post.bot:SetTexture(DIR .. "xp_tooth_rail")
		Y.posts[i] = post
	end
	Y.halo = tex(top, "BORDER", 0)
	Y.halo:SetBlendMode("ADD")
	Y.crest = tex(top, "ARTWORK", 0)
	Y.diamondFill = tex(top, "OVERLAY", 0)
	Y.dia = {}
	Y.core = tex(top, "OVERLAY", 2)
	Y.core:SetBlendMode("ADD")
	Y.pulse = tex(top, "OVERLAY", 3)
	Y.pulse:SetBlendMode("ADD")
	Y.text = ns.Text(top, X.font, C.white, nil, "OVERLAY")
	Y.text:SetJustifyH("CENTER")
	if Y.text.SetFont and Y.text.GetFont then
		local file, size = Y.text:GetFont()
		if file then
			Y.text:SetFont(file, size, "OUTLINE")
		end
	end
end

-- Hover: the hit frame owns one tooltip, lit by the part under the pointer (readyHit, selHit; ns.XPHover).
-- Returns hit, ready, sel.
local function buildHit(Y, top)
	local hit = CreateFrame("Frame", nil, top)
	Y.hit = hit
	hit:EnableMouse(true)
	local ready = CreateFrame("Frame", nil, hit)
	Y.readyHit = ready
	ready:Hide()
	ready:EnableMouse(false)
	local sel = CreateFrame("Frame", nil, hit)
	Y.selHit = sel
	sel:Hide()
	sel:EnableMouse(false)
	ns.XPHover(hit, {
		spans = function()
			return { ns.XPSpan("sel", sel), ns.XPSpan("ready", ready) }
		end,
		show = function(self, key)
			ns.XPTooltip5(self, key == "bar" and "cur" or key)
		end,
		enter = function()
			Y.hover = true
			showText(Y)
		end,
		leave = function()
			Y.hover = false
			showText(Y)
			ns.XPTipHiHide()
		end,
	})
	return hit, ready, sel
end

function ns.BuildXPF()
	local f = ns.frame
	local Y = {}
	F.xpf = Y
	local root = CreateFrame("Frame", nil, F.footer)
	Y.root = root
	root:SetAllPoints(F.footer)
	root:EnableMouse(false)
	buildFill(Y, root)
	local top = CreateFrame("Frame", nil, root)
	Y.top = top
	top:SetAllPoints(root)
	top:EnableMouse(false)
	buildCrest(Y, top)
	local hit, ready, sel = buildHit(Y, top)
	Y.fx = CreateFrame("Frame", nil, root)
	ns.LevelNew(top)
	ns.LevelNew(hit)
	ns.LevelNew(ready)
	ns.LevelNew(sel)
	place(Y)
	-- The crest sits astride the footer seam and the frame's lip: top layer over both (L+22, as ns.ApplyLevels).
	ns.SetTreeLevel(top, f:GetFrameLevel() + 22)
end

----------------------------------------
-- Rendering: every part set or hidden each call
----------------------------------------
local function selected()
	local M, S = ns.M, ns.S
	return M and S.sel and M.byId[S.sel] or nil
end

local function code(c)
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end

local CENTRE = { white = C.white, tag = C.xpfTag, green = C.xpfDashGreen, max = C.xpfMax }

-- t.off: hidden here last frame (motion runs every frame; an idle bar's bands stay hidden without a call).
local function band(t, b, c)
	if not b then
		if not t.off then
			t:Hide()
			t.off = true
		end
		return
	end
	t.off = false
	inFill(t, b.x0, 0, b.x1 - b.x0, L.xpf.fill.f)
	t:SetTexCoord(b.u0, b.u1, 0, 1)
	t:SetVertexColor(c[1], c[2], c[3], c[4] * b.a)
end

local function motion(Y, now)
	local m = Logic.XPMotion(now, Y.d, Y.readyW or 0, L.xpf.glint, L.xpf.sweep)
	if m.march then
		ns.XPDashMarch(Y.dash, m.march)
		ns.XPDashMarch(Y.dia, m.march)
		if (Y.dia.n or 0) > 0 then
			local c, br = C.xpfDiamond, L.xpf.breath
			local b = 0.5 - 0.5 * math.cos(2 * math.pi * m.march)
			Y.diamondFill:SetVertexColor(c[1], c[2], c[3], c[4] * (br[1] + (br[2] - br[1]) * b))
		end
	end
	band(Y.glint, m.glint, C.xpfGlint)
	band(Y.sweep, m.sweep, C.xpfSweep)
	if Y.pulseOn ~= (m.pulse ~= nil) then
		Y.pulseOn = m.pulse ~= nil
		Y.pulse:SetShown(Y.pulseOn)
	end
	if m.pulse then
		Y.pulse:SetAlpha(m.pulse)
	end
end

-- The selected quest's part q5 (Logic.XPBar's ol): its fill and its dashes along an open path half a stroke in (the
-- end's stroke runs half a stroke past top and bottom so corners are square; the notch's V rounds its point).
local function loop(Y, q5, toCrest)
	local P, X = L.xpf.fill, L.xpf
	local s, e = ns.XPStroke(P.f)
	local h = s / 2
	local dc = q5.green and C.xpfDashGreen or C.xpfDash
	local gf = q5.green and C.xpfGhostGreen or C.xpfGhost
	local bw = Y.bw
	local x0, xe = q5.s0, toCrest and (bw + P.notch) or q5.s1
	if xe - x0 > 0.01 and not q5.over then -- over the blue: the dashes only, no ghost fill
		Y.ghost:SetColorTexture(gf[1], gf[2], gf[3], gf[4])
		inFill(Y.ghost, x0, 0, xe - x0, P.f)
	end
	local pts
	if toCrest then
		local endX = bw + P.notch - 1.4 * h
		pts = { { x0, e + h }, { endX, e + h, 1 }, { bw + 1.4 * h, P.f / 2, 1 }, { endX, P.f - e - h, 1 },
			{ x0, P.f - e - h } }
	else
		local xr = math.max(x0 + 0.01, xe - e - h)
		pts = { { x0, e + h }, { xr, e + h }, { xr, e }, { xr, P.f - e }, { xr, P.f - e - h }, { x0, P.f - e - h } }
	end
	ns.XPDashPath(Y.dash, Y.root, "ARTWORK", 1, Logic.RoundPath(pts, X.arc, true), P.x, P.y, s, X.period, dc)
	Y.dashN = Y.dash.n
end

-- When the selected quest would level you (crest not lit yet): the crest's diamond, green fill and dashes going round
-- it clockwise, the period a whole number of dashes so the loop has no seam.
local function diamond(Y, on)
	local X = L.xpf
	Y.diamondFill:SetShown(on)
	if not on then
		ns.XPDashPath(Y.dia, Y.top, "OVERLAY", 1, {}, 0, 0)
		return
	end
	Y.diamondFill:SetTexture(DIR .. "xp_diamond_fill")
	local d, s = X.diamond / 2 - 1, ns.XPStroke(L.xpf.fill.f)
	local path, len = Logic.RoundPath({ { 0, -d, 1 }, { d, 0, 1 }, { 0, d, 1 }, { -d, 0, 1 } }, X.arc)
	local per = len / math.max(1, math.floor(len / X.period + 0.5))
	ns.XPDashPath(Y.dia, Y.top, "OVERLAY", 1, path, Y.cx, X.crest.y, s, per, C.xpfDashGreen)
end

local function tick()
	local Y = F.xpf
	if Y and Y.d then
		motion(Y, GetTime())
	end
end

function ns.RenderXPF()
	local M = ns.M
	local Y = F.xpf
	local P, X = L.xpf.fill, L.xpf
	local q = selected()
	place(Y)
	local bw = Y.bw
	local o = Logic.XPBar(M.player, M.readyXP, M.readyN, q, bw, ns.XPPixel(), X.minSeg)
	Y.d = o
	local function ext(a, b) -- a segment that reaches the crest fills the notch (the crest covers its point)
		return b >= bw - 0.01 and (b - a + P.notch) or (b - a)
	end
	local cap = o.capped
	local on = o.levelUp and not cap

	Y.purple:Hide()
	Y.blue:Hide()
	Y.ghost:Hide()
	Y.sparkL:Hide()
	Y.sparkR:Hide()
	Y.stone:Hide()
	Y.readyHit:Hide()
	Y.selHit:Hide()
	Y.readyW = 0
	for _, t in ipairs(Y.dash) do
		t:Hide()
	end
	Y.dash.n, Y.dashN = 0, 0
	if not cap then
		if o.c > 0 then
			Y.purple:SetTexture(DIR .. "xp_fill_p")
			inFill(Y.purple, 0, 0, ext(0, o.c), P.f)
		end
		if o.r - o.c > 0 then
			local img = DIR .. (o.levelUp and "xp_fill_g" or "xp_fill_i")
			Y.blue:SetTexture(img)
			Y.readyW = ext(o.c, o.r)
			inFill(Y.blue, o.c, 0, Y.readyW, P.f)
			inFill(Y.readyHit, o.c, 0, o.r - o.c, P.f)
		end
		local q5 = o.ol
		if q5 then
			-- The dashes: 1.7 wide, 3.6 on, 2.4 off (xp_dash tile), round one loop the motion turns clockwise
			local toCrest = q5.s1 >= bw - 0.01
			loop(Y, q5, toCrest)
			inFill(Y.selHit, q5.s0, 0, (toCrest and (bw + P.notch) or q5.s1) - q5.s0, P.f)
		end
		if ns.Idea("spark") and o.c > P.f / 2 then
			local h = X.spark / 2
			Y.sparkL:SetTexture(W8)
			hgrad(Y.sparkL, { C.xpfSpark[1], C.xpfSpark[2], C.xpfSpark[3], 0 }, C.xpfSpark)
			inFill(Y.sparkL, o.c - h, 0, h, P.f)
			hgrad(Y.sparkR, C.xpfSpark, { C.xpfSpark[1], C.xpfSpark[2], C.xpfSpark[3], 0 })
			inFill(Y.sparkR, o.c, 0, h, P.f)
		end
	else
		Y.stone:SetTexture(DIR .. "xp_stone60", "REPEAT", "CLAMP")
		Y.stone:SetTexCoord(0, (bw + P.notch) / X.stone, 0, 1)
		inFill(Y.stone, 0, 0, bw + P.notch, P.f)
	end
	Y.crest:SetTexture(DIR .. (cap and "xp_crest_s60" or (on and "xp_crest_on" or "xp_crest_off")))
	Y.halo:SetTexture(DIR .. "xp_halo")
	Y.core:SetTexture(DIR .. "xp_core")
	Y.pulse:SetTexture(DIR .. "xp_pulse")
	Y.glint:SetTexture(DIR .. "xp_glint")
	Y.sweep:SetTexture(DIR .. "xp_glint")
	Y.halo:SetShown(on)
	Y.core:SetShown(on)
	diamond(Y, o.ghostLevel and not on and not cap and true or false)
	local s = {}
	for i, part in ipairs(Logic.XPCentre(M.player, o)) do
		s[i] = code(CENTRE[part[2]]) .. part[1] .. "|r"
	end
	Y.text:SetText(table.concat(s))
	showText(Y)
	local moves = not cap and (o.ol ~= nil or Y.readyW > 0)
	motion(Y, GetTime())
	Y.fx:SetScript("OnUpdate", moves and tick or nil)
end

----------------------------------------
-- The entry point
----------------------------------------
function ns.RenderXP()
	if not ns.M then
		return
	end
	if not F.xpf then
		ns.BuildXPF()
	end
	F.xpf.root:Show()
	ns.RenderXPF()
end
