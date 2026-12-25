-- Clean Quest Log: the game's factions, by ID: the one place that reads them (C_Reputation.GetFactionDataByID; Forever has no
-- GetFactionInfoByID). What a quest gives with one: Data/QuestieRewards.lua.
local _, ns = ...
local see = ns.Public

local function read(id)
	local ok, d = pcall(C_Reputation.GetFactionDataByID, id)
	return ok and type(d) == "table" and d or nil
end

----------------------------------------
-- What it is, and how you stand with it
----------------------------------------
local known = {} -- [id] = { its name, whether it is real }: neither changes

-- Its name (always one), and whether it is more than a heading: Questie's data gives "Alliance" a share of every capital, which shows
-- nowhere.
function ns.Faction(id)
	local f = known[id]
	if not f then
		local d = read(id) or {}
		local name = see(d.name)
		f = { type(name) == "string" and name ~= "" and name or nil, not (see(d.isHeader) and not see(d.isHeaderWithRep)) }
		known[id] = f[1] and f
	end
	return f[1] or "Faction " .. id, f[2]
end

-- Your standing with it: from 1 (Hated) to 8 (Exalted), how far into that you are, and how far that goes; nil when the game doesn't say.
function ns.Standing(id)
	local d = read(id)
	local i = d and see(d.reaction)
	if type(i) ~= "number" then
		return nil
	end
	local from, to = see(d.currentReactionThreshold) or 0, see(d.nextReactionThreshold) or 0
	return math.max(1, math.min(8, i)), (see(d.currentStanding) or from) - from, to - from
end
