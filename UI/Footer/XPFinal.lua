-- Clean Quest Log: the painted themes' XP bar, the XP bar FINAL (THEMES-PLAN.md 8.4; ..\CQL-session-prompts\
-- 10-xp-bar\final\FINAL.md, the mock's rail8 with "thick", "crest" and the game's colours), on the footer's frame
-- plate in place of classic's bar (UI/Footer/XPBar.lua, which calls ns.RenderXPF while a painted theme is picked).
-- Built the first time it is shown, so classic's frame tree is today's. Numbers: Logic.XPBar, Logic.XPTip5,
-- Logic.XPCentre (UI/Footer/XPRules.lua); boxes: Layout.xpf; colours: C.xpf*.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"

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

function ns.BuildXPF()
	local f = ns.frame
	local P, X = L.xpf.fill, L.xpf
	local Y = {}
	F.xpf = Y
	local root = CreateFrame("Frame", nil, F.footer)
	Y.root = root
	root:SetAllPoints(F.footer)
	root:EnableMouse(false)

	-- The channel and what is drawn in it, in the mock's order (all inside the fill box, under the rim)
	Y.channel = tex(root, "BACKGROUND", 0)
	Y.channel:SetColorTexture(C.xpfChannel[1], C.xpfChannel[2], C.xpfChannel[3], 1)
	ns.Place(Y.channel, f, P.x, P.y, P.bw + P.notch, P.f)
	Y.purple = tex(root, "BORDER", 0)
	Y.blue = tex(root, "BORDER", 1)
	Y.ghost = tex(root, "ARTWORK", 0)
	Y.dash = {}
	for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local t = tex(root, "ARTWORK", 1)
		t:SetTexture(ns.MEDIA .. "Dash", "REPEAT", "REPEAT")
		t.side = side
		Y.dash[i] = t
	end
	Y.notch = tex(root, "ARTWORK", 1)
	Y.sparkL = tex(root, "ARTWORK", 2)
	Y.sparkR = tex(root, "ARTWORK", 2)
	local sp, clear = C.xpfSpark, { C.xpfSpark[1], C.xpfSpark[2], C.xpfSpark[3], 0 }
	hgrad(Y.sparkL, clear, sp)
	hgrad(Y.sparkR, sp, clear)
	Y.stone = tex(root, "ARTWORK", 3)
	Y.divs = {}
	for i = 1, 19 do
		local t = tex(root, "ARTWORK", 4)
		inFill(t, P.bw * i / 20 - X.div / 2, 0, X.div, P.f)
		Y.divs[i] = t
	end

	-- The rim (one piece), the lit crest's halo, the crest, the dashed diamond, the core, the centre text
	local top = CreateFrame("Frame", nil, root)
	Y.top = top
	top:SetAllPoints(root)
	top:EnableMouse(false)
	Y.rim = tex(top, "BACKGROUND", 0)
	ns.PlaceBox(Y.rim, f, X.rim)
	local function centred(t, size)
		ns.Place(t, f, X.crest.x - size / 2, X.crest.y - size / 2, size, size)
	end
	Y.halo = tex(top, "BORDER", 0)
	Y.halo:SetBlendMode("ADD")
	centred(Y.halo, X.halo)
	Y.crest = tex(top, "ARTWORK", 0)
	centred(Y.crest, X.crest.size)
	Y.diamondFill = tex(top, "OVERLAY", 0)
	centred(Y.diamondFill, X.diamond)
	Y.diamond = tex(top, "OVERLAY", 1)
	centred(Y.diamond, X.diamond)
	Y.core = tex(top, "OVERLAY", 2)
	Y.core:SetBlendMode("ADD")
	centred(Y.core, X.core)
	Y.text = ns.Text(top, X.font, C.white, nil, "OVERLAY")
	Y.text:SetJustifyH("CENTER")
	if Y.text.SetFont and Y.text.GetFont then
		local file, size = Y.text:GetFont()
		if file then
			Y.text:SetFont(file, size, "OUTLINE") -- the mock's OLS: the OUTLINE font flag
		end
	end
	Y.text:ClearAllPoints()
	Y.text:SetPoint("CENTER", f, "TOPLEFT", U(P.x + P.bw / 2), -U(P.y + P.f / 2))

	-- Hover: the whole bar shows the bar's tooltip; the ready (blue / green) segment its own, above it
	local hit = CreateFrame("Frame", nil, top)
	Y.hit = hit
	ns.Place(hit, f, X.rim.x, P.y - 4, X.crest.x + X.crest.size / 2 - X.rim.x, P.f + 8)
	hit:EnableMouse(true)
	hit:SetScript("OnEnter", function(self)
		ns.XPTooltip5(self)
	end)
	hit:SetScript("OnLeave", GameTooltip_Hide)
	local ready = CreateFrame("Frame", nil, hit)
	Y.readyHit = ready
	ready:EnableMouse(true)
	ready:Hide()
	ready:SetScript("OnEnter", function(self)
		ns.ReadyTooltip(self)
	end)
	ready:SetScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(top)
	ns.LevelNew(hit)
	ns.LevelNew(ready)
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

