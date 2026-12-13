-- Clean Quest Log: the XP bar's tooltips (PLAN.md 4.7; BUILD-BRIEF section 3; docs/history/THEMES-PLAN.md 8.4): classic's bar
-- tooltip (xpTip) and its ready segment's, the painted themes' bar tooltip (T1 since the design round's build D: one
-- tooltip, the part under the pointer lit), and the one owner that picks the part under the pointer. The lines come
-- from Logic.XPTip, Logic.ReadyTip and Logic.XPTip5 (UI/Footer/XPRules.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"

local function selected()
	local M, S = ns.M, ns.S
	return M and S.sel and M.byId[S.sel] or nil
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

------------------------------------------------------------------------------------------------------------------------
-- The ready segment's tooltip (BUILD-BRIEF section 3)
------------------------------------------------------------------------------------------------------------------------
-- Logic.ReadyTip as GameTooltip lines.
function ns.ReadyTooltip(owner)
	local M = ns.M
	if not M then
		return
	end
	-- The note about a ready selected quest points at its dashes only when the bar drew them.
	local noDash = F.xpf and F.xpf.d and not F.xpf.d.ol or false
	local lines = Logic.ReadyTip(M.player, M.quests, selected(), noDash)
	if not lines then
		return
	end
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	local function byte(v)
		return math.floor(v * 255 + 0.5)
	end
	local rule = ("|T%s:1:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(W8, L.readyTip.rule, byte(C.tipRule[1]),
		byte(C.tipRule[2]), byte(C.tipRule[3]))
	local ice, dim, note, green = C.ice, C.tipDim, C.tipNote, C.tipGreen
	for _, line in ipairs(lines) do
		if line.kind == "title" then
			GameTooltip:AddLine(line.key, 1, 1, 1)
		elseif line.kind == "note" then
			GameTooltip:AddLine(line.key, note[1], note[2], note[3], line.wrap and true or false)
		elseif line.kind == "gap" then
			GameTooltip:AddLine(" ")
		elseif line.kind == "rule" then
			GameTooltip:AddLine(rule)
		elseif line.kind == "green" then
			GameTooltip:AddLine(line.key, green[1], green[2], green[3])
		elseif line.dim then
			GameTooltip:AddDoubleLine(line.key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
		else
			GameTooltip:AddDoubleLine(line.key, line.value, 1, 1, 1, ice[1], ice[2], ice[3])
		end
	end
	GameTooltip:Show()
end

------------------------------------------------------------------------------------------------------------------------
-- The painted bar's tooltip: T1 (the design round's build D, dr.js tipLines "T1")
------------------------------------------------------------------------------------------------------------------------
local function rgb(c)
	return math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)
end

