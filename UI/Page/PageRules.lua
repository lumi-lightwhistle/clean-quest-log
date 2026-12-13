-- Clean Quest Log: the page's pure rules, no frames (Logic's page sections, PLAN.md 4.1, 4.6): CSS margin
-- collapsing between sibling blocks (Collapse, Stack) and the drop cap's split, ports of the approved mock so the
-- offline tests can check them exactly.
local _, ns = ...
local Logic = ns.Logic -- created in Core/Rules.lua

local max, min = math.max, math.min
local ipairs = ipairs

------------------------------------------------------------------------------------------------------------------------
-- Page blocks: CSS margin collapsing between siblings
------------------------------------------------------------------------------------------------------------------------
local function collapse(a, b)
	if a >= 0 and b >= 0 then
		return max(a, b)
	elseif a < 0 and b < 0 then
		return min(a, b)
	end
	return a + b
end
Logic.Collapse = collapse

-- blocks: { { h, mt, mb } } in order; padTop / padBottom: the container's padding (margins never collapse through
-- it). Returns the top of each block and the content height (last margin and the bottom padding included).
function Logic.Stack(blocks, padTop, padBottom)
	local tops, y, prevMB = {}, padTop or 0, nil
	for i, b in ipairs(blocks) do
		if prevMB == nil then
			y = y + (b.mt or 0)
		else
			y = y + collapse(prevMB, b.mt or 0)
		end
		tops[i] = y
		y = y + (b.h or 0)
		prevMB = b.mb or 0
	end
	return tops, y + (prevMB or 0) + (padBottom or 0)
end
