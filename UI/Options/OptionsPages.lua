-- Clean Quest Log: what each page of the settings window holds, word for word from the approved mock (15 Dec 2026,
-- CQL-session-prompts/37-settings-window/site/data.js). A page: name, note (beside its title), group (the side column's
-- "Window" or "Parts"), groups of { t = section label, side = its right-hand note, rows }. A row: kind (toggle,
-- slider, choice, inset), label, note, light (the part of the log it lights, ns.OptionsLight), get / set (the setting's
-- own, Settings/), and when it only matters in some state, gate (a function) or questie, with needs (the tooltip).
-- Title knots are left out: Map mode never draws them (UI/Frame/FrameArt.lua).
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...

----------------------------------------
-- Getting and setting
----------------------------------------
-- An idea (Settings/Ideas.lua) as a switch.
local function idea(key)
	return function()
		return ns.Idea(key)
	end, function(on)
		ns.SetIdea(key, on)
	end
end

-- A two-choice setting as a switch: on is `on`, off is `off`.
local function pair(get, set, on, off)
	return function()
		return get() == on
	end, function(v)
		set(v and on or off)
	end
end

-- A row: the spec with its get and set filled in.
local function with(spec, get, set)
	spec.get, spec.set = get, set
	return spec
end

local function swap()
	return ns.MapSel() == "swap"
end

local QUESTIE = "Load Questie to use this"

