-- Clean Quest Log: what is saved, its schema and its loading. This folder alone writes ns.db / ns.cdb; the others save by its setters.
-- The settings: Rows.lua; how one is read, tried and kept: Picks.lua.
local _, ns = ...

-- 2: the map-icons question (17 Dec 2026); a save at 1 is a player from before it. 3: the settings redone (round 66, 23 Dec
-- 2026, docs/decisions/settings.md): what an older save picked is carried over once (simplify).
ns.SCHEMA = 3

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
	-- "At the top" beside "Pinned to the top" went 24 Dec 2026 (the user): your zone, first, is always pinned
	db.zoneHold = nil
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
	ns.SimplifyLook(db) -- Settings/Looks.lua: "My mix"
end

-- Every kept key held to its values; unset (nil) where the default is meant.
local function validate(db)
	db.point = ns.Logic.ValidPoint(db.point) -- an odd one made SetPoint throw at login
	ns.ValidSettings(db) -- Picks.lua
	-- The first-time help tip seen (account-wide; the user, 17 Dec 2026)
	db.tipRightBack = db.tipRightBack == true or nil
	for _, key in ipairs({ "questItems", "questLinks" }) do
		local kept = db[key]
		if type(kept) ~= "table" or type(kept.made) ~= "string" or type(kept.text) ~= "string" then
			db[key] = nil
		end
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
	-- a /reload while the game opened the docked map left its CVars held (UI/Map/MapDock.lua): the values from before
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
-- Setters: one for each thing another area saves that is no setting (cdb.closed is UI/List's, which changes the table it is given)
----------------------------------------
-- The window's position after a drag (UI/Frame/Window.lua).
function ns.SavePoint(point, rel, x, y)
	ns.db.point = { point, rel, x, y }
end

-- The map's CVars held while the game opens it, with their values from before (UI/Map/MapDock.lua); nil once put
-- back.
function ns.SaveHeldCVars(values)
	ns.cdb.heldCVars = values
end

-- The selected quest (UI/List/Selection.lua).
function ns.SaveSelected(id)
	ns.cdb.selected = id
end

-- The drawer wish (UI/Drawer/Pane/ChainState.lua).
function ns.SaveDrawerWant(on)
	ns.cdb.drawerWant = on
end

-- An index of Questie's data as text (key: "questItems", the items each quest gives; "questLinks", what comes after and before it), and
-- the build of QuestieDB it was made from (Data/QuestieIndex.lua); made nil: not known, nothing kept.
function ns.SaveQuestIndex(key, made, text)
	ns.db[key] = made and { made = made, text = text } or nil
end

function ns.SaveChecks(record)
	if not ns.db then
		return -- the settings couldn't be read: the check is in chat
	end
	local checks = type(ns.db.checks) == "table" and ns.db.checks or {}
	checks[#checks + 1] = record
	while #checks > 5 do
		table.remove(checks, 1)
	end
	ns.db.checks = checks
end

-- The first-time help tip at Back's right-click hint (UI/Frame/SwapBar.lua): seen once, never again (account-wide).
function ns.TipRightBackSeen()
	return ns.db ~= nil and ns.db.tipRightBack == true
end

function ns.SaveTipRightBack()
	ns.db.tipRightBack = true
end
