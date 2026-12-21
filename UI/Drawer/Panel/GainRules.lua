-- Clean Quest Log: the chain panel's XP & rep tab, pure rules: the chain's XP still to come, and your standing rows.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

----------------------------------------
-- XP & rep
----------------------------------------
function Logic.XPLeft(chain)
	local n = 0
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.step >= (chain.current or 0) then
			n = n + (r.xp or 0)
		end
	end
	return n
end

-- Your XP bar with the chain's XP to come: { level, frac (fill 0-1), ghost (chain's part), up (level-up),
-- from, to (whole percents; up: to is into the next level, whose bar is 1.1 x this one's) }, or nil with no XP.
-- p: ns.M.player. At the maximum level (p.atMax, the window's bar's own test) { level, capped } alone.
function Logic.XPLine(p, gain)
	if not (gain and gain > 0) then
		return nil
	end
	local level, cur, max = p.level, p.xp or 0, p.max or 0
	if p.atMax or max <= 0 then
		return { level = level, capped = true }
	end
	local e = cur + gain
	local out = { level = level, frac = math.min(1, cur / max), ghost = gain / max, from = math.floor(100 * cur / max + 0.5) }
	if e >= max then
		out.up = true
		out.to = math.min(99, math.floor(100 * (e - max) / (max * 1.1) + 0.5))
	else
		out.to = math.floor(100 * e / max + 0.5)
	end
	return out
end

Logic.STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
Logic.SMAX = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 1000 }

function Logic.StandAfter(i, v, gain)
	local S = Logic.SMAX
	v = v + gain
	while i < 8 and v >= S[i] do
		v = v - S[i]
		i = i + 1
	end
	while i > 1 and v < 0 do
		i = i - 1
		v = v + S[i]
	end
	return i, math.min(math.max(v, 0), S[i])
end

-- Reputation still to come per faction from step `from` (default yours; 0 = whole chain): { { id, name, amount } }.
function Logic.RepLeft(chain, repOf, from)
	local by, list = {}, {}
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.step >= (from or chain.current or 0) then
			for _, e in ipairs(repOf(r.id) or {}) do
				local t = by[e.id]
				if not t then
					t = { id = e.id, name = e.name, amount = 0 }
					by[e.id] = t
					list[#list + 1] = t
				end
				t.amount = t.amount + e.amount
			end
		end
	end
	local out = {}
	for _, t in ipairs(list) do
		if t.amount ~= 0 then
			out[#out + 1] = t
		end
	end
	return out
end

-- The standing rows: facs { { id, name, i, v, gain, whole } }. Standing-ups first, then biggest gain,
-- then biggest whole; `top` get a row, the rest one line ("+250 each with 4 more factions"); returns rows, rest.
function Logic.StandRows(facs, top)
	local ups, rest = {}, {}
	local sorted = {}
	for _, f in ipairs(facs) do
		sorted[#sorted + 1] = f
	end
	table.sort(sorted, function(a, b)
		if a.gain ~= b.gain then
			return a.gain > b.gain
		end
		if (a.whole or 0) ~= (b.whole or 0) then
			return (a.whole or 0) > (b.whole or 0)
		end
		return (a.id or 0) < (b.id or 0)
	end)
	for _, f in ipairs(sorted) do
		local i = Logic.StandAfter(f.i, f.v, f.gain)
		f.after, f.up = i, i > f.i
		if f.up then
			ups[#ups + 1] = f
		else
			rest[#rest + 1] = f
		end
	end
	local order = ups
	for _, f in ipairs(rest) do
		order[#order + 1] = f
	end
	local rows, left = {}, {}
	for k, f in ipairs(order) do
		if k <= top then
			rows[#rows + 1] = f
		else
			left[#left + 1] = f
		end
	end
	if #left == 0 then
		return rows, nil
	end
	local function amt(f)
		return f.whole or f.gain
	end
	local same, low = true, amt(left[1])
	for _, f in ipairs(left) do
		same = same and amt(f) == amt(left[1])
		low = math.min(low, amt(f))
	end
	local n = #left .. " more " .. (#left == 1 and "faction" or "factions")
	return rows, same and (Logic.Signed(amt(left[1])) .. " each with " .. n) or (n .. ", from " .. Logic.Signed(low))
end
