-- Clean Quest Log: the XP bar's pure rules, no frames (Logic's XP section, PLAN.md 4.1, 4.7): a port of the mock's
-- renderXP (index.html 617) and xpTip (646), and of the panes build's ready tooltip (BUILD-BRIEF section 3, the
-- review mock's app.js tipHTML), so the offline tests can check them exactly.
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
	-- The dashed box sits inside the bar, `inset` in on every side (the user's decision 3, Themes); under `min` wide
	-- it is hidden, the "+N" line still placed over s0..s1.
	local O = ns.Layout.outline
	local w = s1 - s0 - 2 * O.inset
	out.outline = { s0 = s0, s1 = s1, x = s0 + O.inset, w = w, ghost = not rd, hidden = w < O.min }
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

-- The ready (blue) segment's tooltip (BUILD-BRIEF section 3): the ready quests except a ready selected one (it is
-- the dashed part, named in a note), largest XP first, their total, then where turning them in leaves you, or the
-- level-up line when all the ready XP reaches the level. quests: the model's list; q: the selected quest or nil.
-- Lines: { kind = "title" | "note" | "gap" | "row" | "rule" | "green", key, value, dim, wrap }; nil with nothing
-- ready or at the level cap. Only the long note about the selected quest wraps (wrap); the rest set the width.
-- noDash: the bar drew no dashes for the selected quest (a painted theme's bar, when the other ready XP already
-- levels you or the quest's XP is unknown), so the note doesn't point at them (THEMES-PLAN.md 8.4).
local function byXP(a, b)
	if (a.xp or 0) ~= (b.xp or 0) then
		return (a.xp or 0) > (b.xp or 0)
	end
	return (a.id or 0) < (b.id or 0)
end

function Logic.ReadyTip(p, quests, q, noDash)
	local MAX, CUR = p.max or 0, p.xp or 0
	if MAX <= 0 or p.atMax then
		return nil
	end
	local on, R, N = {}, 0, 0
	for _, x in ipairs(quests or {}) do
		if x.ready then
			N = N + 1
			R = R + (x.xp or 0)
			if not (q and x.id == q.id) then
				on[#on + 1] = x
			end
		end
	end
	if N == 0 then
		return nil
	end
	table.sort(on, byXP)
	local sum, nextLv = 0, tostring((p.level or 0) + 1)
	local done = #on .. (#on == 1 and " quest" or " quests") .. " done, not yet handed in"
	local lines = { { kind = "title", key = "Ready to turn in" },
		{ kind = "note", key = "Level " .. tostring(p.level) .. " \194\183 " .. done }, { kind = "gap" } }
	for _, x in ipairs(on) do
		sum = sum + (x.xp or 0)
		lines[#lines + 1] = { kind = "row", key = x.title or "", value = "+" .. Logic.Fmt(x.xp or 0) }
	end
	lines[#lines + 1] = { kind = "rule" }
	lines[#lines + 1] = { kind = "row", key = "Total", value = "+" .. Logic.Fmt(sum) .. " XP" }
	if q and q.ready then
		lines[#lines + 1] = { kind = "note", wrap = true, key = "The selected quest, " .. (q.title or "") .. " (+"
			.. Logic.Fmt(q.xp or 0) .. "), is ready too" .. (noDash and "." or ": it's the dashed part.") }
	end
	if CUR + R >= MAX then
		lines[#lines + 1] = { kind = "green", key = "Turning them in takes you to level " .. nextLv }
	else
		local after = min(CUR + sum, MAX)
		lines[#lines + 1] = { kind = "row", dim = true, key = "After turning in",
			value = Logic.Fmt(after) .. " / " .. Logic.Fmt(MAX) }
		lines[#lines + 1] = { kind = "row", dim = true, key = "Still needed for " .. nextLv,
			value = Logic.Fmt(MAX - after) }
	end
	return lines
end

------------------------------------------------------------------------------------------------------------------------
-- The painted themes' bar: the XP bar FINAL (THEMES-PLAN.md 8.4; the mock's bar5 and tip5, ..\CQL-session-prompts\
-- 10-xp-bar\site\xp.js, the rules of round 5)
------------------------------------------------------------------------------------------------------------------------
-- bar5: blue is the ready XP without a ready selected quest (the model's readyXP / readyN count it: taken out here,
-- once); the selected quest is always the dashed segment after the blue, at least minSeg wide, green when it would
-- level you; when the other ready XP already levels you (levelUp) it is drawn nowhere ("past"). BW: the channel's
-- length to the notch; rad: the end clamp (half the fill's height). Fields: capped, c, r (bar units), R, N, levelUp,
-- need, mid ("+N"), selDone, past, ghostLevel, ol = { s0, s1, green }.
function Logic.XPBar(p, readyXP, readyN, q, BW, rad, minSeg)
	local MAX, CUR = p.max or 0, p.xp or 0
	local R, N = readyXP or 0, readyN or 0
	if q and q.ready then
		R, N = max(0, R - (q.xp or 0)), max(0, N - 1)
	end
	local o = { R = R, N = N, BW = BW, rad = rad }
	if MAX <= 0 or p.atMax then
		o.capped, o.c, o.r = true, 0, 0
		return o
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
		return min(BW - rad, max(rad, x))
	end
	o.c, o.r = cl(u(CUR)), cl(u(CUR + R))
	o.levelUp = CUR + R >= MAX
	o.need = max(0, MAX - CUR - R)
	if q and q.xp and q.xp > 0 then
		o.mid = "+" .. Logic.Fmt(q.xp)
		o.selDone = q.ready and true or false
		if o.levelUp then
			o.past = true
		else
			o.ghostLevel = CUR + R + q.xp >= MAX
			local s1 = cl(u(CUR + R + q.xp))
			if s1 - o.r < minSeg then
				s1 = min(BW, o.r + minSeg)
			end
			o.ol = { s0 = o.r, s1 = s1, green = o.ghostLevel }
		end
	end
	return o
end

-- tip5: the bar's tooltip. Lines as Logic.XPTip's ({ kind, key, value, swatch, dim, gap }), plus green (a green
-- value) and swatch 4 (ready XP that levels you) / 5 (a selected quest that would).
function Logic.XPTip5(p, o, q)
	local lines = { { kind = "title", key = "Level " .. tostring(p.level) } }
	if o.capped then
		return lines
	end
	local MAX, CUR = p.max, p.xp or 0
	local after = CUR + o.R
	local nextLv = tostring((p.level or 0) + 1)
	lines[#lines + 1] = { kind = "row", swatch = 1, key = "Current", value = Logic.Fmt(CUR) .. " (" .. Logic.Pct(CUR / MAX) .. ")" }
	lines[#lines + 1] = { kind = "row", swatch = o.levelUp and 4 or 2, key = "Ready to turn in (" .. tostring(o.N) .. ")",
		value = "+" .. Logic.Fmt(o.R) .. " (" .. Logic.Pct(o.R / MAX) .. ")" }
	if q and q.xp and q.xp > 0 then
		lines[#lines + 1] = { kind = "row", swatch = o.ghostLevel and 5 or 3, key = q.title or "",
			value = "+" .. Logic.Fmt(q.xp) .. " (" .. Logic.Pct(q.xp / MAX) .. ")" }
		local tail = o.ghostLevel and ("Turning it in takes you to level " .. nextLv .. ".")
			or (o.past and "You can level without it." or nil)
		local head = o.selDone and "Selected, complete." or "Selected, not complete yet."
		lines[#lines + 1] = { kind = "note", key = tail and (head .. " " .. tail) or head }
	end
	lines[#lines + 1] = { kind = "row", dim = true, gap = true, key = "After turning in",
		value = Logic.Fmt(min(after, MAX)) .. " / " .. Logic.Fmt(MAX) .. " (" .. Logic.Pct(min(1, after / MAX)) .. ")" }
	if o.levelUp then
		lines[#lines + 1] = { kind = "row", green = true, key = "Ready to level", value = nextLv }
	else
		lines[#lines + 1] = { kind = "row", dim = true, key = "Still needed for " .. nextLv, value = Logic.Fmt(o.need) }
	end
	return lines
end

-- The centre text's parts: { text, colour key } with "white", "tag" (the bracket), "green" (it would level you) or
-- "max" (the cap): "5,992 / 27,300", then "  (+1,650 XP)" when a quest with XP is selected; "Maximum level" capped.
function Logic.XPCentre(p, o)
	if o.capped then
		return { { "Maximum level", "max" } }
	end
	local parts = { { Logic.Fmt(p.xp or 0) .. " / " .. Logic.Fmt(p.max), "white" } }
	if o.mid then
		parts[2] = { "  (" .. o.mid .. " XP)", o.ghostLevel and "green" or "tag" }
	end
	return parts
end

