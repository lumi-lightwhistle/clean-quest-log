-- Clean Quest Log: the chain panel's Rewards view, pure rules: the chain's XP still to come, and your standing rows.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

----------------------------------------
-- XP & rep
----------------------------------------
function Logic.XPLeft(chain)
	local n = 0
	for _, r in Logic.Steps(chain, true) do
		if r.step >= (chain.current or 0) then
			n = n + (r.xp or 0)
		end
	end
	return n
end

-- What the chain pays: { all, left (from your step on) }. goldOf(id): a quest's, in copper (ns.GoldOf).
function Logic.GoldSums(chain, goldOf)
	local out = { all = 0, left = 0 }
	for _, r in Logic.Steps(chain, true) do
		local n = goldOf(r.id) or 0
		out.all = out.all + n
		out.left = out.left + (r.step >= chain.current and n or 0)
	end
	return out
end

-- The Rewards view's gold, a line for each quest that pays: { { title, id, state, gold } }. short: the finished steps' in
-- one, { done (how many steps), state, gold }, once two of their quests or more pay. A step you do only one quest of: one line, by its words.
function Logic.GoldLines(chain, goldOf, short)
	local out, one, paid, seen = {}, { state = "done", gold = 0, done = 0 }, 0, {}
	for _, r in Logic.Steps(chain, true) do
		local n, done = goldOf(r.id) or 0, r.step < chain.current
		if done and not seen[r.step] then
			seen[r.step], one.done = true, one.done + 1
		end
		if n > 0 then
			out[#out + 1] = { title = r.choice or r.title, id = r.id, state = r.state, gold = n }
			one.gold, paid = one.gold + (done and n or 0), paid + (done and 1 or 0)
		end
	end
	if not short or paid < 2 then
		return out
	end
	local cut = { one }
	for i = paid + 1, #out do -- the rows stand in step order: the finished first
		cut[#cut + 1] = out[i]
	end
	return cut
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
	for _, r in Logic.Steps(chain, true) do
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

-- The standing rows in order: facs { { id, name, i, v, gain, whole } }, each given `after` (the standing it ends at) and
-- `up` (a better one than today's). Those first, then the biggest gain, then the biggest of the whole chain.
function Logic.StandRows(facs)
	local out = {}
	for n, f in ipairs(facs) do
		f.after = Logic.StandAfter(f.i, f.v, f.gain)
		f.up = f.after > f.i
		out[n] = f
	end
	table.sort(out, function(a, b)
		if a.up ~= b.up then
			return a.up
		elseif a.gain ~= b.gain then
			return a.gain > b.gain
		elseif (a.whole or 0) ~= (b.whole or 0) then
			return (a.whole or 0) > (b.whole or 0)
		end
		return (a.id or 0) < (b.id or 0)
	end)
	return out
end
