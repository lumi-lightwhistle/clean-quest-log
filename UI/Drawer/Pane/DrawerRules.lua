-- Clean Quest Log: the chain pane's pure rules (no frames): a step's text lines, and what the selection panel says and
-- where its lines go.
local _, ns = ...
local Logic = ns.Logic

local format = string.format

----------------------------------------
-- A step's lines
----------------------------------------
function Logic.StepTitle(r)
	return "[" .. tostring(r.level or "?") .. "] " .. (r.title or "?")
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
		if i and i < cut then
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

-- The step line under a step's title: mode "where", else what to do.
function Logic.StepLine(r, mode)
	return mode ~= "where" and Logic.ShortObjective(r.obj) or Logic.StepWhere(r)
end

----------------------------------------
-- The selection panel
----------------------------------------
local DOT = " \194\183 "

-- Reputation as the panel writes it: "+75 Stormwind, +25 Ironforge".
local function repLines(rep)
	local parts = {}
	for _, e in ipairs(rep or {}) do
		parts[#parts + 1] = (e.amount > 0 and "+" or "") .. Logic.Fmt(e.amount) .. " " .. (e.name or "?")
	end
	return parts
end

function Logic.RepText(rep)
	return table.concat(repLines(rep), ", ")
end

local function nonEmpty(s)
	return s ~= "" and s or nil
end

-- A picked step's "From" and "Hand in to": { name, zone } each (the quest's zone when Questie has no place); the same
-- NPC and zone is "The same person", an item start is "An item". nil when Questie knows neither.
local function stepCols(r)
	local s, e = r.start, r["end"]
	local by = r.rec and r.rec.startedBy
	local item = not s and type(by) == "table" and Logic.Ids(by[3])[1] ~= nil
	if not (s or e or item) then
		return nil
	end
	local out = {}
	if s then
		out.from = { s.name or "?", s.zone or r.zone }
	elseif item then
		out.from = { "An item", r.zone, dim = true }
	end
	if e and s and e.name == s.name and (e.zone or "") == (s.zone or "") then
		out.to = { "The same person", nil, dim = true }
	elseif e then
		out.to = { e.name or "?", e.zone }
	end
	return out
end

-- Your progress on a logged step (sq) the first unmet goal { text, have, need }, { ready = true } or nil.
local function stepGoal(sq)
	if not sq then
		return nil
	end
	if sq.ready then
		return { ready = true }
	end
	for _, g in ipairs(sq.goals or {}) do
		local need, have = g.need or 0, g.have or 0
		if need > 0 and have < need then
			return { text = (g.name ~= "" and g.name) or g.text or "?", have = have, need = need }
		end
	end
	return nil
end

