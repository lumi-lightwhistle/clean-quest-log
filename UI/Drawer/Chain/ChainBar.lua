-- Clean Quest Log: the bars down the open chain (the user's pick "A bar for each zone", 23 Dec 2026,
-- docs/decisions/chain-panel.md): beside each place's steps the header's groove (UI/Frame/Groove.lua) stood on its end, a
-- piece a step as in the header's: green behind you, yours in gold, softly lit, black to come. The place's name stands over
-- it.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local BLACK = { 0, 0, 0 }
local COLOUR = { done = "chainDone", current = "chainYou" } -- anything else is to come

----------------------------------------
-- Which pieces
----------------------------------------
-- The pieces for the chain's places `parts` (Logic.ChainParts) as plan p has their rows (ChainRender.lua): for each place shown
-- its steps', first to last, { from, to, state }, each as high as its row; a step of several quests: one. None beside those it opens, the last.
function K.BarPieces(chain, parts, p)
	local N, out = L.chainLine, {}
	for _, pt in ipairs(parts) do
		local steps, last = {}, nil
		for k = pt.first, pt.last do
			local at, r = p.rows[k], chain.rows[k]
			if at and not r.fork then -- (none: folded away)
				local to = at.y + at.h - p.apart / 2 - N.foot
				if r.step == last then
					local s = steps[#steps]
					s[2], s[3] = to, r.state == "current" and r.state or s[3]
				else
					steps[#steps + 1] = { at.y - p.apart / 2 + N.top, to, r.state }
				end
				last = r.step
			end
		end
		if #steps > 0 then
			out[#out + 1] = steps
		end
	end
	return out
end

----------------------------------------
-- Drawing them
----------------------------------------
-- The bars on frame `on`: slots, one a place.
function K.MakeBar(on)
	local bar = { on = on, slots = {} }
	ns.Paint(function()
		for _, g in ipairs(bar.slots) do
			g.key = nil -- another look: drawn again
		end
	end)
	return bar
end

-- Slot g for one place's steps.
local function draw(g, steps)
	local N = L.chainLine
	ns.PlaceGroove(g, steps[1][1], steps[#steps][2], N.x)
	g.light:Hide()
	for k, p in ipairs(steps) do
		local c = COLOUR[p[3]]
		ns.GrooveStep(g, k, p[1], p[2], c and C[c] or BLACK, c and 1 or N.ahead)
		if p[3] == "current" then
			ns.GrooveLight(g, p[1], p[2])
		end
	end
	ns.GrooveSteps(g, #steps)
end

-- The i-th place's: steps, of K.BarPieces.
function K.DrawBar(bar, i, steps)
	local g = K.Pooled(bar.slots, i, ns.Groove, bar.on, "ARTWORK", 0, true)
	local key = { ns.Pixel() }
	for _, p in ipairs(steps) do
		key[#key + 1] = p[1] .. " " .. p[2] .. " " .. p[3]
	end
	key = table.concat(key, "|")
	if g.key ~= key then
		g.key = nil
		draw(g, steps)
		g.key = key
	end
end

-- None from place n + 1 on.
function K.EndBars(bar, n)
	for i = n + 1, #bar.slots do
		local g = bar.slots[i]
		if g.n > 0 then
			g.key = nil
			ns.HideGroove(g)
		end
	end
end
