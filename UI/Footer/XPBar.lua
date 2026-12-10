-- Clean Quest Log: the XP bar (PLAN.md 4.7, 4.10): fills, ticks, ring, labels, outline, spark, caps, shimmer and
-- the XP tooltip. All numbers come from Logic.XP / Logic.XPTip (renderXP 617, xpTip 646).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local W8 = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Building the bar
------------------------------------------------------------------------------------------------------------------------
local function masked(bar, mask, layer, sub)
	local t = bar:CreateTexture(nil, layer, nil, sub)
	t:AddMaskTexture(mask)
	return t
end

function ns.BuildXP()
	local f = ns.frame
	local X = {}
	F.xp = X

	-- Labels (.xpl)
	local lab = CreateFrame("Frame", nil, f)
	X.labels = lab
	ns.PlaceBox(lab, f, L.xpl)
	lab:EnableMouse(true)
	X.left = ns.Text(lab, L.xpl.font, C.xpLabel)
	X.left:SetPoint("LEFT", lab, "LEFT", U(L.xpl.inset), 0)
	X.right = ns.Text(lab, L.xpl.font, C.xpLabel)
	X.right:SetJustifyH("RIGHT")
	X.right:SetPoint("RIGHT", lab, "RIGHT", -U(L.xpl.inset), 0)
	X.mid = ns.Text(lab, L.xpl.font, C.xpMid)

	-- Bar (.xpb): one pill mask clips the background, fills and ticks.
	local bar = CreateFrame("Frame", nil, f)
	X.bar = bar
	ns.PlaceBox(bar, f, L.xpb)
	bar:EnableMouse(true)
	local mask = bar:CreateMaskTexture()
	mask:SetTexture(ns.MEDIA .. "XPBarMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(bar)
	X.mask = mask
	local bg = masked(bar, mask, "BACKGROUND", 0)
	bg:SetTexture(W8)
	bg:SetAllPoints(bar)
	local ok = CreateColor and pcall(bg.SetGradient, bg, "VERTICAL", CreateColor(C.xpBottom[1], C.xpBottom[2],
		C.xpBottom[3], 1), CreateColor(C.xpTop[1], C.xpTop[2], C.xpTop[3], 1))
	if not ok then
		pcall(bg.SetGradient, bg, "VERTICAL", C.xpBottom[1], C.xpBottom[2], C.xpBottom[3], C.xpTop[1], C.xpTop[2],
			C.xpTop[3])
	end
	local ring = bar:CreateTexture(nil, "BORDER")
	ns.Media(ring, "XPBarFrame")
	ring:SetPoint("TOPLEFT", bar, "TOPLEFT", -U(L.xpb.ring), U(L.xpb.ring))
	ring:SetSize(U(L.xpb.w + 4), U(L.xpb.h + 4))
	X.purple = masked(bar, mask, "ARTWORK", 0)
	ns.Media(X.purple, "XPPurple")
	X.blue = masked(bar, mask, "ARTWORK", 0)
	ns.Media(X.blue, "XPBlue")
	X.ticks = {}
	local n = math.floor(L.xpb.w / L.xpb.tick + 0.5)
	for i = 1, n do
		local t = masked(bar, mask, "ARTWORK", 2)
		t:SetColorTexture(0, 0, 0, 0.45) -- alpha: the tick marks
		t:SetPoint("TOPLEFT", bar, "TOPLEFT", U(i * L.xpb.tick - 1), 0)
		t:SetSize(U(1), U(L.xpb.h))
		X.ticks[i] = t
	end

	-- Shimmer: a streak through the blue (inside a clipping frame over the blue fill) and a glow around the outline.
	local clip = CreateFrame("Frame", nil, bar)
	X.clip = clip
	clip:SetClipsChildren(true)
	clip:EnableMouse(false)
	local holder = CreateFrame("Frame", nil, clip)
	holder:SetAllPoints(clip)
	holder:EnableMouse(false)
	local streak = holder:CreateTexture(nil, "OVERLAY")
	X.streak = streak
	ns.Media(streak, "XPStreak")
	streak:SetBlendMode("ADD")
	streak:SetSize(U(L.streak.w), U(L.xpb.h))
	streak:SetPoint("LEFT", holder, "LEFT", -U(L.streak.w), 0)

	-- Outline: 1-unit dashes 2.5 above and below the bar; the ghost fill when the quest isn't ready.
	local out = CreateFrame("Frame", nil, bar)
	X.outline = out
	out:EnableMouse(false)
	out.ghost = out:CreateTexture(nil, "BACKGROUND")
	out.ghost:SetColorTexture(C.xpGhost[1], C.xpGhost[2], C.xpGhost[3], 0.24) -- alpha
	out.ghost:SetPoint("TOPLEFT", U(1), -U(1))
	out.ghost:SetPoint("BOTTOMRIGHT", -U(1), U(1))
	out.dash = {}
	for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local t = out:CreateTexture(nil, "ARTWORK")
		t:SetTexture(ns.MEDIA .. "Dash", "REPEAT", "REPEAT")
		t:SetVertexColor(C.dash[1], C.dash[2], C.dash[3], 1)
		if side == "TOP" or side == "BOTTOM" then
			t:SetPoint(side .. "LEFT")
			t:SetPoint(side .. "RIGHT")
			t:SetHeight(U(1))
		else
			t:SetPoint("TOP" .. side)
			t:SetPoint("BOTTOM" .. side)
			t:SetWidth(U(1))
		end
		t.side = side
		out.dash[i] = t
	end
	local glow = CreateFrame("Frame", nil, bar)
	X.glow = glow
	glow:EnableMouse(false)
	glow:SetAlpha(0)
	local cap = 14 / 32
	glow.l = glow:CreateTexture(nil, "OVERLAY")
	glow.m = glow:CreateTexture(nil, "OVERLAY")
	glow.r = glow:CreateTexture(nil, "OVERLAY")
	for _, t in ipairs({ glow.l, glow.m, glow.r }) do
		ns.Media(t, "XPGlow")
	end
	glow.l:SetTexCoord(0, cap, 0, 1)
	glow.m:SetTexCoord(cap, 1 - cap, 0, 1)
	glow.r:SetTexCoord(1 - cap, 1, 0, 1)

	-- Spark and caps live on a frame above the mask.
	local top = CreateFrame("Frame", nil, bar)
	X.top = top
	top:SetAllPoints(bar)
	top:EnableMouse(false)
	local spark = top:CreateTexture(nil, "OVERLAY")
	X.spark = spark
	spark:SetTexture(SPARK)
	spark:SetBlendMode("ADD")
	spark:SetVertexColor(C.spark[1], C.spark[2], C.spark[3], 1)
	spark:SetSize(U(L.spark.w), U(L.spark.h))
	X.caps = {}
	for i = 1, 2 do
		local t = top:CreateTexture(nil, "OVERLAY", nil, 1)
		ns.Media(t, "XPCap")
		t:SetSize(U(L.cap.w), U(L.cap.h))
		if i == 1 then
			t:SetPoint("TOPLEFT", bar, "TOPLEFT", U(L.cap.x), -U(L.cap.y))
		else
			t:SetPoint("TOPRIGHT", bar, "TOPRIGHT", -U(L.cap.x), -U(L.cap.y))
			t:SetTexCoord(1, 0, 0, 1)
		end
		X.caps[i] = t
	end

	-- The shimmer's one looping group (5.4 s): the streak sweeps over 0-40 % (in-out); the glow flashes 38 -> 47 -> 66 %.
	local ag = bar:CreateAnimationGroup()
	X.anim = ag
	ag:SetLooping("REPEAT")
	local move = ag:CreateAnimation("Translation")
	move:SetTarget(streak)
	move:SetDuration(5.4 * 0.40)
	move:SetSmoothing("IN_OUT")
	move:SetEndDelay(5.4 * 0.60)
	move:SetOrder(1)
	X.move = move
	local up = ag:CreateAnimation("Alpha")
	up:SetTarget(glow)
	up:SetFromAlpha(0)
	up:SetToAlpha(1)
	up:SetStartDelay(5.4 * 0.38)
	up:SetDuration(5.4 * 0.09)
	up:SetSmoothing("IN_OUT")
	up:SetOrder(1)
	local down = ag:CreateAnimation("Alpha")
	down:SetTarget(glow)
	down:SetFromAlpha(1)
	down:SetToAlpha(0)
	down:SetStartDelay(5.4 * 0.47)
	down:SetDuration(5.4 * 0.19)
	down:SetSmoothing("IN_OUT")
	down:SetEndDelay(5.4 * 0.34)
	down:SetOrder(1)

	local function tip(self)
		ns.XPTooltip(self)
	end
	bar:SetScript("OnEnter", tip)
	lab:SetScript("OnEnter", tip)
	bar:SetScript("OnLeave", GameTooltip_Hide)
	lab:SetScript("OnLeave", GameTooltip_Hide)
	bar:SetScript("OnHide", function()
		ag:Stop()
	end)
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering (renderXP 617)
------------------------------------------------------------------------------------------------------------------------
local function selected()
	local M, S = ns.M, ns.S
	return M and S.sel and M.byId[S.sel] or nil
end

-- renderXP
function ns.RenderXP()
	local M = ns.M
	local X = F.xp
	if not M then
		return
	end
	local q = selected()
	local d = Logic.XP(M.player, M.readyXP, M.readyN, q)
	X.d = d
	X.left:SetText(C.code.gold .. d.left.gold .. "|r" .. d.left.rest)
	if d.right then
		X.right:SetText(d.right.plain .. C.code.ice .. d.right.ice .. "|r" .. (d.right.levelUp or ""))
	else
		X.right:SetText("")
	end
	local bar = X.bar
	for _, t in ipairs(X.caps) do
		t:SetShown(ns.Idea("caps")) -- before the max-level return, so End caps switches there too
	end
	if d.capped then
		X.purple:Hide()
		X.blue:Hide()
		X.spark:Hide()
		X.outline:Hide()
		X.glow:Hide()
		X.mid:Hide()
		X.clip:Hide()
		X.anim:Stop()
		return
	end
	X.purple:SetShown(d.c > 0)
	X.purple:ClearAllPoints()
	X.purple:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	X.purple:SetSize(U(math.max(d.c, 0.01)), U(L.xpb.h))
	X.blue:SetShown(d.blueW > 0)
	X.blue:ClearAllPoints()
	X.blue:SetPoint("TOPLEFT", bar, "TOPLEFT", U(d.c), 0)
	X.blue:SetSize(U(math.max(d.blueW, 0.01)), U(L.xpb.h))
	X.clip:ClearAllPoints()
	X.clip:SetPoint("TOPLEFT", bar, "TOPLEFT", U(d.c), 0)
	X.clip:SetSize(U(math.max(d.blueW, 0.01)), U(L.xpb.h))
	X.spark:ClearAllPoints()
	X.spark:SetPoint("TOP", bar, "TOPLEFT", U(d.c), -U(L.spark.y))
	X.spark:SetShown(ns.Idea("spark") and d.spark)
	local o = d.outline
	X.outline:SetShown(o ~= nil)
	X.mid:Hide()
	if o then
		local pad = L.outline.pad
		X.outline:ClearAllPoints()
		X.outline:SetPoint("TOPLEFT", bar, "TOPLEFT", U(o.x), U(pad))
		X.outline:SetSize(U(o.w), U(L.xpb.h + 2 * pad))
		X.outline.ghost:SetShown(o.ghost)
		for _, t in ipairs(X.outline.dash) do
			local len = (t.side == "TOP" or t.side == "BOTTOM") and o.w or (L.xpb.h + 2 * pad)
			if t.side == "TOP" or t.side == "BOTTOM" then
				t:SetTexCoord(0, len / 6, 0, 1)
			else
				t:SetTexCoord(0, 1, 0, 1)
				t:SetTexCoord(0, 0, len / 6, 0, 0, 1, len / 6, 1)
			end
		end
		-- glow box = outline expanded by 2, plus a 6-unit margin (the texture's own)
		local gw = o.w + 4 + 12
		local g = X.glow
		g:ClearAllPoints()
		g:SetPoint("TOPLEFT", bar, "TOPLEFT", U(o.x - 2 - 6), U(pad + 2 + 6.5))
		g:SetSize(U(gw), U(L.outline.glowH))
		local capW = math.min(14, gw / 2)
		g.l:ClearAllPoints()
		g.l:SetPoint("TOPLEFT")
		g.l:SetPoint("BOTTOMLEFT")
		g.l:SetWidth(U(capW))
		g.l:SetTexCoord(0, capW / 32, 0, 1)
		g.r:ClearAllPoints()
		g.r:SetPoint("TOPRIGHT")
		g.r:SetPoint("BOTTOMRIGHT")
		g.r:SetWidth(U(capW))
		g.r:SetTexCoord(1 - capW / 32, 1, 0, 1)
		g.m:ClearAllPoints()
		g.m:SetPoint("TOPLEFT", g.l, "TOPRIGHT")
		g.m:SetPoint("BOTTOMRIGHT", g.r, "BOTTOMLEFT")
		g:Show()
		-- middle label
		X.mid:SetText(d.mid)
		local lw = X.left:GetStringWidth() / L.k
		local rw = X.right:GetStringWidth() / L.k
		local mw = X.mid:GetStringWidth() / L.k
		local x = Logic.MidX(lw, rw, mw, o.s0, o.s1)
		if x then
			X.mid:ClearAllPoints()
			X.mid:SetPoint("LEFT", X.labels, "LEFT", U(x), 0)
			X.mid:Show()
		end
	else
		X.glow:Hide()
	end
	-- Shimmer: restarted on every render while shown; the only repeating motion.
	X.anim:Stop()
	X.glow:SetAlpha(0)
	local shimmer = ns.Idea("shimmer") and d.blueW > 0
	X.clip:SetShown(shimmer)
	if shimmer and ns.frame:IsShown() then
		X.move:SetOffset(U(d.blueW + L.streak.w), 0)
		X.anim:Play()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The XP tooltip (xpTip 646)
------------------------------------------------------------------------------------------------------------------------
local function swatch(r, g, b)
	return ("|T%s:9:9:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(W8, r, g, b)
end

-- xpTip as GameTooltip lines.
function ns.XPTooltip(owner)
	local M = ns.M
	if not M then
		return
	end
	local lines = Logic.XPTip(M.player, M.readyXP, M.readyN, selected())
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	local sw = { swatch(143, 28, 168), swatch(63, 199, 235), "|T" .. ns.MEDIA .. "SwatchDash:9:9|t" }
	for _, line in ipairs(lines) do
		if line.kind == "title" then
			GameTooltip:AddLine(line.key, 1, 1, 1)
		elseif line.kind == "note" then
			GameTooltip:AddLine(line.key, 0.616, 0.616, 0.616)
		else
			local key = line.swatch and (sw[line.swatch] .. " " .. line.key) or line.key
			if line.dim then
				GameTooltip:AddDoubleLine(key, line.value, 0.616, 0.616, 0.616, 0.616, 0.616, 0.616)
			else
				GameTooltip:AddDoubleLine(key, line.value, 1, 0.82, 0, 1, 1, 1)
			end
		end
	end
	GameTooltip:Show()
end
