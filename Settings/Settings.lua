-- Clean Quest Log: saved settings and their schema. This folder alone writes ns.db / ns.cdb; the others save by its setters.
-- How a pick is read, tried and kept: Picks.lua.
local _, ns = ...

-- 2: the map-icons question (17 Dec 2026); a save at 1 is a player from before it. 3: the settings redone (round 66, 23 Dec
-- 2026, docs/decisions/settings.md): what an older save picked is carried over once (simplify).
ns.SCHEMA = 3

-- What shows the open quest's areas on the docked map (UI/Frame/MapMarks.lua): "questie" (our glow on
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
	db.chainBeads = nil -- Quest chain > Markers: the steps' line has no beads now (round 49, 23 Dec 2026)
	-- Lumi's mode, its pane widths and the window's height went 14 Dec 2026: Map mode is the one layout
	db.widths, db.height, db.mode = nil, nil, nil
	-- the pick's area, the hover's glow and its skip went 14 Dec for one choice (mapAreas), as Other quests went before
	db.mapShows, db.mapOthers, db.mapHoverGlow, db.mapGlowSkip = nil, nil, nil, nil
	-- glides went 15 Dec 2026 (the user: every glide smooth; the open / back motion the window's one animation setting)
	db.glide = nil
	-- "Under the list" went 17 Dec 2026 (the user): a quest always opens in the list's place (UI/Frame/Swap.lua), so
	-- the choice and the list's share of the panel (the grip between the list and the page) are dropped
	db.mapSel, db.mapSplit = nil, nil
	-- Page style went 17 Dec 2026 (the settings review)
	db.mapPage = nil
	-- Rewards style (Blizzard's block, With chain) and Keep in view went 17 Dec 2026 (the user): our rewards, always
	-- pinned, are the only ones
	db.mapRewards, db.mapRwPin = nil, nil
	-- XP on quests ready to hand in (the list's XP) went 17 Dec 2026 (the user): the list never shows a quest's XP
	db.listXP = nil
	-- The chain panel's old tabs (Overview, Route, Rewards, XP & rep) went 22 Dec 2026 (round 44 part 2: Steps, Rewards)
	db.chainTab = nil
	-- The list style choice (Clean, Blizzard's zone bars) went 21 Dec 2026 (the user): ours only
	db.mapList = nil
	-- The first panel textures went 23 Dec 2026 for Settings/Textures.lua's
	db.panelArt, db.panelArtLevel, db.panelArtBlur, db.rewardArt = nil, nil, nil, nil
	-- The list's footer went 24 Dec 2026 (the user): no art under the quests
	db.footList, db.footListStrong = nil, nil
	-- The maps behind the quests at 0% were none; they have switches now (round 74, 24 Dec 2026)
	if db.texOpenStrong == 0 then
		db.texOpenStrong, db.openMaps, db.openPics = nil, false, false
	end
	-- Mark the quest you point at went 23 Dec 2026 (the user): pointing at the list lights nothing on the map
	db.mapHover = nil
	-- The settings redone (round 66): what is the same for everyone now. The first six go with what they were part of, read
	-- by `simplify` first.
	for _, key in ipairs({ "swapSound", "texOpen", "lookMix", "ideas", "chainXP", "showSections", "xpDividers", "texChain",
		"texChainStrong", "texChainDark", "texPlate", "texPlateStrong", "texPlateDark", "texTitle", "texTitleStrong",
		"texTitleDark", "texPath", "texPathStrong", "texPathDark", "texListStrong", "footListFinish", "footListShade",
		"footListWebFinish", "footListWebShade", "footChain", "footChainStrong", "footChainFinish", "footChainShade",
		"footChainWebFinish", "footChainWebShade" }) do
		db[key] = nil
	end
end

-- A save from before the settings were redone (round 66), once: what it picked, said the new way.
local function simplify(db)
	-- one darkness became two: the list's own starts light again, the opened zones' stays as it was
	db.texListDark = nil
	if db.texOpen == "plain" then
		db.texOpenStrong = 0 -- "Plain" is no map (migrate, after this)
	end
	if db.swapSound == false then
		db.soundFocus = false -- one switch for clicks and page turns: off when either was
	end
	if ns.MAP_CHOICES[db.mapChoice] then
		db.mapAreas = db.mapChoice -- one choice for the icons and the areas
	end
	ns.SimplifyLook(db) -- Settings/Looks.lua: "My mix"
end

-- Every kept key held to its values; unset (nil) where the default is meant.
local function validate(db)
	db.point = ns.Logic.ValidPoint(db.point) -- an odd one made SetPoint throw at login
	ns.ValidSettings(db) -- Picks.lua
	-- The first-time help tip seen (account-wide; the user, 17 Dec 2026)
	db.tipRightBack = db.tipRightBack == true or nil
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
		db = { schema = ns.SCHEMA }
	end
	if type(db.schema) ~= "number" or db.schema < 3 then
		simplify(db)
	end
	migrate(db)
	validate(db)
	ns.ValidateMapChoice(db) -- Settings/MapChoice.lua; reads the schema saved before this one
	db.schema = ns.SCHEMA
	CleanQuestLogDB = db
	ns.db = db
	ns.Layout.SetListSize(ns.ListSize()) -- Settings/ListSize.lua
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
-- Map mode's quest log: "right" (the map on the left, Blizzard's; the default) or "left" (mirrored).
ns.MAP_SIDES = { right = true, left = true }
-- Map mode's quest chain (UI/Frame/MapChain.lua): "near" (a drawer over the map by the list; the default), "far" (the
-- same from the map's far edge) or "tab" (Quest | Chain tabs on the page).
ns.MAP_CHAINS = { near = true, far = true, tab = true }

ns.AddSettings({
	-- The chain step's line: "todo" (the objective cut short; the default) or "where" (zone and hand-in).
	chainLine = { choices = { todo = true, where = true }, default = "todo", redraw = "RenderDrawer" },
	chainRows = { choices = ns.CHAIN_ROWS, default = "mine", redraw = "RenderDrawer" },
	-- Map mode (UI/Frame/Mode.lua): laid out at once, shown or not.
	mapSide = { choices = ns.MAP_SIDES, default = "right", redraw = "ApplyMode", always = true },
	mapChain = { choices = ns.MAP_CHAINS, default = "near", redraw = "ApplyMode", always = true },
	-- How Swap's page opens and goes back (UI/Frame/SwapMotion.lua; the user, 15 and 24 Dec 2026): "instant", "fade" (a
	-- crossfade) or "slide" (One glide; the default); a change snaps any motion under way.
	swapMotion = { choices = { instant = true, fade = true, slide = true }, default = "slide",
		redraw = "StopSwapMotion", always = true },
	-- Map mode's marks (MM4, UI/Frame/MapMarks.lua): the quest areas (MAP_AREAS; ns.MapAreas says "bz" without
	-- Questie); picked with the map's icons (App/MapChoice.lua; round 66).
	mapAreas = { choices = MAP_AREAS, default = "questie", redraw = "RenderMarks" },
	-- The settings window's own (the user, 15 Dec 2026): the XP bar shown (off: the footer cut away, L.CutFooter); the
	-- log's open / close sounds; the clicks' (focus, track) and the page turn's (one switch since round 66).
	xpShow = { bool = true, redraw = "ApplyMode", always = true },
	soundWindow = { bool = true },
	soundFocus = { bool = true, redraw = "StopSwapMotion" },
	-- The rewards' reputation medallion (UI/Page/PageRewards.lua; the user, 15 Dec 2026): off by default (17 Dec 2026).
	repMedal = { bool = false, redraw = "RenderPage" },
	-- Auto-open chains (UI/Frame/MapChain.lua, SwapBar.lua; the user, 17 Dec 2026): every quest opened shows its chain; on
	-- by default since 23 Dec.
	autoChain = { bool = true, redraw = "AutoChainChanged", always = true },
	-- Other quests dimmed (UI/Frame/MapDim.lua, 17 Dec 2026).
	dimOthers = { bool = true, redraw = "RenderMarks" },
	-- Your zone first, and held at the top as the list scrolls under it (UI/List/ListHere.lua): "Pinned to the top".
	zoneFirst = { bool = false, redraw = "RenderList" },
	zoneHold = { bool = true, redraw = "RenderList" },
	-- Your zone's name in the highlight's colour, in the list and the chain (Edit mode, round 68, 24 Dec 2026).
	zoneHigh = { bool = true, redraw = "Repaint" },
}, {
	-- The window's scale in %.
	scale = { min = 80, max = 120, step = 5, default = 100, redraw = "ApplyScale" },
})

-- ns.X() reads the field, ns.SetX(v) saves it.
ns.Scale = ns.Getter("scale")
ns.SetScale = ns.Setter("scale")
ns.ZoneFirst = ns.Getter("zoneFirst")
ns.SetZoneFirst = ns.Setter("zoneFirst")
ns.ZoneHold = ns.Getter("zoneHold")
ns.SetZoneHold = ns.Setter("zoneHold")
ns.ZoneHigh = ns.Getter("zoneHigh")
ns.ChainLine = ns.Getter("chainLine")
ns.SetChainLine = ns.Setter("chainLine")
ns.ChainRows = ns.Getter("chainRows")
ns.SetChainRows = ns.Setter("chainRows")
ns.MapSide = ns.Getter("mapSide")
ns.SetMapSide = ns.Setter("mapSide")
ns.MapChain = ns.Getter("mapChain")
ns.SetMapChain = ns.Setter("mapChain")
ns.SwapMotion = ns.Getter("swapMotion")
ns.SetSwapMotion = ns.Setter("swapMotion")
ns.XPShow = ns.Getter("xpShow")
ns.SetXPShow = ns.Setter("xpShow")
ns.SoundWindow = ns.Getter("soundWindow")
ns.SetSoundWindow = ns.Setter("soundWindow")
ns.SoundFocus = ns.Getter("soundFocus")
ns.SetSoundFocus = ns.Setter("soundFocus")
ns.RepMedal = ns.Getter("repMedal")
ns.SetRepMedal = ns.Setter("repMedal")
ns.DimOthers = ns.Getter("dimOthers")
ns.SetDimOthers = ns.Setter("dimOthers")
ns.AutoChain = ns.Getter("autoChain")
ns.SetAutoChain = ns.Setter("autoChain")
ns.MapAreas = ns.Getter("mapAreas")
ns.SetMapAreas = ns.Setter("mapAreas")

-- The quest areas: the saved choice, but the game's ("bz") without Questie.
local mapAreas = ns.MapAreas
function ns.MapAreas()
	return ns.Questie.Loaded() and mapAreas() or "bz"
end

-- The first-time help tip at Back's right-click hint (UI/Frame/SwapBar.lua): seen once, never again (account-wide).
function ns.TipRightBackSeen()
	return ns.db ~= nil and ns.db.tipRightBack == true
end

function ns.SaveTipRightBack()
	ns.db.tipRightBack = true
end
