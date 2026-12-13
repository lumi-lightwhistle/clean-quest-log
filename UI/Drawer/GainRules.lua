-- Clean Quest Log: the chain panel's XP & rep tab (G1, the chain overview round, picked 13 Dec 2026), pure rules
-- with no frames: the chain's XP still to come on your bar, and your standing rows after its reputation. Split from
-- UI/Drawer/OverviewRules.lua (the size lint); UI/Drawer/TrayLists.lua draws them; test_overview checks them.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

------------------------------------------------------------------------------------------------------------------------
-- XP & rep (G1: the mock's xpBarRow, standing)
------------------------------------------------------------------------------------------------------------------------
-- The chain's XP still to come: every step from yours on.
function Logic.XPLeft(chain)
	local n = 0
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.step >= (chain.current or 0) then
			n = n + (r.xp or 0)
		end
	end
	return n
end

-- Your XP bar with the chain's XP still to come on it: level, cur, max (UnitLevel, UnitXP, UnitXPMax), gain. Returns
-- { level, frac (your fill 0-1), ghost (the chain's part, 0-1 more), up (it takes you up a level), from, to (whole
-- percents: "P% -> Q%"; up: to is how far into the next level, the next level's bar taken as 1.1 x this one's, the
-- mock's) }, or nil with no bar or no XP to come.
function Logic.XPLine(level, cur, max, gain)
	if not (max and max > 0 and gain and gain > 0) then
		return nil
	end
	cur = cur or 0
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

-- The standings (reaction 1-8, as C_Reputation.GetFactionDataByID gives it) and each one's size (the mock's SMAX).
Logic.STANDING = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
Logic.SMAX = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 1000 }

-- Where a gain leaves you: standing i, v into it -> i, v (the mock's standAfter).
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

-- Reputation still to come per faction: every step from yours on (repOf(id) -> { { id, amount, name } }); from: the
-- first step counted (default yours; 0, the whole chain). Returns { { id, name, amount } }, zero sums left out, in the
-- order first seen.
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

-- The standing rows: facs { { id, name, i, v, gain, whole } } (your standing i, v into it; the gain still to come; the
-- whole chain's, shown). A faction this takes up a standing first, then the biggest gains still to come, then the
-- biggest whole; the first `top` get a row ({ ..., up, after (the standing it ends on) }), the rest one line: "+250
-- each with 4 more factions" or "4 more factions, from +25" (the whole chain's, else the gains). Returns rows, rest
-- line (nil when none are left).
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
