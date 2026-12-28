-- Clean Quest Log: the shared pure helpers every area uses: numbers and text (Fmt, Band, GoalName, DifficultyRGB)
-- and the saved window position's check (ValidPoint).
-- This file creates ns.Logic, the one rules table; each area's rules file adds its section to it.
local _, ns = ...
local Logic = {}
ns.Logic = Logic

local floor, abs = math.floor, math.abs
local tostring = tostring

----------------------------------------
-- Numbers and text
----------------------------------------
-- "73,510" (whole numbers, en-US grouping).
function Logic.Fmt(n)
	n = tonumber(n) or 0
	local neg = n < 0
	local s = tostring(floor(abs(n) + 0.5))
	local k
	repeat
		s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return neg and ("-" .. s) or s
end

-- Bitwise AND of two non-negative whole numbers, taken mod 2^32 as the game's bit.band does (pure Lua, so it also
-- runs where the bit library is missing).
function Logic.Band(a, b)
	a, b = floor(a), floor(b)
	local out, bit = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then
			out = out + bit
		end
		a, b, bit = floor(a / 2), floor(b / 2), bit * 2
	end
	return out
end

-- The colour `v` of the way from a to b (0: a itself, 1: b itself).
function Logic.Between(a, b, v)
	if v <= 0 or v >= 1 then
		return v <= 0 and a or b
	end
	return { a[1] + (b[1] - a[1]) * v, a[2] + (b[2] - a[2]) * v, a[3] + (b[3] - a[3]) * v }
end

-- An objective line as the game gives it ("Claws of the Great Bear: 0/1" or "0/1 Claws of the Great Bear") without
-- its count.
function Logic.GoalName(text)
	text = tostring(text or "")
	local name = text:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	name = name:gsub("%s*%(%s*[Cc]omplete%s*%)%s*$", "")
	return name
end

-- That line with somebody else's count, "Skeletal Fragments: 9/15" (in the middle where the game's language has it there); no count
-- known (nil): the name alone, never your own count.
function Logic.GoalLine(text, have, need)
	local count = have and need and have .. "/" .. need
	local line, there = Logic.GoalName(text):gsub("%s*%d+%s*/%s*%d+", count and " " .. count or "", 1)
	return (there > 0 or not count) and line or line .. ": " .. count
end

-- s in small letters, each as long as it was. Lua's own does A to Z alone; the other capitals of the game's languages (Western
-- European ones, Russian) are two bytes each in UTF-8.
local SMALL = { ["\197\146"] = "\197\147", ["\208\129"] = "\209\145" } -- the French oe, the Russian yo
for i = 0, 31 do
	if i < 31 and i ~= 23 then -- 23: the multiplication sign
		SMALL["\195" .. string.char(128 + i)] = "\195" .. string.char(160 + i)
	end
	SMALL["\208" .. string.char(144 + i)] = i < 16 and "\208" .. string.char(176 + i) or "\209" .. string.char(112 + i)
end
function Logic.Small(s)
	return (s:gsub("[A-Z]+", string.lower):gsub("[\195\197\208][\128-\191]", SMALL))
end

-- A name or text to compare or search by: small letters, no spaces at either end ("" for nil): the list's search, the places' rules
-- (Questie's objectives matched to the log's goals: UI/Map/MapRules.lua, PlaceRules.lua).
function Logic.Lower(s)
	return (Logic.Small(tostring(s or "")):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- The game's quest difficulty colour when GetQuestDifficultyColor is missing: stand-in thresholds.
function Logic.DifficultyRGB(level, playerLevel)
	local d = (level or 0) - (playerLevel or 0)
	if d >= 5 then
		return 1, 0.098, 0.098
	elseif d >= 3 then
		return 1, 0.502, 0.251
	elseif d >= -2 then
		return 1, 0.82, 0
	elseif d >= -12 then
		return 0.251, 0.753, 0.251
	end
	return 0.502, 0.502, 0.502
end

----------------------------------------
-- The saved window position
----------------------------------------
-- ns.SavePoint's { point, relative point, x, y }: anchor names (upper-cased) and finite numbers, the missing parts
-- filled as the window always did; anything else nil (the window at its first place, Logic.FirstTop). Read at load (Settings/Settings.lua).
local ANCHORS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
	BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }

local function anchor(v)
	return type(v) == "string" and ANCHORS[v:upper()] and v:upper() or nil
end

local function finite(v)
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end

function Logic.ValidPoint(p)
	local point = type(p) == "table" and anchor(p[1])
	if not point then
		return nil
	end
	local rel, x, y = anchor(p[2] or p[1]), p[3] or 0, p[4] or 0
	if rel and finite(x) and finite(y) then
		return { point, rel, x, y }
	end
end

-- How far under the top of a screen `height` high the window first opens (L.first, Core/Layout.lua), as the game places its own.
function Logic.FirstTop(first, height)
	return math.max(0, math.min(first.y, height - first.h - first.foot))
end
