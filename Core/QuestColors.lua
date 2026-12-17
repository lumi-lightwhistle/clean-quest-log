-- Clean Quest Log: a quest's colours: the game's difficulty colour for a level and a quest title's colour (the list's
-- rows, the chain pane's).
local _, ns = ...
local C = ns.C
local Logic = ns.Logic

----------------------------------------
-- Difficulty and title colours
----------------------------------------
-- The game's difficulty colour for a quest level.
function ns.QuestRGB(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level or 0)
		if c and c.r then
			return c.r, c.g, c.b
		end
	end
	local pl = ns.M and ns.M.player and ns.M.player.level or 1
	return Logic.DifficultyRGB(level or 0, pl)
end

-- A quest row's title colour, as CQT's T.Title (Tracker/Tracker.lua): a complete quest in CQT's finished colour
-- (C.done); else the difficulty the game gives the player (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by
-- GetDifficultyColor); where the client has neither, the level's colour (ns.QuestRGB).
function ns.QuestTitleRGB(q)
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
				return c.r, c.g, c.b
			end
		end
	end
	return ns.QuestRGB(q.level)
end

-- A quest row's hover tint: its title colour's hue at one brightness (C.hoverLuma, Rec. 709 luma), darkened if brighter,
-- else mixed with white. The title colour at one alpha made a yellow quest's hover twice as strong as a red one's (the
-- bug of 15 Dec 2026: yellow adds light in two channels, red in one).
function ns.QuestHoverRGB(q)
	local r, g, b = ns.QuestTitleRGB(q)
	local L = C.hoverLuma
	local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
	if y > L then
		local k = L / y
		return r * k, g * k, b * k
	end
	local t = (L - y) / (1 - y)
	return r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t
end
