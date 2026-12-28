-- Clean Quest Log: the chain pane's pure rules (no frames): a step's text lines, the steps by place, and what a step
-- gives.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- A step's lines
----------------------------------------
-- code: a colour code for the level ("|cffrrggbb").
function Logic.StepTitle(r, code)
	return (code or "") .. "[" .. tostring(r.level or "?") .. "]" .. (code and "|r" or "") .. " " .. (r.title or "?")
end

-- "What to do": the step's objective cut to its first sentence, before "and bring ..." or ", then ...", without the
-- giver's lead-in ("Commander Althea Ebonlocke of Darkshire wants you to kill ..." is "Kill ...") and without an ending
-- place ("in Dolanaar", "in the eastern ..."): the chain panel round, 14 Dec 2026. nil for no text.
-- A lead-in counts after a name: capitalised, no pronoun ("Tell her she wants you to stay" is kept). On QuestieDB's
-- 5,338 objectives: 224 of the 225 with a lead-in go (the other one's is past its first sentence).
local LEAD_IN = { " wants you to ", " needs you to ", " would like you to ", " wishes you to " }
local PRONOUN = { he = true, she = true, it = true, they = true, i = true, we = true, who = true, that = true,
	which = true, you = true, someone = true, everyone = true, nobody = true }

local function giverLead(pre)
	if not pre:find("^%u") then
		return false
	end
	for w in pre:lower():gmatch("[%a']+") do
		if PRONOUN[w] then
			return false
		end
	end
	return true
end

function Logic.ShortObjective(s)
	if type(s) ~= "string" then
		return nil
	end
	s = s:gsub("%.%s*$", "")
	local low, cut = s:lower(), s:find("[%.!?]%s+%u") or #s + 1
	for _, w in ipairs({ " and bring", " and return", " and speak", " and report", ", then" }) do
		local i = low:find(w, 1, true)
		if i and i < cut and s:sub(1, i - 1):find(" ") then -- ("Find and speak with ..." is one thing to do)
			cut = i
		end
	end
	s = s:sub(1, cut - 1)
	low = s:lower()
	for _, w in ipairs(LEAD_IN) do
		local i = low:find(w, 1, true)
		if i and i <= 80 and giverLead(s:sub(1, i - 1)) then
			s = s:sub(i + #w)
			s = s:sub(1, 1):upper() .. s:sub(2)
			break
		end
	end
	cut = #s + 1
	for _, p in ipairs({ "%s+in%s+the%s+", "%s+in%s+%u", "%s+at%s+the%s+%u", "%s+at%s+%u", "%s+atop%s+%u" }) do
		local i = s:find(p)
		if i and i > 1 and i < cut then
			cut = i
		end
	end
	s = s:sub(1, cut - 1)
	return s ~= "" and s or nil
end

-- "Where": the step's zone, "A to B" when the hand-in is elsewhere.
function Logic.StepWhere(r)
	local a = (r.start and r.start.zone) or r.zone
	local b = r["end"] and r["end"].zone
	if a and b and b ~= "" and a ~= b then
		return a .. " to " .. b
	end
	return a or b or ""
end

----------------------------------------
-- The steps by place
----------------------------------------
-- The chain's rows in parts, one each time the next step is done somewhere else: { name, k (0 a zone, 1 a dungeon, 2 a
-- raid), z (its zone's id), first, last (row indexes), steps (the step numbers), state ("done", all
-- of it behind you; "cur", your step in it; "ahead") }. placesOf(row) -> { at = { name, k, z } }; a step no one knows the
-- place of goes by its quest's zone, else with the steps before it (the first ones: with the next). Those of which you do one, and those the
-- last step opens, are a part of their own, its name what they are (row.choice, row.fork). A side quest is in the part of the quest it
-- stands under, wherever it is done; left: one there isn't done (one to do
-- again and again never is: only while it is in your log).
function Logic.ChainParts(rows, placesOf)
	local out, part, last = {}, nil, nil
	local function step(i, r)
		local p = placesOf(r)
		local what = r.fork or r.choice
		p = what and { name = what } or p and p.at or { name = r.zone, k = 0 }
		local name = p.name ~= "" and p.name or nil
		if not part or (part.name and name and part.name ~= name) or r.choice and r.step ~= last then
			part = { first = i, steps = {}, k = 0 }
			out[#out + 1] = part
		end
		if name and not part.name then
			part.name, part.k, part.z = name, p.k or 0, p.z
		end
		if part.steps[#part.steps] ~= r.step then
			part.steps[#part.steps + 1] = r.step
		end
		if r.state == "current" then
			part.state = "cur"
		elseif part.state ~= "cur" then
			part.state = r.state == "done" and "done" or "ahead"
		end
		last = r.step
	end
	for i, r in ipairs(rows) do
		if r.under then
			part.left = part.left or r.state ~= "done" and (not r.again or r.state == "log")
		else
			step(i, r)
		end
		part.last = i
	end
	return out
end

-- Which side quests are shut in: under a step with more than `most` of them, all past the first `first`, unless they are open (open:
-- { [its quest] = true or false }; neither: when one of them is in your log). Returns { [row index] = true }, and { [index of the first of them,
-- shown or not] = { n (how many), under (that step's row), open } }.
function Logic.SidesShown(rows, open, most, first)
	local hidden, more = {}, {}
	for k, r in ipairs(rows) do
		if r.under and r.of > most and r.nth == first + 1 then
			local n = r.of - first
			local on = open[r.under.id]
			for i = k, on == nil and k + n - 1 or 0 do
				on = on or rows[i].state == "log"
			end
			more[k] = { n = n, under = r.under, open = on or false }
			for i = k, on and 0 or k + n - 1 do
				hidden[i] = true
			end
		end
	end
	return hidden, more
end

-- The quest of the step after step n, and its id; nil after the last. What comes is one of several, or several quests the last step
-- opens: { a word for it, the rest, rows } alone, third.
function Logic.StepAfter(chain, n)
	local name, id, several
	for _, r in ipairs(n < chain.total and chain.steps or n == chain.total and chain.opened or {}) do
		if r.step == n + 1 then
			name, id = r.title or "?", r.id
			local what = r.fork or r.choice
			if what then
				several = several or { what:match("^%a+"), what:match("^%a+ (.+)"), title = what, rows = {} }
				several.rows[#several.rows + 1] = r
			end
		end
	end
	if several then
		return nil, nil, several
	end
	return name, id
end

----------------------------------------
-- What a step gives
----------------------------------------
-- What a quest gives (it: Q.PanelItems): the items to choose from, and those given whatever is chosen. A lone choice is given.
function Logic.GiveSplit(it)
	local items = it and it.items or {}
	local nc = (it and it.choose) and (it.nChoice or #items) or 0
	if nc <= 1 then
		nc = 0
	end
	local choose, fixed = {}, {}
	for i, x in ipairs(items) do
		if i <= nc then
			choose[#choose + 1] = x
		else
			fixed[#fixed + 1] = x
		end
	end
	return choose, fixed
end
