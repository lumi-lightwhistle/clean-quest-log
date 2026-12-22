-- Clean Quest Log: saved settings and their schema. This file (with MapChoice.lua, Looks.lua) alone writes ns.db / ns.cdb;
-- the others save by its setters.
local _, ns = ...

ns.SCHEMA = 2 -- 2: the map-icons question (17 Dec 2026); a save at 1 is a player from before it

-- What shows the picked and the hovered quests' areas on the docked map (UI/Frame/MapMarks.lua): "questie" (our glow on
-- Questie's spawn points; the default with Questie), "bz" (the game's own area, where it has one) or "both".
local MAP_AREAS = { questie = true, bz = true, both = true }

----------------------------------------
-- Loading (at ADDON_LOADED, Core/Core.lua)
----------------------------------------
-- Keys no code reads any more, dropped (none of them is a kept key: dropping them first changes nothing below).
local function migrate(db)
	-- the lean-down audit, 15 Dec 2026
	db.chars, db.rewardStyle, db.markOnMapClick, db.useQuestLogKey = nil, nil, nil, nil
	db.showLevels, db.mapInPage, db.width = nil, nil, nil
	db.theme, db.themeDetail = nil, nil
	db.fullChain = nil -- the old whole-chain switch
	-- Lumi's mode, its pane widths and the window's height went 14 Dec 2026: Map mode is the one layout
	db.widths, db.height, db.mode = nil, nil, nil
	-- the pick's area, the hover's glow and its skip went 14 Dec for one choice (mapAreas), as Other quests went before
	db.mapShows, db.mapOthers, db.mapHoverGlow, db.mapGlowSkip = nil, nil, nil, nil
	-- glides went 15 Dec 2026 (the user: every glide smooth; the open / back motion the window's one animation setting)
	db.glide = nil
	-- "Under the list" went 17 Dec 2026 (the user): a quest always opens in the list's place (UI/Frame/Swap.lua), so
	-- the choice and the list's share of the panel (the grip between the list and the page) are dropped
	db.mapSel, db.mapSplit = nil, nil
	-- Page style went 17 Dec 2026 (the settings review): its "Blizzard" only turned the drop cap and the ink rules off.
	-- The rules always draw now; a "Blizzard" page keeps its plain first letter (the drop cap off). The 11 other ideas
	-- that went the same day are dropped by validate's retired-idea pass.
	if db.mapPage == "bz" then
		db.ideas = type(db.ideas) == "table" and db.ideas or {}
		db.ideas.dropcap = false
	end
	db.mapPage = nil
	-- Rewards style (Blizzard's block, With chain) and Keep in view went 17 Dec 2026 (the user): our rewards, always
	-- pinned, are the only ones
	db.mapRewards, db.mapRwPin = nil, nil
	-- XP on quests ready to hand in (the list's XP) went 17 Dec 2026 (the user): the list never shows a quest's XP
	db.listXP = nil
	-- The list style choice (Clean, Blizzard's zone bars) went 21 Dec 2026 (the user): ours only
	db.mapList = nil
end

-- Every kept key held to its values; unset (nil) where the default is meant.
local function validate(db)
	if type(db.ideas) ~= "table" then
		db.ideas = {}
	end
	local known = {}
	for _, idea in ipairs(ns.IDEAS) do
		known[idea.key] = true
		if type(db.ideas[idea.key]) ~= "boolean" then
			db.ideas[idea.key] = true
		end
	end
	for key in pairs(db.ideas) do
		if not known[key] then
			db.ideas[key] = nil -- a retired idea
		end
	end
	db.point = ns.Logic.ValidPoint(db.point) -- an odd one made SetPoint throw at login
	db.chainLine = db.chainLine == "where" and "where" or "todo"
	db.chainRows = ns.CHAIN_ROWS[db.chainRows] and db.chainRows or "mine"
	db.chainXP = db.chainXP ~= false
	db.chainTab = ns.CHAIN_TABS[db.chainTab] and db.chainTab or "over"
	-- Map mode (Core/Layout/MapMode.lua): the quest log's side and the chain's place; unset = the defaults (the log on
	-- the right, the chain by the list).
	db.mapSide = db.mapSide == "left" and "left" or nil
	db.mapChain = (db.mapChain == "far" or db.mapChain == "tab") and db.mapChain or nil
	-- Map mode's marks (MM4): what draws the quest areas on the docked map (unset: Questie's glow with Questie, else the
	-- game's), and the list's hover (unset: on).
	db.mapAreas = MAP_AREAS[db.mapAreas] and db.mapAreas or nil
	db.mapHover = db.mapHover == "off" and "off" or nil
	-- On unless false (the settings window, 15 Dec 2026; dimming, 17 Dec): the XP bar, two sounds, the section links,
	-- other quests dimmed. Scale and spacing in range.
	for _, key in ipairs({ "xpShow", "soundWindow", "soundFocus", "showSections", "dimOthers" }) do
		if db[key] ~= false then
			db[key] = nil
		end
	end
	-- The reputation medallion: off unless true (the user, 17 Dec 2026: off by default; before, unset = shown and only
	-- false was kept, so every save but an "on" set in the last session reads off)
	db.repMedal = db.repMedal == true or nil
	-- Auto-open chains (off unless true) and the first-time help tip seen (account-wide; the user, 17 Dec 2026)
	db.autoChain = db.autoChain == true or nil
	db.tipRightBack = db.tipRightBack == true or nil
	for key, n in pairs(ns.NUMS) do
		local v = ns.SnapNumber(key, db[key])
		db[key] = (v and v ~= n.default) and v or nil
	end
end

-- The character's own: the zones shut, the selected quest, the chain pane's wish.
local function loadChar()
	local cdb = rawget(_G, "CleanQuestLogCharDB")
	if type(cdb) ~= "table" then
		cdb = {}
	end
	if type(cdb.closed) ~= "table" then
		cdb.closed = {}
	end
	if type(cdb.selected) ~= "number" then
		cdb.selected = nil
	end
	cdb.drawerWant = cdb.drawerWant and true or false
	-- a /reload while the game opened the docked map left its CVars held (UI/Frame/MapDock.lua): the values from before
	local held = cdb.heldCVars
	if type(held) == "table" and SetCVar then
		for k in pairs(ns.MapDock.HELD) do
			if type(held[k]) == "string" then
				SetCVar(k, held[k])
			end
		end
	end
	cdb.heldCVars = nil
	ns.ValidateMapChoiceChar(cdb)
	CleanQuestLogCharDB = cdb
	ns.cdb = cdb
end

function ns.LoadSettings()
	local db = rawget(_G, "CleanQuestLogDB")
	if type(db) ~= "table" then
		db = {}
	end
	migrate(db)
	validate(db)
	ns.ValidateMapChoice(db) -- Settings/MapChoice.lua; reads the schema saved before this one
	db.schema = ns.SCHEMA
	CleanQuestLogDB = db
	ns.db = db
	ns.Layout.SetRowGap(ns.ListGap())
	ns.LoadLook(db) -- Settings/Looks.lua
	loadChar()
end

----------------------------------------
-- Setters: one per field another area saves (cdb.closed is UI/List's, which changes the table it is given)
----------------------------------------
-- The window's position after a drag (UI/Frame/Window.lua).
function ns.SavePoint(point, rel, x, y)
	ns.db.point = { point, rel, x, y }
end

-- The map's CVars held while the game opens it, with their values from before (UI/Frame/MapDock.lua); nil once put
-- back.
function ns.SaveHeldCVars(values)
	ns.cdb.heldCVars = values
end

-- The selected quest (UI/List/Selection.lua).
function ns.SaveSelected(id)
	ns.cdb.selected = id
end

-- The drawer wish (UI/Drawer/Pane/DrawerSlide.lua).
function ns.SaveDrawerWant(on)
	ns.cdb.drawerWant = on
end

function ns.SaveChecks(record)
	local checks = type(ns.db.checks) == "table" and ns.db.checks or {}
	checks[#checks + 1] = record
	while #checks > 5 do
		table.remove(checks, 1)
	end
	ns.db.checks = checks
end


----------------------------------------
-- The settings' picks: one getter and setter per saved field, from PICKS
----------------------------------------
-- Which chain rows have the step line: "mine" (yours and the picked one; the default), "open" (not completed) or "all".
ns.CHAIN_ROWS = { mine = true, open = true, all = true }
-- The chain's beads: "flat" (plain, a tick when done; the default) or "num" (numbered).
ns.CHAIN_BEADS = { num = true, flat = true }
-- Map mode's quest log: "right" (the map on the left, Blizzard's; the default) or "left" (mirrored).
ns.MAP_SIDES = { right = true, left = true }
-- Map mode's quest chain (UI/Frame/MapChain.lua): "near" (a drawer over the map by the list; the default), "far" (the
-- same from the map's far edge) or "tab" (Quest | Chain tabs on the page).
ns.MAP_CHAINS = { near = true, far = true, tab = true }
-- The chain panel's tab: "over" (Overview, the default), "route", "rw" (Rewards) or "gain" (XP & rep).
ns.CHAIN_TABS = { over = true, route = true, rw = true, gain = true }

-- db field -> { choices (a set) + default, or bool = the default; redraw = the ns.Render* to call while the window
-- shows (always: even when it doesn't) }.
local PICKS = {
	-- The chain step's line: "todo" (the objective cut short; the default) or "where" (zone and hand-in).
	chainLine = { choices = { todo = true, where = true }, default = "todo", redraw = "RenderDrawer" },
	chainRows = { choices = ns.CHAIN_ROWS, default = "mine", redraw = "RenderDrawer" },
	chainBeads = { choices = ns.CHAIN_BEADS, default = "flat", redraw = "RenderDrawer" },
	-- Each chain step's XP on its row: on by default; off, the title takes the room.
	chainXP = { bool = true, redraw = "RenderDrawer" },
	chainTab = { choices = ns.CHAIN_TABS, default = "over", redraw = "RenderTray", always = true },
	-- Map mode (UI/Frame/Mode.lua): the window re-lays itself out at once, shown or not.
	mapSide = { choices = ns.MAP_SIDES, default = "right", redraw = "ApplyMode", always = true },
	mapChain = { choices = ns.MAP_CHAINS, default = "near", redraw = "ApplyMode", always = true },
	-- How Swap's page opens and goes back (UI/Frame/SwapMotion.lua; the user's picks, 15 Dec 2026): "instant" (as
	-- before), "fade" (a crossfade) or "slide" (slide and fade; the default); a change snaps any motion under way.
	swapMotion = { choices = { instant = true, fade = true, slide = true }, default = "slide",
		redraw = "StopSwapMotion", always = true },
	-- The book's sound as the page opens and goes back with that motion (on by default; the user, 15 Dec 2026).
	swapSound = { bool = true, redraw = "StopSwapMotion" },
	-- Map mode's marks (MM4, UI/Frame/MapMarks.lua): the quest areas (MAP_AREAS; ns.MapAreas says "bz" without
	-- Questie); hovering a list row "on" (the hovered quest shown too) or "off".
	mapAreas = { choices = MAP_AREAS, default = "questie", redraw = "RenderMarks" },
	mapHover = { choices = { on = true, off = true }, default = "on", redraw = "RenderMarks" },
	-- The XP bar's dividers (the user, 14 Dec 2026: both offered): "posts" (the bronze D4 posts; the default) or "lines"
	-- (hairlines: a dark and a light screen pixel over the fill).
	xpDividers = { choices = { posts = true, lines = true }, default = "posts", redraw = "RenderXP" },
	-- The settings window's own (UI/Options/; the user, 15 Dec 2026): the XP bar shown (off: the footer cut away,
	-- Core/Layout/Settings.lua); the log's open / close sounds and the focus / track clicks' (App/Lifecycle.lua,
	-- UI/List/RowFocus.lua); the window's section links.
	xpShow = { bool = true, redraw = "ApplyMode", always = true },
	soundWindow = { bool = true },
	soundFocus = { bool = true },
	showSections = { bool = true },
	-- The rewards' reputation medallion (UI/Page/PageRewards.lua; the user, 15 Dec 2026): off by default (17 Dec 2026).
	repMedal = { bool = false, redraw = "RenderPage" },
	-- Auto-open chains (UI/Frame/MapChain.lua, the tick box UI/Frame/SwapBar.lua; the user, 17 Dec 2026): off by
	-- default; on, every quest opened shows its chain. ns.SetAutoChain draws.
	autoChain = { bool = false },
	-- Other quests dimmed (UI/Frame/MapDim.lua, 17 Dec 2026).
	dimOthers = { bool = true, redraw = "RenderMarks" },
	zoneFirst = { bool = false, redraw = "RenderList" },
	zoneHold = { bool = false, redraw = "RenderList" },
}

-- The settings window's sliders: min, max, step, default; redraw always. The window's scale in % (ns.ApplyScale) and
-- the quest spacing in units over the list's 18 (L.SetRowGap).
ns.NUMS = {
	scale = { min = 80, max = 120, step = 5, default = 100, redraw = "ApplyScale" },
	listGap = { min = 0, max = 6, step = 1, default = 0, redraw = "ApplyListGap" },
}

-- A slider's value on its steps and in its range (nil: not a number). Loading and the setters share it.
function ns.SnapNumber(field, v)
	local n = ns.NUMS[field]
	v = tonumber(v)
	if not (n and v) or v ~= v then
		return nil
	end
	return math.max(n.min, math.min(n.max, math.floor((v - n.min) / n.step + 0.5) * n.step + n.min))
end

-- The saved value, or the default when unset or not one of the choices (a bool only counts when it isn't the default).
local function getter(field)
	local p = PICKS[field]
	return function()
		local v = ns.db and ns.db[field]
		if p.choices then
			return p.choices[v] and v or p.default
		end
		if v == not p.bool then
			return v
		end
		return p.bool
	end
end

-- Saves a choice (else the default) or a bool (truthy), then redraws; nothing before the settings load.
local function setter(field)
	local p = PICKS[field]
	return function(v)
		if not ns.db then
			return
		end
		if p.choices then
			ns.db[field] = p.choices[v] and v or p.default
		else
			ns.db[field] = v and true or false
		end
		if p.redraw and (p.always or (ns.frame and ns.frame:IsShown())) then
			ns[p.redraw]()
		end
	end
end

-- A slider's number: the saved value, else the default.
local function number(field)
	local n = ns.NUMS[field]
	return function()
		local v = ns.db and ns.db[field]
		return type(v) == "number" and v or n.default
	end
end

-- Saves a number snapped to its step and held in range (the default unsaved), then redraws.
local function setNumber(field)
	local n, get = ns.NUMS[field], number(field)
	return function(v)
		v = ns.db and ns.SnapNumber(field, v)
		if not v or v == get() then -- a drag within one step: nothing to save or redraw
			return
		end
		ns.db[field] = v ~= n.default and v or nil
		ns[n.redraw]()
	end
end

ns.Scale = number("scale")
ns.SetScale = setNumber("scale")
ns.ListGap = number("listGap")
ns.SetListGap = setNumber("listGap")
ns.ZoneFirst = getter("zoneFirst")
ns.SetZoneFirst = setter("zoneFirst")
ns.ZoneHold = getter("zoneHold")
ns.SetZoneHold = setter("zoneHold")

ns.ChainLine = getter("chainLine")
ns.SetChainLine = setter("chainLine")
ns.ChainRows = getter("chainRows")
ns.SetChainRows = setter("chainRows")
ns.ChainBeads = getter("chainBeads")
ns.SetChainBeads = setter("chainBeads")
ns.ChainXP = getter("chainXP")
ns.SetChainXP = setter("chainXP")
ns.ChainTab = getter("chainTab")
ns.SetChainTab = setter("chainTab")
ns.MapSide = getter("mapSide")
ns.SetMapSide = setter("mapSide")
ns.MapChain = getter("mapChain")
ns.SetMapChain = setter("mapChain")
ns.SwapMotion = getter("swapMotion")
ns.SetSwapMotion = setter("swapMotion")
ns.SwapSound = getter("swapSound")
ns.SetSwapSound = setter("swapSound")
-- The quest areas: the saved choice, but always the game's ("bz") without Questie (the saved one kept for its return).
local mapAreas = getter("mapAreas")
function ns.MapAreas()
	if not ns.Questie.Loaded() then
		return "bz"
	end
	return mapAreas()
end
ns.SetMapAreas = setter("mapAreas")
ns.MapHover = getter("mapHover")
ns.SetMapHover = setter("mapHover")
ns.XPDividers = getter("xpDividers")
ns.SetXPDividers = setter("xpDividers")
ns.XPShow = getter("xpShow")
ns.SetXPShow = setter("xpShow")
ns.SoundWindow = getter("soundWindow")
ns.SetSoundWindow = setter("soundWindow")
ns.SoundFocus = getter("soundFocus")
ns.SetSoundFocus = setter("soundFocus")
ns.ShowSections = getter("showSections")
ns.SetShowSections = setter("showSections")
ns.RepMedal = getter("repMedal")
ns.SetRepMedal = setter("repMedal")
ns.DimOthers = getter("dimOthers")
ns.SetDimOthers = setter("dimOthers")
ns.AutoChain = getter("autoChain")
local setAutoChain = setter("autoChain")
-- Saves the switch, then the chain opens for the quest shown (on) and the tick box and Options agree.
function ns.SetAutoChain(on)
	setAutoChain(on)
	ns.AutoChainChanged()
end

-- The first-time help tip at Back's right-click hint (UI/Frame/SwapBar.lua): seen once, never again (account-wide).
function ns.TipRightBackSeen()
	return ns.db ~= nil and ns.db.tipRightBack == true
end

function ns.SaveTipRightBack()
	ns.db.tipRightBack = true
end

----------------------------------------
-- Reset to defaults (the settings window's foot): every pick, slider and idea back to its default, then one redraw.
-- The window's place, the selection and the closed zones are kept.
----------------------------------------
function ns.ResetSettings()
	local db = ns.db
	if not db then
		return
	end
	for field in pairs(PICKS) do
		db[field] = nil
	end
	for field in pairs(ns.NUMS) do
		db[field] = nil
	end
	for _, idea in ipairs(ns.IDEAS) do
		db.ideas[idea.key] = true
	end
	ns.ResetLook()
	ns.ApplyAllSettings()
end
