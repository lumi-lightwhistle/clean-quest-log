-- mapchoice: the map-icons question (App/MapChoice.lua, Settings/MapChoice.lua, UI/Map/MapAsk.lua, MapAskArt.lua,
-- Settings > Map; the user's plan, 17 Dec 2026, docs/decisions/app.md). Who is asked: the first
-- player with Questie, at the first open (two cards, Questie only recommended); Not now asks again at the next open;
-- not a player saved before the question (schema 1), not without Questie (asked once Questie is there). What a pick
-- does: the account's choice, CQL's areas, Questie's map icons (its shared switch), this character's Quest Objectives
-- (questPOI) written once, after combat and with the world map shut. Every other character applies the newest pick
-- once at login; one whose player changed Quest Objectives is never written again, unless they pick in Settings > Map (it
-- lights what this character's map really shows; round 66). The saved keys held to their kinds; the cards' pictures.

local writes, toggles, wmap

-- The game's CVars as a log of writes; questPOI starts at `poi`. A questPOI write made while the world map shows is
-- logged with "(map shown)": its quest providers would hear it.
local function cvars(poi)
	writes = {}
	SetCVar = function(k, v)
		local w = rawget(_G, "WorldMapFrame")
		local seen = k == "questPOI" and w and w:IsShown() and " (map shown)" or ""
		writes[#writes + 1] = k .. "=" .. tostring(v) .. seen
		WOW.cvars[k] = tostring(v)
	end
	WOW.cvars.questPOI = poi or "1"
end

-- The questPOI writes only (the docked map's open holds miniWorldMap and questLogOpen too).
local function poiWrites()
	local out = {}
	for _, w in ipairs(writes) do
		if w:find("^questPOI=") then
			out[#out + 1] = w
		end
	end
	return out
end

-- Questie with its profile (map icons `icons`) and QuestieQuest:ToggleNotes recorded.
local function questie(icons)
	local F = T.FakeQuestie()
	Questie.db = { profile = { enabled = true, enableMapIcons = icons ~= false } }
	toggles = {}
	local old = QuestieLoader.ImportModule
	QuestieLoader.ImportModule = function(self, name)
		if name == "QuestieQuest" then
			return { ToggleNotes = function(_, on)
				toggles[#toggles + 1] = on
			end }
		end
		return old(self, name)
	end
	return F
end

local function load(db, cdb, opts)
	opts = opts or {}
	T.MockLog()
	wmap = opts.map and T.FakeMap() or nil -- Map mode's docked map (before the CVar log: it has its own SetCVar)
	cvars(opts.poi)
	if not opts.noQuestie then
		questie(opts.icons)
	end
	return T.Load({ db = db, cdb = cdb or { selected = 6184 }, ask = true, noLogin = opts.noLogin })
end

local function open(ns)
	ns.Show()
	WOW.Advance(0.3)
	return ns.F.mapAsk
end

local function shut(ns)
	ns.Hide()
	WOW.Advance(0.1)
end

local function asking(ns)
	return ns.F.mapAsk ~= nil and ns.F.mapAsk:IsShown()
end

local function kinds(ask)
	local out = {}
	for _, c in ipairs(ask.cards) do
		if c:IsShown() then
			out[#out + 1] = c.kind
		end
	end
	return table.concat(out, ",")
end

local function cardOf(ask, kind)
	for _, c in ipairs(ask.cards) do
		if c:IsShown() and c.kind == kind then
			return c
		end
	end
	T.fail("no card " .. kind)
end

----------------------------------------
-- Who is asked
----------------------------------------
T.test("a first player with Questie: asked at the first open; two cards, Questie only recommended and picked", function()
	local ns = load(nil, nil, { icons = false })
	T.eq(ns.db.schema, ns.SCHEMA, "the new schema saved")
	T.eq(ns.db.mapAsked, nil, "a new save: not asked yet")
	local ask = open(ns)
	T.ok(asking(ns), "the question shows over the map")
	T.eq(kinds(ask), "questie,bz", "two cards: Questie only, then Blizzard only")
	T.ok(ask.cards[1].tag and ask.cards[1].tag.text:GetText() == "Recommended", "Questie only is recommended")
	T.eq(ask.sel, "questie", "and picked")
	T.eq(ask.use.label:GetText(), "Use Questie only")
	T.eq(ask.later.label:GetText(), "Not now")
	T.eq(ask:GetParent(), UIParent, "not the window's child (one never draws above the window's strata)")
	T.eq(ask:GetFrameStrata(), "HIGH", "a strata over the window's, so over the docked map and the chain drawer")
	T.eq(ns.frame:GetFrameStrata(), "MEDIUM")
	T.ok(cardOf(ask, "bz").warn:GetText():find("off: all characters"), "Blizzard only warns: every character")
	T.eq(#writes, 0, "nothing written before a pick")
	T.eq(Questie.db.profile.enableMapIcons, false, "Questie's switch untouched")
	T.eq(ns.MapChoice(), nil)
end)
-- the question a child of the window (never drawn over the docked map)
T.catches('ask = CreateFrame("Frame", nil, UIParent', 'ask = CreateFrame("Frame", nil, ns.frame')

T.test("Not now: nothing changes; asked again at the next open, not twice in one", function()
	local ns = load(nil, nil)
	local ask = open(ns)
	ask.later:Click()
	T.ok(not asking(ns), "gone")
	T.eq(ns.MapChoice(), nil, "no pick")
	T.eq(ns.db.mapAsked, nil, "still to ask")
	T.eq(#writes, 0)
	ns.MapIcons.OnShow() -- a second open hook while it shows: one question
	WOW.Advance(0.3)
	shut(ns)
	open(ns)
	T.ok(asking(ns), "asked again at the next open")
end)

T.test("a player saved before the question (schema 1): never asked, nothing changes", function()
	local ns = load({ schema = 1, mapAreas = "both" }, nil, { poi = "0" })
	T.eq(ns.db.mapAsked, true, "marked as asked")
	open(ns)
	T.ok(not asking(ns), "no question")
	T.eq(ns.MapAreas(), "both", "their areas kept")
	T.eq(#writes, 0, "Quest Objectives untouched")
	T.eq(ns.MapChoice(), nil, "no pick")
	T.eq(ns.MapIcons.Shown(), "questie", "Settings lights what the map shows")
end)
-- a player saved before the question is asked
T.catches("if db.schema == 1 then", "if false then")

T.test("no Questie: no question; Questie installed later: asked at the next open", function()
	local ns = load(nil, nil, { noQuestie = true })
	open(ns)
	T.ok(not asking(ns), "no question without Questie")
	T.eq(ns.db.mapAsked, nil, "and none recorded")
	shut(ns)
	questie()
	open(ns)
	T.ok(asking(ns), "Questie there: asked")
end)

T.test("the window shut with the question up: it goes too, and the next open asks afresh", function()
	local ns = load(nil, nil)
	open(ns)
	shut(ns)
	T.ok(not ns.F.mapAsk:IsShown(), "shut with the window")
	open(ns)
	T.ok(asking(ns), "asked again, laid out afresh")
	shut(ns)
	ns.Show()
	ns.ShowMapAsk()
	shut(ns)
	open(ns)
	T.eq(kinds(ns.F.mapAsk), "questie,bz", "a Choose again left open doesn't come back: the first question does")
end)

----------------------------------------
-- A pick
----------------------------------------
T.test("Questie only: CQL's areas, Questie's icons on, this character's Quest Objectives off; asked no more", function()
	local ns = load({ mapAreas = "bz" }, nil, { icons = false, poi = "1" })
	local ask = open(ns)
	ask.use:Click()
	T.ok(not asking(ns), "gone")
	T.eq(ns.MapChoice(), "questie")
	T.eq(ns.db.mapChoiceN, 1, "the first pick")
	T.eq(ns.MapAreas(), "questie", "CQL's areas")
	T.eq(Questie.db.profile.enableMapIcons, true, "Questie's map icons on")
	T.same(toggles, { true }, "through Questie's own ToggleNotes")
	T.same(writes, { "questPOI=0" }, "Quest Objectives off, once")
	T.eq(ns.cdb.poiN, 1)
	T.eq(ns.cdb.poiSet, "0")
	shut(ns)
	open(ns)
	T.ok(not asking(ns), "not asked again")
end)

T.test("Blizzard only: Questie's icons off (all characters), the game's areas, Quest Objectives on", function()
	local ns = load(nil, nil, { poi = "0" })
	local ask = open(ns)
	cardOf(ask, "bz"):Click()
	T.eq(ask.use.label:GetText(), "Use Blizzard only", "the button names the card")
	ask.use:Click()
	T.eq(ns.MapAreas(), "bz")
	T.eq(Questie.db.profile.enableMapIcons, false)
	T.same(toggles, { false })
	T.same(writes, { "questPOI=1" })
	-- the same pick again from Options writes nothing new (already so)
	ns.MapIcons.Pick("bz")
	T.same(toggles, { false }, "Questie's switch already off: left")
	T.same(writes, { "questPOI=1" }, "Quest Objectives already on: left")
	T.eq(ns.db.mapChoiceN, 2, "a second pick")
end)

T.test("the write waits for combat's end and the world map to shut; then once", function()
	local ns = load(nil, nil, { poi = "1" })
	local map = CreateFrame("Frame", "WorldMapFrame", UIParent)
	map:Show()
	WOW.lockdown = true
	ns.MapIcons.Pick("questie")
	T.eq(#writes, 0, "not in combat")
	T.eq(ns.MapIcons.Shown(), "questie", "Settings lights the pick while it waits")
	WOW.lockdown = false
	WOW.Advance(1)
	T.eq(#writes, 0, "not while the map shows (its pins would refresh tainted)")
	map:Hide()
	WOW.Advance(1)
	T.same(writes, { "questPOI=0" }, "written once both are clear")
	WOW.Advance(2)
	T.eq(#writes, 1, "and no more")
	rawset(_G, "WorldMapFrame", nil)
end)
-- Quest Objectives written while the world map shows (its pins refresh tainted)
T.catches('or (mapShown() and GetCVar("questPOI") ~= want) ', "")

----------------------------------------
-- A pick with the map docked: seen at once
----------------------------------------
local function openDocked(ns)
	ns.Show()
	wmap.deliver()
	wmap.deliver()
	WOW.Advance(0.3)
	T.ok(ns.MapDock.Docked() and wmap:IsShown(), "fixture: the map docked")
	return ns.F.mapAsk
end

-- The map's hides and shows, counted.
local function watchMap()
	local n = { hide = 0, show = 0 }
	wmap:HookScript("OnHide", function()
		n.hide = n.hide + 1
	end)
	wmap:HookScript("OnShow", function()
		n.show = n.show + 1
	end)
	return n
end

-- Settings > Map's three, and the one lit.
local function settingsMapRow(ns)
	return T.Setting(ns, "Show quest icons from")
end

local function lit(r)
	local on = {}
	for _, s in ipairs(r.segs) do
		on[#on + 1] = s.on and s.label:GetText() or nil
	end
	return table.concat(on, ",")
end

T.test("a pick with the map docked: put away, Quest Objectives written while it's shut, docked straight back",
	function()
		local ns = load(nil, nil, { map = true, icons = false, poi = "1" })
		local ask = openDocked(ns)
		T.ok(asking(ns), "fixture: the question")
		WOW.mapArt[1429] = { layer = { layerWidth = 1002, layerHeight = 668, minScale = 1, maxScale = 1 } }
		wmap.setMap(1429) -- the user went to another map
		WOW.playerMap = 1453 -- this client's OnShow sets the player's map after the requested one (harness.lua)
		local n = watchMap()
		local opens = #wmap.opens
		ask.use:Click()
		T.same(poiWrites(), { "questPOI=0" }, "written at once, with the map shut (its quest providers don't hear it)")
		T.eq(n.hide, 1, "put away once")
		T.ok(ns.frame:IsShown(), "the window stays open")
		T.eq(#wmap.opens, opens + 2, "opened again the game's way, then the map it showed")
		T.eq(wmap.opens[#wmap.opens].ui, 1429)
		wmap.deliver()
		wmap.deliver()
		T.eq(n.show, 1, "shown again once: one refresh")
		T.ok(ns.MapDock.Docked() and wmap:IsShown(), "docked again")
		T.eq(wmap:GetMapID(), 1429, "showing the map it showed")
		T.eq(ns.cdb.poiSet, "0")
		T.eq(ns.MapIcons.Shown(), "questie")
		T.eq(Questie.db.profile.enableMapIcons, true, "Questie's icons on")
		WOW.Advance(2)
		T.eq(#poiWrites(), 1, "and no more")
	end)
-- a pick with the map docked waits for the window to shut (Blizzard's icons stay)
T.catches("\tif explicit then\n\t\tnow()\n\tend\n", "")
-- the docked map's pick written before the map is put away (its providers hear it)
T.catches("local view = { ui = w:GetMapID() }\n", "local view = { ui = w:GetMapID() }\n\tfn()\n")
-- the map docked back at the player's map, not the one it showed
T.catches("D.Open(view) -- shut", "D.Open({}) -- shut")

T.test("a pick that leaves Quest Objectives as they are: the docked map stays put (no flicker), applied here", function()
	local ns = load({ mapChoice = "bz", mapChoiceN = 1 }, { selected = 6184, poiN = 1, poiSet = "1" },
		{ map = true, icons = false, poi = "1" })
	openDocked(ns)
	local n = watchMap()
	local opens = #wmap.opens
	T.Choice(settingsMapRow(ns), "Both"):Click()
	T.eq(n.hide, 0, "not put away")
	T.eq(#wmap.opens, opens, "nor opened again")
	T.same(poiWrites(), {}, "nothing written")
	T.eq(ns.cdb.poiN, 2, "the pick counted as applied on this character")
	T.eq(Questie.db.profile.enableMapIcons, true, "Questie's icons on")
	T.ok(ns.MapDock.Docked(), "still docked")
end)
-- a pick that changes no Quest Objectives waits for the map to shut
T.catches('(mapShown() and GetCVar("questPOI") ~= want', "mapShown(")

T.test("a pick in combat with the map docked: not put away; written once combat is over and the map shut", function()
	local ns = load(nil, nil, { map = true, poi = "1" })
	local ask = openDocked(ns)
	local n = watchMap()
	WOW.lockdown = true
	ask.use:Click()
	T.eq(n.hide, 0, "the map stays docked in combat")
	T.same(poiWrites(), {}, "not written in combat")
	WOW.lockdown = false
	WOW.Advance(1)
	T.same(poiWrites(), {}, "nor once combat ends with it still docked (the wait, as before)")
	T.ok(ns.MapDock.Docked())
	shut(ns)
	WOW.Advance(1)
	T.same(poiWrites(), { "questPOI=0" }, "the window shut: written")
end)

T.test("Settings > Map: the pick is on the docked map at once, the settings window stays over it", function()
	local ns = load({ mapChoice = "questie", mapChoiceN = 1 }, { selected = 6184, poiN = 1, poiSet = "0" }, { map = true, poi = "0" })
	openDocked(ns)
	local r = settingsMapRow(ns)
	T.eq(lit(r), "Questie")
	WOW.RunScript(T.Choice(r, "The game"), "OnEnter")
	WOW.Advance(0.1)
	T.eq(#poiWrites(), 0, "pointing at it changes nothing: only a click")
	T.Choice(r, "The game"):Click()
	T.same(poiWrites(), { "questPOI=1" }, "written at once, the map shut")
	T.same(toggles, { false }, "Questie's own switch")
	T.eq(ns.MapAreas(), "bz", "the areas go with the icons")
	wmap.deliver()
	T.ok(ns.MapDock.Docked() and wmap:IsShown(), "docked again")
	T.ok(ns.F.options:IsShown(), "the settings window still open")
	T.eq(lit(r), "The game", "and showing the pick")
end)

T.test("Settings > Map without Questie: greyed with what it needs, the game's lit; a click does nothing", function()
	local ns = load(nil, nil, { map = true, poi = "1", noQuestie = true })
	openDocked(ns)
	local r = settingsMapRow(ns)
	T.eq(lit(r), "The game")
	T.ok(r.cover:IsShown(), "greyed, its clicks taken")
	r.cover:Click()
	T.eq(ns.MapChoice(), nil)
end)

----------------------------------------
-- Other characters
----------------------------------------
T.test("another character: no question; the account's pick applied once at its login; a newer pick once more", function()
	local db = { mapChoice = "questie", mapChoiceN = 1 }
	local ns = load(db, { selected = 6184 }, { poi = "1" })
	T.same(writes, { "questPOI=0" }, "applied at login")
	T.eq(ns.cdb.poiN, 1)
	open(ns)
	T.ok(not asking(ns), "no question")
	local cdb = ns.cdb
	ns = load(db, cdb, { poi = "0" })
	T.eq(#writes, 0, "the next login: already applied")
	db.mapChoice, db.mapChoiceN = "bz", 2 -- picked on another character
	ns = load(db, cdb, { poi = "0" })
	T.same(writes, { "questPOI=1" }, "the newer pick, once")
	T.eq(ns.cdb.poiN, 2)
end)

T.test("a character whose player changed Quest Objectives: never written; Settings lights what it shows; a pick there sets it",
	function()
		local db = { mapChoice = "questie", mapChoiceN = 2 }
		local ns = load(db, { selected = 6184, poiN = 1, poiSet = "0" }, { poi = "1" })
		T.eq(#writes, 0, "theirs: not written, even for a newer pick")
		T.eq(ns.cdb.poiOwn, true, "kept as theirs")
		ns = load(db, ns.cdb, { poi = "1" })
		T.eq(#writes, 0, "and not at the next login")
		open(ns)
		local r = settingsMapRow(ns)
		T.eq(lit(r), "Both", "what this character's map shows, not the account's pick")
		T.Choice(r, "Questie"):Click()
		T.same(writes, { "questPOI=0" }, "picked here: written here")
		T.eq(ns.cdb.poiOwn, nil, "no longer theirs")
		T.eq(ns.db.mapChoiceN, 3)
		T.eq(lit(r), "Questie")
	end)
-- a character whose player set Quest Objectives is written again
T.catches("cdb.poiOwn or cdb.poiN ==", "cdb.poiN ==")

T.test("Both: Questie's icons and Quest Objectives on", function()
	local ns = load({ mapChoice = "questie", mapChoiceN = 1 }, { selected = 6184, poiN = 1, poiSet = "0" },
		{ icons = true, poi = "0" })
	open(ns)
	T.Choice(settingsMapRow(ns), "Both"):Click()
	T.eq(ns.MapAreas(), "both")
	T.eq(Questie.db.profile.enableMapIcons, true)
	T.same(toggles, {}, "already on")
	T.same(writes, { "questPOI=1" })
end)

T.test("a character without Questie: the account's pick waits (not applied, not counted); applied once it's there",
	function()
		local db = { mapChoice = "questie", mapChoiceN = 1 }
		local ns = load(db, { selected = 6184 }, { poi = "1", noQuestie = true })
		T.eq(#writes, 0, "Questie only without Questie would leave no quest icons at all")
		T.eq(tostring(ns.cdb.poiN) .. tostring(ns.cdb.poiSet), "nilnil", "not counted as applied, nothing of ours on it")
		ns = load(db, ns.cdb, { poi = "1" })
		T.same(writes, { "questPOI=0" }, "Questie loaded: applied")
	end)
-- one without Questie counted as applied, or written each login
T.catches("(not gone and ns.MapChoiceN() or nil)", "ns.MapChoiceN()")

-- Seen in game with Questie turned off, 26 Dec 2026: a map with no quest icons at all, and Settings > Map greyed.
T.test("Questie turned off after \"Questie only\": the game's icons come back, once; Questie back: the pick again", function()
	local db = { mapChoice = "questie", mapChoiceN = 2 }
	local ns = load(db, { selected = 6184, poiN = 2, poiSet = "0" }, { poi = "0", noQuestie = true })
	T.same(writes, { "questPOI=1" }, "the game's own back on")
	local cdb = ns.cdb
	load(db, cdb, { poi = "1", noQuestie = true })
	T.eq(#writes, 0, "once")
	ns = load(db, cdb, { poi = "1" })
	T.same(writes, { "questPOI=0" }, "Questie back: Questie only, as picked")
	T.eq(ns.cdb.poiN .. " " .. tostring(ns.cdb.poiOwn), "2 nil", "not taken for the player's own change")
	load(db, { selected = 6184, poiN = 2, poiSet = "0", poiOwn = true }, { poi = "0", noQuestie = true })
	T.eq(#writes, 0, "the player's own: never written")
end)
-- the map left with no quest icons
T.catches('gone and "1" or MC.POI[c]', "MC.POI[c]")

T.test("login: the character's CVars read once both PLAYER_LOGIN and VARIABLES_LOADED have come, in either order",
	function()
		local db = { mapChoice = "bz", mapChoiceN = 1 }
		load(db, { selected = 6184 }, { poi = "0", noLogin = true })
		WOW.Fire("PLAYER_LOGIN")
		T.eq(#writes, 0, "not before the CVars are in")
		WOW.Fire("VARIABLES_LOADED")
		T.same(writes, { "questPOI=1" }, "then once")
		WOW.Fire("VARIABLES_LOADED")
		T.eq(#writes, 1, "and only once")
	end)

T.test("a pick made on a character that was the player's survives a /reload before its write", function()
	local db = { mapChoice = "questie", mapChoiceN = 1 }
	local ns = load(db, { selected = 6184, poiN = 1, poiSet = "0" }, { poi = "1" })
	T.eq(ns.cdb.poiOwn, true)
	local map = CreateFrame("Frame", "WorldMapFrame", UIParent)
	map:Show()
	ns.MapIcons.Pick("questie")
	T.eq(#writes, 0, "waits for the map")
	T.eq(ns.cdb.poiOwn, nil, "picked here: ours again at once")
	rawset(_G, "WorldMapFrame", nil)
	ns = load(db, ns.cdb, { poi = "1" }) -- a /reload with the log open
	T.same(writes, { "questPOI=0" }, "the pick applied at the next login")
end)

----------------------------------------
-- Saved values
----------------------------------------
T.test("the saved keys held to their kinds", function()
	local ns = load({ mapChoice = "odd", mapChoiceN = "x", mapAsked = "yes" },
		{ selected = 6184, poiN = "a", poiSet = "2", poiOwn = 1 })
	T.eq(ns.db.mapChoice, nil)
	T.eq(ns.db.mapChoiceN, nil)
	T.eq(ns.db.mapAsked, nil)
	T.eq(ns.cdb.poiN, nil)
	T.eq(ns.cdb.poiSet, nil)
	T.eq(ns.cdb.poiOwn, nil)
	ns = load({ mapChoice = "bz" })
	T.eq(ns.db.mapChoiceN, 1, "a pick with no count: the first")
end)

----------------------------------------
-- The cards' pictures
----------------------------------------
T.test("the cards: baked shots of one explored spot (whatever the map, Quest Objectives or Questie's switch)", function()
	local ns = load(nil, nil, { poi = "0", icons = false }) -- the user's case: the game's pins hidden
	ns.Show()
	ns.ShowMapAsk()
	WOW.Advance(0.1)
	for _, kind in ipairs({ "questie", "bz" }) do
		local c = cardOf(ns.F.mapAsk, kind)
		T.eq(c.pic:GetTexture(), ns.MEDIA .. ns.MapAskArt.FILE[kind], kind .. ": its baked shot, all of it")
		T.near(c.art:GetWidth(), ns.U(ns.Layout.mm.ask.card.w), 1e-6)
		T.ok(c.rings.at and c.rings.n > 0 and c.ringF:IsShown(), "its ring closes in")
	end
end)
-- the question's cards show no ring
T.catches("\tcard.rings:Play(f.at)\n", "")

T.test("a card's ring is the docked map's: round Questie's icons, or on the game's pin; it rests a moment, then goes", function()
	local ns = load(nil, nil)
	ns.Show()
	ns.ShowMapAsk()
	local ask, L, R = ns.F.mapAsk, ns.Layout.mm.ask, ns.Layout.mm.light.around
	local v, box = L.shot, ns.Layout.mmBox.map
	-- the map's box on the zone: it fits it
	local s = math.min(box.w / L.zone.w, box.h / L.zone.h)
	local function at(p)
		return p[1] / 100 * L.zone.w * s, p[2] / 100 * L.zone.h * s
	end
	local list = ns.MapAskArt.Spots("questie")
	T.eq(#list, 1, "one crowd of icons: one ring")
	for i, p in ipairs(L.icons) do
		local x, y = at(p)
		T.ok(math.sqrt((x - list[1].x) ^ 2 + (y - list[1].y) ^ 2) + R.pad <= list[1].r + 1e-6, "icon " .. i .. " inside, clear of it")
	end
	list = ns.MapAskArt.Spots("bz")
	local x, y = at(L.pin)
	T.eq(#list, 1, "on the game's pin (the map's one)")
	T.near(list[1].x, x, 1e-6)
	T.near(list[1].y, y, 1e-6)
	T.eq(list[1].r, R.pin)
	local c = cardOf(ask, "bz")
	WOW.Advance(0.1)
	local B = c.rings.G.B
	T.near(B.x1, ns.U(L.card.w), 0.01, "cut to the card")
	T.ok(c.rings.G.i0 * c.rings.G.cell >= -c.rings.G.cell)
	local px = select(1, at(L.pin)) - v.x
	T.ok(px > 0 and px < L.card.w, "the pin on it")
	WOW.Advance(1)
	T.eq(c.rings.at, nil, "at rest")
	T.eq(c.ringF:GetAlpha(), 1)
	WOW.Advance(1.1)
	T.ok(c.ringF:GetAlpha() > 0.2 and c.ringF:GetAlpha() < 0.8, "going")
	WOW.Advance(0.5)
	T.eq(c.ringF:IsShown(), false, "gone")
	T.eq(c.ringing.on, false, "and at rest")
	ns.ShowMapAsk()
	T.ok(cardOf(ask, "bz").rings.at, "asked again: again")
end)
-- the Questie card ringed on the game's pin, not round its icons
T.catches('if kind == "questie"', "if false")
-- a card's ring runs on after it is gone
T.catches("if now - f.at < R.stay then", "if true then")

T.test("the shots are in the add-on at the size the layout says (1.8 px a unit)", function()
	local ns = load(nil, nil)
	local L = ns.Layout.mm.ask
	for _, file in pairs(ns.MapAskArt.FILE) do
		local w, h = T.PictureSize(file)
		T.eq(w, math.floor(L.card.w * 1.8 + 0.5), file .. " wide")
		T.near(h * L.shot.used, math.floor(L.card.h * 1.8 + 0.5), 1e-6, file .. " high, but for the rows added under it")
	end
	ns.Show()
	ns.ShowMapAsk()
	T.near(cardOf(ns.F.mapAsk, "bz").pic._calls.SetTexCoord[4], L.shot.used, 1e-6, "those never shown")
end)
-- the rows added under a shot drawn with it
T.catches("card.pic:SetTexCoord(0, 1, 0, L.mm.ask.shot.used)", "")
