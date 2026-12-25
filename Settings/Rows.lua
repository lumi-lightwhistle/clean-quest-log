-- Clean Quest Log: every setting, one row each: what is saved, what draws it and all that is said of it (docs/decisions/settings.md, "The
-- words"). A settings page (UI/Options/OptionsPages.lua, PageList.lua) and one of Edit mode's boxes (UI/Edit/EditBoxes.lua) only name the row.
-- So a new setting is its row here, its name there, and ns.Setting("name") where it counts. How one is read, tried and kept: Picks.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- What a row holds
----------------------------------------
-- Saved, one of these: o, what there is to pick ({ value, its word, what it means } each), and default; bool, on or off as it comes; min,
-- max, step and default; list, fn(saved): the list it means (nil: as it comes). choices: what can be saved, where `o` shows it another way
-- (get() and values(v) go between the two). outside: not ours alone to save: get() and set(v).
-- Drawn: redraw, one of Picks.lua's DRAWS or parts of the window ("list chain": Core/Draw.lua); over: how the log goes over into it, where
-- that isn't as its draw does (UI/Frame/Blend.lua); fine: drawn between its steps too while it is in the hand; peek: what the list shows
-- while it is pointed at (UI/List/ListPeek.lua).
-- Said: label; note, under it on its page; show(v), a number in words; gate() and needs: what it can't do without, and how that is said;
-- click: pointing at a choice doesn't try it, as that moves the window or needs a click.
local function percent(v)
	return v .. "%"
end

local function questie()
	return ns.Questie.Loaded()
end
ns.NO_QUESTIE = "Load Questie to use this"

-- "Simple" headings have no picture and no ground: what that leaves with nothing to do is faint, and says so.
local function pictured()
	return ns.KeptSetting("texHeads") ~= "line"
end

ns.SETTINGS = {
	----------------------------------------
	-- The window
	----------------------------------------
	-- The quest list's side of the map: as Blizzard's, on the right.
	mapSide = { o = { { "left", "Left" }, { "right", "Right" } }, default = "right", redraw = "ApplyMode", click = true,
		label = "Quest list side", note = "Which side of the map your quest list is on" },
	scale = { min = 80, max = 120, step = 5, default = 100, show = percent, redraw = "ApplyScale",
		label = "Window size", note = "Makes the whole window bigger or smaller, text and all" },
	-- Off, the window closes up under the panes.
	xpShow = { bool = true, redraw = "ApplyMode", over = "lists",
		label = "XP bar", note = "Your experience, along the bottom of the window" },
	soundWindow = { bool = true, label = "Opening and closing", note = "When you open or close the log" },
	soundFocus = { bool = true, redraw = "StopSwapMotion",
		label = "Clicks and page turns", note = "When you press a button or turn a page" },

	----------------------------------------
	-- A quest's page
	----------------------------------------
	-- How it opens and goes back (UI/Frame/SwapMotion.lua; the user, 15 and 24 Dec 2026): "fade" a crossfade, "slide" One glide. A change
	-- snaps any motion under way.
	swapMotion = { o = { { "instant", "None" }, { "fade", "Fade" }, { "slide", "Slide" } }, default = "slide", redraw = "StopSwapMotion",
		click = true, label = "Page animation", note = "How the quest's page comes in, and goes again" },
	-- The reputation medallion (UI/Page/PageRewards.lua): off by default (17 Dec 2026).
	repMedal = { bool = false, redraw = "page", over = "medal", gate = questie, needs = ns.NO_QUESTIE,
		label = "Reputation", note = "The reputation you'll earn, beside the XP and coins" },
	chooseStrong = { min = 0, max = 300, step = 10, default = 120, show = percent, redraw = "RenderChooseBox", fine = true,
		label = "Reward choice box", note = "How much the box round \"Choose 1 of 2\" stands out" },

	----------------------------------------
	-- The quest chain (UI/Drawer/)
	----------------------------------------
	-- Saved as "near" the list or "far" from it, said as a side of the map: with the list on the left the two swap.
	mapChain = { choices = { near = true, far = true }, default = "near", redraw = "ApplyMode", over = "chain", gate = questie,
		needs = ns.NO_QUESTIE, label = "Chain position", note = "Which side of the map the chain opens on",
		o = { { "left", "Left side" }, { "right", "Right side" } }, get = function()
			return (ns.KeptSetting("mapChain") == "near") == (ns.Setting("mapSide") == "left") and "left" or "right"
		end, values = function(side)
			return { mapChain = side == ns.Setting("mapSide") and "near" or "far" }
		end },
	chainLine = { o = { { "todo", "Objective", "What to do there" }, { "where", "Zone", "Which zone it is in" } }, default = "todo",
		redraw = "chain", over = "steps", gate = questie, needs = ns.NO_QUESTIE,
		label = "Text under a step", note = "What to do there, or which zone it is in" },
	chainRows = { o = { { "mine", "Current", "Your step, and one you click" }, { "open", "Unfinished", "Your step and every one after it" },
		{ "all", "All", "Finished steps too" } }, default = "mine", redraw = "chain", over = "steps", gate = questie, needs = ns.NO_QUESTIE,
		label = "Steps with text", note = "Which steps show that text" },
	-- Every quest opened shows its chain (the user, 17 Dec 2026): the tick over its page (UI/Frame/SwapBar.lua); on since 23 Dec.
	autoChain = { bool = true, redraw = "AutoChainChanged", over = "chain" },

	----------------------------------------
	-- The map
	----------------------------------------
	-- Whose icons (App/MapChoice.lua): Questie's own switch too, for every character.
	mapIcons = { outside = true, get = function()
		return ns.MapIcons.Shown()
	end, set = function(v)
		ns.MapIcons.Pick(v)
	end, gate = questie, needs = "Needs Questie. Blizzard's icons show without it",
		label = "Quest icons", note = "Whose icons to show. Questie shows more than Blizzard",
		o = { { "questie", "Questie", "Only Questie's, on for all characters" },
			{ "bz", "Blizzard", "Only Blizzard's. Turns Questie's off for all characters" },
			{ "both", "Both", "Both turns Questie's icons on for all characters" } } },
	-- The quest areas as picked before one choice was for them and the icons (23 Dec 2026): read while that one hasn't been made
	-- (ns.MapAreas, MapChoice.lua), saved no more.
	mapAreas = { choices = { questie = true, bz = true, both = true }, default = "questie", redraw = "RenderMarks" },
	dimOthers = { bool = true, redraw = "RenderMarks", gate = function() -- (UI/Map/MapDim.lua)
		return ns.Questie.CanDim()
	end, needs = "Needs Questie 12", label = "Dim other quests", note = "Fades them on the map while you have a quest open" },

	----------------------------------------
	-- What the quest list wears (docs/decisions/panel-texture.md): the defaults are the user's own (24 Dec 2026)
	----------------------------------------
	texList = { o = Logic.TEX_LOOKS, default = "book", redraw = "RenderListArt", label = "Background" },
	-- At 25 the plain stone is a little darker than the game's.
	texListDark = { min = 0, max = 100, step = 5, default = 65, show = percent, redraw = "RenderListArt", fine = true,
		label = "Darkness", note = "Of the background" },
	texHeads = { o = Logic.TEX_HEADS, default = "map", redraw = "ApplyHeads", label = "Zone headings" },
	texHeadsStrong = { min = 10, max = 100, step = 5, default = 90, show = percent, redraw = "RenderHeadMaps", fine = true,
		gate = pictured, needs = "Simple has nothing to make stronger",
		label = "Strength", note = "How much the headings stand out" },
	-- A dungeon's, a raid's and a battleground's, whichever headings are picked.
	headMark = { o = { { "icon", "Icon" }, { "word", "Word" } }, default = "icon", redraw = "list", label = "Dungeon, raid and PvP mark" },
	headMarkAt = { o = { { "name", "By the name" }, { "right", "At the right" } }, default = "right", redraw = "list",
		label = "Mark position" },
	-- What lies behind an open zone's quests, and behind a dungeon's, a raid's and a battleground's (round 74).
	openMaps = { bool = true, redraw = "RenderOpenZones", label = "Zone maps", note = "Behind each zone's quests" },
	openPics = { bool = true, redraw = "RenderOpenZones", label = "Dungeon paintings", note = "Behind dungeon, raid and PvP quests" },
	texOpenDark = { min = 0, max = 100, step = 5, default = 20, show = percent, redraw = "RenderOpenZones", fine = true,
		gate = pictured, needs = "Not with Simple headings", label = "Darkness", note = "Behind the quests" },
	-- 100, with a darkness of 50: the approved picture's (round 56).
	texOpenStrong = { min = 10, max = 200, step = 5, default = 100, show = percent, redraw = "RenderOpenZones", fine = true,
		gate = function()
			return ns.KeptSetting("openMaps") or ns.KeptSetting("openPics")
		end, needs = "Turn one on first", label = "Picture strength", note = "Of maps and paintings" },

	----------------------------------------
	-- The quest list's sizes, in units (ListSize.lua)
	----------------------------------------
	headText = { min = 10, max = 16, step = 1, default = 12, redraw = "ApplyListSize", label = "Text size", note = "The zone's name" },
	-- Saved as how much more than it comes with, said as it is drawn.
	headHeight = { min = -4, max = 10, step = 1, default = 0, redraw = "ApplyListSize", show = function(v)
		return ns.HeadingHeight(v)
	end, label = "Height", note = "How tall each bar is" },
	zoneGap = { min = 0, max = 16, step = 1, default = 0, redraw = "ApplyListSize",
		label = "Gap between zones", note = "Space between bars" },
	questText = { min = 10, max = 15, step = 1, default = 12, redraw = "ApplyListSize", peek = "open",
		label = "Text size", note = "The quest's name" },
	listGap = { min = 0, max = 10, step = 1, default = 0, redraw = "ApplyListSize", peek = "open",
		label = "Gap between quests", note = "Space between names" },
	questPad = { min = 0, max = 16, step = 1, default = 9, redraw = "ApplyListSize", peek = "open",
		label = "Gap to headings", note = "Space above and below" },
	questIndent = { min = 0, max = 20, step = 1, default = 0, redraw = "ApplyListSize", peek = "open",
		label = "Indent", note = "How far in they start" },

	----------------------------------------
	-- The quest list's order (Sorting.lua) and your own zone
	----------------------------------------
	sortGroups = { o = { { "game", "The game's order" }, { "mine", "My order, top to bottom" } }, default = "mine", redraw = "list",
		label = "Sort the list" },
	sortMine = { list = function(saved) -- that order
		return Logic.SortOrder(saved)
	end, redraw = "list" },
	sortQuests = { o = { { "easy", "Easiest first" }, { "hard", "Hardest first" } }, default = "easy", redraw = "list",
		label = "Quests in each zone" },
	sortReady = { o = { { "mixed", "Mixed in" }, { "top", "At the top" }, { "bottom", "At the bottom" } }, default = "bottom",
		redraw = "list", label = "Ready quests" },
	-- First, held at the top as the list scrolls under it: the pin (UI/List/ListHere.lua).
	zoneFirst = { bool = false, redraw = "list" },
	-- Its name in the highlight's colour, in the list and the chain (Edit mode, round 68).
	zoneHigh = { bool = true, redraw = "list chain", label = "Highlight current zone" },
}

-- What can be saved of a choice: what there is to pick.
for _, p in pairs(ns.SETTINGS) do
	if p.o and not p.choices then
		p.choices = {}
		for _, c in ipairs(p.o) do
			p.choices[c[1]] = true
		end
	end
end
