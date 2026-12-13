-- Clean Quest Log: the chain panel's tabs, pure rules with no frames (the chain overview round, all picked 13 Dec 2026:
-- Overview O8, Route R2, Rewards W1, XP & rep G1; ..\CQL-session-prompts\24-chain-overview\BUILD-PLAN.md and its
-- mock's r3.js / r2.js): where each step takes you, the route's legs and its places, the rewards a step at a time
-- and the one that leads, and the Overview's number strip (your XP line and standing rows: UI/Drawer/GainRules.lua).
-- UI/Drawer/TrayTabs.lua and TrayLists.lua draw them; the offline tests (test_overview) check them exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local DOT, NDASH = " \194\183 ", "\226\128\147"

local function has(list, v)
	for _, x in ipairs(list) do
		if x == v then
			return true
		end
	end
	return false
end

-- "+75" / "-25" / "0".
function Logic.Signed(n)
	return (n > 0 and "+" or "") .. Logic.Fmt(n)
end

-- "Step 3", "Steps 3-5" (an en dash) or "Steps 3, 5, 9" (the mock's range()).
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

------------------------------------------------------------------------------------------------------------------------
-- Where a step takes you (the plan's 2.1; the mock's data/objz.py)
------------------------------------------------------------------------------------------------------------------------
-- The classic raids by area ID (Questie's ZoneDB knows which areas are instances, not which are raids): Molten Core,
-- Onyxia's Lair, Blackwing Lair, Zul'Gurub, the Ruins and Temple of Ahn'Qiraj, Naxxramas.
Logic.RAIDS = { [2717] = true, [2159] = true, [2677] = true, [1977] = true, [3429] = true, [3428] = true,
	[3456] = true }

-- The zone most of a step's objectives are in: counts { [zoneID] = weight } (a spawner's zone 1, an area to reach 3),
-- order the zone IDs as first seen (a tie goes to the first). nil with none.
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

-- Where a step takes you, the first known of: its objectives' zone (obj), the dungeon it is filed under (inst), where
-- you hand it in (to), where you pick it up (from), the zone it is filed under (filed). The filed zone, the quest
-- log's header, is only a fallback: for a quarter of chains it is somewhere you don't go (The Missing Diplomat files
-- all 17 steps under Stormwind City).
function Logic.StepAt(c)
	return c.obj or c.inst or c.to or c.from or c.filed
end

------------------------------------------------------------------------------------------------------------------------
-- The steps, their legs and places (Route R2: the mock's stepsOf, legsOf, placesOf)
------------------------------------------------------------------------------------------------------------------------
-- Each row's step and its three places: placesOf(row) -> { from, at, to } (each a place { name, k }: k 0 a zone, 1 a
-- dungeon, 2 a raid; nil unknown). Returns { { n, id, title, level, xp, from, at, to } } in the rows' order.
function Logic.ChainSteps(chain, placesOf)
	local out = {}
	for _, r in ipairs(chain and chain.rows or {}) do
		local p = placesOf(r) or {}
		out[#out + 1] = { n = r.step, id = r.id, title = r.title, level = r.level, xp = r.xp, from = p.from, at = p.at,
			to = p.to }
	end
	return out
end

-- A leg each time the chain moves you, in order (walking each step's pick up, where it takes you and hand in): { name,
-- k, steps, range, does (the steps you do there), state ("done", "cur" or "ahead"), only ("hand in", "pick up" or
-- "hand in, pick up" for a stop where you only do that), line ("Steps 1-4", "Step 9 · hand in") }. A step that moves
-- you belongs to both legs it joins, so a leg's steps can overlap the next one's. cur: your step. nil with no places.
function Logic.Legs(steps, cur)
	local legs, here, first = {}, nil, {}
	for _, s in ipairs(steps) do
		first[s.n] = first[s.n] or s
		for _, p in ipairs({ s.from or false, s.at or false, s.to or false }) do
			if p and p.name then
				if p.name ~= here then
					legs[#legs + 1] = { name = p.name, k = p.k or 0, steps = { s.n } }
					here = p.name
				elseif not has(legs[#legs].steps, s.n) then
					local l = legs[#legs]
					l.steps[#l.steps + 1] = s.n
				end
			end
		end
	end
	if #legs == 0 then
		return nil
	end
	local curAt = first[cur] and first[cur].at and first[cur].at.name
	local curSet = false
	for _, l in ipairs(legs) do
		local a, b = l.steps[1], l.steps[#l.steps]
		l.range = a == b and tostring(a) or (a .. NDASH .. b)
		l.does = {}
		for _, n in ipairs(l.steps) do
			for _, s in ipairs(steps) do
				if s.n == n and s.at and s.at.name == l.name and not has(l.does, n) then
					l.does[#l.does + 1] = n
				end
			end
		end
		local inCur = has(l.steps, cur)
		if not curSet and inCur and l.name == curAt then
			l.state, curSet = "cur", true
		elseif b < (cur or 0) or (inCur and not curSet) then
			l.state = "done"
		else
			l.state = "ahead"
		end
		if #l.does == 0 then
			local s = first[a]
			l.only = #l.steps > 1 and "hand in, pick up" or (s.to and s.to.name == l.name and "hand in" or "pick up")
		end
		l.line = (#l.steps > 1 and "Steps " or "Step ") .. l.range .. (l.only and DOT .. l.only or "")
	end
	return legs
end

-- Every place in the order you first go there: { name, k, steps (every step that touches it) }; Route's count, the
-- strip's dungeons and zones and their hovers.
function Logic.ChainPlaces(steps)
	local out, by = {}, {}
	for _, s in ipairs(steps) do
		for _, p in ipairs({ s.from or false, s.at or false, s.to or false }) do
			if p and p.name then
				local e = by[p.name]
				if not e then
					e = { name = p.name, k = p.k or 0, steps = {} }
					by[p.name] = e
					out[#out + 1] = e
				end
				if not has(e.steps, s.n) then
					e.steps[#e.steps + 1] = s.n
				end
			end
		end
	end
	return out
end

------------------------------------------------------------------------------------------------------------------------
-- Rewards a step at a time (Rewards W1, the Overview's reward and Before it)
------------------------------------------------------------------------------------------------------------------------
-- A group per row that gives items, in the rows' order: { n, id, title, items, kind, nChoice, choice, state ("done",
-- "cur" or "ahead" against cur) }. kind (Logic.GiveSplit's rule, the user's labels, 13 Dec 2026): "one" (choose one of
-- them), "split" (one of the first nChoice, plus the rest), "some" (several from the database's index, which can't
-- tell: one or more of them) or nil (one item, or all given); choice = any kind. itemsOf(id) -> { items, choose,
-- nChoice, guess } or nil while unknown (Q.PanelItems). Returns the groups, the items' count (the Rewards tab's) and
-- whether any step is still unknown.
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

-- A group's words in the Rewards tab, right of its icons (the user's labels, 13 Dec 2026; the Overview's lead shows
-- the first item's name and "+N more" instead).
function Logic.KindWords(g)
	local n = #(g.items or {})
	if g.kind == "one" then
		return "One of"
	elseif g.kind == "split" then
		return "One of " .. g.nChoice .. ", plus " .. (n - g.nChoice)
	elseif g.kind == "some" then
		return "One or more"
	end
end

-- The reward the Overview leads with: the end's (the last step's), else the chain's last reward; and the ones before
-- it (every other group not on the last step). nil, {} with no rewards.
function Logic.LeadReward(groups, total)
	local lead
	for _, g in ipairs(groups) do
		if g.n == total then
			lead = g
			break
		end
	end
	if not lead then
		for _, g in ipairs(groups) do
			if g.n ~= total then
				lead = g
			end
		end
	end
	local before = {}
	for _, g in ipairs(groups) do
		if g ~= lead and g.n ~= total then
			before[#before + 1] = g
		end
	end
	return lead, before
end

-- The line under the lead reward: "At the end · 16 steps · you're on 10", "Step 12 of 16 · you're on 10"; with no
-- reward "16 steps · you're on 10".
function Logic.LeadLine(lead, total, cur)
	local on = "you're on " .. tostring(cur or "?")
	if lead and lead.n ~= total then
		return "Step " .. lead.n .. " of " .. total .. DOT .. on
	end
	local prog = tostring(total) .. " steps" .. DOT .. on
	return lead and ("At the end" .. DOT .. prog) or prog
end

------------------------------------------------------------------------------------------------------------------------
-- The Overview's number strip (O8)
------------------------------------------------------------------------------------------------------------------------
-- The boxes, in order, at most 4: XP, Rep (the biggest gain, more: the other gaining factions), Loss (only with a
-- loss, red), the dungeons (Dungeon / Dungeons / Instances with a raid among them) else the zones, Levels. o: { xp,
-- rep = { { name, amount } } (summed per faction), places = Logic.ChainPlaces, levels = { lo, hi } }. A box: { key,
-- label (caps in the panel), text, icon ("xp", "rep", "Dungeon" or "Raid"), more (+N), red }.
function Logic.OverviewStrip(o)
	local out = {}
	if o.xp and o.xp > 0 then
		out[#out + 1] = { key = "xp", label = "XP", text = Logic.Fmt(o.xp), icon = "xp" }
	end
	local gain, loss = {}, {}
	for _, e in ipairs(o.rep or {}) do
		if e.amount > 0 then
			gain[#gain + 1] = e
		elseif e.amount < 0 then
			loss[#loss + 1] = e
		end
	end
	table.sort(gain, function(a, b)
		return a.amount > b.amount
	end)
	table.sort(loss, function(a, b)
		return a.amount < b.amount
	end)
	if #gain > 0 then
		out[#out + 1] = { key = "rep", label = "Rep", text = Logic.Signed(gain[1].amount), icon = "rep",
			more = #gain > 1 and #gain - 1 or nil }
	end
	if #loss > 0 then
		out[#out + 1] = { key = "loss", label = "Loss", text = Logic.Signed(loss[1].amount), icon = "rep",
			more = #loss > 1 and #loss - 1 or nil, red = true }
	end
	local dungeons, zones, raid = {}, {}, false
	for _, p in ipairs(o.places or {}) do
		if (p.k or 0) > 0 then
			dungeons[#dungeons + 1] = p
			raid = raid or p.k == 2
		else
			zones[#zones + 1] = p
		end
	end
	if #dungeons > 0 then
		out[#out + 1] = { key = "dungeons", label = raid and "Instances" or (#dungeons == 1 and "Dungeon" or "Dungeons"),
			text = tostring(#dungeons), icon = "Dungeon", list = dungeons }
	elseif #zones > 0 then
		out[#out + 1] = { key = "zones", label = #zones == 1 and "Zone" or "Zones", text = tostring(#zones), list = zones }
	end
	local lv = o.levels
	if lv and lv[1] then
		out[#out + 1] = { key = "levels", label = "Levels",
			text = lv[1] == lv[2] and tostring(lv[1]) or (lv[1] .. NDASH .. lv[2]) }
	end
	while #out > 4 do
		table.remove(out)
	end
	return out
end

-- The steps' lowest and highest level: { lo, hi }, or nil with none known.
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

-- Where each box starts: each as wide as widths[i], `gutter` between them, the room left over shared equally to the
-- boxes (not the gutters), from x0. Returns the left edges; a rule sits in each gutter's middle.
function Logic.StripX(widths, room, gutter, x0)
	local n, tot = #widths, 0
	for _, w in ipairs(widths) do
		tot = tot + w
	end
	local extra = n > 0 and (room - tot - gutter * (n - 1)) / n or 0
	local xs, x = {}, x0 or 0
	for i, w in ipairs(widths) do
		xs[i] = x
		x = x + w + extra + gutter
	end
	return xs
end
