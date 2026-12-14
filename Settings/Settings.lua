-- Clean Quest Log: saved settings and their schema. This file is the only writer of ns.db / ns.cdb:
-- the other areas save through the small setters below.
local _, ns = ...

ns.SCHEMA = 1

----------------------------------------
-- Loading (at ADDON_LOADED, Core/Core.lua)
----------------------------------------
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
	db.theme, db.themeDetail = nil, nil
	db.listXP = db.listXP == true
	db.fullChain = nil -- the old whole-chain switch
	db.chainLine = db.chainLine == "where" and "where" or "todo"
	db.chainRows = ns.CHAIN_ROWS[db.chainRows] and db.chainRows or "mine"
	db.chainXP = db.chainXP ~= false
	db.chainTab = ns.CHAIN_TABS[db.chainTab] and db.chainTab or "over"
	db.widths = ns.Layout.ValidWidths(db.widths)
	db.height = ns.Layout.ValidHeight(db.height) -- the window's height (the corner grip): inside 480-760, else nil
	-- Map mode (Core/Layout/MapMode.lua): the mode, the quest log's side and the list's share of the panel; unset = the
	-- defaults (Lumi's mode, the log on the right, 0.4).
	db.mode = ns.MODES[db.mode] and db.mode ~= "lumi" and db.mode or nil
	db.mapSide = db.mapSide == "left" and "left" or nil
	db.mapChain = (db.mapChain == "far" or db.mapChain == "tab") and db.mapChain or nil
	db.mapSplit = ns.Layout.ValidSplit(db.mapSplit)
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

----------------------------------------
-- Setters: one per field another area saves (cdb.closed is UI/List's, which changes the table it is given)
----------------------------------------
-- The window's position after a drag (UI/Frame/Window.lua).
function ns.SavePoint(point, rel, x, y)
	ns.db.point = { point, rel, x, y }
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

function ns.Widths()
	return ns.db and ns.db.widths or ns.Layout.DEFAULT_WIDTHS
end

function ns.SaveWidths(w)
	if not ns.db then
		return
	end
	w = ns.Layout.ValidWidths(w)
	local d = ns.Layout.DEFAULT_WIDTHS
	if w and math.abs(w.list - d.list) + math.abs(w.page - d.page) + math.abs(w.chain - d.chain) < 0.001 then
		w = nil
	end
	ns.db.widths = w
end

-- The list's share of Map mode's panel (the grip, UI/Frame/Mode.lua); the default is not saved.
function ns.MapSplit()
	return ns.db and ns.db.mapSplit or ns.Layout.mm.grip.split
end

function ns.SaveMapSplit(v)
	if not ns.db then
		return
	end
	v = ns.Layout.ValidSplit(v)
	if v and math.abs(v - ns.Layout.mm.grip.split) < 0.001 then
		v = nil
	end
	ns.db.mapSplit = v
end

function ns.Height()
	return ns.db and ns.db.height or ns.Layout.DEFAULT_HEIGHT
end

function ns.SaveHeight(h)
	if not ns.db then
		return
	end
	h = ns.Layout.ValidHeight(h)
	if h and math.abs(h - ns.Layout.DEFAULT_HEIGHT) < 0.001 then
		h = nil
	end
	ns.db.height = h
end

----------------------------------------
-- The cog menu's picks: one getter and setter per saved field, from PICKS
----------------------------------------
-- Which chain rows have the step line: "mine" (yours and the picked one; the default), "open" (not completed) or "all".
ns.CHAIN_ROWS = { mine = true, open = true, all = true }
-- The chain's beads: "flat" (plain, a tick when done; the default) or "num" (numbered).
ns.CHAIN_BEADS = { num = true, flat = true }
-- The window's mode: "lumi" (Lumi's mode: list, page and chain pane; the default) or "map" (Map mode).
ns.MODES = { lumi = true, map = true }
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
	-- Quest XP in the list: a ready quest's row shows its XP (UI/List/ListRows.lua); off by default.
	listXP = { bool = false, redraw = "RenderList" },
	-- The chain step's line: "todo" (the objective cut short; the default) or "where" (zone and hand-in).
	chainLine = { choices = { todo = true, where = true }, default = "todo", redraw = "RenderDrawer" },
	chainRows = { choices = ns.CHAIN_ROWS, default = "mine", redraw = "RenderDrawer" },
	chainBeads = { choices = ns.CHAIN_BEADS, default = "flat", redraw = "RenderDrawer" },
	-- Each chain step's XP on its row: on by default; off, the title takes the room.
	chainXP = { bool = true, redraw = "RenderDrawer" },
	chainTab = { choices = ns.CHAIN_TABS, default = "over", redraw = "RenderTray", always = true },
	-- Map mode (UI/Frame/Mode.lua): the window re-lays itself out at once, shown or not.
	mode = { choices = ns.MODES, default = "lumi", redraw = "ApplyMode", always = true },
	mapSide = { choices = ns.MAP_SIDES, default = "right", redraw = "ApplyMode", always = true },
	mapChain = { choices = ns.MAP_CHAINS, default = "near", redraw = "ApplyMode", always = true },
}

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
		if p.always or (ns.frame and ns.frame:IsShown()) then
			ns[p.redraw]()
		end
	end
end

ns.ListXP = getter("listXP")
ns.SetListXP = setter("listXP")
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
ns.Mode = getter("mode")
ns.SetMode = setter("mode")
ns.MapSide = getter("mapSide")
ns.SetMapSide = setter("mapSide")
ns.MapChain = getter("mapChain")
ns.SetMapChain = setter("mapChain")
