-- Clean Quest Log: every setting, one row each: what is saved, what draws it and all that is said of it (docs/decisions/settings.md, "The
-- words"). A settings page (UI/Options/, the Page files) only names the row. So a new setting is its row here, its name there, and ns.Setting("name") where it counts. How one is read, tried and kept: Picks.lua.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- What a row holds
----------------------------------------
-- Saved, one of these: o, what there is to pick ({ value, its word, what it means } each), and default; bool, on or off as it comes; min,
-- max, step and default; list, fn(saved): the list it means (nil: as it comes). choices: what can be saved, where `o` shows it another way
-- (get() and values(v) go between the two). outside: not ours alone to save: get() and set(v).
-- Drawn: redraw, one of Picks.lua's DRAWS or parts of the window ("list chain": Core/Draw.lua); over: how the log goes over into it, where
-- that isn't as its draw does (UI/Frame/Blend.lua); fine: drawn between its steps too while it is in the hand.
-- Said: label; note, under it on its page; show(v), a number in words; gate() and needs: what it can't do without, and how that is said;
-- click: pointing at a choice doesn't try it, as it needs a click to be seen; moves: nor that, and it is picked as the button is let go, as the
-- settings go elsewhere with it.
local function percent(v)
	return v .. "%"
end

local function questie()
	return ns.Questie.Loaded()
end
ns.NO_QUESTIE = "This needs Questie, a separate add-on"

local function levelling()
	return not ns.Snapshot.AtMax()
end

-- "Simple" bars have no picture: how strong it is is faint then, and says so.
local function pictured()
	return ns.KeptSetting("texHeads") ~= "line"
end

ns.SETTINGS = {
	----------------------------------------
	-- The window
	----------------------------------------
	-- The quest list's side of the map: as Blizzard's, on the right.
	mapSide = { o = { { "left", "Left side" }, { "right", "Right side" } }, default = "right", redraw = "ApplyMode", moves = true,
		label = "Quest list side", note = "Which side of the map your quests are on. Quest chains move with it" },
	scale = { min = 80, max = 120, step = 5, default = 100, show = percent, redraw = "ApplyScale",
		label = "Window size", note = "How big this window is" },
	-- What lies in every scroll bar's groove (Core/ScrollBar.lua; the user, 1 Jan 2027: both, to pick from).
	scrollLook = { o = { { "bar", "Plain bar" }, { "thread", "Thread" } }, default = "bar", redraw = "ApplyScrollLook",
		label = "Scroll bars", note = "A plain bar, or a thread that sews itself along as you scroll" },
	-- Off, the window closes up under the panes. At the highest level there is no bar (ns.WantsXPBar) and the switch is off and faint; what is
	-- saved stays, as it is for every character.
	xpShow = { bool = true, redraw = "ApplyMode", over = "lists", gate = levelling, get = function()
		return ns.KeptSetting("xpShow") and levelling()
	end, needs = "You are at the highest level,\nso there is no XP to show",
		label = "XP bar", note = "Shows how close you are to your next level, at the bottom of this window" },
	-- Only with the game's controller interface on (UI/Pad/PadHand.lua).
	padStock = { bool = false, redraw = "PadChanged" },
	soundWindow = { bool = true, label = "Open and close", note = "When you open or close this window" },
	soundFocus = { bool = true, redraw = "StopSwapMotion",
		label = "Clicks", note = "When you press a button or turn a page" },

	----------------------------------------
	-- A quest's page
	----------------------------------------
	-- How it opens and goes back (UI/Frame/SwapMotion.lua; the user, 15 and 24 Dec 2026): "fade" a crossfade, "slide" One glide. A change
	-- snaps any motion under way.
	swapMotion = { o = { { "instant", "Just appear" }, { "fade", "Fade in" }, { "slide", "Slide in" } }, default = "slide", redraw = "StopSwapMotion",
		click = true, label = "How the page opens", note = "When you click a quest in the list" },
	-- The reputation medallion (UI/Page/PageRewards.lua): off by default (17 Dec 2026).
	repMedal = { bool = false, redraw = "page", over = "medal", gate = questie, needs = ns.NO_QUESTIE,
		label = "Reputation reward",
		note = "Some quests make a group in the game like you more. This shows how much, next to the coins" },
	-- The medallions (L.SetMedalSize): a tenth smaller than they were (the user, 31 Dec 2026).
	medalSize = { min = 70, max = 120, step = 5, default = 90, show = percent, redraw = "page", fine = true,
		label = "Reward icon size", note = "How big the round XP and coin icons are" },
	-- 100: three times the approved picture's (UI/Page/PageSlots.lua).
	chooseStrong = { min = 0, max = 100, step = 5, default = 40, show = percent, redraw = "RenderChooseBox", fine = true,
		label = "Box around rewards", note = "How bright \226\128\156Choose 1\226\128\157 is" },

	----------------------------------------
	-- The quest chain (UI/Drawer/)
	----------------------------------------
	-- Saved as "near" the list or "far" from it, said as a side of the map: with the list on the left the two swap.
	mapChain = { choices = { near = true, far = true }, default = "near", redraw = "ApplyMode", moves = true, gate = questie,
		needs = ns.NO_QUESTIE, label = "Side of the map", note = "Where the quest chain shows",
		o = { { "left", "Left side" }, { "right", "Right side" } }, get = function()
			return (ns.KeptSetting("mapChain") == "near") == (ns.Setting("mapSide") == "left") and "left" or "right"
		end, values = function(side)
			return { mapChain = side == ns.Setting("mapSide") and "near" or "far" }
		end },
	chainRows = { o = { { "mine", "My step" }, { "open", "My step and later" }, { "all", "All steps" } }, default = "mine", redraw = "chain",
		over = "steps", gate = questie, needs = ns.NO_QUESTIE,
		label = "Show what to do", note = "A small line under a step. Which steps have it?" },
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
	end, gate = questie, needs = ns.NO_QUESTIE, label = "Show quest icons from",
		note = "Questie is a separate add-on that knows more places than the game. Your choice counts for all your characters.",
		o = { { "questie", "Questie" }, { "bz", "The game" }, { "both", "Both" } } },
	-- The quest areas as picked before one choice was for them and the icons (23 Dec 2026): read while that one hasn't been made
	-- (ns.MapAreas, MapChoice.lua), saved no more.
	mapAreas = { choices = { questie = true, bz = true, both = true }, default = "questie", redraw = "RenderMarks" },
	dimOthers = { bool = true, redraw = "RenderMarks", gate = function() -- (UI/Map/MapDim.lua)
		return ns.Questie.CanDim()
	end, needs = "This needs a newer Questie", label = "Fade other quests",
		note = "When you open one quest, all other quest icons on the map go faint" },

	-- Those that would cover this window (UI/Map/MapGuests.lua; the user, 29 Dec 2026).
	hideFrames = { bool = true, redraw = "MapFramesChanged", label = "Hide other add-ons\226\128\153 map frames",
		note = "Some map add-ons draw their own frame round the map, and it can cover your quests" },

	----------------------------------------
	-- What the quest list wears (docs/decisions/panel-texture.md): the defaults are the user's own (24 Dec 2026)
	----------------------------------------
	texList = { o = Logic.TEX_LOOKS, default = "book", redraw = "RenderListArt", label = "Background" },
	-- The list's ground and that of its open zones (ns.ListDark, ns.ZoneDark). At 75 the plain stone is a little darker than the game's.
	listLight = { min = 0, max = 100, step = 5, default = 35, show = percent, redraw = "RenderListArt", fine = true,
		label = "All pictures", note = "How bright they are. Lower is easier to read" },
	texHeads = { o = Logic.TEX_HEADS, default = "map", redraw = "ApplyHeads", label = "Zone bars" },
	texHeadsStrong = { min = 10, max = 100, step = 5, default = 90, show = percent, redraw = "RenderHeadMaps", fine = true,
		gate = pictured, needs = "Simple has no picture",
		label = "Picture strength", note = "How bright the picture is" },
	-- A dungeon's, a raid's and a battleground's, whichever headings are picked.
	headMark = { o = { { "icon", "Picture" }, { "word", "Word" } }, default = "icon", redraw = "list", label = "Show it as" },
	headMarkAt = { o = { { "name", "By the name" }, { "right", "At the end" } }, default = "right", redraw = "list",
		label = "Where" },
	-- What lies behind an open zone's quests, and behind a dungeon's, a raid's and a battleground's (round 74); 0 is off. At 50 as strong as
	-- the approved pictures (round 56).
	openMapStrong = { min = 0, max = 100, step = 5, default = 50, show = percent, redraw = "RenderOpenZones", fine = true,
		label = "Map picture", note = "In normal zones" },
	openPicStrong = { min = 0, max = 100, step = 5, default = 50, show = percent, redraw = "RenderOpenZones", fine = true,
		label = "Dungeon picture", note = "Also raids, battlegrounds" },

	----------------------------------------
	-- The quest list's sizes, in units (ListSize.lua)
	----------------------------------------
	headText = { min = 10, max = 16, step = 1, default = 12, redraw = "ApplyListSize", label = "Letter size" },
	-- Saved as how much more than it comes with, said as it is drawn.
	headHeight = { min = -4, max = 10, step = 1, default = 0, redraw = "ApplyListSize", show = function(v)
		return ns.HeadingHeight(v)
	end, label = "Bar height" },
	zoneGap = { min = 0, max = 16, step = 1, default = 0, redraw = "ApplyListSize", label = "Space between bars" },
	questText = { min = 10, max = 15, step = 1, default = 12, redraw = "ApplyListSize", label = "Letter size" },
	-- Said 2 more than it is saved: none is the closest they go.
	listGap = { min = -2, max = 10, step = 1, default = 0, redraw = "ApplyListSize", show = function(v)
		return v + 2
	end, label = "Space between quests" },
	questPad = { min = 0, max = 16, step = 1, default = 9, redraw = "ApplyListSize", label = "Space near zone bars" },
	questIndent = { min = 0, max = 20, step = 1, default = 0, redraw = "ApplyListSize", label = "Move quests right" },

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
	-- Its name in the highlight's colour, in the list and the chain (round 68).
	zoneHigh = { bool = true, redraw = "list chain", label = "Gold zone name",
		note = "Shows in gold the zone your quest step is in,\nand the zone you are in, if you keep it at the top" },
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
