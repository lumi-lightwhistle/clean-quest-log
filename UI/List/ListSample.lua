-- Clean Quest Log: the settings' example lists (the user's asks, 24 Dec 2026, docs/decisions/settings.md): made-up quests in real
-- places, shown in the quest list while Settings > Quest list > Background or Zone headings is open, so every choice there changes
-- something whatever the player's own quests are. Drawn as any list is; their rows take no click, menu or tick, the player's folds,
-- search and place in the list are left as they are, and the head keeps the player's own counts. Their ids are under 1, which nothing
-- asks the game or Questie about.
local _, ns = ...
local K = ns.ListKit
local Logic = ns.Logic

----------------------------------------
-- What they are made of
----------------------------------------
-- By name (OptionsShow.lua's views), each place: its area (its name in the client's language), its English name, whether it is
-- open, its quests: { level, title, tag, more }. grounds: a zone and a dungeon open, one quest each, the bare list under them;
-- heads: a zone, a dungeon, a raid and a battleground. For the settings' pictures (ListPiece.lua): pair, mark: folded headings; sizes:
-- an open zone, two folded ones.
local LISTS = {
	grounds = {
		{ 618, "Winterspring", true, { 56, "Winterfall Runners", nil, { linked = true } } },
		{ 2017, "Stratholme", true, { 60, "The Flesh Does Not Lie", "Dungeon" } },
	},
	heads = {
		{ 493, "Moonglade", true, { 55, "Rabine Saturna" }, { 57, "Wasteland", nil, { linked = true } } },
		{ 2017, "Stratholme", true, { 60, "The Flesh Does Not Lie", "Dungeon" }, { 60, "The Active Agent", "Dungeon", { linked = true } } },
		{ 2717, "Molten Core", false, { 60, "Attunement to the Core", "Raid" } },
		{ 3277, "Warsong Gulch", false, { 60, "Battle of Warsong Gulch", "PvP" } },
	},
	pair = {
		{ 493, "Moonglade", false, { 55, "Rabine Saturna" }, { 57, "Wasteland" } },
		{ 2017, "Stratholme", false, { 60, "The Flesh Does Not Lie", "Dungeon" }, { 60, "The Active Agent", "Dungeon" } },
	},
	mark = { { 2017, "Stratholme", false, { 60, "The Flesh Does Not Lie", "Dungeon" }, { 60, "The Active Agent", "Dungeon" } } },
	sizes = {
		{ 28, "Western Plaguelands", true, { 58, "Unfinished Business", nil, { elite = true } }, { 51, "Auntie Marlene" },
			{ 57, "Skeletal Fragments" } },
		{ 618, "Winterspring", false, { 56, "Winterfall Runners" }, { 60, "Ursius of the Shardtooth" }, { 57, "High Chief Winterfall" } },
		{ 1584, "Blackrock Depths", false, { 59, "Kharan Mighthammer", "Dungeon" }, { 54, "The Love Potion", "Dungeon" } },
	},
}

-- As a model (Logic.Rows's M), and its shut zones.
local made = {}
local function make(name)
	local M, shut, id = { zones = {}, byZone = {}, byId = {}, quests = {} }, {}, 0
	for _, p in ipairs(LISTS[name]) do
		local zone = ns.Questie.ZoneName(p[1]) or p[2]
		M.zones[#M.zones + 1], M.byZone[zone], shut[zone] = zone, {}, not p[3] or nil
		for i = 4, #p do
			local s = p[i]
			id = id - 1
			local q = { id = id, level = s[1], title = s[2], tag = s[3], zone = zone, goals = {} }
			for key, v in pairs(s[4] or {}) do
				q[key] = v
			end
			M.byId[id], M.quests[#M.quests + 1] = q, q
			table.insert(M.byZone[zone], q)
		end
	end
	return { M, shut }
end

----------------------------------------
-- Which is shown
----------------------------------------
local shown, kept -- its name; where the player's own list was scrolled to

-- From the next draw (nil: the player's own again, where it was). Not drawn.
function ns.ShowSample(name)
	if name and not shown then
		kept, ns.S.listPos = ns.S.listPos, 0
	elseif shown and not name then
		ns.S.listPos = kept
	end
	shown = name
end

function ns.ListSample()
	return shown
end

-- Whether the rows are its: not while a search is on, which is of the player's own quests.
function K.Sampled()
	return shown ~= nil and (ns.S.q or "") == ""
end

-- List `name`'s rows; and the shown one's, or nil.
function K.SampleList(name)
	made[name] = made[name] or make(name)
	return (Logic.Rows(made[name][1], {}, made[name][2]))
end

function K.SampleRows()
	return K.Sampled() and K.SampleList(shown) or nil
end

-- Another one, or none, with the list on show already: one goes over into the other.
function ns.DrawSample()
	if ns.frame:IsShown() and ns.M then
		ns.BlendList(ns.RenderList)
	end
end
