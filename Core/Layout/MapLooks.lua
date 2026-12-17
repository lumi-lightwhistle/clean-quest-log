-- Clean Quest Log: Map mode's looks and marks in layout units: Blizzard's list, page and rewards block (MM3); the
-- marks, the ping and Swap's motion (MM4). Part of ns.Layout, after Core/Layout/MapMode.lua (L.mm); split off to keep
-- each layout file under the size lint (CO4).
local _, ns = ...

local L = ns.Layout

----------------------------------------
-- Map mode's looks (MM3): Blizzard's list, page and rewards block
----------------------------------------
-- The mock's px are units here (its panel is 330). `list` (UI/List/ListBz.lua), rows at L.row.h: a zone `bar`
-- (Options_ListExpand, `h` high, from `x` in, `x` short of the row's end; its caps at the atlases' aspect, `l` and `r`
-- wide), the name `textX` in; a quest's POI `poi` square `poiX` in, the title from `titleX`, the chain icon `chain`
-- square `gap` after it, "(Dungeon)" `tagGap` after, the check `check` square `checkR` from the row's end; goal lines
-- from `titleX`; the selected quest's band `band` in from each end, its edge `edge` thick. `rw` (UI/Page/
-- PageRewardsBz.lua): the "Rewards" `band`, labels (`labT` above, `labB` below, `pad` in), slots `slot` high in two
-- columns `gapX` apart, rows `gapY` apart, the name plate `plateL` after the icon, its text `textL` in; `foot` under the
-- last row; the chain's end row `endT` under a rule `endLine` thick, `endPad` under it; in the page's flow `mt` under
-- the text; pinned only while the page keeps `minPage`, the seam's fade `fade` high.
L.bz = {
	list = { bar = { h = 17, x = 1, l = 7.85, r = 18.31, textX = 7, font = ns.Type.reading }, poi = 17, poiX = 1,
		titleX = 25, chain = 9, gap = 4, tagGap = 3, check = 13, checkR = 4, font = ns.Type.body,
		goalFont = ns.Type.small, band = 1, edge = 1 },
	rw = { band = 22, bandFont = ns.Type.heading, font = ns.Type.small, labT = 6, labB = 4, pad = 8, slot = 19,
		gapX = 4, gapY = 3, plateL = 1, textL = 4, foot = 6, endT = 6, endLine = 1, endPad = 5, mt = 10,
		minPage = 130, fade = 16 },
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
-- are looked for (s); `max`, finishers at most. `soft`, a tracker click's pulse on an in-progress quest's icons (the
-- tracker ping round, 16 Dec 2026): `str` its peak, `size` of the ring, `max` icons; the pick's glow full for `hold` s
-- (the ping's length), then eased to its rest over `settle` s.
L.mm.ping = { pin = 0.65, ring = 64, from = 0.5, to = 1.5, grow = 0.575, loops = 1, pace = 1.8,
	blink = { dur = 0.2, at = { 0, 0.45, 0.575, 0.95 } },
	glow = 64, glowA = 1, disc = 32, mark = 32, levels = { ping = 2019, glow = 2010 }, wait = 4,
	every = 0.25, max = 4, soft = { str = 0.4, size = 0.55, max = 40, hold = 2.1, settle = 0.8 } }

-- Swap's open and back (UI/Frame/SwapMotion.lua, SwapPress.lua; the user's picks, 15 Dec 2026): seconds, units, shares
-- of the time (`seam`: of progress); tint = gradient left, right, plain, white alpha (read for hover
-- only: RowInput's zone wash); squeezes `row`, `page`.
L.mm.swapMotion = { open = 0.2, back = 0.8, dist = 30, turnMin = 0.35, seam = 0.35, sink = 1,
	tint = { press = { 0.30, 0.06, 0.18, 0.12 }, hover = { 0.19, 0.02, 0.12, 0.07 } }, row = 0.97, page = 0.985,
	press = 0.09, holdFor = 600, give = 0.15, settle = 0.1 }
