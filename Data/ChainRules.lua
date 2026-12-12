-- Clean Quest Log: the quest chain rules, pure (Logic's chain section, PLAN.md 4.8): a port of the mock's chain
-- generator (tools/reference/gen_data.py chain_rows 36-85 over questdb.py chain 186-231) and the drawer's
-- open rule, so the offline tests (test_chain's fixtures) can check it against the mock exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local max, min = math.max, math.min
local tostring, type, ipairs, pairs = tostring, type, ipairs, pairs

------------------------------------------------------------------------------------------------------------------------
-- Quest chain (questdb.py chain() + gen_data.py chain_rows())
------------------------------------------------------------------------------------------------------------------------
Logic.FACTION_MASK = { Alliance = 77, Horde = 178 }
Logic.CHAIN_LIMIT = 150

-- questdb.ids(): a number or a list of numbers -> positive ids in order.
local function ids(v, out)
	out = out or {}
	if type(v) == "number" then
		if v > 0 then
			out[#out + 1] = v
		end
	elseif type(v) == "table" then
		for _, x in ipairs(v) do
			if type(x) == "number" and x > 0 then
				out[#out + 1] = x
			end
		end
	end
	return out
end
Logic.Ids = ids

-- The place of a quest's giver or turn-in from its startedBy / finishedBy ({ npcs, objects, items }): the first NPC,
-- else the first object (Questie's and Kerzo's order; the mock read NPCs only, and the user chose objects too on
-- 9 Dec 2026). Items have no place. `place(id, kind)` looks one up ("npc" / "object"); nil when there is none.
function Logic.FirstPlace(by, place)
	if type(by) ~= "table" then
		return nil
	end
	local nid = ids(by[1])[1]
	local p = nid and place(nid, "npc")
	if p then
		return p
	end
	local oid = ids(by[2])[1]
	return oid and place(oid, "object") or nil
end

-- The breadth-first walk with longest-path step numbers (questdb.chain). db.quest(id) returns the raw QuestieDB
-- fields (or nil). Returns the nodes as { id, step, rec } sorted by (step, id); a node in a cycle has step nil and
-- sorts last, as there.
function Logic.ChainWalk(qid, db, limit)
	limit = limit or Logic.CHAIN_LIMIT
	local recs = {}
	local function rec(id)
		local r = recs[id]
		if r == nil then
			r = db.quest(id) or false
			recs[id] = r
		end
		return r or {}
	end
	local seen, queue, head, nodes = { [qid] = true }, { qid }, 1, {}
	local edges, edgeList = {}, {}
	local function edge(a, b)
		edges[a] = edges[a] or {}
		if not edges[a][b] then
			edges[a][b] = true
			edgeList[a] = edgeList[a] or {}
			edgeList[a][#edgeList[a] + 1] = b
		end
	end
	while head <= #queue and #nodes < limit do
		local cur = queue[head]
		head = head + 1
		nodes[#nodes + 1] = cur
		local r = rec(cur)
		local pre = ids(r.parentQuest, ids(r.preQuestGroup, ids(r.preQuestSingle)))
		local nxt = ids(r.childQuests, ids(r.nextQuestInChain))
		for _, p in ipairs(pre) do
			edge(p, cur)
			if not seen[p] then
				seen[p] = true
				queue[#queue + 1] = p
			end
		end
		for _, n in ipairs(nxt) do
			edge(cur, n)
			if not seen[n] then
				seen[n] = true
				queue[#queue + 1] = n
			end
		end
	end
	local indeg, isNode = {}, {}
	for _, n in ipairs(nodes) do
		indeg[n], isNode[n] = 0, true
	end
	for a, outs in pairs(edges) do
		if isNode[a] then
			for b in pairs(outs) do
				if isNode[b] then
					indeg[b] = indeg[b] + 1
				end
			end
		end
	end
	local step, topo, th = {}, {}, 1
	for _, n in ipairs(nodes) do
		if indeg[n] == 0 then
			step[n] = 1
			topo[#topo + 1] = n
		end
	end
	while th <= #topo do
		local u = topo[th]
		th = th + 1
		for _, v in ipairs(edgeList[u] or {}) do
			if isNode[v] then
				step[v] = max(step[v] or 0, step[u] + 1)
				indeg[v] = indeg[v] - 1
				if indeg[v] == 0 then
					topo[#topo + 1] = v
				end
			end
		end
	end
	local out = {}
	for _, n in ipairs(nodes) do
		out[#out + 1] = { id = n, step = step[n], rec = rec(n) }
	end
	table.sort(out, function(a, b)
		local sa, sb = a.step or 999, b.step or 999
		if sa ~= sb then
			return sa < sb
		end
		return a.id < b.id
	end)
	return out
end

-- Whether a quest is open to the player's faction (gen_data.alliance): excluded only when requiredRaces is a
-- non-zero number sharing no bit with the faction mask. mask nil (unknown faction) filters nothing.
function Logic.FactionOK(rec, mask)
	if not mask then
		return true
	end
	local races = rec and rec.requiredRaces
	if type(races) ~= "number" or races == 0 then
		return true
	end
	return Logic.Band(races, mask) ~= 0
end

-- The drawer's rows (gen_data.chain_rows). db: { quest(id) -> raw fields, place(npcID) -> { name, zone, x, y } or
-- nil, zoneName(zoneOrSort) -> string or nil, xp(id) -> number or nil }. Returns { total, current, rows } or nil when
-- the chain has one step or fewer after the faction filter.
function Logic.Chain(qid, db, mask)
	local walk = Logic.ChainWalk(qid, db)
	local steps, curRaw = {}, nil
	for _, s in ipairs(walk) do
		if s.id == qid then
			curRaw = s.step
		end
		if Logic.FactionOK(s.rec, mask) then
			steps[#steps + 1] = s
		end
	end
	if #steps <= 1 then
		return nil
	end
	local distinct, renum = {}, {}
	for _, s in ipairs(steps) do
		if s.step and not renum[s.step] then
			renum[s.step] = true
			distinct[#distinct + 1] = s.step
		end
	end
	table.sort(distinct)
	for i, v in ipairs(distinct) do
		renum[v] = i
	end
	local curStep = curRaw and renum[curRaw]
	if not curStep then
		return nil -- the quest itself is filtered out or in a cycle: no chain to show
	end
	local groups = {}
	for _, s in ipairs(steps) do
		local name = s.rec.name
		local m = { id = s.id, step = s.step and renum[s.step] or 999, rec = s.rec }
		local last = groups[#groups]
		if last and last.title == name then
			last.members[#last.members + 1] = m
		else
			groups[#groups + 1] = { title = name, members = { m } }
		end
	end
	local rows = {}
	for _, g in ipairs(groups) do
		local ms = g.members
		local first, last = ms[1], ms[#ms]
		local lo, hi = first.step, last.step
		local lvLo, lvHi, xp, cur, obj
		for _, x in ipairs(ms) do
			local lv = x.rec.questLevel
			if lv and lv ~= 0 then
				lvLo = lvLo and min(lvLo, lv) or lv
				lvHi = lvHi and max(lvHi, lv) or lv
			end
			local v = db.xp(x.id)
			if v and v ~= 0 then
				xp = (xp or 0) + v
			end
			if x.id == qid then
				cur = true
			end
			if not obj then
				local t = x.rec.objectivesText
				if type(t) == "table" and type(t[1]) == "string" and t[1] ~= "" then
					obj = t[1]
				end
			end
		end
		local state
		if cur then
			state = "current"
		elseif hi < curStep then
			state = "done"
		else
			state = "future"
		end
		rows[#rows + 1] = {
			range = lo == hi and tostring(lo) or (lo .. "-" .. hi),
			lo = lo, hi = hi, title = g.title, level = lvLo, levelHi = lvHi,
			req = first.rec.requiredLevel, xp = xp,
			zone = db.zoneName(first.rec.zoneOrSort),
			start = Logic.FirstPlace(first.rec.startedBy, db.place),
			["end"] = Logic.FirstPlace(last.rec.finishedBy, db.place),
			obj = obj, state = state, count = #ms, ids = ms,
		}
	end
	for _, r in ipairs(rows) do
		if r.state == "future" then
			r.state = "next"
			break
		end
	end
	local total = 0
	for _, r in ipairs(rows) do
		total = max(total, r.hi)
	end
	return { total = total, current = curStep, rows = rows }
end

-- The row the drawer opens by default (renderDrawer): the next step, else the current one.
function Logic.DefaultStep(chain)
	if not chain then
		return nil
	end
	for i, r in ipairs(chain.rows) do
		if r.state == "next" then
			return i
		end
	end
	for i, r in ipairs(chain.rows) do
		if r.state == "current" then
			return i
		end
	end
	return nil
end

function Logic.ChainXP(chain)
	local total = 0
	for _, r in ipairs(chain.rows) do
		total = total + (r.xp or 0)
	end
	return total
end

-- The chain's rewards for the tray (build 2): xp = every row's, steps = the chain's length, rep = reputation summed per
-- faction over every member quest of every row (largest first, then by faction ID; zero sums left out), items and
-- choose = the last row's last member's (repOf(id) -> { { id, amount, name } }; itemsOf(id) -> { items, choose } or
-- nil while unknown).
function Logic.ChainRewards(chain, repOf, itemsOf)
	local out = { xp = Logic.ChainXP(chain), steps = chain.total, rep = {}, items = {}, choose = false }
	local by, list = {}, {}
	for _, r in ipairs(chain.rows) do
		for _, m in ipairs(r.ids or {}) do
			for _, e in ipairs(repOf(m.id) or {}) do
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
	for _, t in ipairs(list) do
		if t.amount ~= 0 then
			out.rep[#out.rep + 1] = t
		end
	end
	table.sort(out.rep, function(a, b)
		if a.amount ~= b.amount then
			return a.amount > b.amount
		end
		return a.id < b.id
	end)
	local last = chain.rows[#chain.rows]
	local m = last and last.ids and last.ids[#last.ids]
	local it = m and itemsOf(m.id)
	if it then
		out.items = it.items or {}
		out.choose = it.choose and true or false
	end
	out.lastId = m and m.id
	return out
end

-- The drawer is open only while the player wants it and the selected quest has a chain (syncDrawer); the wish is
-- kept when it can't be honoured.
function Logic.DrawerOpen(want, hasChain)
	return (want and hasChain) and true or false
end
