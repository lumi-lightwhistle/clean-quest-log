-- Clean Quest Log: what is saved, its schema and its loading. This folder alone writes ns.db / ns.cdb; the others save by its setters.
-- The settings: Rows.lua; how one is read, tried and kept: Picks.lua.
local _, ns = ...

-- 2: the map-icons question (17 Dec 2026); a save at 1 is a player from before it. 3: the settings redone (round 66, 23 Dec
-- 2026, docs/decisions/settings.md): what an older save picked is carried over once (simplify). 4: ten pages, one
-- choice of quest colours, no Edit mode (round 82, 25 Dec 2026), as well (gather).
ns.SCHEMA = 4

----------------------------------------
-- Loading (at ADDON_LOADED, Core/Core.lua)
----------------------------------------
-- What is saved beside the settings (Rows.lua).
local KEPT = {}
for _, key in ipairs({ "schema", "point", "tipRightBack", "tipMapTray", "mapChoice", "mapChoiceN", "mapAsked", "listHidden", "look", "lookTweaks", "questNames",
	"questOwn",
	"checks", "questItems", "questLinks", "questGives" }) do
	KEPT[key] = true
end

-- What an older save says that no code reads any more, said the new way or dropped: a setting that goes needs nothing here.
local function migrate(db)
	for key in pairs(db) do
		if not (KEPT[key] or ns.SETTINGS[key]) then
			db[key] = nil
		end
	end
end

-- A save from before the settings were redone (round 66), once: what it picked, said the new way.
local function simplify(db)
	-- one darkness became two: the list's own starts light again, the opened zones' stays as it was
	db.texListDark = nil
	if db.texOpen == "plain" then
		db.texOpenStrong = 0 -- "Plain" is no map (gather, after this)
	end
	if db.swapSound == false then
		db.soundFocus = false -- one switch for clicks and page turns: off when either was
	end
	ns.SimplifyLook(db) -- Settings/Looks.lua: "My mix"
end

-- A save from before round 82, once: strengths out of 100, the pictures behind the quests one each (0: off), one brightness for all of the
-- list's pictures, the quests' colours no theme's own.
local function gather(db)
	local function number(key, default)
		return tonumber(db[key]) or default
	end
	local strong = number("texOpenStrong", 100) / 2
	db.openMapStrong, db.openPicStrong = db.openMaps == false and 0 or strong, db.openPics == false and 0 or strong
	db.listLight = 100 - number("texListDark", 65)
	db.chooseStrong = number("chooseStrong", 120) / 3
	ns.GatherLook(db) -- Settings/Looks.lua
end

-- The game's version and build: "1.16.1 65000".
function ns.GameBuild()
	local version, build = GetBuildInfo()
	return tostring(version) .. " " .. tostring(build)
end

-- Every kept key held to its values; unset (nil) where the default is meant.
local function validate(db)
	db.point = ns.Logic.ValidPoint(db.point) -- an odd one made SetPoint throw at login
	ns.ValidSettings(db) -- Picks.lua
	-- The first-time help tip seen (account-wide; the user, 17 Dec 2026)
	db.tipRightBack = db.tipRightBack == true or nil
	db.tipMapTray = db.tipMapTray == true or nil -- (29 Dec 2026)
	for _, key in ipairs({ "questItems", "questLinks" }) do
		local kept = db[key]
		if type(kept) ~= "table" or type(kept.made) ~= "string" or type(kept.text) ~= "string" then
			db[key] = nil
		end
	end
	local gives = db.questGives
	if type(gives) ~= "table" or type(gives.lists) ~= "table" or gives.made ~= ns.GameBuild() then
		db.questGives = nil -- another version of the game: quests may give other things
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
	cdb.noQuestie = cdb.noQuestie == true or nil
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
	if type(db.schema) ~= "number" or db.schema < 4 then
		gather(db)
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

-- Whether this character plays without Questie, and has been told what that leaves out (App/Lifecycle.lua); nil: with it.
function ns.SaveNoQuestie(on)
	ns.cdb.noQuestie = on or nil
end

-- An index of Questie's data as text (key: "questItems", the items each quest gives; "questLinks", what comes after and before it), and
-- the build of QuestieDB it was made from (Data/QuestieIndex.lua); made nil: not known, nothing kept.
function ns.SaveQuestIndex(key, made, text)
	ns.db[key] = made and { made = made, text = text } or nil
end

-- What the game said quest `id` gives, as text (Data/QuestGives.lua): db.questGives = { made (the game's build), lists }.
function ns.KeptGives(id)
	local gives = ns.db and ns.db.questGives
	local text = gives and gives.lists[id]
	return type(text) == "string" and text or nil
end
function ns.KeepGives(id, text)
	if ns.db then
		local gives = ns.db.questGives or { made = ns.GameBuild(), lists = {} }
		gives.lists[id], ns.db.questGives = text, gives
	end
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

-- The one at the button that holds other add-ons' map buttons (UI/Map/MapTray.lua), the same.
function ns.TipMapTraySeen()
	return ns.db ~= nil and ns.db.tipMapTray == true
end

function ns.SaveTipMapTray()
	ns.db.tipMapTray = true
end
