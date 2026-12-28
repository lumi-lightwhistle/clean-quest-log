-- Clean Quest Log: the bars down the open chain (the user's pick "A bar for each zone", 23 Dec 2026,
-- docs/decisions/chain-panel.md): beside each place's steps the header's groove (UI/Frame/Groove.lua) stood on its end, a
-- piece a step as in the header's: green behind you, yours in gold, softly lit, blue a side quest to
-- do again and again, black to come. The place's name stands over
-- it.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local BLACK = { 0, 0, 0 }
local COLOUR = { done = "chainDone", current = "chainYou", log = "chainYou", again = "chainAgain" } -- anything else is to come

----------------------------------------
-- Which pieces
----------------------------------------
-- The bars of plan p (ChainRender.lua): { place (its index in p.places), x (their middle), { from, to, state }, ... }. Each place's
-- steps have one, a piece as high as its row, over its side quests too; a step of several quests: one piece. The side quests under a step
-- have one of their own, further in, and those past the "11 more" line another. None beside those the last step opens.
function K.BarPieces(p)
	local N, out = L.chainLine, {}
	for i, place in ipairs(p.places) do
		local main, side, last = nil, nil, nil
		for k = place.part.first, place.part.last do
			local at, r = p.rows[k], p.chain.rows[k]
			if r.fork then
				break
			elseif at then -- (none: shut in)
				local from, to = at.y - p.apart / 2 + N.top, at.y + at.h - p.apart / 2 - N.foot
				if not main then
					main = { place = i, x = N.x }
					out[#out + 1] = main
				end
				if r.under then
					if not side or p.more[k] then
						side = { place = i, x = N.x + L.chainSide.x }
						out[#out + 1] = side
					end
					side[#side + 1] = { from, to, ns.Logic.AgainNow(r) and "again" or r.state }
					main[#main][2] = to
				elseif r.step == last then
					local s = main[#main]
					s[2], s[3], side = to, r.state == "current" and r.state or s[3], nil
				else
					main[#main + 1], side = { from, to, r.state }, nil
				end
				last = r.step or last
			end
			if p.more[k] and main then
				main[#main][2] = p.more[k].y + p.more[k].h - p.apart / 2 - N.foot
			end
		end
	end
	return out
end

----------------------------------------
-- Drawing them
----------------------------------------
-- The bars on frame `on`: slots, one each.
function K.MakeBar(on)
	local bar = { on = on, slots = {} }
	ns.Paint(function()
		for _, g in ipairs(bar.slots) do
			g.key = nil -- another look: drawn again
		end
	end)
	return bar
end

-- Slot g for one bar's pieces.
local function draw(g, steps)
	local N = L.chainLine
	ns.PlaceGroove(g, steps[1][1], steps[#steps][2], steps.x)
	ns.GrooveDark(g)
	for k, p in ipairs(steps) do
		local c = COLOUR[p[3]]
		ns.GrooveStep(g, k, p[1], p[2], c and C[c] or BLACK, c and 1 or N.ahead)
		if c == "chainYou" then
			ns.GrooveLight(g, p[1], p[2])
		end
	end
	ns.GrooveSteps(g, #steps)
end

-- The i-th: steps, one of K.BarPieces.
function K.DrawBar(bar, i, steps)
	local g = K.Pooled(bar.slots, i, ns.Groove, bar.on, "ARTWORK", 0, true)
	local key = { ns.Pixel(), steps.x }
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

-- None from bar n + 1 on.
function K.EndBars(bar, n)
	for i = n + 1, #bar.slots do
		local g = bar.slots[i]
		if g.n > 0 then
			g.key = nil
			ns.HideGroove(g)
		end
	end
end
