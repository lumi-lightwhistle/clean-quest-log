-- Clean Quest Log: the page's pure rules, no frames: CSS margin collapsing (Collapse, Stack), the rewards block's
-- chain's end row (BzChainEnd) and the pinned rewards' heights and step-down (RwPinMax, RwWrapH, RwPinPick). ns.RenderPage stacks the page with Logic.Stack, so tests/test_stack.lua checks what runs.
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
-- Blizzard's rewards block, with the chain's end (MM3, db.mapRewards "bzc"; the mock's rewardsBlock)
----------------------------------------
-- The chain's end row for chain ({ rows, total, current }): on the last step, "Last step of the chain · N XP in all";
-- else, when the last step's items are known (itemsOf(id) -> { items } or nil while unknown), "At the chain's end ·
-- step N · you're on M" with them; else "At the chain's end · N XP · +rep Faction" (the chain's XP and its first
-- reputation; repOf as Logic.ChainRewards'). gold: the colour code for the lit part. Returns { text, items } or nil.
function Logic.BzChainEnd(chain, itemsOf, repOf, gold)
	if not (chain and chain.rows and #chain.rows > 0) then
		return nil
	end
	local function lit(s)
		return (gold or "") .. s .. (gold and "|r" or "")
	end
	local xp = Logic.Fmt(Logic.ChainXP(chain))
	if chain.current and chain.current >= chain.total then
		return { text = "Last step of the chain " .. lit("\194\183 " .. xp .. " XP") .. " in all", items = {} }
	end
	local last
	for _, r in ipairs(chain.rows) do
		if r.step == chain.total then
			last = r
		end
	end
	local it = last and itemsOf(last.id)
	if it and #(it.items or {}) > 0 then
		return { text = "At the chain's end " .. lit("\194\183 step " .. chain.total) .. " \194\183 you're on "
			.. tostring(chain.current or "?"), items = it.items }
	end
	local rep = Logic.ChainRewards(chain, repOf).rep[1]
	local tail = rep and (" \194\183 " .. Logic.Signed(rep.amount) .. " " .. (rep.name or "")) or ""
	return { text = "At the chain's end " .. lit("\194\183 " .. xp .. " XP") .. tail, items = {} }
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
