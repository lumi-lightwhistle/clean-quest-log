-- Clean Quest Log: the quest list's rows in layout units: a zone's heading, a quest's row, the soft box and arrow on
-- them, the light under them. Part of ns.Layout, after Core/Layout.lua. The approved picture ("Quest log polish", round
-- 44 part 4, 22 Dec 2026): docs/decisions/list.md.
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The room round the rows
----------------------------------------
-- Over the first row and under the last one of a list that scrolls: 22 of the picture's pixels to the pane's edges,
-- less what the scroll area is inset (L.ls: 4 and 2).
L.listPad = { top = px(22) - 4, foot = px(22) - 2 }

----------------------------------------
-- A zone's heading
----------------------------------------
-- `h` high (its map 3 px more over it and under it: L.headMap.over). 8 px bare from map to map, from map to a quest's light and
-- from a light to the next map (the user's pick "Even", 23 Dec 2026): `above` over it after a folded one, `after` over it
-- after a quest, `below` before its first quest; after your zone's block its line's room (L.here). The arrow `arrow` square
-- from `padL`, its middle over the quest icons' (round 50), the name `gap` after it, the count over the tick boxes, the line between the two `gap` clear of
-- both, `h` thick (to the whole pixel: K.FitRule) and `drop` under the middle, `a` strong from the name to the count. The arrow turns over `turn` s.
L.zone = { h = px(36), above = px(8 + 2 * 3), after = px(8 + 3), below = px(8 + 3), padL = px(33 - 19 / 2), arrow = px(19), gap = px(16.5), padR = 8.8, countFont = TY.small,
	line = { h = px(1.8), gap = px(14), drop = px(1), a = { 0.6, 0.1 } }, turn = 0.14 }
L.zone.x = L.zone.padL + L.zone.arrow + L.zone.gap -- where a name starts

----------------------------------------
-- A quest's row
----------------------------------------
-- The quest icon in its slot `ready.w` wide from `padL`; the level from `level.x`, where its zone's name starts, 16 px clear
-- of the icon in game (round 50; the user, 23 Dec 2026), `level.a` strong; the title `level.gap`
-- after it, however long it is (the user, 23 Dec 2026): `x` after the widest, "[59D]". `box`: the tick box ending the row,
-- `padR` before its end, the right text, type icons and chain before it, `box.gap` apart; `box.hit`: how far past the box
-- its clicks reach.
L.quest = { padL = px(33) - 7.2, ready = { w = 14.4 }, level = { x = L.zone.x, gap = px(9), a = 0.8 }, x = px(131), chain = 13, padR = 4.9,
	icons = { size = 13, gap = 3 }, right = { font = TY.body },
	poi = { ring = 14, art = 1.6, glow = 3.2, glowA = 0.5 }, box = { w = px(25), gap = 4, hit = 4 } }

----------------------------------------
-- The soft box (UI/List/RowArt.lua)
----------------------------------------
-- Its art's sides in boxes (tools/make_art.py: the box is 3 / 4 of SoftBox and SoftBoxEdge, the glow reaches past it);
-- alphas: the edge at rest, under the pointer, the glow then; the light under its foot `lip` high, clear of the round
-- corners; the tick `tick` square, its shade `shade` lower.
L.softBox = { art = 4 / 3, glow = 47 / 25, edgeA = 0.38, hotA = 0.95, glowA = 0.36, lip = px(1), round = px(7),
	tick = px(22), shade = px(1), shadeA = 0.8 }

----------------------------------------
-- The light under a row, the whole band edge to edge, from the list's side to its other (K.MakeLights): from its top to its foot
----------------------------------------
-- Under the pointer (`hot`), the picked quest's (`pick`), while Swap's press holds it (`press`); `zone`: a heading's white.
L.rowLight = { hot = { 0.225, 0.126 }, pick = { 0.101, 0.057 }, press = { 0.34, 0.2 }, zone = { 0.07, 0.07 } }
