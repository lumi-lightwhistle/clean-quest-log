-- Clean Quest Log: the 14 ideas: the registry, what each re-applies, switching them live, and the cog's menu. The
-- switch writes db.ideas (Settings/ owns the saved variables).
local _, ns = ...

----------------------------------------
-- The 14 ideas (every one defaults on; old saved switches for removed ideas are ignored)
----------------------------------------
ns.IDEAS = {
	{ key = "spark", label = "Spark", group = "in" },
	{ key = "light", label = "Row light", group = "in" },
	{ key = "icons", label = "Type icons", group = "in" },
	{ key = "rules", label = "Ink rules", group = "in" },
	{ key = "dropcap", label = "Drop cap", group = "in" },
	{ key = "burn", label = "Edge burn", group = "in" },
	{ key = "path", label = "Chain path", group = "in" },
	{ key = "trim", label = "Panel trim", group = "in" },
	{ key = "search", label = "Search box", group = "fr" },
	{ key = "warm", label = "Warm stone", group = "fr" },
	{ key = "shade", label = "Top light", group = "fr" },
	{ key = "edges", label = "Dark edges", group = "fr" },
	{ key = "gild", label = "Polished frame", group = "fr" },
	{ key = "knots", label = "Title knots", group = "fr" },
}

function ns.Idea(key)
	return ns.db and ns.db.ideas[key] ~= false
end

----------------------------------------
----------------------------------------
ns.IDEA_APPLY = {
	spark = { "RenderXP" },
	light = { "RenderList" }, -- selected row band and title; hovers and the page fade read it when they happen
	icons = { "RenderList", "RenderPage" },
	rules = { "RenderPage" }, dropcap = { "RenderPage" },
	burn = { "ApplyPageIdeas" },
	path = { "RenderDrawer" },
	trim = { "ApplyListIdeas", "ApplyPageIdeas" },
	search = { "RenderToolbar" },
	warm = { "ApplyFrameIdeas" }, shade = { "ApplyFrameIdeas" }, edges = { "ApplyFrameIdeas" },
	gild = { "ApplyFrameIdeas" }, knots = { "ApplyFrameIdeas" },
}

-- Runs each applier once for the ideas in `keys`. The page keeps its quest and scroll; a hidden window is left alone.
local function reapply(keys)
	if not (ns.frame and ns.frame:IsShown()) then
		return
	end
	local done = {}
	for _, key in ipairs(keys) do
		for _, name in ipairs(ns.IDEA_APPLY[key] or {}) do
			if not done[name] then
				done[name] = true
				if name == "RenderPage" then
					ns.RenderPage(false)
				else
					ns[name]()
				end
			end
		end
	end
end

function ns.SetIdea(key, on)
	if not (ns.db and ns.IDEA_APPLY[key]) then
		return
	end
	on = on and true or false
	if ns.db.ideas[key] == on then
		return
	end
	ns.db.ideas[key] = on
	reapply({ key })
end

function ns.SetAllIdeas(on)
	if not ns.db then
		return
	end
	on = on and true or false
	local changed = {}
	for _, idea in ipairs(ns.IDEAS) do
		if ns.db.ideas[idea.key] ~= on then
			ns.db.ideas[idea.key] = on
			changed[#changed + 1] = idea.key
		end
	end
	reapply(changed)
end

----------------------------------------
-- The cog's menu: "Quest list" (db.listXP) and "Quest chain" (db.chainXP, chainBeads, chainLine, chainRows), live.
-- The cog's menu: "Quest list" and "Quest chain" ticks, live. Ideas have no entries (ns.SetIdea works).
local LINES = { { key = "todo", label = "Step line: what to do" }, { key = "where", label = "Step line: where" } }
local BEADS = { { key = "num", label = "Step beads: numbered" }, { key = "flat", label = "Step beads: plain" } }
local ROWS = { { key = "mine", label = "On your step and the picked one" },
	{ key = "open", label = "On steps not completed" }, { key = "all", label = "On every step" } }

local function keepOpen()
	local R = rawget(_G, "MenuResponse")
	return R and R.Refresh
end

-- The mode and Map mode's side re-lay the window out under the menu: it shuts.
local function shut()
	local R = rawget(_G, "MenuResponse")
	return R and R.CloseAll
end

local SIDES = { { key = "right", label = "Right, map on the left" }, { key = "left", label = "Left, map on the right" } }
local CHAINS = { { key = "near", label = "Drawer over the map, by the list" },
	{ key = "far", label = "Drawer over the map, far edge" }, { key = "tab", label = "Tab in the quest" } }
-- Where the picked quest goes (UI/Frame/Swap.lua): it re-lays the panel out, so the menu shuts too.
local SELS = { { key = "split", label = "Split panel: list over the quest" },
	{ key = "swap", label = "Swap (Blizzard): the quest replaces the list" } }

-- The looks (MM3) redraw the list or the page under the menu: it stays open.
local LISTS = { { key = "cql", label = "Ours" }, { key = "bz", label = "Blizzard's bars" } }
local PAGES = { { key = "cql", label = "Ours" }, { key = "bz", label = "Blizzard's details" } }
local REWARDS = { { key = "cql", label = "Ours" }, { key = "bz", label = "Blizzard's block" },
	{ key = "bzc", label = "Blizzard's, with the chain's end" } }
local PINS = { { key = "flow", label = "End of the page" }, { key = "pin", label = "Pinned at the foot" } }
-- The marks on the docked map (MM4) redraw under the menu: it stays open.
-- The game's own area exists only for quests with a shape (Forever's newer ones; classic quests have none, probed
-- 14 Dec), and an empty draw can't be told from here: our areas are the default.
local SHOWS = { { key = "areas", label = "Our areas" }, { key = "blob", label = "Blizzard's area (quests that have one)" },
	{ key = "glow", label = "Soft glow" }, { key = "pins", label = "Pins only" } }
