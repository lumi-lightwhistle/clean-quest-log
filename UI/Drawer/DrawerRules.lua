-- Clean Quest Log: the chain pane's pure rules, no frames (build 2): a step's two lines of text, and what the rewards
-- tray says (BUILD-BRIEF section 5, the review mock's trayHTML), so the offline tests can check them exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local format = string.format

------------------------------------------------------------------------------------------------------------------------
-- A step's lines (the rows and the tray share them)
------------------------------------------------------------------------------------------------------------------------
-- "[lvl] Title": the row's level, or its range when a merged row spans levels.
function Logic.StepTitle(r)
	local lv = r.level or "?"
	if r.levelHi and r.levelHi ~= r.level then
		lv = lv .. "-" .. r.levelHi
	end
	return "[" .. tostring(lv) .. "] " .. (r.title or "?")
end

-- "NPC · Zone": the step's giver (its start place, else its end) and the step's zone.
function Logic.StepWho(r)
	local p = r.start or r["end"]
	local who = p and p.name or "?"
	local zone = (r.start and r.start.zone) or r.zone or (p and p.zone) or ""
	return who .. " \194\183 " .. zone
end

------------------------------------------------------------------------------------------------------------------------
-- The tray (trayHTML)
------------------------------------------------------------------------------------------------------------------------
local WORD = { done = "Done", current = "In your log", next = "Next", future = "Later" }

-- Reputation as the tray writes it: "+75 Stormwind, +25 Ironforge" (rep: { { name, amount } }, already ordered).
function Logic.RepText(rep)
	local parts = {}
	for _, e in ipairs(rep or {}) do
		parts[#parts + 1] = (e.amount > 0 and "+" or "") .. Logic.Fmt(e.amount) .. " " .. (e.name or "?")
	end
	return table.concat(parts, ", ")
end

-- What the tray shows. q: the selected quest ({ title, xp, ready, zone }); chain: its chain or nil; pick: the picked
-- row's index or nil; info: { turnin = place or nil, rewards = Logic.ChainRewards(...) or nil }; obj: the place picked
-- on the map or in "Where to go" (build 3): "end" for the turn-in, else Logic.ObjTray's { name, count, line }.
-- Returns { state, l1, r1, l2, r2, items, label }: each l* a list of { text, colour key } parts (the last one gives
-- way first), each r* one part or nil; the colour keys name ns.C entries ("trayTitle.done" reads C.trayTitle.done).
-- state: "step", "objective", "turnin" or "chain" (a picked step first, then the picked place).
function Logic.Tray(q, chain, pick, info, obj)
	info = info or {}
	local r = chain and pick and chain.rows[pick]
	if r then
		local done = r.state == "done"
		return {
			state = "step",
			l1 = { { Logic.StepTitle(r), "trayTitle." .. (r.state or "future") } },
			r1 = r.xp and { "+" .. Logic.Fmt(r.xp) .. " XP", "ice" } or nil,
			l2 = { { Logic.StepWho(r), "traySub" } },
			r2 = { WORD[r.state] or WORD.future, done and "trayTitle.done" or "trayLabel" },
		}
	end
	if type(obj) == "table" then
		return {
			state = "objective",
			l1 = { { obj.name or "?", "trayText" } },
			r1 = obj.count and { obj.count, "trayText" } or nil,
			l2 = { { obj.line or "", "traySub" } },
		}
	end
	if not chain or obj == "end" then
		local t = info.turnin
		local where = "Turn in \194\183 " .. ((t and t.zone) or (q and q.zone) or "")
		if t and t.x and t.y then
			where = where .. " \194\183 " .. format("%.1f, %.1f", t.x, t.y)
		end
		return {
			state = "turnin",
			l1 = { { t and t.name or "?", "trayText" } },
			r1 = (q and q.xp and q.xp > 0) and { "+" .. Logic.Fmt(q.xp) .. " XP", "ice" } or nil,
			l2 = { { where, "traySub" } },
			r2 = (q and q.ready) and { "Ready", "trayTitle.done" } or nil,
		}
	end
	local rw = info.rewards or {}
	local xp = rw.xp or Logic.ChainXP(chain)
	local items = rw.items or {}
	local label
	if #items > 0 then
		label = (rw.choose and #items > 1) and "Choose one" or (#items == 1 and "Item" or "Items")
	end
	return {
		state = "chain",
		l1 = { { "Chain rewards", "gold" }, { " \194\183 " .. (rw.steps or chain.total) .. " steps", "traySub" } },
		r1 = xp > 0 and { "+" .. Logic.Fmt(xp) .. " XP", "ice" } or nil,
		l2 = { { Logic.RepText(rw.rep), "trayRep" } },
		r2 = label and { label, "trayLabel" } or nil,
		items = #items > 0 and items or nil,
		label = label,
	}
end