-- The quest's chips: its dungeon or raid (with the game's swirl), the instance it is inside, or a group quest (an elite
-- with a type tag shows the tag only).
local function chips(q, inside)
	local out = {}
	if q.tag == "Dungeon" or q.tag == "Raid" then
		local where = inside or q.zone
		out[#out + 1] = { icon = q.tag, text = q.tag .. (where and where ~= "" and DOT .. where or "") }
	elseif not q.tag and q.elite then
		out[#out + 1] = { icon = "EliteIcon", text = "Group" }
	end
	return out
end

-- What a quest gives (it: Q.PanelItems) -> choose, fixed and the words after "... gives": "" (all, or one), " one of",
-- " one of 2, plus 1" or " one or more of" (database items can't tell a choice from a reward). A lone choice is given.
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
	local also = ""
	if it and it.guess and #items > 1 and nc == 0 then
		also = " one or more of"
	elseif nc > 0 and #fixed > 0 then
		also = " one of " .. nc .. ", plus " .. #fixed
	elseif nc > 0 then
		also = " one of"
	end
	return choose, fixed, also
end

-- What the panel shows. q: the selected quest; chain; pick: the picked row; obj: the map's picked place ("end" or
-- Logic.ObjTray's); info: { turnin, quest (own rewards: money in copper, choose, fixed, rep), inside (the instance a
-- dungeon quest is in), step (the picked step's logged quest), stepItems (Q.PanelItems), party (Data/Party.lua) }.
-- Returns { state, badge, status, title, small, count, sub, level, cols, objText, objLabel, goal, chips, label, xp,
-- money, rep, choose, fixed, after, party }; status, title and sub are { text, colour key } ("diff" is the difficulty
-- colour). A picked step has no status or sub but level { "Level N", N }, cols, objText (the whole objectivesText when
-- cut to nothing) and goal. state: "step", "objective", "turnin", "quest" or "chain" ({ state } only, tabs draw it).
function Logic.Tray(q, chain, pick, info, obj)
	info = info or {}
	q = q or {}
	local t = info.turnin
	local zone = (t and t.zone) or q.zone or ""
	local who = t and t.name and (t.name .. DOT .. zone) or zone
	local qr = info.quest or {}
	local out
	local r = chain and pick and chain.rows[pick]
	if r then
		local st = r.state or "future"
		local choose, fixed, also = Logic.GiveSplit(info.stepItems)
		out = {
			state = "step", badge = "Step " .. tostring(r.range or pick) .. " of " .. tostring(chain.total),
			title = { r.title or "?", "trayTitle." .. st }, level = r.level and { "Level " .. tostring(r.level), r.level },
			cols = stepCols(r), objText = nonEmpty(Logic.ShortObjective(r.obj) or r.obj or ""), objLabel = "Do",
			goal = stepGoal(info.step), party = info.party, chips = {}, label = "This step gives" .. also, xp = r.xp,
			choose = choose, fixed = fixed,
		}
	elseif type(obj) == "table" or not chain or obj == "end" then
		local both = {}
		for _, list in ipairs({ qr.choose or {}, qr.fixed or {} }) do
			for _, it in ipairs(list) do
				both[#both + 1] = it
			end
		end
		local choose, fixed, also = Logic.GiveSplit({ items = both, choose = #(qr.choose or {}) > 0,
			nChoice = #(qr.choose or {}) })
		out = {
			chips = chips(q, info.inside), label = "Turning it in gives" .. also, xp = q.xp, money = qr.money,
			rep = nonEmpty(Logic.RepText(qr.rep)), reps = repLines(qr.rep), choose = choose, fixed = fixed,
		}
		if type(obj) == "table" then
			out.state, out.badge, out.title = "objective", "Objective", { obj.name or "?", "trayText" }
			out.count = obj.count
			out.sub = { obj.line or "", obj.noPlace and "trayLabel" or "traySub" }
			out.after = t and t.name and { text = "Then turn in to " .. t.name, colour = "traySub" } or nil
		elseif obj == "end" then
			local at = t and t.x and t.y and format("%.1f, %.1f", t.x, t.y)
			out.state, out.badge, out.title = "turnin", "Turn in", { t and t.name or "?", "trayText" }
			out.sub = { at and (zone .. DOT .. at) or zone, "traySub" }
			out.status = q.ready and { "Ready", "trayTitle.done" } or { "Not done yet", "trayLabel" }
		else
			out.state, out.badge = "quest", "This quest"
			out.title = { "[" .. tostring(q.level or "?") .. "] " .. (q.title or "?"), "diff" }
			out.sub = { who, "traySub" }
			out.status = q.ready and { "Ready", "trayTitle.done" } or nil
		end
	else
		out = { state = "chain" } -- drawn as the tabs
	end
	if out.xp and out.xp <= 0 then
		out.xp = nil
	end
	if out.money and out.money <= 0 then
		out.money = nil
	end
	return out
end

-- Where each line goes: t from Logic.Tray, T = Layout tray; t.objLines is the objective's wrapped line count (default
-- 1). Returns the tops (units from the card's top; nil for absent lines) and h, the height needed.
function Logic.TrayLayout(t, T)
	local p = {}
	local y = T.badge.y
	p.badge = y
	y = y + T.badge.adv
	p.title = y
	y = y + T.title.adv
	if t.sub then
		p.sub = y
		y = y + T.sub.adv
	end
	if t.cols then
		p.cols = y + T.cols.y
		y = p.cols + T.cols.adv
	end
	if t.objText then
		p.obj = y + T.obj.y
		y = p.obj + math.max(1, math.min(T.obj.lines, t.objLines or 1)) * T.obj.line + T.obj.foot
	end
	if t.goal then -- no bar
		p.goal = y + T.goal.y
		y = p.goal + T.goal.adv
	end
	if #t.chips > 0 then
		p.chips = y + T.chip.y
		y = y + T.chip.adv
	end
	p.rule = y + T.rule.y
	y = y + T.rule.adv
	p.gives = y
	y = y + T.gives.adv
	local reps = t.reps and #t.reps or 0
	if #t.choose + #t.fixed > 0 then -- money and reputations right of the items: past two lines it grows
		p.items = y
		local lines = (t.money and 1 or 0) + reps
		y = y + T.item.adv + math.max(0, lines - 2) * (T.item.font + T.item.lineGap)
	elseif t.money or t.rep then -- money and reputations
		p.plain = y
		y = y + T.plain.adv * math.max(1, reps)
	end
	if t.after then
		p.after = y + T.after.y
		y = y + T.after.adv
	end
	p.h = math.max(T.min, y + T.foot)
	return p
end

-- The objectives that lead a chainless quest's panel (panel()): { done, total, rows = { { name, count, done, frac } },
-- text }, text only with no rows.
function Logic.TrayGoals(goals, text)
	local out = { done = 0, total = 0, rows = {} }
	for _, g in ipairs(goals or {}) do
		local need, have = g.need or 0, g.have or 0
		local done = g.finished or (need > 0 and have >= need) or false
		out.total = out.total + 1
		out.done = out.done + (done and 1 or 0)
		out.rows[#out.rows + 1] = { name = g.name ~= "" and g.name or g.text or "?", done = done,
			count = need > 0 and (have .. "/" .. need) or (done and "done" or ""),
			frac = need > 0 and math.min(1, have / need) or (done and 1 or 0) }
	end
	if out.total == 0 then
		out.text = text or ""
	end
	return out
end
