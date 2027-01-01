-- Clean Quest Log: Settings > Map, > Window and > Sound, and all the pages in their order (round 82, 25 Dec 2026, docs/decisions/settings.md).
-- Nothing the log has a button for is here. What a setting says of itself: Settings/Rows.lua.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- The three pages
----------------------------------------
local function map(p)
	K.Title(p, "Map", "The quest icons you see on the map.")
	local icons, fade = "mapIcons", "dimOthers"
	if not ns.Questie.Loaded() then
		K.Needs(p, "To change these you need Questie, a separate add-on.\nWithout it you see the icons the game has.")
		icons = { "mapIcons", note = "Questie knows more places than the game does", get = function()
			return "bz"
		end }
		fade = { "dimOthers", get = function()
			return false
		end }
	end
	K.Block(p, icons, "map")
	K.Setting(p, fade, "map", { note = 440 })
	K.Setting(p, "hideFrames", nil, { note = 440 })
end

local windows = { "mapSide", "scale", "scrollLook", "xpShow" } -- what is on the page
local function window(p)
	local wide = { note = 440 }
	K.Title(p, "Window", "How big this window is, and what goes where in it.")
	K.Block(p, ns.Questie.Loaded() and "mapSide" or { "mapSide", note = "Which side of the map your quests are on" })
	K.Setting(p, "scale")
	K.Block(p, "scrollLook", "list")
	K.Setting(p, "xpShow", "none", wide)
	if ns.Pad.On() then
		windows[#windows + 1] = "padStock"
		K.Setting(p, { "padStock", label = "Use the game's quest log", note = "With a controller. To see this window again, type /cql" }, nil, wide)
	end
end

local function sound(p)
	local wide = { note = 440 }
	K.Title(p, "Sound", "The sounds this window makes.")
	K.Setting(p, "soundWindow", nil, wide)
	K.Setting(p, "soundFocus", nil, wide)
end

----------------------------------------
-- All of them: group (a name over the first of them in the menu), name; build(page), on its first visit; shows: what the log shows beside
-- it (OptionsShow.lua); fields, look: what "This page" resets (ns.ResetSettings)
----------------------------------------
ns.OPTION_PAGES = {
	{ group = "Colours", name = "Theme", build = K.ThemePage, shows = "chain", look = "look" },
	{ name = "Theme colours", build = K.ColoursPage, shows = "chain", look = "colours" },
	{ name = "Quest names", build = K.NamesPage, shows = "list", look = "quests" },
	{ group = "Quest list", name = "Background", build = K.BackgroundPage, shows = "grounds",
		fields = { "texList", "listLight", "openMapStrong", "openPicStrong" } },
	{ name = "Zone bars", build = K.BarsPage, shows = "zones", fields = { "texHeads", "texHeadsStrong", "zoneHigh", "headMark", "headMarkAt" } },
	{ name = "List size", build = K.SizePage, shows = "list",
		fields = { "headText", "headHeight", "zoneGap", "questText", "listGap", "questPad", "questIndent" } },
	{ group = "Quests", name = "Quest page", build = K.QuestPage, shows = "page", fields = { "swapMotion", "repMedal", "medalSize", "chooseStrong" } },
	{ name = "Quest chain", build = K.ChainPage, shows = "chain", fields = { "mapChain", "chainRows" } },
	{ group = "General", name = "Map", build = map, shows = "page", fields = { "dimOthers", "hideFrames" } },
	{ name = "Window", build = window, shows = "long", fields = windows },
	{ name = "Sound", build = sound, shows = "list", fields = { "soundWindow", "soundFocus" } },
}
