-- Clean Quest Log: the chain pane's pure rules, no frames (build 2): a step's two lines of text, and what the selection
-- panel says and where its lines go (the design round's P3, which replaced the rewards tray), so the offline tests
-- can check them exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local format = string.format

------------------------------------------------------------------------------------------------------------------------
-- A step's lines (the rows and the panel share them)
------------------------------------------------------------------------------------------------------------------------
-- "[lvl] Title".
function Logic.StepTitle(r)
	return "[" .. tostring(r.level or "?") .. "] " .. (r.title or "?")
end

-- "What to do" (the chain pane's step line, 12 Dec 2026): the step's objective (Questie's objectivesText) cut short:
-- its first sentence, up to "and bring ..." (return, speak, report) or ", then ...", without an ending place ("in Dolanaar", "at
-- Aldrassil", "atop ...": in, at or atop before a capital, "the" allowed between). "Fill the Jade Phial and bring it
-- back to Corithras Moonrage in Dolanaar." -> "Fill the Jade Phial". nil for no text.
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
	cut = #s + 1
	for _, p in ipairs({ "%s+in%s+the%s+%u", "%s+in%s+%u", "%s+at%s+the%s+%u", "%s+at%s+%u", "%s+atop%s+%u" }) do
		local i = s:find(p)
		if i and i > 1 and i < cut then
			cut = i
		end
	end
	s = s:sub(1, cut - 1)
	return s ~= "" and s or nil
end

-- "Where": the step's zone (its giver's, else the quest's), "Teldrassil to Darnassus" when the hand-in is elsewhere.
function Logic.StepWhere(r)
	local a = (r.start and r.start.zone) or r.zone
	local b = r["end"] and r["end"].zone
	if a and b and b ~= "" and a ~= b then
		return a .. " to " .. b
	end
	return a or b or ""
end

-- The step line under your step's title and the picked one's: mode "where", else what to do (where, with no text).
function Logic.StepLine(r, mode)
	return mode ~= "where" and Logic.ShortObjective(r.obj) or Logic.StepWhere(r)
end

------------------------------------------------------------------------------------------------------------------------
-- The selection panel (the design round's P3 "Card": dr.js model() and P3())
------------------------------------------------------------------------------------------------------------------------
local DOT = " \194\183 "

-- Reputation as the panel writes it: "+75 Stormwind, +25 Ironforge" (rep: { { name, amount } }, already ordered).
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

-- A picked step's "From" and "Hand in to" (the user's From | To pick, 12 Dec 2026): { name, zone } each, the giver's
-- zone the quest's when Questie has no place; a hand-in to the same NPC in the same zone is "The same person". A step
-- started from an item (no NPC or object: Questie's startedBy items) is "An item" in the quest's zone (the user, 13 Dec
-- 2026: the empty From read as a glitch). nil when Questie knows neither.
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

-- Your progress on a step in your log (sq: its quest, { ready, goals }): the first goal not yet met, { text, have,
-- need }, or { ready = true }; nil with no counted goals.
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

-- The quest's chips: its dungeon (or raid) and the instance it is inside, marked with the game's swirl ("Dungeon" or
-- "Raid", ns.SetIcon; 13 Dec 2026), or a group quest (as the list's icons: an elite quest with a type tag shows the
-- tag only).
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

-- What a quest gives, as the panel draws it (the user, 13 Dec 2026: no "or" between the items, the words say it):
-- it { items (its choices first), choose, nChoice, guess } (Q.PanelItems) -> choose (the choose-one items), fixed
-- (the rest), and the words after "... gives": "" (all of them, or one), " one of", " one of 2, plus 1" (a choice
-- and more besides) or " one or more of" (several from the database, which can't tell a choice from a reward). A lone
-- choice is simply given.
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

-- What the panel shows. q: the selected quest ({ title, level, xp, ready, zone, tag, elite }); chain: its chain or
-- nil; pick: the picked row's index or nil; obj: the place picked on the map (build 3): "end" for the turn-in, else
-- Logic.ObjTray's; info: { turnin = place or nil, rewards = Logic.ChainRewards(...) or nil, quest = the quest's own
-- rewards { money (copper), choose, fixed (items), rep } or nil, inside = the instance a dungeon quest is inside,
-- step = the picked step's quest when it is in your log ({ ready, goals }), stepItems = the picked step's own items
-- (Q.PanelItems: { items, choose } or nil while unknown; the user, 13 Dec 2026: "show each step's own items when
-- clicked", where only the last step had them), party = the other members on the picked
-- step { who = Data/Party.lua's P.Who list, size } or nil with none }.
-- Returns { state, badge, status, title, small, count, sub, level, cols, objText, objLabel, goal, chips, label,
-- xp, money, rep, choose, fixed, after }: status, title and sub are { text, colour key } ("trayTitle.done" reads
-- C.trayTitle.done, "diff" the quest's difficulty colour); a picked step (the user's From | To, 12 Dec 2026) has no
-- status or sub but level { "Level N", N } (at the badge line's right, where the status was), cols (stepCols), objText its objective cut short ("Do"; the whole of
-- Questie's objectivesText when it cuts to nothing) and goal (stepGoal); after { text, colour } (an objective's "Then
-- turn in to ..."); party (a picked step's: info.party, its count left of the level). state: "step", "objective",
-- "turnin", "quest" or
-- "chain" (a picked step first, then the picked place, then the quest with no chain, then the chain's rewards).
-- "Leads to" went on 12 Dec 2026 (the user: the chain's rows already say what comes next).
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
		local last = pick == #chain.rows
		local choose, fixed, also = Logic.GiveSplit(info.stepItems or (last and info.rewards) or nil)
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
		local rw = info.rewards or {}
		local choose, fixed, also = Logic.GiveSplit(rw)
		out = {
			state = "chain", badge = "Quest chain" .. DOT .. "step " .. tostring(chain.current or "?") .. " of "
				.. tostring(chain.total), title = { q.title or "?", "gold" }, sub = { who, "traySub" },
			chips = chips(q, info.inside), label = "The whole chain gives" .. also, xp = rw.xp or Logic.ChainXP(chain),
			rep = nonEmpty(Logic.RepText(rw.rep)), reps = repLines(rw.rep), choose = choose, fixed = fixed,
		}
	end
	if out.xp and out.xp <= 0 then
		out.xp = nil
	end
	if out.money and out.money <= 0 then
		out.money = nil
	end
	return out
end

-- Where each of the panel's lines goes (P3()'s y): t from Logic.Tray, T = Layout tray; t.objLines: how many lines
-- the step's objective wraps to (UI/Drawer/Tray.lua measures it; 1 when not given). Returns the tops (units from the
-- card's top; nil for a line it doesn't have) and h, the height its lines need.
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
	if t.goal then -- your progress: the goal and its count (or "Ready to turn in"); no bar (the user, 13 Dec 2026:
		-- the count says it)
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
	if #t.choose + #t.fixed > 0 then -- money, then a line per reputation, right of the items: past two, it grows
		p.items = y
		local lines = (t.money and 1 or 0) + reps
		y = y + T.item.adv + math.max(0, lines - 2) * (T.item.font + T.item.lineGap)
	elseif t.money or t.rep then -- money and the first reputation, then a line per further reputation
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

-- The objectives that lead the panel when the quest has no chain (panel()): goals from the snapshot ({ name, have,
-- need, finished }); text, the objective's words when it has none. Returns { done, total, rows = { { name, count,
-- done, frac } }, text } (text only when there are no rows).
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
