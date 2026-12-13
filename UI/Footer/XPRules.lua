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
-- levels you or the quest's XP is unknown), so the note doesn't point at them (docs/history/THEMES-PLAN.md 8.4).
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
-- The painted themes' bar: the XP bar FINAL (docs/history/THEMES-PLAN.md 8.4; the mock's bar5 and tip5, ..\CQL-session-prompts\
-- 10-xp-bar\site\xp.js, the rules of round 5)
------------------------------------------------------------------------------------------------------------------------
-- bar5: blue is all the ready XP, the selected quest's too, so selecting a quest never moves it (the user, 12 Dec
-- 2026: "the only thing that should be changing is the dashed line area"; it used to take a ready selected quest
-- out). The selected quest is the dashed segment, at least minSeg wide, green when it would level you: a quest not
-- yet done after the blue, drawn nowhere ("past") when the ready XP already levels you (levelUp); a ready one over
-- its own share at the blue's end (ol.over), drawn nowhere when the rest of the ready XP levels you. BW: the channel's
-- length to the notch; rad: the end clamp (half the fill's height). Fields: capped, c, r (bar units), R, N, levelUp,
-- need, mid ("+N"), selDone, past, ghostLevel, ol = { s0, s1, green }.
function Logic.XPBar(p, readyXP, readyN, q, BW, rad, minSeg)
	local MAX, CUR = p.max or 0, p.xp or 0
	local R, N = readyXP or 0, readyN or 0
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
		local before = CUR + R - q.xp -- a ready selected quest: where its share of the blue starts
		if q.ready and before >= MAX then
			o.past = true
		elseif q.ready then
			o.ghostLevel = o.levelUp
			local s0 = cl(u(before))
			if o.r - s0 < minSeg then
				s0 = max(0, o.r - minSeg)
			end
			o.ol = { s0 = s0, s1 = o.r, green = o.ghostLevel, over = true }
		elseif o.levelUp then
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

-- The bar's tooltip: since the design round's build D the pick T1 (dr.js tipLines "T1"), one tooltip for the whole
-- bar, the part under the pointer (kind: "cur", "ready" or "sel"; nil = "cur") lit and opened up. The ready XP and
-- its count are the bar's (o.R, o.N): every ready quest, a ready selected one too (its dashes sit on the blue).
-- quests: the model's (the ready ones are listed under "ready"). Lines ({ kind, key, value, ... }):
--   head  "Level N" and the XP (value)          bar   the mini bar: parts = { { fraction of the level, swatch } }
--   row   swatch, key, value, vcol (nil white, "ice", "tag"), hi (the part under the pointer)
--   sub   a dim row under the lit one (a ready quest)        note  a line under the lit one
--   rule  the line above the outcome            green  the level-up line   (a row with dim = true: the outcome's)
-- Swatches: "cur", "ready", "green" (ready XP that levels you), "sel", "selGreen" (a selected quest that would).
local function pct0(v)
	return tostring(math.floor(100 * v + 0.5)) .. "%"
end

function Logic.XPTip5(p, o, q, quests, kind)
	local lines = { { kind = "head", key = "Level " .. tostring(p.level) } }
	if o.capped then
		return lines
	end
	kind = kind or "cur"
	local MAX, CUR = p.max, p.xp or 0
	local nextLv = tostring((p.level or 0) + 1)
	local sel = q and q.xp and q.xp > 0 and q or nil
	local function add(l)
		lines[#lines + 1] = l
	end
	lines[1].value = Logic.Fmt(CUR) .. " / " .. Logic.Fmt(MAX)
	local selPart = sel and not sel.ready and min(sel.xp, max(0, MAX - CUR - o.R)) / MAX or 0 -- a ready one: in the blue
	add({ kind = "bar", parts = { { CUR / MAX, "cur" }, { min(o.R, MAX - CUR) / MAX, o.levelUp and "green" or "ready" },
		{ selPart, o.ghostLevel and "selGreen" or "sel" } } })
	add({ kind = "row", swatch = "cur", key = "Earned", value = Logic.Fmt(CUR), hi = kind == "cur" })
	if kind == "cur" then
		add({ kind = "note", key = pct0(CUR / MAX) .. " of level " .. tostring(p.level) .. " \194\183 "
			.. Logic.Fmt(MAX - CUR) .. " to go" })
	end
	add({ kind = "row", swatch = o.levelUp and "green" or "ready", key = "Ready to turn in \194\183 " .. tostring(o.N),
		value = "+" .. Logic.Fmt(o.R), vcol = "ice", hi = kind == "ready" })
	if kind == "ready" then
		local on = {}
		for _, x in ipairs(quests or {}) do
			if x.ready then
				on[#on + 1] = x
			end
		end
		table.sort(on, byXP)
		for _, x in ipairs(on) do
			add({ kind = "sub", key = x.title or "", value = "+" .. Logic.Fmt(x.xp or 0) })
		end
	end
	if sel then
		add({ kind = "row", swatch = o.ghostLevel and "selGreen" or "sel", key = sel.title or "",
			value = "+" .. Logic.Fmt(sel.xp), vcol = "tag", hi = kind == "sel" })
		if kind == "sel" then
			add({ kind = "note", key = "Selected \194\183 " .. (sel.ready and "done, hand it in" or "not done yet")
				.. (o.ghostLevel and " \194\183 it would level you" or "") })
		end
	end
	add({ kind = "rule" })
	if o.levelUp then
		add({ kind = "green", key = "Turn them in to reach level " .. nextLv })
	else
		local after = min(CUR + o.R, MAX)
		add({ kind = "row", dim = true, key = "After turning in", value = Logic.Fmt(after) .. " \194\183 " .. pct0(after / MAX) })
		add({ kind = "row", dim = true, key = "Then to level " .. nextLv, value = Logic.Fmt(MAX - after) })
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


------------------------------------------------------------------------------------------------------------------------
-- The painted bar's motion (the design round's build D: X3 Ice and the level moment, dr.css .march, .glint, .lsweep,
-- .cpulse), as pure numbers of the time so the offline tests can check them
------------------------------------------------------------------------------------------------------------------------
-- CSS cubic-bezier(x1, y1, x2, y2) at progress p (0 to 1): x(s) = p solved by bisection, then y(s).
function Logic.Bezier(x1, y1, x2, y2, p)
	if p <= 0 then
		return 0
	elseif p >= 1 then
		return 1
	end
	local function at(a, b, s)
		local m = 1 - s
		return 3 * m * m * s * a + 3 * m * s * s * b + s * s * s
	end
	local lo, hi = 0, 1
	for _ = 1, 24 do
		local s = (lo + hi) / 2
		if at(x1, x2, s) < p then
			lo = s
		else
			hi = s
		end
	end
	return at(y1, y2, (lo + hi) / 2)
end

-- A CSS keyframe track at progress p: frames = { { at, value } }, each step eased by ease(s) (the animation's timing
-- function applies between every two keyframes).
local function track(p, frames, ease)
	for i = 2, #frames do
		local a, b = frames[i - 1], frames[i]
		if p <= b[1] then
			local s = b[1] > a[1] and (p - a[1]) / (b[1] - a[1]) or 1
			return a[2] + (b[2] - a[2]) * (ease and ease(s) or s)
		end
	end
	return frames[#frames][2]
end

-- A band [a, b] clipped to [lo, hi]: its visible x0, x1 and the texture's u0, u1 across it; nil when nothing shows.
function Logic.Clip(a, b, lo, hi)
	local x0, x1 = max(a, lo), min(b, hi)
	if x1 - x0 <= 0.01 or b <= a then
		return nil
	end
	return { x0 = x0, x1 = x1, u0 = (x0 - a) / (b - a), u1 = (x1 - a) / (b - a) }
end

-- The timings (dr.js LOOKS.X3, dr.css): the dashes march one period in 2.3 s (2.4 until the user's in-game look,
-- 12 Dec); the glint (linear) crosses in the first 11 % of 9.6 s; the level sweep (cubic-bezier(.45,.05,.35,1))
-- crosses in the first 20 % of 8 s, fading in by 2 % and out at 21 %; the crest's pulse (ease-in-out) on the same
-- 8 s: .25, up to .85 at 23 %, back at 36 %.
Logic.XPFX = { march = 2.3, glint = 9.6, glintRun = 0.11, sweep = 8, sweepRun = 0.2 }

local function sweepEase(s)
	return Logic.Bezier(0.45, 0.05, 0.35, 1, s)
end
local function inOut(s)
	return Logic.Bezier(0.42, 0, 0.58, 1, s)
end

-- What moves at time t (seconds) on the bar o (Logic.XPBar) whose ready part is w long (the notch included when it
-- reaches the crest); gw / sw: the glint's and the sweep's band widths. Fields, each nil when it doesn't show:
-- march (the dashes' offset, in periods), glint / sweep (a clipped band, Logic.Clip, with a = its opacity, 0 to 1),
-- pulse (the crest's pulse opacity).
function Logic.XPMotion(t, o, w, gw, sw)
	local m, X = {}, Logic.XPFX
	if o.capped then
		return m
	end
	if o.ol then
		m.march = (t % X.march) / X.march
	end
	if w > 0 and not o.levelUp then
		local p = (t % X.glint) / X.glint
		if p < X.glintRun then
			local x = o.c - gw + p / X.glintRun * (w + gw)
			m.glint = Logic.Clip(x, x + gw, o.c, o.c + w)
			if m.glint then
				m.glint.a = 1
			end
		end
	end
	if o.levelUp then
		local p = (t % X.sweep) / X.sweep
		local a = track(p, { { 0, 0 }, { 0.02, 1 }, { X.sweepRun, 1 }, { X.sweepRun + 0.01, 0 }, { 1, 0 } }, sweepEase)
		if a > 0 and w > 0 then
			local x = o.c - sw + track(p, { { 0, 0 }, { X.sweepRun, w + sw }, { 1, w + sw } }, sweepEase)
			m.sweep = Logic.Clip(x, x + sw, o.c, o.c + w)
			if m.sweep then
				m.sweep.a = a
			end
		end
		m.pulse = track(p, { { 0, 0.25 }, { 0.16, 0.25 }, { 0.23, 0.85 }, { 0.36, 0.25 }, { 1, 0.25 } }, inOut)
	end
	return m
end
