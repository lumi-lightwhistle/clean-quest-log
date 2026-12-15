-- Clean Quest Log: the XP bar's pure rules, no frames: the bar's parts and feather join (Logic.XPBar), its tooltip
-- (Logic.XPTip5) and centre text, so the offline tests can check them exactly. Nothing on the bar moves.
local _, ns = ...
local Logic = ns.Logic

local max, min = math.max, math.min
local tostring = tostring

----------------------------------------
-- Shared
----------------------------------------
local function byXP(a, b)
	if (a.xp or 0) ~= (b.xp or 0) then
		return (a.xp or 0) > (b.xp or 0)
	end
	return (a.id or 0) < (b.id or 0)
end

----------------------------------------
-- The bar's parts
----------------------------------------
-- Two parts (14 Dec 2026, the user: the selected quest is not on the bar): your XP (0 to c) and the XP your completed
-- quests will give you (c to r), green when turning them in would level you. BW: channel length; rad: end clamp; fw:
-- the feather join's width (nil: no join). Fields: capped, c, r, R, N, levelUp, need, join ({ x0, x1 }: where the
-- ready part fades in over the earned one; nil with no ready XP).
function Logic.XPBar(p, readyXP, readyN, BW, rad, fw)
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
	o.join = Logic.XPJoin(o.c, o.r, fw)
	return o
end

-- The feather join (the user's pick, 14 Dec 2026): fw wide (L.xpf.feather screen pixels), centred on c, but never more
-- than 1.4 x the shorter part (the earned or the ready one), so a thin part is never swallowed. nil when either part
-- is empty.
function Logic.XPJoin(c, r, fw)
	if not fw or r - c <= 0.01 or c <= 0.01 then
		return nil
	end
	local w = min(fw, 1.4 * (r - c), 1.4 * c)
	return { x0 = c - w / 2, x1 = c + w / 2 }
end

-- The bar's tooltip: one for the whole bar, the part under the pointer (kind "cur" or "ready"; nil = "cur") lit.
-- o.R / o.N: every ready quest. quests: the model's. Lines ({ kind, key, value, ... }):
--   head  "Level N" and the XP (value)          bar   the mini bar: parts = { { fraction of the level, swatch } }
--   row   swatch, key, value, vcol (nil white, "ice"), hi (the part under the pointer)
--   sub   a dim row under the lit one (a ready quest)        note  a line under the lit one
--   rule  the line above the outcome            green  the level-up line   (a row with dim = true: the outcome's)
-- Swatches: "cur", "ready", "green" (ready XP that levels you).
local function pct0(v)
	return tostring(math.floor(100 * v + 0.5)) .. "%"
end

function Logic.XPTip5(p, o, quests, kind)
	local lines = { { kind = "head", key = "Level " .. tostring(p.level) } }
	if o.capped then
		return lines
	end
	kind = kind or "cur"
	local MAX, CUR = p.max, p.xp or 0
	local nextLv = tostring((p.level or 0) + 1)
	local function add(l)
		lines[#lines + 1] = l
	end
	lines[1].value = Logic.Fmt(CUR) .. " / " .. Logic.Fmt(MAX)
	add({ kind = "bar", parts = { { CUR / MAX, "cur" }, { min(o.R, MAX - CUR) / MAX, o.levelUp and "green" or "ready" } } })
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

-- The centre text's parts { text, colour key }: "white" (the numbers, the user 14 Dec 2026: nothing else), "max" (cap).
function Logic.XPCentre(p, o)
	if o.capped then
		return { { "Maximum level", "max" } }
	end
	return { { Logic.Fmt(p.xp or 0) .. " / " .. Logic.Fmt(p.max), "white" } }
end
