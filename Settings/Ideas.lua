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
-- The cog's menu (the user, 14 Dec): Layout, Look, Quest chain, Map, Questie (only while it's loaded) and Quest list,
-- each a submenu of titled radios and checkboxes. Labels only: every saved field keeps its values (a two-choice one
-- shown as a checkbox maps on / off to them). The layout's radios re-lay the window out under the menu and shut it;
-- the rest keep it open and redraw live. The ideas have no entries (ns.SetIdea works).
----------------------------------------
local function keepOpen()
	local R = rawget(_G, "MenuResponse")
	return R and R.Refresh
end

local function shut()
	local R = rawget(_G, "MenuResponse")
	return R and R.CloseAll
end

-- Each radio: its saved value and label.
local SIDES = { { key = "left", label = "Quest log on the left" }, { key = "right", label = "Quest log on the right" } }
-- Where the picked quest goes (UI/Frame/Swap.lua).
local SELS = { { key = "split", label = "Split list and quest" }, { key = "swap", label = "Swap (like Blizzard)" } }
-- The looks (MM3): ours ("cql") or Blizzard's list, page and rewards block.
local LOOKS = { { key = "cql", label = "Clean" }, { key = "bz", label = "Blizzard" } }
local REWARDS = { { key = "cql", label = "Clean" }, { key = "bz", label = "Blizzard" },
	{ key = "bzc", label = "Blizzard + chain's end" } }
-- The chain over the map (UI/Frame/MapChain.lua): a drawer by the list, from the far edge, or a tab on the page.
local CHAINS = { { key = "near", label = "By the list" }, { key = "far", label = "Far side of the map" },
	{ key = "tab", label = "As a tab on the quest" } }
-- The chain rows: the step line's text, which rows have it (db.chainRows), the beads.
local LINES = { { key = "todo", label = "What to do" }, { key = "where", label = "Where" } }
local ROWS = { { key = "mine", label = "Your step and the one picked" }, { key = "open", label = "Unfinished steps" },
	{ key = "all", label = "Every step" } }
local BEADS = { { key = "num", label = "Numbered" }, { key = "flat", label = "Plain" } }

-- A block of radios in sub for one saved field, under `title` (nil: none); `stay` keeps the menu open.
local function radios(sub, title, list, get, set, stay)
	if title then
		sub:CreateTitle(title)
	end
	for _, s in ipairs(list) do
		sub:CreateRadio(s.label, function()
			return get() == s.key
		end, function()
			set(s.key)
			return stay and keepOpen() or shut()
		end, s.key)
	end
end

-- A checkbox in sub: a bool field (on nil), or a two-choice one ticked at `on`, unticked at `off`; `enabled` (polled
-- by Blizzard's menu) greys it while it says no. The menu stays open.
local function check(sub, label, get, set, on, off, enabled)
	local c = sub:CreateCheckbox(label, function()
		if on == nil then
			return get() and true or false
		end
		return get() == on
	end, function()
		if on == nil then
			set(not get())
		else
			set(get() == on and off or on)
		end
		return keepOpen()
	end)
	if enabled and c and c.SetEnabled then
		c:SetEnabled(enabled)
	end
	return c
end

-- A greyed line of text (a disabled button with nothing under it).
local function note(sub, text)
	local b = sub:CreateButton(text)
	if b and b.SetEnabled then
		b:SetEnabled(false)
	end
end

-- The rewards' pin matters only for Blizzard's block; the glow only while hovering shows a quest; the skip only with it.
local function bzRewards()
	return ns.MapRewards() ~= "cql"
end

local function hoverOn()
	return ns.MapHover() == "on"
end

local function glowOn()
	return hoverOn() and ns.MapHoverGlow()
end

local GROUPS = {
	{ "Layout", function(sub)
		radios(sub, nil, SIDES, ns.MapSide, ns.SetMapSide)
		radios(sub, "Picking a quest", SELS, ns.MapSel, ns.SetMapSel)
	end },
	{ "Look", function(sub)
		radios(sub, "Quest list", LOOKS, ns.MapList, ns.SetMapList, true)
		radios(sub, "Quest page", LOOKS, ns.MapPage, ns.SetMapPage, true)
		radios(sub, "Rewards", REWARDS, ns.MapRewards, ns.SetMapRewards, true)
		check(sub, "Pin rewards to the bottom", ns.MapRwPin, ns.SetMapRwPin, "pin", "flow", bzRewards)
		if not bzRewards() then
			note(sub, "(Blizzard's rewards only)")
		end
	end },
	{ "Quest chain", function(sub)
		radios(sub, "Show it", CHAINS, ns.MapChain, ns.SetMapChain)
		radios(sub, "Step text", LINES, ns.ChainLine, ns.SetChainLine, true)
		radios(sub, "Show step text on", ROWS, ns.ChainRows, ns.SetChainRows, true)
		radios(sub, "Step markers", BEADS, ns.ChainBeads, ns.SetChainBeads, true)
		check(sub, "XP on each step", ns.ChainXP, ns.SetChainXP)
	end },
	{ "Map", function(sub)
		check(sub, "Show the picked quest's area", ns.MapShows, ns.SetMapShows, "blob", "pins")
		check(sub, "Hovering a quest in the list shows it on the map", ns.MapHover, ns.SetMapHover, "on", "off")
		note(sub, "The game's map can't be zoomed by add-ons") -- why: docs/decisions.md, "the map is Blizzard's own"
	end },
	{ "Questie", function(sub)
		check(sub, "Glow where to go when hovering a quest", ns.MapHoverGlow, ns.SetMapHoverGlow, nil, nil, hoverOn)
		check(sub, "Skip our glow when Questie already glows it", ns.MapGlowSkip, ns.SetMapGlowSkip, nil, nil, glowOn)
	end, when = function()
		return ns.Questie.Loaded()
	end },
	{ "Quest list", function(sub)
		check(sub, "Show quest XP", ns.ListXP, ns.SetListXP)
	end },
}

function ns.BuildIdeaMenu(root)
	root:CreateTitle("Clean Quest Log")
	for _, g in ipairs(GROUPS) do
		if not g.when or g.when() then
			local sub = root:CreateButton(g[1])
			if sub then
				g[2](sub)
			end
		end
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
