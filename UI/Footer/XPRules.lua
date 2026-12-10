-- Clean Quest Log: the XP bar's pure rules, no frames (Logic's XP section, PLAN.md 4.1, 4.7): a port of the mock's
-- renderXP (index.html 617) and xpTip (646), so the offline tests can check them exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local max, min = math.max, math.min
local tostring = tostring

------------------------------------------------------------------------------------------------------------------------
-- XP bar (renderXP 617, xpTip 646)
------------------------------------------------------------------------------------------------------------------------
Logic.BAR_W = 808

-- p: { level, xp, max }; readyXP, readyN: totals over ready quests; q: the selected quest or nil.
function Logic.XP(p, readyXP, readyN, q)
	local BW = Logic.BAR_W
	local MAX, CUR = p.max or 0, p.xp or 0
	local out = { readyXP = readyXP, readyN = readyN }
	if MAX <= 0 or p.atMax then
		out.capped = true
		out.c, out.r = 0, 0
		out.left = { gold = "Level " .. tostring(p.level or 0), rest = "" }
		out.right = nil
		return out
	end
	local function u(v)
		return max(0, min(BW, v / MAX * BW))
	end
	local function cl(x)
		if x <= 0 then
			return 0
		elseif x >= BW then
			return BW
		end
		return min(BW - 5, max(5, x))
	end
	local R = readyXP or 0
	local c, r = cl(u(CUR)), cl(u(CUR + R))
	out.c, out.r = c, r
	out.blueW = max(0, r - c)
	out.spark = c > 0
	out.left = { gold = "Level " .. tostring(p.level), rest = "  " .. Logic.Fmt(CUR) .. " / " .. Logic.Fmt(MAX) }
	out.right = { plain = "Ready to turn in  ", ice = "+" .. Logic.Fmt(R) .. " XP",
		levelUp = (CUR + R >= MAX) and (" \194\183 level " .. tostring((p.level or 0) + 1)) or nil }
	if not q or not q.xp or q.xp <= 0 then
		return out
	end
	local rd = q.ready and true or false
	local s0 = rd and cl(u(CUR + R - q.xp)) or r
	local s1 = rd and r or cl(u(CUR + R + q.xp))
	out.outline = { s0 = s0, s1 = s1, x = s0 - 1, w = max(4, s1 - s0 + 2), ghost = not rd }
	out.mid = "+" .. Logic.Fmt(q.xp)
	return out
end

-- Where the middle "+N" label goes (renderXP): left edge in bar units, or nil when it doesn't fit between the side
-- labels. lw, rw, mw: the left, right and middle label widths.
function Logic.MidX(lw, rw, mw, s0, s1)
	local BW = Logic.BAR_W
	local lo, hi = lw + 10 + mw / 2, BW - rw - 10 - mw / 2
	if lo > hi then
		return nil
	end
	return min(hi, max(lo, (s0 + s1) / 2)) - mw / 2
end

-- xpTip's lines: { kind = "title" | "row" | "note", key, value, swatch = 1 | 2 | 3, dim }.
function Logic.XPTip(p, readyXP, readyN, q)
	local MAX, CUR, R = p.max or 0, p.xp or 0, readyXP or 0
	local lines = { { kind = "title", key = "Level " .. tostring(p.level) } }
	if MAX <= 0 or p.atMax then
		return lines
	end
	local after = CUR + R
	lines[#lines + 1] = { kind = "row", swatch = 1, key = "Current", value = Logic.Fmt(CUR) .. " (" .. Logic.Pct(CUR / MAX) .. ")" }
	lines[#lines + 1] = { kind = "row", swatch = 2, key = "Ready to turn in (" .. tostring(readyN or 0) .. ")",
		value = "+" .. Logic.Fmt(R) .. " (" .. Logic.Pct(R / MAX) .. ")" }
	if q and q.xp and q.xp > 0 then
		lines[#lines + 1] = { kind = "row", swatch = 3, key = q.title or "", value = "+" .. Logic.Fmt(q.xp) .. " (" .. Logic.Pct(q.xp / MAX) .. ")" }
		lines[#lines + 1] = { kind = "note", dim = true,
			key = q.ready and "Ready, so already inside the blue" or "Not complete yet, shown past the blue" }
	end
	lines[#lines + 1] = { kind = "row", dim = true, gap = true, key = "After turning in",
		value = Logic.Fmt(min(after, MAX)) .. " / " .. Logic.Fmt(MAX) .. " (" .. Logic.Pct(min(1, after / MAX)) .. ")" }
	lines[#lines + 1] = { kind = "row", dim = true, key = "Still needed for " .. tostring((p.level or 0) + 1),
		value = Logic.Fmt(max(0, MAX - after)) }
	return lines
end
