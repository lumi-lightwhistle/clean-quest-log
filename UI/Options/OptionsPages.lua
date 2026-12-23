-- Clean Quest Log: what each page of the settings window holds, word for word from the approved mock (15 Dec 2026,
-- CQL-session-prompts/37-settings-window/site/data.js). A page: name, note (beside its title), group (the side column's
-- "Window" or "Parts"), groups of { t = section label, side = its right-hand note, rows }. A row: kind (toggle,
-- slider, choice, inset), label, note, light (the part of the log it lights, ns.OptionsLight), get / set (the setting's
-- own, Settings/), and when it only matters in some state, gate (a function) or questie, with needs (the tooltip).
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local K = ns.Opt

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

-- A row: the spec with its get and set filled in.
local function with(spec, get, set)
	spec.get, spec.set = get, set
	return spec
end

local QUESTIE = "Load Questie to use this"

----------------------------------------
-- The pages
----------------------------------------
ns.OPTION_PAGES = {
	{ name = "General", note = "The window's side and size", group = "window", groups = {
		{ t = "Layout", rows = {
			with({ kind = "choice", label = "List side", note = "Which side of the map your quests sit on", light = "frame",
				o = { { "left", "Left" }, { "right", "Right" } } }, ns.MapSide, ns.SetMapSide),
			with({ kind = "slider", label = "Scale", note = "The whole window, text and all", light = "frame",
				min = 80, max = 120, step = 5, unit = "%" }, ns.Scale, ns.SetScale),
		} },
	} },
	K.ColoursPage(), -- UI/Options/OptionsColours.lua
	K.TexturesPage(), -- UI/Options/OptionsTextures.lua
	{ name = "Animation", note = "Motion in the window", group = "window", groups = {
		{ t = "Opening a quest", rows = {
			with({ kind = "choice", label = "Opening and going back",
				note = "How a quest's page comes in and goes back, and how rows react to a click", light = "panel",
				o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } } }, ns.SwapMotion, ns.SetSwapMotion),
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
					return ns.SwapMotion() ~= "instant"
				end, needs = "Set Opening and going back (Animation) to Fade or Slide to use this" }, ns.SwapSound,
				ns.SetSwapSound),
		} },
	} },
	{ name = "Map", note = "The game's world map, beside your quests", group = "parts", groups = {
		{ t = "Quest icons", rows = {
			-- UI/Options/OptionsMapIcons.lua: the account's pick and "Choose again" (the first-open question's cards)
			{ kind = "icons", label = "Quest icons on the map",
				note = "Questie's, the game's or both", light = "map",
				questie = true, needs = QUESTIE .. ". Without it, the game's own icons show" },
			-- UI/Frame/MapDim.lua; the user, 17 Dec 2026: on by default
			with({ kind = "toggle", label = "Dim other quests' icons",
				note = "While a quest is open, other quests' Questie icons show faint", light = "map", questie = true,
				gate = ns.Questie.CanDim, needs = "Needs Questie 12: other versions' icons can't be dimmed" },
				ns.DimOthers, ns.SetDimOthers),
		} },
		{ t = "Quest areas", rows = {
			with({ kind = "choice", label = "Show quest areas with",
				note = "Questie glows on its spawn points; Blizzard shades the area, where the game has one", light = "map",
				o = { { "questie", "Questie" }, { "bz", "Blizzard" }, { "both", "Both" } }, qo = { "questie", "both" },
				questie = true, needs = QUESTIE .. ". Without it, the game's own areas show" }, ns.MapAreas, ns.SetMapAreas),
		} },
		{ t = "", rows = {
			{ kind = "inset", parts = { { "label", "Zoom" }, { "text", "The map is the game's own, so it opens on the "
				.. "quest's whole zone: add-ons can't zoom it for you. The mouse wheel zooms it as usual." } } },
		} },
	} },
	{ name = "Quest list", note = "Your quests, by zone", group = "parts", groups = {
		{ t = "Rows", rows = {
			with({ kind = "slider", label = "Quest spacing", note = "Room between one row and the next", light = "list",
				min = 0, max = 6, step = 1 }, ns.ListGap, ns.SetListGap),
		} },
		{ t = "Order", rows = {
			with({ kind = "toggle", label = "Show my current zone first",
				note = "Where you are, not the map's zone. Moves as you travel", light = "list" }, ns.ZoneFirst, ns.SetZoneFirst),
			with({ kind = "toggle", label = "Stickied at top", note = "Off: it scrolls away with the rest of the list",
				light = "list", gate = function()
					return ns.ZoneFirst()
				end, needs = "Turn on Show my current zone first to use this" }, ns.ZoneHold, ns.SetZoneHold),
			with({ kind = "choice", label = "Zones and dungeons", note = "Drag yours from the sort button",
				light = "list", o = { { "game", "The game's order" }, { "mine", "My order" } } }, ns.SortGroups, ns.SetSortGroups),
			with({ kind = "choice", label = "Quests in each zone", note = "By level", light = "list",
				o = { { "easy", "Easiest first" }, { "hard", "Hardest first" } } }, ns.SortQuests, ns.SetSortQuests),
			with({ kind = "choice", label = "Ready quests", note = "Where they go in each zone", light = "list",
				o = { { "mixed", "Mixed in" }, { "top", "Top" }, { "bottom", "Bottom" } } }, ns.SortReady, ns.SetSortReady),
		} },
	} },
	{ name = "Quest page", note = "The quest you picked", group = "parts", groups = {
		{ t = "Look", rows = {
			with({ kind = "toggle", label = "Drop cap", note = "A large first letter on the description", light = "page" },
				idea("dropcap")),
		} },
		{ t = "Rewards", rows = {
			with({ kind = "toggle", label = "Reputation medallion",
				note = "The reputation a quest gives, each faction in its tooltip", light = "rewards", questie = true,
				needs = QUESTIE }, ns.RepMedal, ns.SetRepMedal),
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
			-- also the tick box on the quest page's Back bar (UI/Frame/SwapBar.lua; the user, 17 Dec 2026)
			with({ kind = "toggle", label = "Auto-open chains",
				note = "Every quest you open that has a chain shows it, until you turn this off", light = "chain",
				questie = true, needs = QUESTIE }, ns.AutoChain, ns.SetAutoChain),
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
		} },
	} },
}
