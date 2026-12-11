-- Clean Quest Log: saved settings and their schema (PLAN.md 4.13). This file is the only writer of ns.db / ns.cdb:
-- the other areas save through the small setters below (the ideas switch, Settings/Ideas.lua, writes db.ideas).
local _, ns = ...

ns.SCHEMA = 1

-- The theme ids a save may hold (THEMES-PLAN.md 8.2): classic (today's frame) and each painted theme.
ns.THEME_IDS = { classic = true, default = true }

------------------------------------------------------------------------------------------------------------------------
-- Loading (at ADDON_LOADED, Core/Core.lua)
------------------------------------------------------------------------------------------------------------------------
function ns.LoadSettings()
	local db = rawget(_G, "CleanQuestLogDB")
	if type(db) ~= "table" then
		db = {}
	end
	if type(db.ideas) ~= "table" then
		db.ideas = {}
	end
	for _, idea in ipairs(ns.IDEAS) do
		if type(db.ideas[idea.key]) ~= "boolean" then
			db.ideas[idea.key] = true
		end
	end
	if type(db.point) ~= "table" then
		db.point = nil
	end
	-- The frame theme and its detail (THEMES-PLAN.md 8.2): a missing or unknown value is classic / full, so old saves
	-- load unchanged and classic stays the default (the user's decision 1, Themes).
	if not ns.THEME_IDS[db.theme] then
		db.theme = "classic"
	end
	if db.themeDetail ~= "full" and db.themeDetail ~= "trimmed" then
		db.themeDetail = "full"
	end
	db.schema = ns.SCHEMA
	CleanQuestLogDB = db
	ns.db = db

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
	CleanQuestLogCharDB = cdb
	ns.cdb = cdb
end

------------------------------------------------------------------------------------------------------------------------
-- Setters: one per field another area saves (cdb.closed is UI/List's, which changes the table it is given)
------------------------------------------------------------------------------------------------------------------------
-- The window's position after a drag (UI/Frame/Window.lua).
function ns.SavePoint(point, rel, x, y)
	ns.db.point = { point, rel, x, y }
end

-- The selected quest (UI/List/Selection.lua).
function ns.SaveSelected(id)
	ns.cdb.selected = id
end

-- The drawer wish (UI/Drawer/DrawerSlide.lua).
function ns.SaveDrawerWant(on)
	ns.cdb.drawerWant = on
end

-- Adds one /cql check run (App/Check.lua) and keeps the last five, oldest dropped first.
function ns.SaveChecks(record)
	local checks = type(ns.db.checks) == "table" and ns.db.checks or {}
	checks[#checks + 1] = record
	while #checks > 5 do
		table.remove(checks, 1)
	end
	ns.db.checks = checks
end

-- The frame theme and its detail level, from the cog menu (Settings/Ideas.lua); drawn at once (UI/Frame/ThemeArt.lua).
function ns.SetTheme(id)
	if ns.THEME_IDS[id] then
		ns.db.theme = id
		ns.ApplyTheme()
	end
end

function ns.SetThemeDetail(detail)
	if detail == "full" or detail == "trimmed" then
		ns.db.themeDetail = detail
		ns.ApplyTheme()
	end
end
