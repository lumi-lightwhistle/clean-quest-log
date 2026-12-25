-- Clean Quest Log: the page's pure rules, no frames: CSS margin collapsing (Collapse, Stack), the pinned rewards'
-- heights and step-down (RwPinMax, RwWrapH, RwStrip, RwPinPick), the goals told and their fold (GoalDone, GoalsTold, GoalRows), a goal's one spot (MidSpot), why a
-- quest can't be handed in yet (TurninNote) and where the turn-in sits in the objective (TurninWords). ns.RenderPage
-- stacks the page with Logic.Stack, so tests/test_stack.lua checks what runs.
local _, ns = ...
local Logic = ns.Logic

local max, min, ceil, floor = math.max, math.min, math.ceil, math.floor
local ipairs = ipairs

----------------------------------------
-- Page blocks: CSS margin collapsing between siblings
----------------------------------------
local function collapse(a, b)
	if a >= 0 and b >= 0 then
		return max(a, b)
	elseif a < 0 and b < 0 then
		return min(a, b)
	end
	return a + b
end
Logic.Collapse = collapse

-- blocks: { { h, mt, mb } }; padTop / padBottom: the container's padding (margins never collapse through it). Returns
-- each block's top and the content height. place(ctx, b, top) -> height, optional: measures each block at its top
-- (the page places as it stacks) and sets b.h (nil = 0).
function Logic.Stack(blocks, padTop, padBottom, place, ctx)
	local tops, y, prevMB = {}, padTop or 0, nil
	for i, b in ipairs(blocks) do
		if prevMB == nil then
			y = y + (b.mt or 0)
		else
			y = y + collapse(prevMB, b.mt or 0)
		end
		tops[i] = y
		if place then
			b.h = place(ctx, b, y) or 0
		end
		y = y + (b.h or 0)
		prevMB = b.mb or 0
	end
	return tops, y + (prevMB or 0) + (padBottom or 0)
end

----------------------------------------
-- The goals (UI/Page/PageGoals.lua; round 44 part 3, 22 Dec 2026)
----------------------------------------
-- A goal reached: its count full, or the game says so.
function Logic.GoalDone(g)
	return ((g.need or 0) > 0 and (g.have or 0) >= g.need) or g.finished == true
end

