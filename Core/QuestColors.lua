-- Clean Quest Log: a quest's colours: the game's difficulty colour for a level and a quest title's colour (the list's
-- rows, the chain pane's).
local _, ns = ...
local C = ns.C
local Logic = ns.Logic

----------------------------------------
-- Difficulty and title colours
----------------------------------------
-- As the look's "Quest names" part says it (C.names, Core/Paint.lua): the game's own colour, or its softer tone.
local function tone(r, g, b)
	return Logic.QuestTone(C.names, r, g, b)
end
ns.QuestTone = tone

-- The game's difficulty colour for a quest level.
function ns.QuestRGB(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level or 0)
		if c and c.r then
			return tone(c.r, c.g, c.b)
		end
	end
	local pl = ns.M and ns.M.player and ns.M.player.level or 1
	return tone(Logic.DifficultyRGB(level or 0, pl))
end

-- A quest's own colour, its level's: as CQT's T.Title (Tracker/Tracker.lua): a complete quest in CQT's finished colour
-- (C.done); else the difficulty the game gives the player (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by
-- GetDifficultyColor); where the client has neither, the level's colour (ns.QuestRGB).
function ns.QuestLevelRGB(q)
	if q.ready then
		return C.done[1], C.done[2], C.done[3]
	end
	local PI = rawget(_G, "C_PlayerInfo")
	local get, colour = PI and PI.GetContentDifficultyQuestForPlayer, rawget(_G, "GetDifficultyColor")
	if get and colour and q.id then
		local ok, d = pcall(get, q.id)
		d = ok and ns.Public(d) or nil
		if d ~= nil then
			local c = colour(d)
			if type(c) == "table" and c.r then
				return tone(c.r, c.g, c.b)
			end
		end
	end
	return ns.QuestRGB(q.level)
end

-- A quest's title: its level's colour, or while the look says so by the level alone (names "level", "gold") cream or the
-- look's gold until it is ready.
local NAME = { level = Logic.NAME_CREAM, gold = C.gold }
function ns.QuestTitleRGB(q)
	local c = not q.ready and NAME[C.names]
	if c then
		return c[1], c[2], c[3]
	end
	return ns.QuestLevelRGB(q)
end

-- The colour code its "[level]" takes then (nil: the title is all one colour).
function ns.QuestLevelCode(q)
	if q.ready or not NAME[C.names] then
		return nil
	end
	local r, g, b = ns.QuestLevelRGB(q)
	return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255)
end

-- A quest row's hover tint: its level colour's hue at one brightness (C.hoverLuma, Rec. 709 luma), darkened if brighter,
-- else mixed with white. The title colour at one alpha made a yellow quest's hover twice as strong as a red one's (the
-- bug of 15 Dec 2026: yellow adds light in two channels, red in one).
function ns.QuestHoverRGB(q)
	local r, g, b = ns.QuestLevelRGB(q)
	local L = C.hoverLuma
	local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
	if y > L then
		local k = L / y
		return r * k, g * k, b * k
	end
	local t = (L - y) / (1 - y)
	return r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t
end
