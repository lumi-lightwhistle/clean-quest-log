-- Clean Quest Log: the quest list's rows and the world path's arrows in colour (part of ns.C, after Core/Colors.lua;
-- split off to keep each file under the size lint). Round 44 part 4 (22 Dec 2026), docs/decisions/list.md, header.md.
-- Alphas: Core/Layout/List.lua, L.mm.path.
local _, ns = ...
local C = ns.C

local function hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

----------------------------------------
-- The list's rows (UI/List/)
----------------------------------------
C.zone, C.count = hex("f4e8cb"), hex("b8ab8d") -- a zone's name, its count
C.zoneRule, C.foldArrow = hex("e4b868"), hex("e8b84a") -- the line after a name; its soft arrow
C.rowTop, C.rowFoot = hex("ffb048"), hex("ff9632") -- the light under a quest's row, top and foot
-- the soft box: its edge, the edge under the pointer and the glow round it, the light under its foot, its tick
C.boxEdge, C.boxHot, C.boxGlow = hex("e4b868"), hex("ffd678"), hex("ffc860")
C.boxLip = { 1, 232 / 255, 190 / 255, 0.09 }
C.boxTick = hex("ffd257")

----------------------------------------
-- The world path's arrows (UI/Frame/MapPath.lua)
----------------------------------------
-- A step's fill at its top (its art darkens to the foot) and its name: World, a step between, the place the map shows
C.pathWorld, C.pathWorldName = hex("8e1d12"), hex("ffd970")
C.pathStep, C.pathName = hex("4a3524"), hex("d9d0bb")
C.pathHere, C.pathHereName = hex("a86a1e"), hex("ffe07a")
C.pathLine = hex("c79a4e") -- the line on each point
C.pathArrow, C.pathArrowHot = hex("d1a44c"), hex("ffe08a") -- a menu's arrow, under the pointer
