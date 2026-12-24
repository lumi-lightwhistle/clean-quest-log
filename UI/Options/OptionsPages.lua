-- Clean Quest Log: the settings window's pages in their order (24 Dec 2026, docs/decisions/settings.md): name, hint (what the window's
-- foot says meanwhile), high (how high the window is for it; none: as the map), shows (what the log shows beside it, a view of
-- OptionsShow.lua's) and build(page), called on its first visit. General, Quest page, Quest chain and Map are here; Theme:
-- PageTheme.lua; Quest list: PageList.lua.
-- The words: a label names its thing, never "it"; the note under it says what it does or where it is seen; one name for a thing,
-- the log's own; a choice's third word is what the note says while it is pointed at. Nothing the log has a button for is here.
local _, ns = ...
local O = ns.Layout.opt
local K = ns.Opt

local QUESTIE = "Load Questie to use this"
K.QUESTIE, K.TRY = QUESTIE, "Point at a choice to try it. Click to keep it."

----------------------------------------
-- General, Quest page: groups of settings, one under the other
----------------------------------------
-- groups: { name, rows = { { spec, widths (a choice's) } } }; a slider's spec has a max, a choice's its o.
local function groups(page, list)
	local T, y = O.first, O.first.head
	for _, g in ipairs(list) do
		K.Head(page, 0, y, g[1])
		y = y + T.after
		for i, one in ipairs(g[2]) do
			local r = K.Setting(page, y, one[1], i == #g[2])
			if one[1].o then
				K.Words(r, one[2])
			elseif one[1].max then
				K.Slide(r)
			else
				K.Switch(r)
			end
			y = y + O.set.h
		end
		y = y + T.apart
	end
end

local function general(page)
	groups(page, {
		{ "Window", {
			{ { field = "mapSide", label = "Quest list side", note = "Which side of the map your quest list is on", click = true,
				o = { { "left", "Left" }, { "right", "Right" } } }, 104 },
			{ K.Num("scale", { label = "Window size", note = "Makes the whole window bigger or smaller, text and all", show = K.Percent }) },
			{ { field = "xpShow", label = "XP bar", note = "Your experience, along the bottom of the window" } },
		} },
		{ "Sounds", {
			{ { field = "soundWindow", label = "Opening and closing", note = "When you open or close the log" } },
			{ { field = "soundFocus", label = "Clicks and page turns", note = "When you press a button or turn a page" } },
		} },
	})
end

local function questPage(page)
	groups(page, {
		{ "Opening a quest", {
			{ { field = "swapMotion", label = "Page animation", note = "How the quest's page comes in, and goes again", click = true,
				o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } } }, 92 },
		} },
		{ "Rewards", {
			{ { field = "repMedal", label = "Reputation", note = "The reputation you'll earn, beside the XP and coins",
				gate = ns.Questie.Loaded, needs = QUESTIE } },
			{ K.Num("chooseStrong", { label = "Reward choice box", note = "How much the box round \"Choose 1 of 2\" stands out", show = K.Percent,
				lights = K.ChooseLight }) },
		} },
	})
end

----------------------------------------
-- Quest chain, Map: a few rows, the chain or the map in sight over them
----------------------------------------
-- rows: { spec, widths }.
local function low(page, rows)
	for i, one in ipairs(rows) do
		local r = K.Setting(page, O.rows + (i - 1) * O.set.h, one[1], i == #rows)
		if one[2] then
			K.Words(r, one[2])
		else
			K.Switch(r)
		end
	end
end

-- The chain's place as a side of the map: what is saved is near the list or far from it.
local function sideOf(v)
	return (v == "near") == (ns.MapSide() == "left") and "left" or "right"
end

local function placeAt(side)
	return { mapChain = side == ns.MapSide() and "near" or "far" }
end

local function chain(page)
	local can = ns.Questie.Loaded
	low(page, {
		{ { field = "mapChain", label = "Chain position", note = "Which side of the map the chain opens on", gate = can, needs = QUESTIE,
			get = function()
				return sideOf(ns.KeptSetting("mapChain"))
			end, values = placeAt, o = { { "left", "Left side" }, { "right", "Right side" } } }, 126 },
		{ { field = "chainLine", label = "Text under a step", note = "What to do there, or which zone it is in", gate = can, needs = QUESTIE,
			o = { { "todo", "Objective" }, { "where", "Zone" } } }, 126 },
		{ { field = "chainRows", label = "Steps with text", note = "Which steps show that text", gate = can, needs = QUESTIE,
			o = { { "mine", "Current", "Your step, and one you click" }, { "open", "Unfinished", "Your step and every one after it" },
				{ "all", "All", "Finished steps too" } } }, { 116, 146, 116 } },
	})
	local own = page.hint:GetText()
	K.Hint(page, function()
		return can() and own or "Quest chains come from Questie."
	end)
end

local function map(page)
	low(page, {
		{ { label = "Quest icons", note = "Whose icons to show. Questie shows more than Blizzard", outside = true, get = ns.MapIcons.Shown,
			set = ns.MapIcons.Pick, gate = ns.Questie.Loaded, needs = "Needs Questie. Blizzard's icons show without it", o = {
				{ "questie", "Questie", "Only Questie's, on for all characters" },
				{ "bz", "Blizzard", "Only Blizzard's. Turns Questie's off for all characters" },
				{ "both", "Both", "Both turns Questie's icons on for all characters" } } }, 126 },
		{ { field = "dimOthers", label = "Dim other quests", note = "Fades them on the map while you have a quest open",
			gate = ns.Questie.CanDim, needs = "Needs Questie 12" } },
	})
end

----------------------------------------
-- The pages
----------------------------------------
ns.OPTION_PAGES = {
	{ name = "General", hint = "Changes show at once.", build = general },
	{ name = "Theme", build = K.ThemePage },
	{ name = "Quest list", build = K.ListPage },
	{ name = "Quest page", hint = "Shown on an example quest until you leave this page.", shows = "example", build = questPage },
	{ name = "Quest chain", hint = "Shown on an example chain until you leave this page.", high = O.chain, shows = "chain", build = chain },
	{ name = "Map", hint = "Point at a choice to see what it does.", high = O.map, shows = "map", build = map },
}
