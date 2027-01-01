-- Clean Quest Log: the settings' example lists (24 Dec 2026; round 82, 25 Dec 2026, docs/decisions/settings.md): made-up quests in real
-- places, named for what they are ("A hard quest"), shown in the quest list while the settings are open, so every choice changes something
-- whatever the player's own quests are. Drawn as any list is; their rows take no click, menu or tick, the player's folds, search and
-- place in the list are left as they are, and the head keeps the player's own counts, faint. Their ids are under 1, which nothing asks
-- the game or Questie about; their levels go by the player's.
local _, ns = ...
local K = ns.ListKit
local Logic = ns.Logic

----------------------------------------
-- What they are made of
----------------------------------------
local WINTERSPRING, MOONGLADE, TANARIS, PLAGUELANDS = { 618, "Winterspring" }, { 493, "Moonglade" }, { 440, "Tanaris" }, { 28, "Western Plaguelands" }
local STRATHOLME, CORE, GULCH = { 2017, "Stratholme" }, { 2717, "Molten Core" }, { 3277, "Warsong Gulch" }

-- By name (`sample` of OptionsShow.lua's views), each place: its area (its name in the client's language) and its English name, whether it
-- is open, its quests: { a kind (Logic.QUEST_KINDS) or how far over the player's level it is, title, tag, more }. kinds: one of each
-- kind; long: more than goes in the pane, so that it scrolls; grounds: a zone and a dungeon open; heads: your own zone at the top, a dungeon, a raid, a battleground. For the settings' own
-- pictures (ListPiece.lua): bar, a folded heading; sizes, an open zone.
local STEP = { 0, "Your step now", nil, { linked = true } }
local MANY = { { 0, "A quest" }, { 1, "Another one" }, { -2, "One more" }, { 2, "A harder one" }, { -4, "An easier one" }, { -1, "The last one" } }
local LISTS = {
	kinds = {
		{ WINTERSPRING, true, { "deadly", "A very hard quest" }, { "hard", "A hard quest" }, { "normal", "A quest at your level" },
			{ "easy", "An easy quest" }, { "grey", "A very easy quest" }, { "ready", "A quest you did" } },
		{ MOONGLADE, false, { -5, "A quest" }, { -3, "A quest" } },
		{ PLAGUELANDS, false, STEP },
		{ STRATHOLME, true, { 0, "A dungeon quest", "Dungeon" } },
	},
	long = {
		{ WINTERSPRING, true, unpack(MANY) },
		{ MOONGLADE, true, unpack(MANY) },
		{ TANARIS, true, unpack(MANY) },
		{ PLAGUELANDS, true, unpack(MANY) },
		{ STRATHOLME, true, unpack(MANY) },
		{ CORE, true, unpack(MANY) },
	},
	grounds = {
		{ WINTERSPRING, true, { 0, "A quest in this zone" }, { 1, "Another one" }, { -2, "One more" }, { -1, "The last one" } },
		{ PLAGUELANDS, false, STEP },
		{ STRATHOLME, true, { 0, "A quest in a dungeon", "Dungeon" }, { 1, "Another one", "Dungeon" }, { -2, "One more", "Dungeon" } },
	},
	heads = { here = "Tanaris",
		{ TANARIS, true, { 0, "A quest in this zone" }, { -2, "Another quest" } },
		{ WINTERSPRING, false, { 0, "A quest" } },
		{ PLAGUELANDS, false, STEP },
		{ STRATHOLME, true, { 0, "A quest in a dungeon", "Dungeon" } },
		{ CORE, false, { 0, "A raid quest", "Raid" } },
		{ GULCH, false, { 0, "A battle", "PvP" } },
	},
	bar = { { MOONGLADE, false, { 0, "A quest" } } },
	sizes = { { MOONGLADE, true, { 0, "Wolf" }, { 0, "Bear" }, { 0, "Fish" } } },
}

-- As a model (Logic.Rows's M), its shut zones, and the zone that is yours (nil: none).
local made, at = {}, nil
local function make(list, level)
	local M, shut, here, id = { zones = {}, byZone = {}, byId = {}, quests = {} }, {}, nil, 0
	for _, p in ipairs(list) do
		local zone = ns.Questie.ZoneName(p[1][1]) or p[1][2]
		here = here or list.here == p[1][2] and { names = { zone } } or nil
		M.zones[#M.zones + 1], M.byZone[zone], shut[zone] = zone, {}, not p[2] or nil
		for i = 3, #p do
			local s = p[i]
			local kind = Logic.QuestKind(s[1])
			id = id - 1
			local q = { id = id, level = kind and Logic.KindLevel(kind, level) or math.max(1, level + s[1]), title = s[2], tag = s[3], zone = zone,
				goals = {}, kind = kind and kind.key or "normal", ready = s[1] == "ready" }
			for key, v in pairs(s[4] or {}) do
				q[key] = v
			end
			M.byId[id], M.quests[#M.quests + 1] = q, q
			table.insert(M.byZone[zone], q)
		end
	end
	return { M, shut, here }
end

----------------------------------------
-- Which is shown
----------------------------------------
-- Whether the rows are an example's (ns.Lent): not while a search is on, which is of the player's own quests.
function ns.ListSampled()
	return ns.Lent("sample") ~= nil and (ns.S.q or "") == ""
end

-- List `name`'s rows, how many of them are your zone's block; and the shown one's, or nil.
function K.SampleList(name)
	local level = ns.M and ns.M.player and ns.M.player.level or 1
	if at ~= level then
		made, at = {}, level
	end
	made[name] = made[name] or make(LISTS[name], level)
	local rows, _, held = Logic.Rows(made[name][1], {}, made[name][2], made[name][3])
	return rows, held
end

function K.SampleRows()
	if ns.ListSampled() then
		return K.SampleList(ns.Lent("sample"))
	end
end

-- Another one, or none, with the list on show already: one goes over into the other.
function ns.DrawSample()
	if ns.frame:IsShown() and ns.M then
		ns.BlendList(function()
			ns.Redraw({ list = true })
		end)
	end
end
