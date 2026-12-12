-- Clean Quest Log: the XP bar's tooltips (PLAN.md 4.7; BUILD-BRIEF section 3; THEMES-PLAN.md 8.4): classic's bar
-- tooltip (xpTip), the ready segment's (both bars) and the painted themes' bar tooltip (tip5), and the one owner that
-- picks between the bar's and the ready segment's. The lines come from Logic.XPTip, Logic.ReadyTip and Logic.XPTip5
-- (UI/Footer/XPRules.lua).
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
	-- In a painted theme the note about a ready selected quest points at its dashes only when the bar drew them.
	local noDash = ns.ThemeOn() and F.xpf and F.xpf.d and not F.xpf.d.ol or false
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
-- The bar's tooltip (tip5)
------------------------------------------------------------------------------------------------------------------------
local function swatch(i)
	local c = C.xpfSwatch[i]
	if c then
		return ("|T%s:9:9:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(W8, c[1], c[2], c[3])
	end
	local g = C.xpfDashGreen
	if i == 5 then
		return ("|T%sSwatchDash:9:9:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(ns.MEDIA, math.floor(g[1] * 255 + 0.5),
			math.floor(g[2] * 255 + 0.5), math.floor(g[3] * 255 + 0.5))
	end
	return "|T" .. ns.MEDIA .. "SwatchDash:9:9|t"
end

function ns.XPTooltip5(owner)
	local M = ns.M
	local Y = F.xpf
	if not (M and Y and Y.d) then
		return
	end
	local lines = Logic.XPTip5(M.player, Y.d, selected())
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	local green, dim = C.tipGreen, C.tipDim
	for _, line in ipairs(lines) do
		if line.kind == "title" then
			GameTooltip:AddLine(line.key, 1, 1, 1)
		elseif line.kind == "note" then
			GameTooltip:AddLine(line.key, dim[1], dim[2], dim[3], true)
		else
			local key = line.swatch and (swatch(line.swatch) .. " " .. line.key) or line.key
			if line.green then
				GameTooltip:AddDoubleLine(key, line.value, green[1], green[2], green[3], green[1], green[2], green[3])
			elseif line.dim then
				GameTooltip:AddDoubleLine(key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
			else
				GameTooltip:AddDoubleLine(key, line.value, 1, 0.82, 0, 1, 1, 1)
			end
		end
	end
	GameTooltip:Show()
end

------------------------------------------------------------------------------------------------------------------------
-- One owner for the bar's two tooltips (both bars)
------------------------------------------------------------------------------------------------------------------------
-- The bar's hit frame owns both tooltips and the pointer's x picks one: the ready segment's over it (its whole height,
-- the rim included), the bar's elsewhere. Leaving the segment takes EDGE units past its end, so its edges don't
-- flicker. ready is only a box (it takes no mouse); barTip(hit) and readyTip(ready) draw the tooltips.
local EDGE = 1.5

local function overReady(hit, ready, was)
	local l, r = ready:GetLeft(), ready:GetRight()
	if not (ready:IsShown() and l and r) then
		return false
	end
	local x = GetCursorPosition() / hit:GetEffectiveScale()
	local m = was and ns.U(EDGE) or 0
	return x >= l - m and x <= r + m
end

function ns.XPHover(hit, ready, barTip, readyTip)
	local on
	local function follow(self)
		local now = overReady(self, ready, on == "ready") and "ready" or "bar"
		if now ~= on then
			on = now
			if now == "ready" then
				readyTip(ready)
			else
				barTip(self)
			end
		end
	end
	hit:SetScript("OnEnter", function(self)
		on = nil
		follow(self)
		self:SetScript("OnUpdate", follow)
	end)
	hit:SetScript("OnLeave", function(self)
		self:SetScript("OnUpdate", nil)
		on = nil
		GameTooltip_Hide()
	end)
	ready:EnableMouse(false)
end
