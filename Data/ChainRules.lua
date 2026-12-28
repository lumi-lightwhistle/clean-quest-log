-- Clean Quest Log: the quest chain rules, pure (Logic's chain section): the chain's rows, from the quests on it (Data/ChainRoad.lua).
local _, ns = ...
local Logic = ns.Logic

local tostring, type, ipairs, pairs = tostring, type, ipairs, pairs

----------------------------------------
-- Quest chain
----------------------------------------
Logic.FACTION_MASK = { Alliance = 4294967373, Horde = 8589934770 } -- (the Skyborne's bits are over 2 ^ 32)

-- The quests a field names (a number or a list), after those of `out`. Questie's minus is "this very one, no other in its place".
local function ids(v, out)
	out = out or {}
	for _, x in ipairs(type(v) == "table" and v or { v }) do
		if type(x) == "number" and x ~= 0 then
			out[#out + 1] = math.abs(x)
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

-- Whether a quest is for you (mask: your race's bit, or your side's).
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

-- One of each quest's versions (24 Dec 2026): of steps with one name and one place, of which Questie says you can do only one (The
-- Great Masquerade, from either of two givers), the first. Those of one name it doesn't mark are quests of their own (Beached Sea
-- Turtle). steps: in step order.
local function oneVersion(steps, L)
	local out = {}
	for _, s in ipairs(steps) do
		local twin
		for i = #out, 1, -1 do
			local o = out[i]
			if o.step ~= s.step then
				break
			end
			twin = twin or L.twins(o.id, s.id)
		end
		if not twin then
			out[#out + 1] = s
		end
	end
	return out
end

-- quests in the chain's order: { { id, rec, step } }.
local function inOrder(quests, L, stepOf)
	local out = {}
	for i, id in ipairs(quests) do
		out[i] = { id = id, rec = L.rec(id), step = stepOf(id) }
	end
	table.sort(out, function(a, b)
		if a.step ~= b.step then
			return a.step < b.step
		end
		return a.id < b.id
	end)
	return out
end

-- Whether Logic.Chain has a chain for qid: none of what only its rows need is asked for.
function Logic.IsChain(qid, db, mask, class)
	return Logic.ChainRoad(qid, Logic.ChainLinks(qid, db, mask, class)) and true or false
end

-- The rows of which you do only one: `choice`, the heading over them. (row.step: still how far on it is, Logic.ChainSteps.)
local function markChoices(rows, L)
	local i = 1
	while rows[i] do
		local to, list = i, { rows[i].id }
		while rows[to + 1] and rows[to + 1].step == rows[i].step and rows[to + 1].state == rows[i].state do
			to = to + 1
			list[#list + 1] = rows[to].id
		end
		local one = rows[i].state == "future" and L.oneOf(list)
		for k = i, one and to or 0 do
			rows[k].choice = one == "choice" and "Choose 1 of " .. #list or "Depends on your choice"
		end
		i = to + 1
	end
end

-- Each row's number, as you count them: quests you can do side by side too (the user, 28 Dec 2026: 18 quests said "14"); those of which you do
-- one share theirs. Returns the last one and yours.
local function number(rows)
	local n, current, far = 0, nil, nil
	for i, r in ipairs(rows) do
		if not (r.choice and rows[i - 1].choice and r.step == far) then
			n = n + 1
		end
		far, r.step, r.range = r.step, n, tostring(n)
		current = r.state == "current" and n or current
	end
	return n, current
end

-- The quests the last step opens at once, under the steps (the user, 27 Dec 2026): rows as a step's, `fork` their heading, `also` what
-- each needs besides, a quest you don't have done and that is no step of the list.
local function addOpens(rows, step, quests, L, row)
	local on = {}
	for _, r in ipairs(rows) do
		on[r.id] = true
	end
	for _, id in ipairs(quests) do
		local r = row(id, step, "future")
		r.fork = ("Opens %d quests"):format(#quests)
		for _, p in ipairs(L.all(id)) do
			if not on[p] and L.had(p) ~= 1 and not L.locked(p) then
				r.also = r.also or {}
				r.also[#r.also + 1] = L.rec(p).name
			end
		end
		rows[#rows + 1] = r
	end
end

-- An ipairs of the chain's own steps: without the quests it opens, which are no part of it and stand last.
-- once (for a sum): of a step you do only one quest of, the first alone.
function Logic.Steps(chain, once)
	local rows, n = chain and chain.rows or {}, 0
	while rows[n + 1] and not rows[n + 1].fork do
		n = n + 1
	end
	return function(_, i)
		repeat
			i = i + 1
		until not (once and rows[i] and rows[i].choice and rows[i - 1] and rows[i - 1].step == rows[i].step)
		if i <= n then
			return i, rows[i]
		end
	end, rows, 0
end

-- The drawer's rows. db: { quest(id) -> raw fields, place(npcID) -> { name, zone, x, y } or nil, zoneName(zoneOrSort),
-- xp(id), had(id) -> 2 in your log, 1 done, else nil; before(id), after(id): the quests that name it, or nil (Data/QuestieLinks.lua);
-- hidden(id): not in this version of the game }.
-- Returns { total, current, rows } or nil when there is none (Logic.ChainRoad). The finished ones, yours, then those to come, numbered so: a
-- step below `current` is done. A row per quest (same-titled steps stay apart): { id, step, range, title, level, req, xp, zone, ... rec }.
-- Last, when nothing says which quest comes after them, those the last step opens, each with `fork` (addOpens); opens: how many.
function Logic.Chain(qid, db, mask, class)
	local L = Logic.ChainLinks(qid, db, mask, class)
	local done, ahead, opens = Logic.ChainRoad(qid, L)
	if not done then
		return nil
	end
	local mine = { qid }
	local stepOf = Logic.ChainSteps({ done, mine, ahead }, L)
	local rows = {}
	local function row(id, step, state)
		local r, xp = L.rec(id), db.xp(id)
		local lv, obj = r.questLevel, r.objectivesText
		return {
			id = id, step = step, range = tostring(step), title = r.name, level = lv ~= 0 and lv or nil,
			req = r.requiredLevel, xp = xp ~= 0 and xp or nil, zone = db.zoneName(r.zoneOrSort),
			start = Logic.FirstPlace(r.startedBy, db.place), ["end"] = Logic.FirstPlace(r.finishedBy, db.place),
			obj = type(obj) == "table" and type(obj[1]) == "string" and obj[1] ~= "" and obj[1] or nil,
			state = state, rec = r, during = state == "future" and r.availableStartingWith == qid or nil,
		}
	end
	local function add(steps, state)
		for _, s in ipairs(steps) do
			rows[#rows + 1] = row(s.id, s.step, state)
		end
	end
	add(inOrder(done, L, stepOf), "done")
	add(inOrder(mine, L, stepOf), "current")
	add(oneVersion(inOrder(ahead, L, stepOf), L), "future")
	markChoices(rows, L)
	local n, current = number(rows)
	for _, r in ipairs(rows) do
		if r.state == "future" then
			r.state = "next"
			break
		end
	end
	addOpens(rows, n + 1, opens, L, row)
	return { total = n, current = current, rows = rows, opens = opens[1] and #opens or nil }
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
	for _, r in Logic.Steps(chain, true) do
		total = total + (r.xp or 0)
	end
	return total
end
