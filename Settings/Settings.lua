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

-- Quest XP in the list (cog menu): a ready quest's row shows its XP (UI/List/ListRows.lua); off by default.

function ns.ListXP()
	return ns.db and ns.db.listXP == true or false
end

function ns.SetListXP(on)
	if not ns.db then
		return
	end
	ns.db.listXP = on and true or false
	if ns.frame and ns.frame:IsShown() then
		ns.RenderList()
	end
end

-- The chain step's line (cog menu): "todo" (the objective cut short; the default) or "where" (zone and hand-in).
function ns.ChainLine()
	return ns.db and ns.db.chainLine == "where" and "where" or "todo"
end

function ns.SetChainLine(v)
	if not ns.db then
		return
	end
	ns.db.chainLine = v == "where" and "where" or "todo"
	if ns.frame and ns.frame:IsShown() then
		ns.RenderDrawer()
	end
end

-- Which chain rows have the step line: "mine" (yours and the picked one; the default), "open" (not completed) or "all".
ns.CHAIN_ROWS = { mine = true, open = true, all = true }

function ns.ChainRows()
	local v = ns.db and ns.db.chainRows
	return ns.CHAIN_ROWS[v] and v or "mine"
end

function ns.SetChainRows(v)
	if not ns.db then
		return
	end
	ns.db.chainRows = ns.CHAIN_ROWS[v] and v or "mine"
	if ns.frame and ns.frame:IsShown() then
		ns.RenderDrawer()
	end
end

-- The chain's beads (cog menu): "flat" (plain, a tick when done; the default) or "num" (numbered).
ns.CHAIN_BEADS = { num = true, flat = true }

function ns.ChainBeads()
	local v = ns.db and ns.db.chainBeads
	return ns.CHAIN_BEADS[v] and v or "flat"
end

function ns.SetChainBeads(v)
	if not ns.db then
		return
	end
	ns.db.chainBeads = ns.CHAIN_BEADS[v] and v or "flat"
	if ns.frame and ns.frame:IsShown() then
		ns.RenderDrawer()
	end
end

-- Each chain step's XP on its row (cog menu): on by default; off, the title takes the room.
function ns.ChainXP()
	return not (ns.db and ns.db.chainXP == false)
end

function ns.SetChainXP(on)
	if not ns.db then
		return
	end
	ns.db.chainXP = on and true or false
	if ns.frame and ns.frame:IsShown() then
		ns.RenderDrawer()
	end
end

-- The chain panel's tab: "over" (Overview, the default), "route", "rw" (Rewards) or "gain" (XP & rep).
ns.CHAIN_TABS = { over = true, route = true, rw = true, gain = true }

function ns.ChainTab()
	local v = ns.db and ns.db.chainTab
	return ns.CHAIN_TABS[v] and v or "over"
end

function ns.SetChainTab(v)
	if not ns.db then
		return
	end
	ns.db.chainTab = ns.CHAIN_TABS[v] and v or "over"
	ns.RenderTray()
end