-- The goals worth a row: one that only repeats the objective sentence obj (the game's one-step "log" goals) is left out.
local function trim(t)
	return ((t or ""):gsub("^%s+", ""):gsub("[%s%.]+$", ""))
end

function Logic.GoalsTold(goals, obj)
	local out = {}
	for _, g in ipairs(goals or {}) do
		local said = trim(g.name or g.text)
		if not (obj and said ~= "" and said == trim(obj)) then
			out[#out + 1] = g
		end
	end
	return out
end

-- The goals as the page lists them: the rows, the finished ones folded away under one more row (nil: no fold), and how
-- many are done. From `from` goals on, `least` or more done ones fold; the rows are then the ones still to do.
function Logic.GoalRows(goals, from, least)
	local open, done = {}, {}
	for _, g in ipairs(goals) do
		local into = Logic.GoalDone(g) and done or open
		into[#into + 1] = g
	end
	if #goals >= from and #done >= least then
		return open, done, #done
	end
	return goals, nil, #done
end

-- The one of a goal's spots ({ x, y } each) nearest their middle: a place it is at, never between two of them.
function Logic.MidSpot(pts)
	local x, y, best, least = 0, 0, nil, nil
	for _, p in ipairs(pts) do
		x, y = x + p[1] / #pts, y + p[2] / #pts
	end
	for _, p in ipairs(pts) do
		local d = (p[1] - x) ^ 2 + (p[2] - y) ^ 2
		if not best or d < least then
			best, least = p, d
		end
	end
	return best
end

-- What the turn-in's mark says of quest q, and its kind ("ready", "failed", "not"): a quest still to do says how far it
-- is (in the goals the page lists: obj as in GoalsTold), so its mark never passes for one to hand in.
function Logic.TurninNote(q, obj)
	if q.ready then
		return "Ready to turn in", "ready"
	elseif q.failed then
		return "Failed. Abandon it and start again", "failed"
	end
	local goals = Logic.GoalsTold(q.goals, obj)
	local n, g = 0, goals[1]
	for _, x in ipairs(goals) do
		n = n + (Logic.GoalDone(x) and 1 or 0)
	end
	if n == #goals then -- every goal met, and still not the game's "complete"
		return "Not finished", "not"
	elseif #goals > 1 then
		return ("Not finished: %d of %d goals"):format(n, #goals), "not"
	elseif g and (g.need or 0) > 0 then
		return ("Not finished: %d/%d"):format(g.have or 0, g.need), "not"
	end
	return "Not finished", "not"
end

----------------------------------------
-- The turn-in in the objective's words (round 42, the user's pick "In the words", 21 Dec 2026)
----------------------------------------
-- Where the objective names the turn-in (the whole name, as words, in any case) that name is the link; else
-- "Turn in to <name>." stands on a line of its own under the objective (round 65), or is the objective when the quest has
-- none. Returns the text before the link, the link (as written), the text after, and the objective over that line (with a
-- full stop when it has none) where the line is ours.
function Logic.TurninWords(obj, name)
	obj = ((obj or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	if obj ~= "" then
		local lo, ln, i = Logic.Small(obj), Logic.Small(name), 1
		while ln ~= "" do
			local s, e = lo:find(ln, i, true)
			if not s then
				break
			end
			if not lo:sub(s - 1, s - 1):match("%w") and not lo:sub(e + 1, e + 1):match("%w") then
				return obj:sub(1, s - 1), obj:sub(s, e), obj:sub(e + 1)
			end
			i = s + 1
		end
		return "Turn in to ", name, ".", obj .. (obj:match("[%.!?]$") and "" or ".")
	end
	return "Turn in to ", name, "."
end

-- Where the lines of a paragraph holding the link end (round 65, the user: a name alone on its line "look[s] like CSS
-- breakage"): never more lines than filling each would give, and of those the evenest. ends[i]: how far word i reaches with
-- all on one line (ends[0]: a space, `sp`, before it); the first n1 lines have w1 of room, the rest w2; `at`: the link, one
-- word. A line costs its free share squared; the last only when under `short` of its room; the link alone on a line the
-- most, a line that starts with it a little (its "to" comes along). Returns each line's last word.
local EVEN = { short = 1 / 3, last = 0.5, alone = 1, first = 0.06 }
function Logic.EvenLines(ends, sp, n1, w1, w2, at)
	local N, n, cost, from = #ends, 0, { [0] = 0 }, {}
	repeat
		n = n + 1
		local room, now, by = n <= n1 and w1 or w2, {}, {}
		for i = n - 1, N - 1 do -- the words up to i on the lines before
			for j = i + 1, cost[i] and N or 0 do
				local len = ends[j] - ends[i] - sp
				if len > room and j > i + 1 then
					break
				end
				local c = cost[i] + (j < N and max(0, 1 - len / room) ^ 2
					or EVEN.last * max(0, 1 - len / (room * EVEN.short)) ^ 2)
				if i == at - 1 and i > 0 then
					c = c + EVEN.first
				end
				if i == at - 1 and j == at and N > 1 then
					c = c + EVEN.alone
				end
				if not now[j] or c < now[j] then
					now[j], by[j] = c, i
				end
			end
		end
		cost, from[n] = now, by
	until cost[N]
	local out = {}
	for k = n, 1, -1 do
		out[k], N = N, from[k][N]
	end
	return out
end

----------------------------------------
-- The pinned rewards (UI/Page/PageRewardsPin.lua; the pinned-rewards round, 14 Dec 2026)
----------------------------------------
-- The most a pinned block may take of `room` (the scroll area's top to the page's foot): `share` of it, and never so
-- much that the text above keeps less than `keep`.
function Logic.RwPinMax(room, share, keep)
	return min(room * share, room - keep)
end

-- The height of boxes `widths` wide laid in rows `w` wide, `gx` apart, each row `rowH` high and `gy` under the last.
function Logic.RwWrapH(widths, w, gx, rowH, gy)
	if #widths == 0 then
		return 0
	end
	local x, rows = 0, 1
	for _, bw in ipairs(widths) do
		if x > 0 and x + bw > w then
			x, rows = 0, rows + 1
		end
		x = x + bw + gx
	end
	return rows * rowH + (rows - 1) * gy
end

-- The compact strip's columns in w: n choices and m fixed items, their icons `icon` square and `gap` apart, each side no
-- narrower than its label (la, lb), a line between them with `side` of room each way. Of the splits that fit, the one
-- with the fewest rows; a tie keeps "Also" on fewer. { a, b: columns; x: from the choices to the fixed items; h }, or nil.
function Logic.RwStrip(n, m, la, lb, w, RW)
	local S = RW.strip
	local step = S.icon + S.gap
	local function wide(cols, label)
		return max(label, cols * step - S.gap)
	end
	local function plan(a, b, x)
		local rows = max(ceil(n / a), ceil(m / b))
		return { a = a, b = b, x = x, rows = rows, h = RW.label.h + S.label + rows * step - S.gap }
	end
	local most = max(1, floor((w + S.gap) / step))
	if n == 0 or m == 0 then
		return plan(max(1, min(n, most)), max(1, min(m, most)), 0)
	end
	local best
	for b = 1, min(m, most) do
		local between = 2 * S.side + S.line
		local left = w - wide(b, lb) - between
		local a = min(n, floor((left + S.gap) / step))
		if a >= 1 and wide(a, la) <= left then
			local p = plan(a, b, wide(a, la) + between)
			best = (not best or p.rows <= best.rows) and p or best
		end
	end
	return best
end

-- The step-down (the user's pick, "Step down"): the full block if it fits `most`, else the compact strip, else the
-- medallions alone (the items go to the text's end); nil: none fits, the whole block goes to the flow. heights: the
-- pinned height of each kind (nil: not offered).
local STEPS = { "full", "compact", "medals" }
function Logic.RwPinPick(heights, most)
	for _, kind in ipairs(STEPS) do
		local h = heights[kind]
		if h and h <= most then
			return kind
		end
	end
	return nil
end
