-- Clean Quest Log: a quest's colours (24 Dec 2026, docs/decisions/colours.md): its level and its title, by its kind, how hard it is for
-- you or ready to hand in (Core/QuestKinds.lua): the look's (C.names) or the player's own for that kind (C.kinds). The list's rows,
-- the settings' samples.
local _, ns = ...
local C = ns.C
local Logic = ns.Logic
C.kinds = {}

----------------------------------------
-- Which kind a quest is
----------------------------------------
-- As the game has it for a quest of that level (Core/Rules.lua).
local function ruled(level)
	return Logic.DifficultyRGB(level or 0, ns.M and ns.M.player and ns.M.player.level or 1)
end

-- The game's own colour for a level: not always the one it gives a quest of that level (at 60, 24 Dec 2026: 57 yellow and 54 grey,
-- where quests of 52 to 57 are green).
local function byLevel(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level or 0)
		if c and c.r then
			return c.r, c.g, c.b
		end
	end
	return ruled(level)
end

-- And for quest q, as CQT's T.Title (Tracker/Tracker.lua): the difficulty the game gives the player
-- (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by GetDifficultyColor); where the client has neither, its level's.
-- The settings' example quests (ids under 1) go by the rule: of a quest it doesn't know the game says it is at your level.
local function raw(q)
	if q.id and q.id < 1 then
		return ruled(q.level)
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
	return byLevel(q.level)
end

local function kindOf(q)
	if q.ready then
		return "ready"
	end
	local r, g, b = raw(q)
	return Logic.DifficultyTone(r, g, b), r, g, b
end

-- A key of Logic.QUEST_KINDS.
function ns.QuestKind(q)
	return (kindOf(q))
end

----------------------------------------
-- What a kind wears; part: 1 its number, 2 its name
----------------------------------------
-- The look's: a ready one in CQT's finished colour (C.done); another's name cream, or one colour, where the look colours only the
-- number (names "level", "gold"); else the game's colour r, g, b, or its softer tone.
local function plain(kind, part, r, g, b)
	local c = kind == "ready" and ns.GoalColor("done")
	if not c and part == 2 then
		c = C.names == "level" and Logic.NAME_CREAM or C.names == "gold" and ns.GoalColor("questName")
	end
	if c then
		return c[1], c[2], c[3]
	elseif not r then
		r, g, b = unpack(Logic.QuestKind(kind).rgb)
	end
	return Logic.QuestTone(C.names, r, g, b)
end

-- The player's own, or that. While one look goes over into the next (C.kindsWay: what each kind wore as it set off, how far on it is;
-- Core/Paint.lua), between the two.
local function worn(kind, part, r, g, b)
	local own, way = C.kinds[kind], C.kindsWay
	own = own and own[part]
	if own then
		r, g, b = own[1], own[2], own[3]
	else
		r, g, b = plain(kind, part, r, g, b)
	end
	if way then
		local a, k = way[1][kind][part], way[2]
		return ns.Mix(a[1], r, k), ns.Mix(a[2], g, k), ns.Mix(a[3], b, k)
	end
	return r, g, b
end

-- Kind `kind`'s colour as it is worn; ns.KindPlain: as the look has it, whatever the player made of it.
function ns.KindRGB(kind, part)
	return worn(kind, part)
end

function ns.KindPlain(kind, part)
	return plain(kind, part)
end

-- A quest level's, whatever the quest.
function ns.QuestRGB(level)
	local r, g, b = byLevel(level)
	return worn(Logic.DifficultyTone(r, g, b), 1, r, g, b)
end

-- Every kind's, as they are worn: where another look sets off from.
function ns.KindsNow()
	local out = {}
	for _, k in ipairs(Logic.QUEST_KINDS) do
		out[k.key] = { { worn(k.key, 1) }, { worn(k.key, 2) } }
	end
	return out
end

----------------------------------------
-- A quest's
----------------------------------------
function ns.QuestTitleRGB(q)
	local kind, r, g, b = kindOf(q)
	return worn(kind, 2, r, g, b)
end

-- Its title's colour, its level's and how strong that is (r, g, b, a table { r, g, b, a }): a little fainter beside a title of the same
-- colour, whole where it is the one that says how hard the quest is.
local level = {}
function ns.QuestInk(q)
	local kind, r, g, b = kindOf(q)
	local r2, g2, b2 = worn(kind, 2, r, g, b)
	level[1], level[2], level[3] = worn(kind, 1, r, g, b)
	level[4] = ns.LevelAlpha(level[1], level[2], level[3], r2, g2, b2)
	return r2, g2, b2, level
end

-- How strong a number of the first colour is beside a name of the second.
function ns.LevelAlpha(r, g, b, r2, g2, b2)
	local far = math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2)
	return ns.Mix(ns.Layout.quest.level.a, 1, ns.Clamp(far / 0.04, 0, 1))
end
