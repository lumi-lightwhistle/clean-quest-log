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

------------------------------------------------------------------------------------------------------------------------
-- Drop cap: which words fit on the two short lines beside the capital
------------------------------------------------------------------------------------------------------------------------
-- words: the paragraph's words after the first letter (the first word without its first letter comes first);
-- measure(text) -> width; w: the width beside the capital. Returns line1, line2, rest (rest may be "").
function Logic.DropCapSplit(words, measure, w)
	local lines, i = { "", "" }, 1
	for li = 1, 2 do
		local line = ""
		while i <= #words do
			local try = line == "" and words[i] or (line .. " " .. words[i])
			if line ~= "" and measure(try) > w then
				break
			end
			line = try
			i = i + 1
			if measure(line) > w then
				break
			end
		end
		lines[li] = line
	end
	local rest = {}
	for j = i, #words do
		rest[#rest + 1] = words[j]
	end
	return lines[1], lines[2], table.concat(rest, " ")
end