----------------------------------------
-- The pages
----------------------------------------
ns.OPTION_PAGES = {
	{ name = "General", note = "The window and how quests open", group = "window", groups = {
		{ t = "Layout", rows = {
			with({ kind = "choice", label = "List side", note = "Which side of the map your quests sit on", light = "frame",
				o = { { "left", "Left" }, { "right", "Right" } } }, ns.MapSide, ns.SetMapSide),
			with({ kind = "choice", label = "Opening a quest", note = "Under the list, or in its place like Blizzard's log",
				light = "panel", o = { { "split", "Under the list" }, { "swap", "In its place" } } }, ns.MapSel, ns.SetMapSel),
			with({ kind = "slider", label = "Scale", note = "The whole window, text and all", light = "frame",
				min = 80, max = 120, step = 5, unit = "%" }, ns.Scale, ns.SetScale),
		} },
		{ t = "Frame", side = "The stone and gold around the panes", rows = {
			with({ kind = "toggle", label = "Warm stone", note = "A warm tint on the frame's stone", light = "frame" },
				idea("warm")),
			with({ kind = "toggle", label = "Light from above", note = "The stone darkens toward the foot of the window",
				light = "frame" }, idea("shade")),
			with({ kind = "toggle", label = "Dark edges", note = "A soft shadow along the stone's edges", light = "frame" },
				idea("edges")),
			with({ kind = "toggle", label = "Gilded frame", note = "Gold over the frame's metal border", light = "frame" },
				idea("gild")),
			with({ kind = "toggle", label = "Pane edges", note = "A fine gold line around the list and the page",
				light = "panel" }, idea("trim")),
		} },
	} },
	{ name = "Animation", note = "Motion in the window", group = "window", groups = {
		{ t = "Opening a quest", rows = {
			with({ kind = "choice", label = "Opening and going back",
				note = "How a quest's page comes in and goes back, and how rows react to a click", light = "panel",
				o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } }, gate = swap,
				needs = "Set Opening a quest (General) to In its place to use this" }, ns.SwapMotion, ns.SetSwapMotion),
		} },
	} },
	{ name = "Sounds", note = "What you hear", group = "window", groups = {
		{ t = "Plays a sound for", rows = {
			with({ kind = "toggle", label = "Opening and closing the log", note = "The game's own quest log sounds",
				light = "frame" }, ns.SoundWindow, ns.SetSoundWindow),
			with({ kind = "toggle", label = "Focusing and tracking", note = "A click from a quest's icon or tick box",
				light = "list" }, ns.SoundFocus, ns.SetSoundFocus),
			with({ kind = "toggle", label = "Page turn", note = "A book sound as a quest opens and as you go back",
				light = "panel", gate = function()
					return swap() and ns.SwapMotion() ~= "instant"
				end, needs = "Set Opening a quest (General) to In its place, and Opening and going back (Animation) to"
					.. " Fade or Slide, to use this" }, ns.SwapSound, ns.SetSwapSound),
		} },
	} },
	{ name = "Map", note = "The game's world map, beside your quests", group = "parts", groups = {
		{ t = "Quest areas", rows = {
			with({ kind = "choice", label = "Show quest areas with",
				note = "Questie glows on its spawn points; Blizzard shades the area, where the game has one", light = "map",
				o = { { "questie", "Questie" }, { "bz", "Blizzard" }, { "both", "Both" } }, qo = { "questie", "both" },
				questie = true, needs = QUESTIE .. ". Without it, the game's own areas show" }, ns.MapAreas, ns.SetMapAreas),
			with({ kind = "toggle", label = "Mark the quest you point at",
				note = "Pointing at a quest in the list shows its area too", light = "map" },
				pair(ns.MapHover, ns.SetMapHover, "on", "off")),
		} },
		{ t = "", rows = {
			{ kind = "inset", parts = { { "label", "Zoom" }, { "text", "The map is the game's own, so it opens on the "
				.. "quest's whole zone: add-ons can't zoom it for you. The mouse wheel zooms it as usual." } } },
		} },
	} },
	{ name = "Quest list", note = "Your quests, by zone", group = "parts", groups = {
		{ t = "Look", rows = {
			with({ kind = "choice", label = "List style", note = "Clean rows, or Blizzard's zone bars", light = "list",
				o = { { "cql", "Clean" }, { "bz", "Blizzard" } } }, ns.MapList, ns.SetMapList),
			with({ kind = "toggle", label = "Search", note = "The magnifying glass at the top of the list", light = "head" },
				idea("search")),
		} },
		{ t = "Rows", rows = {
			with({ kind = "slider", label = "Quest spacing", note = "Room between one row and the next", light = "list",
				min = 0, max = 6, step = 1 }, ns.ListGap, ns.SetListGap),
			with({ kind = "toggle", label = "Light the picked quest",
				note = "The picked quest's band in its own colour, and a white title", light = "list" }, idea("light")),
			with({ kind = "toggle", label = "Quest type icons",
				note = "PvP marks in the list; dungeon and PvP marks on the page", light = "list" }, idea("icons")),
			with({ kind = "toggle", label = "XP on quests ready to hand in", note = "Each shows the XP it gives",
				light = "list", gate = function()
					return ns.MapList() == "cql"
				end, needs = "Set List style to Clean to use this" }, ns.ListXP, ns.SetListXP),
		} },
	} },
	{ name = "Quest page", note = "The quest you picked", group = "parts", groups = {
		{ t = "Look", rows = {
			with({ kind = "choice", label = "Page style", note = "Parchment and ink, or Blizzard's plain text", light = "page",
				o = { { "cql", "Clean" }, { "bz", "Blizzard" } } }, ns.MapPage, ns.SetMapPage),
			with({ kind = "toggle", label = "Drop cap", note = "A large first letter on the description", light = "page",
				gate = function()
					return ns.MapPage() == "cql"
				end, needs = "Set Page style to Clean to use this" }, idea("dropcap")),
			with({ kind = "toggle", label = "Ink rules", note = "Fine lines under the title and each heading", light = "page",
				gate = function()
					return ns.MapPage() == "cql"
				end, needs = "Set Page style to Clean to use this" }, idea("rules")),
			with({ kind = "toggle", label = "Burnt edges", note = "The parchment darkens toward its edges, in both styles",
				light = "page" }, idea("burn")),
		} },
		{ t = "Rewards", rows = {
			with({ kind = "choice", label = "Rewards style",
				note = "Medallions or Blizzard's slots. With chain: Blizzard's, plus what the chain ends with",
				light = "rewards", o = { { "cql", "Clean" }, { "bz", "Blizzard" }, { "bzc", "With chain" } }, qo = { "bzc" },
				needs = QUESTIE }, ns.MapRewards, ns.SetMapRewards),
			with({ kind = "toggle", label = "Keep in view", note = "Pinned to the foot of the page while the text scrolls",
				light = "rewards" }, pair(ns.MapRwPin, ns.SetMapRwPin, "pin", "flow")),
			with({ kind = "toggle", label = "Reputation medallion",
				note = "The reputation a quest gives, each faction in its tooltip", light = "rewards", questie = true, gate = function()
					return ns.MapRewards() == "cql"
				end, needs = "Load Questie and set Rewards style to Clean to use this" }, ns.RepMedal, ns.SetRepMedal),
		} },
	} },
	{ name = "XP bar", note = "Your level, along the window's foot", group = "parts", groups = {
		{ t = "", rows = {
			with({ kind = "toggle", label = "Show the XP bar",
				note = "Off: the bar goes and the window closes up under the panes", light = "xp" }, ns.XPShow, ns.SetXPShow),
			with({ kind = "choice", label = "Dividers", note = "Bronze posts across the bar, or thin lines over the fill",
				light = "xp", o = { { "posts", "Bronze posts" }, { "lines", "Hairlines" } }, gate = ns.XPShow,
				needs = "Turn on Show the XP bar to use this" }, ns.XPDividers, ns.SetXPDividers),
		} },
	} },
	{ name = "Quest chain", note = "A quest's steps, first to last", group = "parts",
		questieNote = "The quest chain needs Questie. Load Questie to use these.", groups = {
		{ t = "Place", rows = {
			with({ kind = "choice", label = "Where it opens",
				note = "On the map by the list or on its far side, or as a tab on the quest page", light = "chain",
				o = { { "near", "By the list" }, { "far", "Far side" }, { "tab", "Tab" } }, questie = true, needs = QUESTIE },
				ns.MapChain, ns.SetMapChain),
		} },
		{ t = "Steps", rows = {
			with({ kind = "choice", label = "Step detail", note = "Under a step: what to do, or where to go and who takes it in",
				light = "chain", o = { { "todo", "What to do" }, { "where", "Where" } }, questie = true, needs = QUESTIE },
				ns.ChainLine, ns.SetChainLine),
			with({ kind = "choice", label = "Show it on",
				note = "Your step and the one you pick, the unfinished ones, or every step", light = "chain",
				o = { { "mine", "Your step" }, { "open", "Unfinished" }, { "all", "Every step" } }, questie = true,
				needs = QUESTIE }, ns.ChainRows, ns.SetChainRows),
			with({ kind = "choice", label = "Markers", note = "Plain ticks the done steps; Numbered counts them",
				light = "chain", o = { { "flat", "Plain" }, { "num", "Numbered" } }, questie = true, needs = QUESTIE },
				ns.ChainBeads, ns.SetChainBeads),
			with({ kind = "toggle", label = "XP on each step", note = "Off gives the titles more room", light = "chain",
				questie = true, needs = QUESTIE }, ns.ChainXP, ns.SetChainXP),
			with({ kind = "toggle", label = "Path line", note = "The line that joins the steps", light = "chain",
				questie = true, needs = QUESTIE }, idea("path")),
		} },
	} },
}
