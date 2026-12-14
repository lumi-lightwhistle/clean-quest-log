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
	-- Lumi's mode, its pane widths and the window's height went 14 Dec 2026: Map mode is the one layout
	db.widths, db.height, db.mode = nil, nil, nil
	-- Map mode (Core/Layout/MapMode.lua): the quest log's side, the chain's place and the list's share of the panel;
	-- unset = the defaults (the log on the right, the chain by the list, 0.4).
	db.mapSide = db.mapSide == "left" and "left" or nil
	db.mapChain = (db.mapChain == "far" or db.mapChain == "tab") and db.mapChain or nil
	db.mapSplit = ns.Layout.ValidSplit(db.mapSplit)
	-- Where the picked quest goes (UI/Frame/Swap.lua): unset = split (the list over the page); "swap", Blizzard's way.
	db.mapSel = db.mapSel == "swap" and "swap" or nil
	-- Map mode's looks (MM3): Blizzard's list, page, rewards block and its place; unset = ours (and the page's flow).
	db.mapList = db.mapList == "bz" and "bz" or nil
	db.mapPage = db.mapPage == "bz" and "bz" or nil
	db.mapRewards = (db.mapRewards == "bz" or db.mapRewards == "bzc") and db.mapRewards or nil
	db.mapRwPin = db.mapRwPin == "pin" and "pin" or nil
	-- Map mode's marks (MM4): what our overlay draws on the docked map; unset = the defaults (blob, off, on).
	db.mapShows = db.mapShows == "pins" and "pins" or nil -- our own areas (areas, glow) went 14 Dec: the game's only
	db.mapOthers = nil -- Other quests (our dimmed areas) went with them
	db.mapHover = db.mapHover == "off" and "off" or nil
	-- The cog's Questie section (MapMarks.lua): the hover's glow and its skip; unset = on, saved only when off.
	for _, k in ipairs({ "mapHoverGlow", "mapGlowSkip" }) do
		if db[k] ~= false then
			db[k] = nil
		end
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


----------------------------------------
-- The cog menu's picks: one getter and setter per saved field, from PICKS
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
-- The picked quest on the docked map (UI/Frame/MapMarks.lua): "blob" (the game's own area, the default) or "pins" (no
-- area: the cog's "Show the picked quest's area" unticked); the old "areas" and "glow" are dropped at load.
ns.MAP_SHOWS = { blob = true, pins = true }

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
	mapSide = { choices = ns.MAP_SIDES, default = "right", redraw = "ApplyMode", always = true },
	mapChain = { choices = ns.MAP_CHAINS, default = "near", redraw = "ApplyMode", always = true },
	-- Where the picked quest goes: "split" (the list over the page, the grip between) or "swap" (Blizzard's: its page in
	-- the list's place, Back returns; UI/Frame/Swap.lua).
	mapSel = { choices = { split = true, swap = true }, default = "split", redraw = "ApplyMode", always = true },
	-- Map mode's looks (MM3): the list "cql" (ours) or "bz" (Blizzard's bars, UI/List/ListBz.lua); the page "cql" or
	-- "bz" (no drop cap, no ink rules); the rewards "cql", "bz" (Blizzard's block, UI/Page/PageRewardsBz.lua) or "bzc"
	-- (with the chain's end); Blizzard's block "flow" (at the page's end) or "pin" (fixed at its foot).
	mapList = { choices = { cql = true, bz = true }, default = "cql", redraw = "RenderList" },
	mapPage = { choices = { cql = true, bz = true }, default = "cql", redraw = "RenderPage" },
	mapRewards = { choices = { cql = true, bz = true, bzc = true }, default = "cql", redraw = "RenderPage" },
	mapRwPin = { choices = { flow = true, pin = true }, default = "flow", redraw = "RenderPage" },
	-- Map mode's marks (MM4, UI/Frame/MapMarks.lua): the quest on the map "blob" (the game's own area, where it has
	-- one) or "pins" (none for the pick); hovering a list row "on" (its area and glow) or "off".
	mapShows = { choices = ns.MAP_SHOWS, default = "blob", redraw = "RenderMarks" },
	mapHover = { choices = { on = true, off = true }, default = "on", redraw = "RenderMarks" },
	-- The hovered quest's glow on Questie's spawn points, and its skip where Questie already glows that quest; on by
	-- default, saved only when off (sparse: the default is stored as nil).
	mapHoverGlow = { bool = true, sparse = true, redraw = "RenderMarks" },
	mapGlowSkip = { bool = true, sparse = true, redraw = "RenderMarks" },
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

-- Saves a choice (else the default) or a bool (truthy; a sparse one's default as nil), then redraws; nothing before the
-- settings load.
local function setter(field)
	local p = PICKS[field]
	return function(v)
		if not ns.db then
			return
		end
		if p.choices then
			ns.db[field] = p.choices[v] and v or p.default
		else
			local b = v and true or false
			if p.sparse and b == p.bool then
				b = nil
			end
			ns.db[field] = b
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
ns.MapSide = getter("mapSide")
ns.SetMapSide = setter("mapSide")
ns.MapChain = getter("mapChain")
ns.SetMapChain = setter("mapChain")
ns.MapSel = getter("mapSel")
ns.SetMapSel = setter("mapSel")
ns.MapList = getter("mapList")
ns.SetMapList = setter("mapList")
ns.MapPage = getter("mapPage")
ns.SetMapPage = setter("mapPage")
ns.MapRewards = getter("mapRewards")
ns.SetMapRewards = setter("mapRewards")
ns.MapRwPin = getter("mapRwPin")
ns.SetMapRwPin = setter("mapRwPin")
ns.MapShows = getter("mapShows")
ns.SetMapShows = setter("mapShows")
ns.MapHover = getter("mapHover")
ns.SetMapHover = setter("mapHover")
ns.MapHoverGlow = getter("mapHoverGlow")
ns.SetMapHoverGlow = setter("mapHoverGlow")
ns.MapGlowSkip = getter("mapGlowSkip")
ns.SetMapGlowSkip = setter("mapGlowSkip")