local OTHERS = { { key = "off", label = "The game's buttons only" }, { key = "dim", label = "Their areas, dimmed" } }
local HOVERS = { { key = "on", label = "Shows its place" }, { key = "off", label = "Does nothing" } }

-- A submenu of radios for one Map mode setting; `stay` keeps the menu open, `enabled` (polled by Blizzard's menu)
-- greys the radios while it says no.
local function radios(parent, label, list, get, set, stay, enabled)
	local sub = parent and parent:CreateButton(label)
	if not sub then
		return
	end
	for _, s in ipairs(list) do
		local r = sub:CreateRadio(s.label, function()
			return get() == s.key
		end, function()
			set(s.key)
			return stay and keepOpen() or shut()
		end, s.key)
		if enabled and r and r.SetEnabled then
			r:SetEnabled(enabled)
		end
	end
	return sub
end

-- The rewards' place matters only for Blizzard's block.
local function bzRewards()
	return ns.MapRewards() ~= "cql"
end

-- The "Map mode options" submenu: one submenu of radios per setting (BUILD-PLAN.md, Map mode).
local function modeMenu(root)
	local opts = root:CreateButton("Map mode options")
	radios(opts, "Quest log side", SIDES, ns.MapSide, ns.SetMapSide)
	radios(opts, "Quest chain", CHAINS, ns.MapChain, ns.SetMapChain)
	radios(opts, "Where the picked quest goes", SELS, ns.MapSel, ns.SetMapSel)
	radios(opts, "Quest list", LISTS, ns.MapList, ns.SetMapList, true)
	radios(opts, "Quest page", PAGES, ns.MapPage, ns.SetMapPage, true)
	radios(opts, "Rewards", REWARDS, ns.MapRewards, ns.SetMapRewards, true)
	local pin = radios(opts, "Rewards place", PINS, ns.MapRwPin, ns.SetMapRwPin, true, bzRewards)
	if pin and pin.CreateTitle and not bzRewards() then
		pin:CreateTitle("(Blizzard's rewards only)")
	end
	radios(opts, "The quest on the map", SHOWS, ns.MapShows, ns.SetMapShows, true)
	radios(opts, "Other quests", OTHERS, ns.MapOthers, ns.SetMapOthers, true)
	radios(opts, "Hover a quest in the list", HOVERS, ns.MapHover, ns.SetMapHover, true)
	if opts and opts.CreateTitle then -- why: docs/decisions.md, "Map mode: the map is Blizzard's own"
		opts:CreateTitle("Zoom: the game's map can't be zoomed by an add-on")
	end
	root:CreateDivider()
end

function ns.BuildIdeaMenu(root)
	root:CreateTitle("Clean Quest Log")
	modeMenu(root)
	root:CreateTitle("Quest list")
	root:CreateCheckbox("Show quest XP in the list", function()
		return ns.ListXP()
	end, function()
		ns.SetListXP(not ns.ListXP())
		return keepOpen()
	end)
	root:CreateDivider()
	root:CreateTitle("Quest chain")
	root:CreateCheckbox("Show quest XP on each step", function()
		return ns.ChainXP()
	end, function()
		ns.SetChainXP(not ns.ChainXP())
		return keepOpen()
	end)
	root:CreateDivider()
	for _, l in ipairs(BEADS) do
		root:CreateRadio(l.label, function()
			return ns.ChainBeads() == l.key
		end, function()
			ns.SetChainBeads(l.key)
			return keepOpen()
		end, l.key)
	end
	root:CreateDivider()
	for _, l in ipairs(LINES) do
		root:CreateRadio(l.label, function()
			return ns.ChainLine() == l.key
		end, function()
			ns.SetChainLine(l.key)
			return keepOpen()
		end, l.key)
	end
	root:CreateDivider()
	for _, l in ipairs(ROWS) do
		root:CreateRadio(l.label, function()
			return ns.ChainRows() == l.key
		end, function()
			ns.SetChainRows(l.key)
			return keepOpen()
		end, l.key)
	end
end

function ns.OpenIdeaMenu(owner)
	local MU = rawget(_G, "MenuUtil")
	if not (MU and MU.CreateContextMenu) then
		return false
	end
	MU.CreateContextMenu(owner, function(_, root)
		ns.BuildIdeaMenu(root)
	end)
	return true
end
