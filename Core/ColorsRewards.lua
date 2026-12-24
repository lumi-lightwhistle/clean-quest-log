-- Clean Quest Log: the page's rewards in colour (part of ns.C, after Core/Colors.lua; split off to keep each file under
-- the size lint): on the parchment, on the plate they stand pinned on, and the items' slots.
local _, ns = ...
local C = ns.C

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

----------------------------------------
-- The rewards round (14 Dec 2026): item names in quality ink on the parchment (the playground's QI), the labels
----------------------------------------
C.qualityInk = { [0] = hex("6b6258"), [1] = hex("2b1d0e"), [2] = hex("1d6b12"), [3] = hex("0a4f9c"), [4] = hex("6a1fa0"),
	[5] = hex("8a4a00"), [6] = hex("6b5210"), [7] = hex("0b5c78") }
C.rwCap = hex("57391a")
C.rwBadge = { 1, 1, 1 } -- the count on its dark disc, outlined in black (the pinned-rewards round, 14 Dec 2026)
-- A medallion's line by what it pays (round 63, 23 Dec 2026), the same in every look; money: gold, silver, copper
C.rwMedal = { xp = hex("ca74ff"), rep = hex("58bbff"), coin = { hex("ffd649"), hex("e8f4ff"), hex("ff9e6b") } }
C.rwCantUse = { 0.9, 0, 0 } -- an item the character can't use: its icon red, as Blizzard tints it

----------------------------------------
-- The plate (the dividers round, 15 Dec 2026: the user picked "Plate"; smooth since round 44)
----------------------------------------
-- The shadow it casts up on the page and the light under its edge (C.edgeTop's gold); on it the writing light (the rule
-- old gold, the strip's divider gold), item names in the game's bright quality colours.
C.rwPlateCast, C.rwPlateInner = { 52 / 255, 24 / 255, 4 / 255, 0.34 }, { 1, 205 / 255, 130 / 255, 0.055 }
C.rwPlateText, C.rwPlateCap = hex("f4e4be"), hex("e9dcb8")
C.rwPlateRule = { 168 / 255, 120 / 255, 42 / 255, 0.7 }
C.rwPlateDiv = { 230 / 255, 191 / 255, 108 / 255, 0.5 }
C.qualityLite = { [0] = hex("b0b0b0"), [1] = hex("f4ead6"), [2] = hex("3cff2a"), [3] = hex("3a98ff"), [4] = hex("c06cff"),
	[5] = hex("ff8000"), [6] = hex("e6cc80"), [7] = hex("00ccff") }

----------------------------------------
-- The items' slots and the box round the choices (round 44 part 3, 22 Dec 2026; UI/Page/PageSlots.lua)
----------------------------------------
-- On the plate, and (Ink) on the parchment: a slot's shade under its top, its fill, the light under its foot; the box's
-- fill from top to foot, its edge.
C.rwSlot = { top = { 0, 0, 0, 0.42 }, fill = { 0, 0, 0, 0.24 }, light = { 1, 232 / 255, 190 / 255, 0.09 } }
C.rwSlotInk = { top = { 0.2, 0.11, 0.02, 0.26 }, fill = { 0.27, 0.16, 0.04, 0.13 }, light = { 1, 0.96, 0.84, 0.4 } }
C.rwGroup = { top = { 1, 190 / 255, 120 / 255, 0.13 }, foot = { 1, 160 / 255, 84 / 255, 0.06 },
	edge = { 1, 214 / 255, 150 / 255, 0.2 } }
C.rwGroupInk = { top = { 0.42, 0.25, 0.07, 0.1 }, foot = { 0.42, 0.25, 0.07, 0.06 }, edge = { 0.42, 0.25, 0.07, 0.3 } }
-- An icon's ring by quality (a better one: the game's own colour); an item you can't use: its ring, its name on each.
C.rwRing = { [0] = hex("8d8779"), [1] = hex("c9c0ac"), [2] = hex("3fc22c"), [3] = hex("3f97ee"), [4] = hex("a55bea") }
C.rwNo = { ring = hex("e03a28"), name = hex("ff5a48"), ink = hex("9b1c0a") }
