-- Clean Quest Log: what is in each of Edit mode's boxes (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): by the key its parts
-- have (EditParts.lua). name: on the box and on the tag over the part; note: where it is seen; colours: kinds of Logic.OWN_COLORS;
-- tiles: a look picked by its picture; rows: a setting or two (group: a small heading over it); page: the settings page "More
-- settings" opens; peek: what the list shows while the pointer is on the box (UI/List/ListPeek.lua); at: "card" under the card,
-- "foot" over the XP bar, none: beside the part. The words are the settings pages' own (UI/Options/OptionsPages.lua).
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local E, K = ns.Edit, ns.Opt
local B = L.edit.box

local QUESTIE = "Load Questie to use this"

----------------------------------------
-- The controls, their right edge at `right`
----------------------------------------
local function toggle(r, spec, right, mid)
	K.Toggle(r, spec, right, mid)
end

local function slider(r, spec, right, mid)
	K.Slider(r, spec, right, mid, B.track, B.value, L.opt.slider.gapS)
end

local function choice(widths)
	return function(r, spec, right, mid)
		K.Choice(r, spec, right, mid, widths)
	end
end

local function percent(v)
	return v .. "%"
end

-- needs: when it has something to do (K.HEADS, K.INSIDE: UI/Options/ListTiles.lua).
local function num(field, label, show, needs)
	local n = ns.NUMS[field]
	return { field = field, label = label, min = n.min, max = n.max, step = n.step, show = show, control = slider,
		gate = needs and needs.gate, needs = needs and needs.needs }
end

local function switch(field, label, more)
	local spec = more or {}
	spec.field, spec.label, spec.control = field, label, toggle
	return spec
end

-- A choice the settings page has too.
local function pick(spec, widths)
	return { field = spec.field, label = spec.label, o = spec.o, control = choice(widths) }
end

----------------------------------------
-- The boxes
----------------------------------------
local H, I = K.HEADS, K.INSIDE

-- The name and the note of a box that is one kind of colour are that kind's own.
local function kind(key, more)
	local p = Logic.OwnColor(key)
	more.name, more.note, more.colours = p.name, p.note, more.colours or { key }
	return more
end

E.BOXES = {
	quests = kind("quests", { page = "Quest list", tab = 2, rows = { num("questText", "List text size") } }),
	steps = kind("quests", { page = "Quest chain", rows = { { field = "chainLine", label = "Step details", control = choice({ 124, 84 }),
		o = { { "todo", "Objective", "What to do on that step" }, { "where", "Zone", "Where the step happens" } } } } }),
	done = kind("done", { page = "Theme" }),
	zones = kind("zones", { page = "Quest list", tab = 2, rows = { switch("zoneHigh", "Highlight current zone"),
		num("headText", "List text size") } }),
	heads = { name = "Zone headings", note = "In the quest list", page = "Quest list",
		tiles = { field = "texHeads", label = "Look", choices = Logic.TEX_HEADS, paint = K.Paint.head },
		rows = { pick(H.mark, { 72, 74 }), pick(H.at, { 122, 122 }), num("texHeadsStrong", "Strength", percent, H.strong) } },
	open = { name = "Inside a zone", note = "Behind its quests", page = "Quest list",
		rows = { switch(I.maps.field, I.maps.label), switch(I.pics.field, I.pics.label), num("texOpenDark", "Darkness", percent, I.dark),
			num("texOpenStrong", "Strength", percent, I.strong) } },
	back = { name = "Background", note = "Behind the list", page = "Quest list", peek = "empty",
		tiles = { field = "texList", label = "Look", choices = Logic.TEX_LOOKS, paint = K.Paint.back,
			sides = Logic.TEX_SIDES, w = L.opt.list.back.w, h = L.opt.list.back.high },
		rows = { num("texListDark", "Darkness", percent) } },
	page = kind("page", { page = "Theme" }),
	choose = { name = "Reward choice box", note = "The box around \"Choose 1 of 2\"", page = "Quest page",
		rows = { num("chooseStrong", "Strength", percent) } },
	medals = { name = "XP and coins", note = "Reputation you'll earn, beside the XP and coins", page = "Quest page",
		rows = { switch("repMedal", "Show reputation medallion", { gate = ns.Questie.Loaded, needs = QUESTIE }) } },
	buttons = kind("btn", { colours = { "btn", "btnw" }, page = "Theme" }),
	path = kind("path", { page = "Theme", at = "card" }),
	line = kind("line", { page = "Theme", at = "card" }),
	book = { name = "General", note = "The window, its motion and its sounds", page = "General", at = "card", rows = {
		{ field = "mapSide", label = "Quest list side", click = true, control = choice({ 90, 90 }),
			o = { { "left", "Left" }, { "right", "Right" } } },
		num("scale", "Window scale", percent),
		{ field = "swapMotion", label = "Quest page animation", click = true, control = choice({ 78, 70, 72 }),
			o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } } },
		switch("soundWindow", "Opening and closing the log", { group = "Sounds" }), switch("soundFocus", "Clicks and page turns") } },
	map = { name = "Map", note = "What the map shows", page = "Map", at = "card", rows = {
		{ label = "Quest icons and areas", outside = true, get = function()
			return ns.MapIcons.Shown() -- (App/MapChoice.lua, loaded after this)
		end, set = function(v)
			ns.MapIcons.Pick(v)
		end, under = true, control = choice({ 166, 166, 166 }), o = {
			{ "questie", "Questie", "Questie's only, on for all your characters" },
			{ "bz", "Blizzard", "The game's only. Questie's go off on all characters" },
			{ "both", "Both", "Both. Questie's go on for all your characters" } },
			gate = ns.Questie.Loaded, needs = QUESTIE .. ". Without it, the game's own icons show" },
		switch("dimOthers", "Dim other quests", { gate = ns.Questie.CanDim,
			needs = "Needs Questie 12: other versions' icons can't be dimmed" }) } },
	xp = { name = "XP bar", note = "Along the bottom of the window", page = "General", at = "foot",
		rows = { switch("xpShow", "Show XP bar") } },
}
