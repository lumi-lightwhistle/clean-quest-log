-- Clean Quest Log: the page's pure rules, no frames: CSS margin collapsing (Collapse, Stack), the pinned rewards'
-- heights and step-down (RwPinMax, RwWrapH, RwPinPick) and where the turn-in sits in the objective (TurninWords). ns.RenderPage stacks the page with Logic.Stack, so tests/test_stack.lua checks what runs.
local _, ns = ...
local Logic = ns.Logic

local max, min = math.max, math.min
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
-- The turn-in in the objective's words (round 42, the user's pick "In the words", 21 Dec 2026)
----------------------------------------
-- Where the objective names the turn-in (the whole name, as words, in any case) that name is the link; else
-- "Turn in to <name>." follows the objective (with a full stop of its own when it has none), or is the objective when
-- the quest has none. Returns the text before the link, the link (as written), the text after.
function Logic.TurninWords(obj, name)
	obj = ((obj or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	if obj ~= "" then
		local lo, ln, i = obj:lower(), name:lower(), 1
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
		return obj .. (obj:match("[%.!?]$") and "" or ".") .. " Turn in to ", name, "."
	end
	return "Turn in to ", name, "."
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
