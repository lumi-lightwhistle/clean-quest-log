-- Clean Quest Log: the page's pure rules, no frames: CSS margin collapsing (Collapse, Stack) and the drop cap's split,
-- for the offline tests.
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
-- each block's top and the content height.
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
