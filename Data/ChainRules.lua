-- Clean Quest Log: the quest chain rules, pure (Logic's chain section): the chain generator and the drawer's open rule.
local _, ns = ...
local Logic = ns.Logic

local max = math.max
local tostring, type, ipairs, pairs = tostring, type, ipairs, pairs

----------------------------------------
-- Quest chain
----------------------------------------
Logic.FACTION_MASK = { Alliance = 77, Horde = 178 }
Logic.CHAIN_LIMIT = 150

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

-- The place of a quest's giver or turn-in (startedBy / finishedBy): the first NPC, else the first object (Questie's and
-- Kerzo's order); items have none. `place(id, kind)` looks up ("npc" / "object"); nil when none.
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

-- rec(id): db.quest(id) once per id; {} when it has none.
local function recReader(db)
	local recs = {}
	return function(id)
		local r = recs[id]
		if r == nil then
			r = db.quest(id) or false
			recs[id] = r
		end
		return r or {}
	end
end

-- Breadth-first from qid over pre/next links, at most limit nodes: nodes in visit order, edges[a][b] = true and
-- edgeList[a] = { b, ... } in first-seen order.
local function walkLinks(qid, rec, limit)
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
	local function visit(id)
		if not seen[id] then
			seen[id] = true
			queue[#queue + 1] = id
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
			visit(p)
		end
		for _, n in ipairs(nxt) do
			edge(cur, n)
			visit(n)
		end
	end
	return nodes, edges, edgeList
end

-- Longest-path step numbers over the walked nodes (Kahn's order); a node in a cycle gets none.
local function longestSteps(nodes, edges, edgeList)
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
	return step
end

-- (step, id), stepless last.
local function byStep(a, b)
	local sa, sb = a.step or 999, b.step or 999
	if sa ~= sb then
		return sa < sb
	end
	return a.id < b.id
end

-- The breadth-first walk with longest-path step numbers: nodes { id, step, rec } sorted by (step, id); a node in a
-- cycle has step nil and sorts last. db.quest(id) returns the raw QuestieDB fields (or nil).
function Logic.ChainWalk(qid, db)
	local rec = recReader(db)
	local nodes, edges, edgeList = walkLinks(qid, rec, Logic.CHAIN_LIMIT)
	local step = longestSteps(nodes, edges, edgeList)
	local out = {}
	for _, n in ipairs(nodes) do
		out[#out + 1] = { id = n, step = step[n], rec = rec(n) }
	end
	table.sort(out, byStep)
	return out
end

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

-- The drawer's rows. db: { quest(id) -> raw fields, place(npcID) -> { name, zone, x, y } or nil, zoneName(zoneOrSort),
-- xp(id) }. Returns { total, current, rows } or nil when the chain has one step or fewer after the faction filter.
-- A row per quest (same-titled steps stay apart): { id, step, range, title, level, req, xp, zone, ... rec }.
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
		return nil
	end
	local rows = {}
	for _, s in ipairs(steps) do
		local r, step = s.rec, s.step and renum[s.step] or 999
		local lv, xp, obj = r.questLevel, db.xp(s.id), r.objectivesText
		local state
		if s.id == qid then
			state = "current"
		elseif step < curStep then
			state = "done"
		else
			state = "future"
		end
		rows[#rows + 1] = {
			id = s.id, step = step, range = tostring(step), title = r.name, level = lv ~= 0 and lv or nil,
			req = r.requiredLevel, xp = xp ~= 0 and xp or nil, zone = db.zoneName(r.zoneOrSort),
			start = Logic.FirstPlace(r.startedBy, db.place), ["end"] = Logic.FirstPlace(r.finishedBy, db.place),
			obj = type(obj) == "table" and type(obj[1]) == "string" and obj[1] ~= "" and obj[1] or nil,
			state = state, rec = r,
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
		total = max(total, r.step)
	end
	return { total = total, current = curStep, rows = rows }
end

-- The drawer is open only while the player wants it and the selected quest has a chain (a frozen name; nothing
-- calls it since the chain opens on any quest).
function Logic.DrawerOpen(want, hasChain)
	return (want and hasChain) and true or false
end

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

-- The chain's rewards for the tabs: xp = every row's, steps = the chain's length, rep = reputation summed per faction
-- (largest first, then faction ID; zero sums left out); repOf(id) -> { { id, amount, name } }.
function Logic.ChainRewards(chain, repOf)
	local out = { xp = Logic.ChainXP(chain), steps = chain.total, rep = {} }
	local by, list = {}, {}
	for _, r in ipairs(chain.rows) do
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
	return out
end