function ns.RenderXPF()
	local M = ns.M
	local Y = F.xpf
	local P, X = L.xpf.fill, L.xpf
	local q = selected()
	local o = Logic.XPBar(M.player, M.readyXP, M.readyN, q, P.bw, P.f / 2, X.minSeg)
	Y.d = o
	local dir = ns.THEMES[(ns.Theme())].dir
	local function ext(a, b) -- a segment that reaches the crest fills the notch (the crest covers its point)
		return b >= P.bw - 0.01 and (b - a + P.notch) or (b - a)
	end
	local cap = o.capped
	local on = o.levelUp and not cap

	Y.purple:Hide()
	Y.blue:Hide()
	Y.ghost:Hide()
	Y.notch:Hide()
	Y.sparkL:Hide()
	Y.sparkR:Hide()
	Y.stone:Hide()
	Y.readyHit:Hide()
	for _, t in ipairs(Y.dash) do
		t:Hide()
	end
	if not cap then
		if o.c > 0 then
			Y.purple:SetTexture(dir .. "xp_fill_p")
			inFill(Y.purple, 0, 0, ext(0, o.c), P.f)
		end
		if o.r - o.c > 0 then
			Y.blue:SetTexture(dir .. (o.levelUp and "xp_fill_g" or "xp_fill_b"))
			inFill(Y.blue, o.c, 0, ext(o.c, o.r), P.f)
			inFill(Y.readyHit, o.c, 0, o.r - o.c, P.f)
		end
		local q5 = o.ol
		if q5 then
			local dc = q5.green and C.xpfDashGreen or C.dash
			local gf = q5.green and C.xpfGhostGreen or C.xpfGhost
			local toCrest = q5.s1 >= P.bw - 0.01
			local x1 = toCrest and (P.bw + P.notch - 0.7) or q5.s1
			local w = x1 - q5.s0
			Y.ghost:SetColorTexture(gf[1], gf[2], gf[3], gf[4])
			inFill(Y.ghost, q5.s0, 0, toCrest and (P.bw + P.notch - q5.s0) or w, P.f)
			local lw = X.dash
			for _, t in ipairs(Y.dash) do
				t:SetVertexColor(dc[1], dc[2], dc[3], 1)
				if t.side == "TOP" or t.side == "BOTTOM" then
					inFill(t, q5.s0, t.side == "TOP" and 0 or (P.f - lw), w, lw)
					t:SetTexCoord(0, w / 6, 0, 1)
				elseif t.side == "LEFT" or not toCrest then
					inFill(t, t.side == "LEFT" and q5.s0 or (q5.s1 - lw), 0, lw, P.f)
					t:SetTexCoord(0, 0, P.f / 6, 0, 0, 1, P.f / 6, 1)
				end
			end
			if toCrest then
				Y.notch:SetTexture(dir .. "xp_notch")
				Y.notch:SetVertexColor(dc[1], dc[2], dc[3], 1)
				inFill(Y.notch, P.bw, 0, P.notch, P.f)
			end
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
		Y.stone:SetTexture(dir .. "xp_stone60", "REPEAT", "CLAMP")
		Y.stone:SetTexCoord(0, (P.bw + P.notch) / X.stone, 0, 1)
		inFill(Y.stone, 0, 0, P.bw + P.notch, P.f)
	end
	for _, t in ipairs(Y.divs) do
		t:SetTexture(dir .. "xp_div")
	end
	Y.rim:SetTexture(dir .. (cap and "xp_rim60" or "xp_rim"))
	Y.crest:SetTexture(dir .. (cap and "xp_crest_s60" or (on and "xp_crest_on" or "xp_crest_off")))
	Y.halo:SetTexture(dir .. "xp_halo")
	Y.core:SetTexture(dir .. "xp_core")
	Y.halo:SetShown(on)
	Y.core:SetShown(on)
	local dia = o.ghostLevel and not on and not cap
	Y.diamondFill:SetTexture(dir .. "xp_diamond_fill")
	Y.diamondFill:SetVertexColor(C.xpfDiamond[1], C.xpfDiamond[2], C.xpfDiamond[3], C.xpfDiamond[4])
	Y.diamond:SetTexture(dir .. "xp_diamond")
	Y.diamond:SetVertexColor(C.xpfDashGreen[1], C.xpfDashGreen[2], C.xpfDashGreen[3], 1)
	Y.diamondFill:SetShown(dia)
	Y.diamond:SetShown(dia)
	local s = {}
	for i, part in ipairs(Logic.XPCentre(M.player, o)) do
		s[i] = code(CENTRE[part[2]]) .. part[1] .. "|r"
	end
	Y.text:SetText(table.concat(s))
end