-- A flat strip of the colour b (RGB bytes), w x h tooltip pixels, inline.
local function strip(w, h, b)
	return ("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(W8, h, w, b[1], b[2], b[3])
end

local function swatch(key)
	local n = L.xpf.tip.swatch
	if key == "sel" then
		return ("|T%sSwatchDash:%d:%d|t"):format(ns.MEDIA, n, n)
	elseif key == "selGreen" then
		local r, g, b = rgb(C.xpfDashGreen)
		return ("|T%sSwatchDash:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(ns.MEDIA, n, n, r, g, b)
	end
	return strip(n, n, C.xpfTip[key])
end

-- The mini bar: each part's whole pixels, then the empty track to the bar's width.
local function miniBar(parts)
	local T = L.xpf.tip
	local s, used = {}, 0
	for _, part in ipairs(parts) do
		local w = math.min(T.bar - used, math.floor(part[1] * T.bar + 0.5))
		if w > 0 then
			s[#s + 1] = strip(w, T.barH, C.xpfTip[part[2]])
			used = used + w
		end
	end
	if T.bar - used > 0 then
		s[#s + 1] = strip(T.bar - used, T.barH, C.xpfTip.track)
	end
	return table.concat(s)
end

-- The lit row's light (.hi): our own frame over the tooltip (nothing is added to GameTooltip), on the row's line.
local function hiFrame()
	local hi = F.xpTipHi
	if not hi then
		hi = CreateFrame("Frame", nil, UIParent)
		hi:SetFrameStrata("TOOLTIP")
		hi:EnableMouse(false)
		local t = hi:CreateTexture(nil, "OVERLAY")
		t:SetAllPoints(hi)
		local c = C.xpfTipHi
		t:SetColorTexture(c[1], c[2], c[3], c[4])
		hi:Hide()
		F.xpTipHi = hi
	end
	return hi
end

function ns.XPTipHiHide()
	if F.xpTipHi then
		F.xpTipHi:Hide()
	end
end

local function light(n)
	local hi = hiFrame()
	hi:Hide()
	local line = n and _G["GameTooltipTextLeft" .. n]
	if not (line and GameTooltip.GetLeft) then
		return
	end
	hi:SetFrameLevel(GameTooltip:GetFrameLevel() + 5)
	hi:ClearAllPoints()
	hi:SetPoint("TOP", line, "TOP", 0, 1)
	hi:SetPoint("BOTTOM", line, "BOTTOM", 0, -1)
	hi:SetPoint("LEFT", GameTooltip, "LEFT", 6, 0)
	hi:SetPoint("RIGHT", GameTooltip, "RIGHT", -6, 0)
	hi:Show()
end

-- T1 for the part kind ("cur", "ready", "sel") as GameTooltip lines.
function ns.XPTooltip5(owner, kind)
	local M = ns.M
	local Y = F.xpf
	if not (M and Y and Y.d) then
		return
	end
	local lines = Logic.XPTip5(M.player, Y.d, selected(), M.quests, kind)
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	local green, dim, note, ice, tag = C.tipGreen, C.tipDim, C.tipNote, C.ice, C.xpfTag
	local pad = (" "):rep(L.xpf.tip.indent)
	local lit
	for i, line in ipairs(lines) do
		if line.kind == "head" then
			if line.value then
				GameTooltip:AddDoubleLine(line.key, line.value, 1, 1, 1, dim[1], dim[2], dim[3])
			else
				GameTooltip:AddLine(line.key, 1, 1, 1)
			end
		elseif line.kind == "bar" then
			GameTooltip:AddLine(miniBar(line.parts))
		elseif line.kind == "rule" then
			GameTooltip:AddLine(strip(L.xpf.tip.bar, 1, { rgb(C.tipRule) }))
		elseif line.kind == "green" then
			GameTooltip:AddLine(line.key, green[1], green[2], green[3])
		elseif line.kind == "note" then
			GameTooltip:AddLine(pad .. line.key, note[1], note[2], note[3])
		elseif line.kind == "sub" then
			GameTooltip:AddDoubleLine(pad .. line.key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
		elseif line.dim then
			GameTooltip:AddDoubleLine(line.key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
		else
			local v = line.vcol == "ice" and ice or (line.vcol == "tag" and tag or C.white)
			GameTooltip:AddDoubleLine(swatch(line.swatch) .. " " .. line.key, line.value, 1, 1, 1, v[1], v[2], v[3])
			if line.hi then
				lit = i -- one tooltip line per model line
			end
		end
	end
	GameTooltip:Show()
	light(lit)
end

------------------------------------------------------------------------------------------------------------------------
-- One owner for the bar's tooltips (both bars)
------------------------------------------------------------------------------------------------------------------------
-- The bar's hit frame owns its tooltips and the pointer's x picks the part under it. opt.spans() lists the parts as
-- { key, left, right } (screen x, the hit frame's scale; a part not shown is nil), opt.show(hit, key) draws the
-- tooltip for a key ("bar" off every part); opt.enter / opt.leave run as the pointer comes and goes. Leaving a part
-- takes EDGE units past its ends, so its edges don't flicker: the part the pointer was on is tested first, widened.
-- Parts can nest (a ready selected quest's dashes lie on the ready segment): the narrowest under the pointer wins.
-- Classic's bar has one part, the ready segment (its own tooltip; the bar's elsewhere); the painted bar has three (T1).
local EDGE = 1.5

local function pick(hit, spans, was)
	local x = GetCursorPosition() / hit:GetEffectiveScale()
	local list = {}
	for _, s in pairs(spans()) do -- a part not shown is nil: pairs, not ipairs, keeps the ones after it
		list[#list + 1] = s
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	for _, s in ipairs(list) do
		if s[1] == was and x >= s[2] - ns.U(EDGE) and x <= s[3] + ns.U(EDGE) then
			return was
		end
	end
	local best
	for _, s in ipairs(list) do
		if x >= s[2] and x <= s[3] and (not best or s[3] - s[2] < best[3] - best[2]) then
			best = s
		end
	end
	return best and best[1] or "bar"
end

-- A box frame (no mouse) as a part: nil when it isn't shown or placed.
function ns.XPSpan(key, box)
	local l, r = box:GetLeft(), box:GetRight()
	if box:IsShown() and l and r then
		return { key, l, r }
	end
end

function ns.XPHover(hit, opt)
	local on
	local function follow(self)
		local now = pick(self, opt.spans, on)
		if now ~= on then
			on = now
			opt.show(self, now)
		end
	end
	hit:SetScript("OnEnter", function(self)
		on = nil
		if opt.enter then
			opt.enter(self)
		end
		follow(self)
		self:SetScript("OnUpdate", follow)
	end)
	hit:SetScript("OnLeave", function(self)
		self:SetScript("OnUpdate", nil)
		on = nil
		GameTooltip_Hide()
		if opt.leave then
			opt.leave(self)
		end
	end)
end
