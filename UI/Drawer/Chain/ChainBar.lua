-- Clean Quest Log: the line down the open chain (round 49, the user's pick "48 Filling up", 23 Dec 2026,
-- docs/decisions/chain-panel.md): the header's groove (UI/Frame/Groove.lua) stood on its end, green down to the step you are on,
-- yours in gold, softly lit, black after it, a small mark beside it at every step. One line through every place, from the first one's name
-- on, black there with no step behind you (round 59). With the finished steps folded it comes down out of their line (ChainFold.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local BLACK = { 0, 0, 0 }
local COLOUR = { done = "chainDone", current = "chainYou" }

local function markOf(bar)
	return bar.on:CreateTexture(nil, "ARTWORK", nil, 6)
end

----------------------------------------
-- The whole chain's
----------------------------------------
-- The line on frame `on`.
function K.MakeBar(on)
	local bar = { on = on, groove = ns.Groove(on, "ARTWORK", 0, true), marks = {} }
	ns.Paint(function()
		bar.key = nil -- another look: drawn again
	end)
	return bar
end

-- marks: { { y, state } }, every step's middle down `on`, first to last; folded: it comes in from over the top; name: the first
-- place's name's middle, where it starts (nil: at the first step).
function K.DrawBar(bar, marks, folded, name)
	local N, g, n = L.chainLine, bar.groove, #marks
	if n == 0 then
		bar.key = nil
		ns.HideGroove(g)
		K.HideFrom(bar.marks, 1)
		return
	end
	local cur, done -- your step; else the last one behind you
	local key = { L.k, tostring(folded) .. tostring(name) }
	for i, m in ipairs(marks) do
		cur = cur or m[2] == "current" and i or nil
		done = m[2] == "done" and i or done
		key[i + 2] = m[1] .. " " .. m[2]
	end
	key = table.concat(key, "|")
	if bar.key == key then
		return
	end
	bar.key = key
	local inner = N.past - N.inner
	local top, foot = folded and -L.groove.art or (name or marks[1][1]) - inner, marks[n][1] + inner
	ns.PlaceGroove(g, top, foot, N.x)
	local at = 0
	local function step(from, to, c, a)
		if to - from > 0.3 then
			at = at + 1
			ns.GrooveStep(g, at, from, to, c, a)
		end
	end
	local y = cur and marks[cur][1] or done and (done < n and (marks[done][1] + marks[done + 1][1]) / 2 or foot) or top
	if cur == 1 and not folded then -- none behind you
		step(top, y - N.clear, BLACK, N.ahead)
	else
		step(top, cur and y - N.clear or y, C.chainDone)
	end
	step(cur and y + N.clear or y, foot, BLACK, N.ahead)
	if cur then
		step(y - N.mine / 2, y + N.mine / 2, C.chainYou)
		ns.GrooveLight(g, y - N.mine / 2, y + N.mine / 2)
	end
	g.light:SetShown(cur ~= nil)
	ns.GrooveSteps(g, at)
	local w, h = N.mark[1], N.mark[2]
	for i, m in ipairs(marks) do
		local t = K.Pooled(bar.marks, i, markOf, bar)
		local key = COLOUR[m[2]]
		local c = C[key or "chainRim"]
		t:SetColorTexture(c[1], c[2], c[3], key and 1 or N.markA)
		ns.Place(t, bar.on, N.x + N.markX - w / 2, m[1] - h / 2, w, h)
		t:Show()
	end
	K.HideFrom(bar.marks, n + 1)
end
