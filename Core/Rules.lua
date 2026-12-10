-- Clean Quest Log: the shared pure helpers every area uses: numbers and text (Fmt, Pct, Band, GoalName, DifficultyRGB).
-- This file creates ns.Logic, the one rules table: each area's rules file adds its section to it (UI/List/ListRules,
-- UI/Page/PageRules, UI/Footer/XPRules, Data/ChainRules).
local _, ns = ...
local Logic = {}
ns.Logic = Logic

local floor, abs = math.floor, math.abs
local format, tostring = string.format, tostring

------------------------------------------------------------------------------------------------------------------------
-- Numbers and text
------------------------------------------------------------------------------------------------------------------------
-- "73,510" (the mock's toLocaleString('en-US') for whole numbers).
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

-- "4.2%" (the mock's pc(): one decimal).
function Logic.Pct(v)
	return format("%.1f%%", (tonumber(v) or 0) * 100)
end

-- Bitwise AND of two non-negative whole numbers, taken mod 2^32 as the game's bit.band does (pure Lua, so it also
-- runs where the bit library is missing).
function Logic.Band(a, b)
	a, b = floor(a) % 4294967296, floor(b) % 4294967296
	local out, bit = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then
			out = out + bit
		end
		a, b, bit = floor(a / 2), floor(b / 2), bit * 2
	end
	return out
end

-- An objective line as the game gives it ("Claws of the Great Bear: 0/1" or "0/1 Claws of the Great Bear") without
-- its count.
function Logic.GoalName(text)
	text = tostring(text or "")
	local name = text:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
	name = name:gsub("%s*%(%s*[Cc]omplete%s*%)%s*$", "")
	return name
end

-- The game's quest difficulty colour when GetQuestDifficultyColor is missing: the mock's stand-in thresholds (col()).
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
