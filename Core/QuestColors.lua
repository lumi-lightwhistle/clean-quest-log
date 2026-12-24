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

-- A quest's title: its level's colour, or while the look says so by the level alone (names "level", "gold") cream or one
-- colour (the look's gold, or the player's own) until it is ready.
local NAME = { level = Logic.NAME_CREAM, gold = C.questName }
function ns.QuestTitleRGB(q)
	local c = not q.ready and NAME[C.names]
	if c then
		return c[1], c[2], c[3]
	end
	return ns.QuestLevelRGB(q)
end

-- True then: only its level says its colour.
function ns.QuestLevelAlone(q)
	return not q.ready and NAME[C.names] ~= nil
end
