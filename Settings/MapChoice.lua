-- Clean Quest Log: the saved map-icons choice (the first-open question, App/MapChoice.lua; the user, 17 Dec 2026,
-- docs/decisions/app.md "Map icons: the first-open question"). Settings/ owns the saved variables: Settings.lua's load
-- calls the two checks below, and the logic saves through the setters.
-- Account-wide (CleanQuestLogDB): `mapChoice` ("questie", "bz" or "both"; nil until a pick), `mapChoiceN` (a count
-- bumped by every pick, so each character applies the newest once) and `mapAsked` (true: never ask; set for players
-- whose settings were saved before the question, schema 1).
-- Per character (CleanQuestLogCharDB): `poiN` (the pick's count last applied to this character's Quest Objectives),
-- `poiSet` (the value written then, "0" or "1") and `poiOwn` (true once the player changed Quest Objectives
-- themselves: never written again, unless they pick here).
-- Also the quest list hidden by the map corner's arrow (UI/Frame/Mode.lua; round 40, the user's picks 21 Dec 2026):
-- `listHidden` (account-wide, true or unset), kept across a close, a reopen and a /reload as the window's place is; not
-- a pick, so Reset to defaults keeps it.
local _, ns = ...

----------------------------------------
-- Loading (from ns.LoadSettings, before db.schema is written)
----------------------------------------
function ns.ValidateMapChoice(db)
	if db.schema == 1 then
		db.mapAsked = true -- saved before the question: an existing player, never asked (the user's plan)
	end
	db.mapChoice = ns.SETTINGS.mapIcons.choices[db.mapChoice] and db.mapChoice or nil
	local n = db.mapChoiceN
	db.mapChoiceN = db.mapChoice and type(n) == "number" and n >= 1 and math.floor(n) or (db.mapChoice and 1 or nil)
	db.mapAsked = db.mapAsked == true or nil
	db.mapAreas = not db.mapChoice and db.mapAreas or nil -- the one choice speaks for both
	db.listHidden = db.listHidden == true or nil -- shown unless true
end

function ns.ValidateMapChoiceChar(cdb)
	if type(cdb.poiN) ~= "number" then
		cdb.poiN = nil
	end
	if cdb.poiSet ~= "0" and cdb.poiSet ~= "1" then
		cdb.poiSet = nil
	end
	cdb.poiOwn = cdb.poiOwn == true or nil
end

----------------------------------------
-- Getters and setters
----------------------------------------
-- The account's pick, or nil.
function ns.MapChoice()
	return ns.db and ns.db.mapChoice
end

-- The pick's count (0 before any).
function ns.MapChoiceN()
	return ns.db and ns.db.mapChoiceN or 0
end

-- True once the account has picked, or was saved before the question.
function ns.MapAsked()
	return ns.db ~= nil and (ns.db.mapChoice ~= nil or ns.db.mapAsked == true)
end

-- What shows the open quest's areas on the docked map (UI/Map/MapMarks.lua), as its icons were picked: "questie" (our glow on
-- Questie's spawn points; the default), "bz" (the game's own area, where it has one; always without Questie) or "both".
function ns.MapAreas()
	return ns.Questie.Loaded() and (ns.MapChoice() or ns.Setting("mapAreas")) or "bz"
end

-- A pick: the account's choice, its count bumped.
function ns.SaveMapChoice(choice)
	local db = ns.db
	db.mapChoice, db.mapAreas = choice, nil
	db.mapChoiceN = (db.mapChoiceN or 0) + 1
end

-- This character: the count applied and the value written (nil, nil: none); `own` true once the player set it.
function ns.SaveCharPOI(n, set, own)
	local cdb = ns.cdb
	cdb.poiN, cdb.poiSet, cdb.poiOwn = n, set, own or nil
end

-- The quest list as the player left it: hidden (true) or shown. As it shows: ns.ListHidden (UI/Frame/Mode.lua).
function ns.ListKeptHidden()
	return ns.db ~= nil and ns.db.listHidden == true
end

function ns.SaveListHidden(on)
	ns.db.listHidden = on and true or nil
end
