-- Clean Quest Log: a quest's colours (24 Dec 2026, docs/decisions/colours.md): its level and its title, by its kind, how hard it is for
-- you or complete (Core/QuestKinds.lua): the set's (C.names) or the player's own for that kind (C.kinds). The list's rows, the chain's,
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
-- (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by GetDifficultyColor); where it gives none, its level's.
-- The settings' example quests (ids under 1) go by the rule: of a quest it doesn't know the game says it is at your level.
local function raw(q)
	if q.id and q.id < 1 then
		return ruled(q.level)
	end
	if q.id then
		local ok, d = pcall(C_PlayerInfo.GetContentDifficultyQuestForPlayer, q.id)
		d = ok and ns.Public(d) or nil
		if d ~= nil then
			local c = GetDifficultyColor(d)
			if type(c) == "table" and c.r then
				return c.r, c.g, c.b
			end
		end
	end
	return byLevel(q.level)
end

-- (kind: an example says its own, whatever the player's level leaves room for: UI/List/ListSample.lua, Data/ExampleChain.lua.)
local function kindOf(q)
	if q.ready or q.kind then
		return q.ready and "ready" or q.kind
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
-- The set's: where that leaves the game's colour alone, r, g, b, as the game gave it.
local function plain(kind, part, r, g, b)
	local c = Logic.QuestTone(C.names, kind, part)
	if r and c == Logic.QuestKind(kind).rgb then
		return r, g, b
	end
	return c[1], c[2], c[3]
end

-- The player's own, or that.
local function own(kind, part, r, g, b)
	local c = C.kinds[kind]
	c = c and c[part]
	if c then
		return c[1], c[2], c[3]
	end
	return plain(kind, part, r, g, b)
end

-- How strong a number of the first colour is beside a name of the second: a little fainter beside one of the same colour, whole where it is
-- the one that says how hard the quest is.
local function strength(r, g, b, r2, g2, b2)
	local far = math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2)
	return ns.Mix(ns.Layout.quest.level.a, 1, ns.Clamp(far / 0.04, 0, 1))
end

-- A kind's name { r, g, b, how much brighter it is on your zone's card } (a dim one a little, C.hereBright: round 53) and number { r, g, b,
-- how strong } into `name` and `no`. While one look goes over into the next, between the two: the last ones too, or a name between two bright
-- colours, for a moment dim, would light up and go back (C.kindsWay: what each kind wore as it set off, ns.KindsNow, how far on it is; Core/Paint.lua).
local function worn(name, no, kind, r, g, b)
	name[1], name[2], name[3] = own(kind, 2, r, g, b)
	no[1], no[2], no[3] = own(kind, 1, r, g, b)
	no[4] = strength(no[1], no[2], no[3], name[1], name[2], name[3])
	name[4] = math.max(1, math.min(C.hereBright, 1 / math.max(name[1], name[2], name[3], 0.01)))
	local way = C.kindsWay
	for i, c in ipairs(way and { no, name } or {}) do
		for n, from in ipairs(way[1][kind][i]) do
			c[n] = ns.Mix(from, c[n], way[2])
		end
	end
end

local title, number = {}, {} -- the last asked for

-- A quest level's, whatever the quest.
function ns.QuestRGB(level)
	local r, g, b = byLevel(level)
	worn(title, number, Logic.DifficultyTone(r, g, b), r, g, b)
	return number[1], number[2], number[3]
end

-- Every kind's, as they are worn: where another look sets off from.
function ns.KindsNow()
	local out = {}
	for _, k in ipairs(Logic.QUEST_KINDS) do
		local name, no = {}, {}
		worn(name, no, k.key)
		out[k.key] = { no, name }
	end
	return out
end

----------------------------------------
-- A quest's
----------------------------------------
function ns.QuestTitleRGB(q)
	local r, g, b = ns.QuestInk(q)
	return r, g, b
end

-- Its title's colour, its level's with how strong that is, and how much brighter both are on your zone's card: r, g, b, a table
-- { r, g, b, a }, a number.
function ns.QuestInk(q)
	worn(title, number, kindOf(q))
	return title[1], title[2], title[3], number, title[4]
end
