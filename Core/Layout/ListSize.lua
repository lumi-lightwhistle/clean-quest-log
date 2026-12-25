-- Clean Quest Log: the quest list's boxes at the sizes picked in the settings (Settings/ListSize.lua; round 66, 23 Dec 2026,
-- docs/decisions/settings.md). Part of ns.Layout, after every file whose boxes it moves: L.zone, L.row, L.quest (List.lua),
-- L.openZone (OpenZone.lua), L.here (Settings.lua). As they come: Standard.
local _, ns = ...
local L = ns.Layout
local px = ns.Px

----------------------------------------
-- From the sizes to the boxes
----------------------------------------
-- A row's own boxes before any size: a quest's `row` high at `text`, `more` for each step of its words; where its icon and
-- its level start. A heading's `head` high without the `over` its map reaches past it.
local BASE = { row = L.row.h, text = L.row.font, more = 1.4, head = L.zone.h, padL = L.quest.padL, x = L.quest.level.x,
	name = L.quest.x, count = L.zone.font - L.zone.countFont, top = L.listPad.top }
L.zone.base = BASE.head -- a heading in a picture or the sort panel stays so high

-- The lowest a quest's row gets: how many rows the list may need (UI/List/ListPane.lua).
L.row.least = BASE.row - 2 * BASE.more

-- "Simple" (L.simple): each heading a row as high as its name's middle needs, whole and even pixels, so that is one; the rows meet, half of
-- `zoneGap` in each zone's own room over its name and under its last quest. From 9 (as it comes) up `questPad` is more room to the
-- quests, pixel for pixel; from there down it goes slower: there is little to take.
local function simple(s)
	local S, Z, floor = L.simple, L.zone, math.floor
	local more, gap = (s.questPad - 9) * 16 / 9, s.zoneGap * 1.8
	local foot = more > 0 and S.foot + more or S.foot * (1 + more / 16)
	local high = 2 * floor((S.h + s.headHeight * 1.8 + gap) / 2 + 0.5)
	Z.h, Z.over, Z.gapUp = px(high), 0, 0
	Z.above, Z.after = 0, px(floor(foot + gap / 2 + 0.5))
	Z.below = px(floor(S.first + (more > 0 and more or more / 4) + 0.5) - high / 2)
	L.openZone.under, L.here.padB, L.listPad.top = Z.after, px(floor(foot + 3.5)), 0
end

-- s: ns.ListSize()'s fields, in units. Room `pad` over a zone's first quest and under its last (9: the user's 16 pixels), as far
-- under the map round its heading (`over`: how far that reaches past the heading); zones share a line, or lie `zoneGap` apart.
function L.SetListSize(s)
	local Z, Q, pad, over = L.zone, L.quest, px(s.questPad * 16 / 9), L.headMap.over
	L.row.font = s.questText
	L.row.h = BASE.row + (s.questText - BASE.text) * BASE.more + s.listGap
	Z.font, Z.countFont = s.headText, s.headText - BASE.count
	Z.h = BASE.head + px(math.floor(s.headHeight * 1.8 + 0.5)) -- whole pixels: its lines and its map end on one
	local apart = s.zoneGap > 0 and s.zoneGap or -px(2)
	Z.above, Z.after, Z.below, Z.over = 2 * over + apart, pad + over + apart, over + pad, over
	Z.gapUp = over + s.zoneGap / 2 -- from a heading's row up to the middle of the gap over it
	L.openZone.under = pad
	L.here.padB = pad + px(1)
	L.listPad.top, L.listPad.foot = BASE.top, pad + px(6) - 2
	Z.simple, Z.snap = s.simple or false, s.simple and px(1) or nil
	if s.simple then
		simple(s)
	end
	Q.padL, Q.level.x, Q.x = BASE.padL + s.questIndent, BASE.x + s.questIndent, BASE.name + s.questIndent
end
