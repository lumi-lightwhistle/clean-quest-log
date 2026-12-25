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

-- Whether a quest is for your class (class: the game's number for it, UnitClass's third; nil: every quest is).
function Logic.ClassOK(rec, class)
	local classes = rec and rec.requiredClasses
	if not class or type(classes) ~= "number" or classes == 0 then
		return true
	end
	return Logic.Band(classes, 2 ^ (class - 1)) ~= 0
end

local function marks(rec, id) -- Questie's "only one of these"
	for _, x in ipairs(ids(rec.exclusiveTo)) do
		if x == id then
			return true
		end
	end
	return false
end

-- One of each quest's versions (24 Dec 2026): a step's quests of one name of which Questie says you can do only one (The
-- Great Masquerade, from either of two givers). Kept: qid, else the one you have, else the one you've done (db.had), else
-- the first. steps: in step order. Those of one name it doesn't mark are quests of their own (Beached Sea Turtle).
local function oneVersion(steps, qid, db)
	local function rank(id)
		return id == qid and 3 or db.had and db.had(id) or 0
	end
	local out = {}
	for _, s in ipairs(steps) do
		local at
		for i = #out, 1, -1 do
			local o = out[i]
			if o.step ~= s.step then
				break
			elseif o.rec.name and o.rec.name == s.rec.name and (marks(o.rec, s.id) or marks(s.rec, o.id)) then
				at = i
				break
			end
		end
		if not at then
			out[#out + 1] = s
		elseif rank(s.id) > rank(out[at].id) then
			out[at] = s
		end
	end
	return out
end

-- The steps of quest qid's chain that count for you, in step order, their numbers from 1 on ({ [step] = number }) and qid's own; nil when that
-- is one quest or fewer: the other faction's are left out (mask), other classes' (class; never qid itself) and a quest's other versions
-- (oneVersion).
local function stepsOf(qid, db, mask, class)
	local steps, curRaw = {}, nil
	for _, s in ipairs(Logic.ChainWalk(qid, db)) do
		if s.id == qid then
			curRaw = s.step
		end
		if Logic.FactionOK(s.rec, mask) and (s.id == qid or Logic.ClassOK(s.rec, class)) then
			steps[#steps + 1] = s
		end
	end
	steps = oneVersion(steps, qid, db)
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
	return steps, renum, curRaw and renum[curRaw]
end

-- Whether Logic.Chain has a chain for qid: none of what only its rows need is asked for.
function Logic.IsChain(qid, db, mask, class)
	return select(3, stepsOf(qid, db, mask, class)) ~= nil
end

-- The drawer's rows. db: { quest(id) -> raw fields, place(npcID) -> { name, zone, x, y } or nil, zoneName(zoneOrSort),
-- xp(id), had(id) -> 2 in your log, 1 done, else nil }. Returns { total, current, rows } or nil when there is none (stepsOf).
-- A row per quest (same-titled steps stay apart): { id, step, range, title, level, req, xp, zone, ... rec }.
function Logic.Chain(qid, db, mask, class)
	local steps, renum, curStep = stepsOf(qid, db, mask, class)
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

function Logic.DefaultStep(chain) -- test hook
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
