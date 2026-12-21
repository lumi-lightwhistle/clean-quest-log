-- Clean Quest Log: the XP bar's tooltip (lines from Logic.XPTip5) and the one owner that picks the part under the
-- pointer.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic

local W8 = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- The bar's tooltip
----------------------------------------
local function rgb(c)
	return math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)
end

-- A flat strip of the colour b (RGB bytes), w x h tooltip pixels, inline.
local function strip(w, h, b)
	return ("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(W8, h, w, b[1], b[2], b[3])
end

local function swatch(key)
	local n = L.xpf.tip.swatch
	return strip(n, n, C.xpfTip[key])
end

-- The mini bar (kind "bar") or the rule under the rows, `w` tooltip pixels wide.
local function wide(line, w)
	if line.kind == "rule" then
		return strip(w, 1, { rgb(C.tipRule) })
	end
	local h = L.xpf.tip.barH
	local s, used = {}, 0
	for _, part in ipairs(line.parts) do
		local n = math.min(w - used, math.floor(part[1] * w + 0.5))
		if n > 0 then
			s[#s + 1] = strip(n, h, C.xpfTip[part[2]])
			used = used + n
		end
	end
	if w - used > 0 then
		s[#s + 1] = strip(w - used, h, C.xpfTip.track)
	end
	return table.concat(s)
end

-- The bar and the rule drawn again as wide as the text column, known once the tooltip is laid out: from the first
-- line's left to its value's right. Their first width (L.xpf.tip.bar) is the least the column can be.
local function stretch(rows)
	local l, r = rawget(_G, "GameTooltipTextLeft1"), rawget(_G, "GameTooltipTextRight1")
	local x0, x1 = l and l:GetLeft(), r and r:GetRight()
	local w = x0 and x1 and math.floor(x1 - x0) or 0
	if w <= L.xpf.tip.bar then
		return
	end
	for i, line in pairs(rows) do
		local fs = rawget(_G, "GameTooltipTextLeft" .. i)
		if fs then
			fs:SetText(wide(line, w))
		end
	end
end

-- The darker backing: our own frame under the tooltip (nothing of Blizzard's tooltip is changed), hidden with the lit
-- row (ns.XPTipHiHide: the pointer gone, or the bar hidden under it).
local function back()
	local b = F.xpTipBack
	if not b then
		b = CreateFrame("Frame", nil, UIParent)
		b:SetFrameStrata("TOOLTIP")
		b:EnableMouse(false)
		local t = b:CreateTexture(nil, "BACKGROUND")
		t:SetAllPoints(b)
		local c, n = C.xpfTipBack, L.xpf.tip.back
		t:SetColorTexture(c[1], c[2], c[3], c[4])
		b:SetPoint("TOPLEFT", GameTooltip, "TOPLEFT", n, -n)
		b:SetPoint("BOTTOMRIGHT", GameTooltip, "BOTTOMRIGHT", -n, n)
		F.xpTipBack = b
	end
	if not b.up then -- once a hover: the tooltip's redraws under the pointer keep it
		b.up = true
		b:SetFrameLevel(math.max(0, GameTooltip:GetFrameLevel() - 1))
		b:Show()
	end
end

-- The lit row's light: our own frame over the tooltip, on the row's line.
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
	local b = F.xpTipBack
	if b then
		b.up = false
		b:Hide()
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

function ns.XPTooltip5(owner, kind)
	local M = ns.M
	local Y = F.xpf
	if not (M and Y and Y.d) then
		return
	end
	local lines = Logic.XPTip5(M.player, Y.d, M.quests, kind)
	GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", 16, -18)
	GameTooltip:ClearLines()
	local green, dim, note, ice = C.tipGreen, C.tipDim, C.tipNote, C.ice
	local pad = (" "):rep(L.xpf.tip.indent)
	local lit
	local rows = {} -- the bar's and the rule's lines, by number: stretched once laid out
	for i, line in ipairs(lines) do
		if line.kind == "head" then
			if line.value then
				GameTooltip:AddDoubleLine(line.key, line.value, 1, 1, 1, dim[1], dim[2], dim[3])
			else
				GameTooltip:AddLine(line.key, 1, 1, 1)
			end
		elseif line.kind == "bar" or line.kind == "rule" then
			rows[i] = line
			GameTooltip:AddLine(wide(line, L.xpf.tip.bar))
		elseif line.kind == "green" then
			GameTooltip:AddLine(line.key, green[1], green[2], green[3])
		elseif line.kind == "note" then
			GameTooltip:AddLine(pad .. line.key, note[1], note[2], note[3])
		elseif line.kind == "sub" then
			GameTooltip:AddDoubleLine(pad .. line.key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
		elseif line.dim then
			GameTooltip:AddDoubleLine(line.key, line.value, dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
		else
			local v = line.vcol == "ice" and ice or C.white
			GameTooltip:AddDoubleLine(swatch(line.swatch) .. " " .. line.key, line.value, 1, 1, 1, v[1], v[2], v[3])
			if line.hi then
				lit = i
			end
		end
	end
	GameTooltip:Show()
	stretch(rows)
	back()
	light(lit)
end

----------------------------------------
-- One owner for the bar's tooltips
----------------------------------------
-- The bar's hit frame owns its tooltips; the pointer's x picks the part. opt.spans() lists { key, left, right } (screen
-- x; nil when not shown), opt.show(hit, key) draws a key's tooltip ("bar": no part), opt.enter / opt.leave run as the
-- pointer comes and goes. Leaving a part takes EDGE units of slack, so edges don't flicker. Parts nest: narrowest wins.
-- A still pointer over a bar not redrawn since (hit.spansMoved, set by the redraw) picks nothing new: skipped.
local EDGE = 1.5
local list = {} -- reused by pick
local function byLeft(a, b)
	return a[2] < b[2]
end

local function pick(hit, spans, was, cx)
	local x = cx / hit:GetEffectiveScale()
	for i = #list, 1, -1 do
		list[i] = nil
	end
	for _, s in pairs(spans()) do -- a part not shown is nil: pairs, not ipairs, keeps the ones after it
		list[#list + 1] = s
	end
	table.sort(list, byLeft)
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
	local on, lastX
	local function follow(self)
		local cx = GetCursorPosition()
		if cx == lastX and not self.spansMoved then
			return
		end
		lastX, self.spansMoved = cx, nil
		local now = pick(self, opt.spans, on, cx)
		if now ~= on then
			on = now
			opt.show(self, now)
		end
	end
	local guarded = ns.Guard("xp tooltip", follow) -- an error stops the follow; the leave still hides (ST1)
	hit:SetScript("OnEnter", function(self)
		on, lastX = nil, nil
		if opt.enter then
			opt.enter(self)
		end
		guarded(self, 0)
		self:SetScript("OnUpdate", guarded)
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
