-- Clean Quest Log: the XP bar FINAL (docs/history/THEMES-PLAN.md 8.4; ..\CQL-session-prompts\10-xp-bar\final\FINAL.md), the
-- window's only XP bar, inlaid in its foot since the footer round's F6 (12 Dec) and rebuilt 13 Dec
-- to fill the footer's section on its own: the channel is the whole section, the fill seated in it from the frame's
-- left edge to the crest, whose centre sits on C2's (open or shut), and the game's XP bar's posts between the segments,
-- the well's full height. Design round build D: X3 Ice, the level moment, R4's text on hover, T1
-- (UI/Footer/XPTips.lua); the dashes glide round the right end (Logic.RoundPath, Logic.Stripe). Numbers:
-- UI/Footer/XPRules.lua; boxes: Layout.xpf. The art is in Media/Themes/default/ (the painted theme's folder; the
-- theme itself went 13 Dec 2026).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"
local DIR = ns.MEDIA .. "Themes\\default\\" -- the bar's art

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------------------------------
local function tex(parent, layer, sub)
	return parent:CreateTexture(nil, layer, nil, sub)
end

-- A horizontal gradient between two RGBA colours (the spark's halves).
local function hgrad(t, a, b)
	t:SetTexture(W8)
	local ok = CreateColor and pcall(t.SetGradient, t, "HORIZONTAL", CreateColor(a[1], a[2], a[3], a[4]),
		CreateColor(b[1], b[2], b[3], b[4]))
	if not ok and t.SetGradientAlpha then
		pcall(t.SetGradientAlpha, t, "HORIZONTAL", a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
	end
end

-- Places a region by fill-box units (x along the channel from its left end, y down from its top).
local function inFill(region, x, y, w, h)
	local P = L.xpf.fill
	ns.Place(region, ns.frame, P.x + x, P.y + y, w, h)
	region:Show()
end

-- R4: the centre text shows only while the pointer is on the bar (Y.hover); no plate under it (the user, 12 Dec).
local function showText(Y)
	Y.text:SetShown(Y.hover and true or false)
end

-- Places what follows the length: the channel (the well), the marks, the crest and its glows, the centre text, the
-- hit frame. A mark is two teeth (the intervals round 3, the user's "Smooth wedge"): one grown out of the seam above,
-- its image's top on the seam's dark line, one out of the frame's rail below, its image's bottom on the rail's top;
-- each its art's own size in screen pixels, so all of them draw alike at any width. The bar's length (Y.bw, what
-- Logic.XPBar fills) runs to where the crest's outline (a diamond, 45 degree sides) crosses the middle of a top
-- tooth's part in the fill, not to its point: the last segment is then as long as the others where the eye compares
-- them (the intervals round, 13 Dec: the last mark was the crest's point, so the last segment looked a mark short).
-- The fill past the point stays under the crest's side.
local function place(Y)
	local f, P, X, Wl = ns.frame, L.xpf.fill, L.xpf, L.xpf.well
	local cx = X.crest.x -- one place, open or shut (the user, 12 Dec)
	local px = ns.XPPixel()
	local T = X.post
	local pw = T.px * px
	local mid = Wl.y + (T.reach - T.top) * px / 2 -- the middle of a top tooth's part below the seam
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

function ns.BuildXPF()
	local f = ns.frame
	local X = L.xpf
	local Y = {}
	F.xpf = Y
	local root = CreateFrame("Frame", nil, F.footer)
	Y.root = root
	root:SetAllPoints(F.footer)
	root:EnableMouse(false)

	-- The channel and what is drawn in it, in the mock's order
	Y.channel = tex(root, "BACKGROUND", 0) -- placed by place, as everything that follows the length
	Y.channel:SetColorTexture(C.xpfChannel[1], C.xpfChannel[2], C.xpfChannel[3], 1)
	Y.purple = tex(root, "BORDER", 0)
	Y.blue = tex(root, "BORDER", 1)
	Y.ghost = tex(root, "ARTWORK", 0)
	-- X3's calm glint on the ready part and the level moment's sweep (the theme's xp_glint band, tinted), clipped to
	-- the part by their texture coordinates; drawn over the fill, under the dashes (dr.js DRV.fill)
	Y.glint = tex(root, "BORDER", 2)
	Y.glint:SetBlendMode("ADD")
	Y.sweep = tex(root, "BORDER", 2)
	Y.sweep:SetBlendMode("ADD")
	Y.dash = {} -- the selected quest's dashes' pieces (loop, ns.XPDashPath)
	Y.sparkL = tex(root, "ARTWORK", 2)
	Y.sparkR = tex(root, "ARTWORK", 2)
	local sp, clear = C.xpfSpark, { C.xpfSpark[1], C.xpfSpark[2], C.xpfSpark[3], 0 }
	hgrad(Y.sparkL, clear, sp)
	hgrad(Y.sparkR, sp, clear)
	Y.stone = tex(root, "ARTWORK", 3)
	-- The lit crest's halo, the crest, the diamond's fill (its dashes: diamond), the core, the text
	local top = CreateFrame("Frame", nil, root)
	Y.top = top
	top:SetAllPoints(root)
	top:EnableMouse(false)
	-- the marks: their teeth on the top layer, over the seam, the frame's rail and every part of the bar (the fill,
	-- the ice, the dashes, the empty channel), under the crest and its halo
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
	Y.dia = {} -- its dashes' pieces (diamond, ns.XPDashPath)
	Y.core = tex(top, "OVERLAY", 2)
	Y.core:SetBlendMode("ADD")
	Y.pulse = tex(top, "OVERLAY", 3) -- the level moment: the lit crest warms once as the sweep lands (.cpulse)
	Y.pulse:SetBlendMode("ADD")
	-- R4: the centre text shows only while the pointer is on the bar
	Y.text = ns.Text(top, X.font, C.white, nil, "OVERLAY")
	Y.text:SetJustifyH("CENTER")
	if Y.text.SetFont and Y.text.GetFont then
		local file, size = Y.text:GetFont()
		if file then
			Y.text:SetFont(file, size, "OUTLINE") -- the mock's OLS: the OUTLINE font flag
		end
	end

	-- Hover: one owner, the bar's hit frame, one tooltip (T1) lit by the part under the pointer (readyHit, selHit: boxes
	-- with no mouse of their own; ns.XPHover). The centre text shows while the pointer is on the bar (R4).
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
	-- The motion (X3's dashes and glint, the level moment): one OnUpdate, set only while something moves; a frame's
	-- OnUpdate runs only while it is shown, so never while the bar or the window is hidden
	Y.fx = CreateFrame("Frame", nil, root)
	ns.LevelNew(top)
	ns.LevelNew(hit)
	ns.LevelNew(ready)
	ns.LevelNew(sel)
	place(Y)
	-- F6: the crest sits astride the footer seam and the frame's lip, so the top layer goes over both (L+22, as
	-- ns.ApplyLevels sets it from then on)
	ns.SetTreeLevel(top, f:GetFrameLevel() + 22)
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering: every part set or hidden on every call, so no state leaves anything behind
------------------------------------------------------------------------------------------------------------------------
local function selected()
	local M, S = ns.M, ns.S
	return M and S.sel and M.byId[S.sel] or nil
end

local function code(c)
	return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
		math.floor(c[3] * 255 + 0.5))
end

local CENTRE = { white = C.white, tag = C.xpfTag, green = C.xpfDashGreen, max = C.xpfMax }

-- A moving band (Logic.XPMotion's glint or sweep) over the fill, tinted c with its opacity, or hidden.
local function band(t, b, c)
	if not b then
		t:Hide()
		return
	end
	inFill(t, b.x0, 0, b.x1 - b.x0, L.xpf.fill.f)
	t:SetTexCoord(b.u0, b.u1, 0, 1)
	t:SetVertexColor(c[1], c[2], c[3], c[4] * b.a)
end

-- One frame of the motion at time now: the dashes flow (one period in 2.3 s, on round the corners and the crest's
-- diamond, its fill breathing on the beat); the glint or the level sweep crosses the ready part; the crest's pulse.
local function motion(Y, now)
	local m = Logic.XPMotion(now, Y.d, Y.readyW or 0, L.xpf.glint, L.xpf.sweep)
	if m.march then
		ns.XPDashMarch(Y.dash, m.march)
		ns.XPDashMarch(Y.dia, m.march)
		if (Y.dia.n or 0) > 0 then
			local c, br = C.xpfDiamond, L.xpf.breath
			local b = 0.5 - 0.5 * math.cos(2 * math.pi * m.march) -- 0, up to 1 mid-beat, back
			Y.diamondFill:SetVertexColor(c[1], c[2], c[3], c[4] * (br[1] + (br[2] - br[1]) * b))
		end
	end
	band(Y.glint, m.glint, C.xpfGlint)
	band(Y.sweep, m.sweep, C.xpfSweep)
	Y.pulse:SetShown(m.pulse ~= nil)
	if m.pulse then
		Y.pulse:SetAlpha(m.pulse)
	end
end

-- The selected quest's part q5 (Logic.XPBar's ol): its fill, a plain box (square ends, 13 Dec), and the dashes along
-- one open path half a stroke in: the top, the right end and the bottom, its corners square (the right end's stroke
-- runs half a stroke past the top and the bottom, so each corner's outer square is drawn; at the crest the notch's V
-- rounds its point).
-- Laid by ns.XPDashPath (UI/Footer/XPDash.lua); the stroke (ns.XPStroke) whole pixels, the rows a whole number apart.
local function loop(Y, q5, toCrest)
	local P, X = L.xpf.fill, L.xpf
	local s, e = ns.XPStroke(P.f)
	local h = s / 2
	local dc = q5.green and C.xpfDashGreen or C.xpfDash
	local gf = q5.green and C.xpfGhostGreen or C.xpfGhost
	local bw = Y.bw
	local x0, xe = q5.s0, toCrest and (bw + P.notch) or q5.s1
	-- square ends (the intervals round, 13 Dec: "no rounded ends"): the ghost fill a plain box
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

-- When the selected quest would level you (and the crest is not lit already): the crest's diamond, its green fill
-- (breathing, motion) and its dashes going round it clockwise with the bar's, its corners slightly rounded. The
-- period is stretched to a whole number of dashes round it, so the loop has no seam (the user's pick, 12 Dec).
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
	place(Y) -- the posts' whole pixels follow the screen's scale
	local bw = Y.bw
	-- the end clamp one screen pixel (square ends): a little XP shows at once and grows (it was half the fill's height)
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
			-- X3 Ice; when the ready XP levels you plain green from the start (the user's level moment, 12 Dec)
			local img = DIR .. (o.levelUp and "xp_fill_g" or "xp_fill_i")
			Y.blue:SetTexture(img)
			Y.readyW = ext(o.c, o.r)
			inFill(Y.blue, o.c, 0, Y.readyW, P.f)
			inFill(Y.readyHit, o.c, 0, o.r - o.c, P.f)
		end
		local q5 = o.ol
		if q5 then
			-- X3's dashes: 1.7 wide, 3.6 on and 2.4 off (the xp_dash tile), round one rounded loop (loop) that the
			-- motion turns clockwise: along the top toward the crest, back along the bottom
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
		-- Level 60: aged stone, the channel's tile repeated at its own size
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
	-- the motion: drawn once now, then every frame while anything moves (the dashes, the ready part's glint or sweep)
	local moves = not cap and (o.ol ~= nil or Y.readyW > 0)
	motion(Y, GetTime())
	Y.fx:SetScript("OnUpdate", moves and tick or nil)
end

------------------------------------------------------------------------------------------------------------------------
-- The entry point
------------------------------------------------------------------------------------------------------------------------
-- The XP bar, built the first time it draws.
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
