-- Clean Quest Log: the settings window's pages in their order (round 66, 23 Dec 2026, docs/decisions/settings.md): name, note
-- (beside its title), tries (its choices show on the log when pointed at: the window's foot says so), low (at the map's foot,
-- for the pages about the map), shows (what the log shows beside it, a view of OptionsShow.lua's) and build(page), called on
-- its first visit. General, Quest page, Quest chain and Map are here; Theme: PageTheme.lua; Quest list: PageList.lua.
-- The words (the user's go, 23 Dec 2026): a label names its thing, never "it"; a switch says what it does; one name for a
-- thing, the log's own; a choice's third word is what the note says while it is pointed at.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, A = L.opt, C.optA
local K = ns.Opt
local WHITE = C.white
local EDGE = O.wide - O.pad -- the controls' right edge in a boxed list

local function percent(v)
	return v .. "%"
end

----------------------------------------
-- A boxed list under its name: rows `h` high, each { spec, control(r, spec, mid) }
----------------------------------------
local function group(page, name, y, h, rows)
	K.Cap(page, name, y, 42)
	local box = K.Box(page, O.x, y + 42, O.wide, #rows * h)
	for i, row in ipairs(rows) do
		row[2](K.Row(box, row[1], (i - 1) * h, O.wide, h, i % 2 == 0), row[1], h / 2)
	end
end

local function toggle(r, spec, mid)
	K.Toggle(r, spec, EDGE, mid)
end

local function slider(r, spec, mid)
	local n = ns.NUMS[spec.field]
	spec.min, spec.max, spec.step, spec.show = n.min, n.max, n.step, percent
	K.Slider(r, spec, EDGE, mid, 190, 80, O.slider.gap)
end

local function choice(widths)
	return function(r, spec, mid)
		K.Choice(r, spec, EDGE, mid, widths)
	end
end

local function general(page)
	group(page, "Layout", 80, 80, {
		{ { field = "mapSide", label = "Quest list side", note = "Which side of the map your quest list is on", click = true,
			o = { { "left", "Left" }, { "right", "Right" } } }, choice(118) },
		{ { field = "scale", label = "Window scale", note = "Makes the window and its text bigger or smaller" }, slider },
		{ { field = "xpShow", label = "Show XP bar", note = "Along the bottom of the window" }, toggle },
		{ { field = "swapMotion", label = "Quest page animation", note = "How a quest's page opens and closes", click = true,
			o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } } }, choice({ 110, 96, 96 }) },
	})
	group(page, "Sounds", 448, 74, {
		{ { field = "soundWindow", label = "Opening and closing the log" }, toggle },
		{ { field = "soundFocus", label = "Clicks and page turns" }, toggle },
	})
end

----------------------------------------
-- Needing Questie
----------------------------------------
local QUESTIE = "Load Questie to use this"

local function questPage(page)
	group(page, "Rewards", 80, 80, {
		{ { field = "chooseStrong", label = "Reward choice box", note = "The box around \"Choose 1 of 2\"", name = "Strength" }, slider },
		{ { field = "repMedal", label = "Show reputation medallion", note = "Reputation you'll earn, beside the XP and coins",
			gate = ns.Questie.Loaded, needs = QUESTIE }, toggle },
	})
end

----------------------------------------
-- The low strip: each setting's name over its control, its note under it
----------------------------------------
-- From x; widths: a choice's parts (none: a switch).
local function column(page, x, spec, widths)
	local r = CreateFrame("Frame", nil, page)
	r:SetAllPoints()
	local M = O.low.column
	r.spec, r.area = spec, { x - M.x, M.y, M.w, M.h }
	r.label = K.Text(r, O.font.words, spec.label, x, O.low.title, WHITE, A.mid)
	r.note = K.Text(r, O.font.note, spec.note, x, O.low.note, WHITE, A.note)
	local mid = O.low.y + O.seg.h / 2
	if widths then
		K.Choice(r, spec, x, mid, widths, nil, true)
	else
		K.Toggle(r, spec, x + O.toggle.w, mid)
	end
	return r
end

-- The chain's place as a side of the map: what is saved is near the list or far from it.
local function sideOf(v)
	return v == "tab" and v or (v == "near") == (ns.MapSide() == "left") and "left" or "right"
end

local function placeAt(side)
	return { mapChain = side == "tab" and side or side == ns.MapSide() and "near" or "far" }
end

local function chain(page)
	-- pointed at, a choice shows on the chain, opened for it if Auto-open is off
	local function pick(field, label, note, o)
		return { field = field, label = label, note = note, o = o, also = { autoChain = true }, gate = ns.Questie.Loaded,
			needs = QUESTIE }
	end
	column(page, 26, { field = "autoChain", label = "Auto-open chains", note = "When you open a quest", gate = ns.Questie.Loaded,
		needs = QUESTIE })
	local place = pick("mapChain", "Chain position", "Side of the map, or a quest page tab",
		{ { "left", "Left side", "Over the map's left side" }, { "right", "Right side", "Over the map's right side" },
			{ "tab", "In a tab", "In a tab on the quest page, off the map" } })
	place.get = function()
		return sideOf(ns.KeptSetting("mapChain"))
	end
	place.values = placeAt
	column(page, 270, place, { 119, 133, 103 })
	column(page, 668, pick("chainLine", "Step details", "Under a step's name",
		{ { "todo", "Objective", "What to do on that step" }, { "where", "Zone", "Where the step happens" } }), { 131, 83 })
	column(page, 925, pick("chainRows", "Steps with details", "Which steps show that line",
		{ { "mine", "Current", "Your step, and one you click" }, { "open", "Unfinished", "Your step and every one after it" },
			{ "all", "All", "Finished steps too" } }), { 107, 142, 56 })
	local none = K.Text(page, O.font.note, "None of your quests are part of a chain", 0, 0, WHITE, A.note)
	none:ClearAllPoints()
	none:SetPoint("RIGHT", page, "TOPLEFT", K.P(1088), -K.P(O.low.title))
	page.none = none
	K.Add(page, { label = "None" })
	function page:Refresh()
		none:SetShown(ns.Questie.Loaded() and not select(2, K.Showing()))
	end
end

local function map(page)
	column(page, 26, { label = "Quest icons and areas", note = "Questie marks every objective, Blizzard only some",
		outside = true, get = ns.MapIcons.Shown, set = ns.MapIcons.Pick, o = {
			{ "questie", "Questie", "Questie's only, on for all your characters" },
			{ "bz", "Blizzard", "The game's only. Questie's go off on all characters" },
			{ "both", "Both", "Both. Questie's go on for all your characters" } },
		gate = ns.Questie.Loaded, needs = QUESTIE .. ". Without it, the game's own icons show" }, { 120, 120, 90 })
	column(page, 560, { field = "dimOthers", label = "Dim other quests", note = "On the map, while you have a quest open",
		gate = ns.Questie.CanDim, needs = "Needs Questie 12: other versions' icons can't be dimmed" })
end

----------------------------------------
-- The pages
----------------------------------------
ns.OPTION_PAGES = {
	{ name = "General", note = "The window, its motion and its sounds", build = general },
	{ name = "Theme", note = "Colours for the whole log", tries = true, build = K.ThemePage },
	{ name = "Quest list", note = "Appearance, spacing and order", tries = true, shows = "list", build = K.ListPage },
	{ name = "Quest page", note = "Shown on an example quest until you leave this page", shows = "example",
		build = questPage },
	{ name = "Quest chain", note = "A quest's steps", low = true, shows = "chain", build = chain },
	{ name = "Map", note = "Quest icons", low = true, shows = "map", build = map },
}
