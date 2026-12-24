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

-- While one look goes over into the next (C.namesWay: how the last one says names, how far on it is; Core/Paint.lua): what fn says of
-- q between the two.
local function between(fn, q)
	local way, to = C.namesWay, C.names
	if not way or way[1] == to then
		return fn(q)
	end
	C.names = way[1]
	local a = { fn(q) }
	C.names = to
	local b, k = { fn(q) }, way[2]
	for i, v in ipairs(b) do
		b[i] = ns.Mix(a[i], v, k)
	end
	return unpack(b)
end

-- A quest's own colour, its level's: as CQT's T.Title (Tracker/Tracker.lua): a complete quest in CQT's finished colour
-- (C.done); else the difficulty the game gives the player (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by
-- GetDifficultyColor); where the client has neither, the level's colour (ns.QuestRGB).
local function levelRGB(q)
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

function ns.QuestLevelRGB(q)
	return between(levelRGB, q)
end

-- A quest's title: its level's colour, or while the look says so by the level alone (names "level", "gold") cream or one
-- colour (the look's gold, or the player's own) until it is ready.
local NAME = { level = Logic.NAME_CREAM, gold = C.questName }
local function titleRGB(q)
	local c = not q.ready and NAME[C.names]
	if c then
		return c[1], c[2], c[3]
	end
	return levelRGB(q)
end

function ns.QuestTitleRGB(q)
	return between(titleRGB, q)
end

-- True then: only its level says its colour. Its share: 1 then, else 0.
function ns.QuestLevelAlone(q)
	return not q.ready and NAME[C.names] ~= nil
end

local function share(q)
	return ns.QuestLevelAlone(q) and 1 or 0
end

function ns.QuestLevelShare(q)
	return (between(share, q))
end
