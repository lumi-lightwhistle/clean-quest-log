-- Clean Quest Log: Map mode's looks and marks in layout units: Blizzard's list (MM3); the
-- marks, the ping and Swap's motion (MM4). Part of ns.Layout, after Core/Layout/MapMode.lua (L.mm); split off to keep
-- each layout file under the size lint (CO4).
local _, ns = ...

local L = ns.Layout

----------------------------------------
-- Map mode's look (MM3): Blizzard's list
----------------------------------------
-- The mock's px are units here (its panel is 330). `list` (UI/List/ListBz.lua), rows at L.row.h: a zone `bar`
-- (Options_ListExpand, `h` high, from `x` in, `x` short of the row's end; its caps at the atlases' aspect, `l` and `r`
-- wide), the name `textX` in; a quest's POI `poi` square `poiX` in, the title from `titleX`, the chain icon `chain`
-- square `gap` after it, "(Dungeon)" `tagGap` after, the check `check` square `checkR` from the row's end; goal lines
-- from `titleX`; the selected quest's band `band` in from each end, its edge `edge` thick.
L.bz = {
	list = { bar = { h = 17, x = 1, l = 7.85, r = 18.31, textX = 7, font = ns.Type.reading }, poi = 17, poiX = 1,
		titleX = 25, chain = 9, gap = 4, tagGap = 3, check = 13, checkR = 4, font = ns.Type.body,
		goalFont = ns.Type.small, band = 1, edge = 1 },
}

----------------------------------------
-- Map mode's marks (MM4): the game's quest area and our glow on Blizzard's docked map
----------------------------------------
-- `level`: our frame's level on the map canvas when the game's own quest blob pin can't be found (its level in this
-- client, probed 14 Dec: over the art and fog, under every pin). In the canvas's own units (1002 x 668, so they zoom
-- with the art): `glow`, the soft glow's square on each spawn point of the picked and hovered quests, at most `max` a
-- draw.
L.mm.marks = { level = 2007, glow = 60, max = 400 }

-- The ping on the map (UI/Frame/MapPing.lua; the turn-in click round, 14 Dec 2026), in pin units (a frame scaled `pin` /
-- the canvas's scale x the game's pin scale, as Blizzard's MapPinPingTemplate: its size kept at any zoom): `ring`, its
-- Expand ring (50 there, grown 0.5 to 1.2; larger here: the game's read faint on a bright map), grown `from` to
-- `to` over `grow` s while it blinks twice (`blink`: its DriverAnimation's fades of `dur` s at `at`), `loops` times (the
-- user: "the ping twice at max ... not too overdone"), every time x `pace` (16 Dec, the user: it comes and goes too
-- quickly to see; about 2.1 s); `glow`, the game's POI glow under the NPC (two added) at `glowA`; `disc` / `mark`, the
-- game's turn-in POI where Questie draws no finisher (solid grey, unglowed, till ready); `levels`, canvas
-- levels when the game's can't be read; `wait`, a ping's wait for its map (s); `every`, how often Questie's pins
-- are looked for (s); `max`, finishers at most; `merge`, spots closer than this (canvas units) ring once. `soft`, a
-- tracker click's pulse on an in-progress quest's icons (the tracker ping round, 16 Dec 2026): `str` its peak, `max`
-- icons; the pick's glow full for `hold` s (the ping's length), then eased to its rest over `settle` s. The user's
-- picks (the noticeable-ping round, 17 Dec 2026; docs/decisions/map.md): 140% size (`ring` 64 to 90), twice as bright
-- (`str` 0.4 to 0.8), 4 flashes (`loops` 2) of 0.86 s (`pace` 1.5): 3.45 s; every ring full, in crowds too.
L.mm.ping = { pin = 0.65, ring = 90, from = 0.5, to = 1.5, grow = 0.575, loops = 2, pace = 1.5,
	blink = { dur = 0.2, at = { 0, 0.45, 0.575, 0.95 } },
	glow = 64, glowA = 1, disc = 32, mark = 32, levels = { ping = 2019, glow = 2010 }, wait = 4,
	every = 0.25, max = 4, merge = 12, soft = { str = 0.8, max = 40, hold = 3.45, settle = 0.8 } }

-- The map-icons question over the docked map (UI/Frame/MapAsk.lua, MapAskArt.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): a dim over the map box; the title and help line (`title`, `help` fonts) `gap`
-- apart; cards `card2` (the first question's two) or `card3` (Choose again's three), `cardGap` apart, each a 1:1 crop
-- of one explored spot's map (baked shots: UI/Frame/MapAskArt.lua), rimmed `rim` (picked: `rimOn`), its name and two lines (`name`,
-- `desc`) `line` under it; the Recommended tag (`tag` font, `tagH` high, `tagPad` in, `tagUp` over the card's top);
-- the buttons (`btnW` x `btnH`, `btnFont`) `btnGap` apart. The shots: each one's part of Un'Goro's map box (`shot`,
-- units from its top left, 1.8 px a unit in Media/MapAsk*.tga), the part each mode's cards show (`view`: their top
-- left; card2 or card3 big) and the quest's spot there (`spot`), rung by the map's ping (`ring` wide; L.mm.ping's
-- timing).
L.mm.ask = { title = 17, help = 12, gap = 10, card2 = { w = 300, h = 190 }, card3 = { w = 205, h = 135 }, cardGap = 12,
	rim = 1, rimOn = 2, name = 13, desc = 11, line = 4, tag = 10, tagH = 14, tagPad = 5, tagUp = 8,
	btnW = 130, btnH = 22, btnFont = 12, btnGap = 12, ring = 100,
	shot = { questie = { x = 230, y = 0, w = 300, h = 190 }, bz = { x = 230, y = 0, w = 300, h = 190 },
		both = { x = 300, y = 5, w = 205, h = 135 } },
	view = { first = { x = 230, y = 0 }, again = { x = 300, y = 5 } },
	spot = { questie = { 452, 75 }, bz = { 469, 74 }, both = { 469, 74 } } }

-- Swap's open and back (UI/Frame/SwapMotion.lua, SwapPress.lua; the user's picks, 15 Dec 2026): seconds, units, shares
-- of the time (`seam`: of progress); tint = gradient left, right, plain, and for hover a white alpha
-- (RowInput's zone wash); squeezes `row`, `page`.
L.mm.swapMotion = { open = 0.2, back = 0.8, dist = 30, turnMin = 0.35, seam = 0.35, sink = 1,
	tint = { press = { 0.30, 0.06, 0.18 }, hover = { 0.19, 0.02, 0.12, 0.07 } }, row = 0.97, page = 0.985,
	press = 0.09, holdFor = 600, give = 0.15, settle = 0.1 }
