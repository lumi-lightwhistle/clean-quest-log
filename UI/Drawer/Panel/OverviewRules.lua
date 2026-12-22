-- Clean Quest Log: the chain panel's pure rules (no frames): where a step takes you, the rewards a step at a time, and
-- the words of both. Chain/ChainHeads.lua, TrayLists.lua and Tray.lua draw them; tests check them.
local _, ns = ...
local Logic = ns.Logic

local NDASH = "\226\128\147"

function Logic.Signed(n)
	return (n > 0 and "+" or "") .. Logic.Fmt(n)
end

function Logic.StepRange(list)
	local n = #list
	if n == 0 then
		return ""
	elseif n == 1 then
		return "Step " .. list[1]
	elseif list[n] - list[1] + 1 == n then
		return "Steps " .. list[1] .. NDASH .. list[n]
	end
	return "Steps " .. table.concat(list, ", ")
end

----------------------------------------
-- Where a step takes you
----------------------------------------
Logic.RAIDS = { [2717] = true, [2159] = true, [2677] = true, [1977] = true, [3429] = true, [3428] = true,
	[3456] = true }

-- The zone most of a step's objectives are in: counts { [zoneID] = weight } (a spawner's zone 1, an area to reach 3);
-- order is first seen (a tie goes to the first). nil with none.
function Logic.TopZone(counts, order)
	local best, bw
	for _, z in ipairs(order or {}) do
		local w = counts[z] or 0
		if w > 0 and (not bw or w > bw) then
			best, bw = z, w
		end
	end
	return best
end

-- Where a step takes you: its objectives' zone (obj), else the dungeon it is filed under (inst), where you hand it in
-- (to), pick it up (from), or its filed zone. Filed is a fallback only: The Missing Diplomat files all 17 steps
-- under Stormwind City.
function Logic.StepAt(c)
	return c.obj or c.inst or c.to or c.from or c.filed
end

----------------------------------------
-- Rewards a step at a time
----------------------------------------
-- A group per row that gives items: { n, id, title, items, kind, nChoice, choice, state ("done", "cur", "ahead" against
-- cur) }. kind (Logic.GiveSplit): "one", "split" (one of the first nChoice, plus the rest), "some" (database items that
-- can't tell: one or more) or nil (one item, or all given). itemsOf(id) -> { items, choose, nChoice, guess } or nil
-- while unknown (Q.PanelItems). Returns the groups, the items' count and whether any step is unknown.
function Logic.RewardGroups(chain, itemsOf, cur)
	local out, count, pending = {}, 0, false
	for _, r in ipairs(chain and chain.rows or {}) do
		local it = itemsOf(r.id)
		if it == nil then
			pending = true
		elseif #(it.items or {}) > 0 then
			local n = r.step
			local choose, fixed = Logic.GiveSplit(it)
			local kind = #choose > 0 and (#fixed > 0 and "split" or "one") or (it.guess and #it.items > 1 and "some")
				or nil
			out[#out + 1] = { n = n, id = r.id, title = r.title, items = it.items, kind = kind, nChoice = #choose,
				choice = kind ~= nil,
				state = n < (cur or 0) and "done" or (n == cur and "cur" or "ahead") }
			count = count + #it.items
		end
	end
	return out, count, pending
end

-- The words beside a reward's icons (round 42, "Just the choice"): "Choose 1 of 3", "Choose 1 of 2, plus 1", "One or
-- more of 3" (the database can't tell), "All 2"; nil for one item.
function Logic.ChoiceWords(g)
	local n = #(g.items or {})
	if n < 2 then
		return nil
	elseif g.kind == "one" then
		return "Choose 1 of " .. n
	elseif g.kind == "split" then
		return "Choose 1 of " .. g.nChoice .. ", plus " .. (n - g.nChoice)
	elseif g.kind == "some" then
		return "One or more of " .. n
	end
	return "All " .. n
end

-- The chain's levels, { lowest, highest }, or nil when none is known.
function Logic.ChainLevels(chain)
	local lo, hi
	for _, r in ipairs(chain and chain.rows or {}) do
		if r.level then
			lo = math.min(lo or r.level, r.level)
			hi = math.max(hi or r.level, r.level)
		end
	end
	return lo and { lo, hi } or nil
end
