-- Clean Quest Log: saved settings and their schema (PLAN.md 4.13). This file is the only writer of ns.db / ns.cdb:
-- the other areas save through the small setters below (the ideas switch, Settings/Ideas.lua, writes db.ideas).
local _, ns = ...

ns.SCHEMA = 1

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
	-- The frame theme and its detail (T1, 11 Dec 2026) went with the painted Default theme at the user's word (13 Dec
	-- 2026: "I just don't like them anymore"): every save draws Classic, the only frame, and the old fields are dropped.
	db.theme, db.themeDetail = nil, nil
	-- Quest XP in the list (12 Dec 2026): off unless switched on in the cog's menu.
	db.listXP = db.listXP == true
	db.fullChain = nil -- the whole-chain switch (12 Dec 2026) went the same day: the whole chain always shows
	db.chainLine = db.chainLine == "where" and "where" or "todo" -- the chain step's line (12 Dec 2026): see below
	db.chainRows = ns.CHAIN_ROWS[db.chainRows] and db.chainRows or "mine" -- which rows have it: see below
	db.chainXP = db.chainXP ~= false -- each chain step's XP (13 Dec 2026): on unless switched off; see below
	db.chainTab = ns.CHAIN_TABS[db.chainTab] and db.chainTab or "over" -- the chain panel's tab (13 Dec 2026): below
	-- The pane widths (the pane-size round, 13 Dec 2026): a saved { list, page, chain } inside the limits, else nil
	-- (the default widths, Core/Layout.lua).
	db.widths = ns.Layout.ValidWidths(db.widths)
	db.height = ns.Layout.ValidHeight(db.height) -- the window's height (M4, the corner grip): inside 480-760, else nil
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

-- The pane widths in use: the saved ones, else the default (Core/Layout.lua L.DEFAULT_WIDTHS).
function ns.Widths()
	return ns.db and ns.db.widths or ns.Layout.DEFAULT_WIDTHS
end

-- Saves widths a drag left (UI/Frame/Resize.lua, account-wide); nil, or the default, saves nothing.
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

-- The window's height in use (M4, the corner grip): the saved one, else the default (Core/Widths.lua).
function ns.Height()
	return ns.db and ns.db.height or ns.Layout.DEFAULT_HEIGHT
end

-- Saves the height a corner drag left (account-wide); nil, or the default, saves nothing.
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

-- Quest XP in the list (the cog menu's "Show quest XP in the list", Settings/Ideas.lua): a ready quest's row shows the
-- game's XP icon and its XP (UI/List/ListRows.lua); off by default. The list redraws at once when it is showing.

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

-- The chain pane's step line (the cog menu's "Quest chain", Settings/Ideas.lua; the user's pick, 12 Dec 2026): under
-- your step's title and the picked one's, "todo" (what to do: the objective cut short, Logic.ShortObjective; the
-- default) or "where" (the zone, and the hand-in's when it is another, Logic.StepWhere). The pane redraws at once.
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

-- Which chain rows have the step line (the user, 12 Dec 2026): "mine" (your step and the picked one; the default),
-- "open" (every step not completed, the picked one too) or "all" (every step).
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

-- The chain's beads (the cog menu's "Step beads", Settings/Ideas.lua; the user's picks in the beads round, 13 Dec
-- 2026): "flat" (plain, a tick when done; the default, the user's pick later that day) or "num" (numbered); Core/Layout.lua chainBeads. The pane and
-- the Route tab redraw at once.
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

-- Each chain step's XP on its row (the cog menu's "Show quest XP on each step", Settings/Ideas.lua; the user, 13 Dec
-- 2026): on by default. Off, a row draws no XP icon or number and its title takes their room (UI/Drawer/ChainRows.lua).
-- The pane redraws at once.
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

-- The chain panel's tab (the chain overview round, 13 Dec 2026; UI/Drawer/TrayTabs.lua): "over" (Overview, the
-- default), "route", "rw" (Rewards) or "gain" (XP & rep), remembered across sessions. The panel redraws at once.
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
