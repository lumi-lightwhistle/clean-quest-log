-- Clean Quest Log: the 13 ideas: the registry, what each re-applies, switching them live, and the cog's menu. The
-- switch writes db.ideas (Settings/ owns the saved variables).
local _, ns = ...

----------------------------------------
-- The 13 ideas (every one defaults on; old saved switches for removed ideas are ignored)
----------------------------------------
ns.IDEAS = {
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
-- The cog's menu (the user, 14 Dec): Layout, Look, Quest chain, Map and Quest list, each a submenu of titled radios
-- and checkboxes; a two-choice saved field shown as a checkbox maps on / off to its two values. Map's quest areas are
-- one choice (Questie / Blizzard / Both), only while Questie is loaded. The layout's radios re-lay the window out
-- under the menu and shut it; the rest keep it open and redraw live. The ideas have no entries (ns.SetIdea works).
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
-- How Swap's page opens and goes back (UI/Frame/SwapMotion.lua).
local MOTIONS = { { key = "instant", label = "At once" }, { key = "fade", label = "Crossfade" },
	{ key = "slide", label = "Slide and fade" } }
-- The looks (MM3): ours ("cql") or Blizzard's list, page and rewards block.
local LOOKS = { { key = "cql", label = "Clean" }, { key = "bz", label = "Blizzard" } }
local REWARDS = { { key = "cql", label = "Clean" }, { key = "bz", label = "Blizzard" },
	{ key = "bzc", label = "Blizzard + chain's end" } }
-- The chain over the map (UI/Frame/MapChain.lua): a drawer by the list, from the far edge, or a tab on the page.
local CHAINS = { { key = "near", label = "By the list" }, { key = "far", label = "Far side of the map" },
	{ key = "tab", label = "As a tab on the quest" } }
-- The chain rows: the step line's text, which rows have it (db.chainRows), the beads.
local LINES = { { key = "todo", label = "What to do" }, { key = "where", label = "Where" } }
-- What shows the quest areas on the map (db.mapAreas); without Questie a greyed line instead.
local AREAS = { { key = "questie", label = "Questie" }, { key = "bz", label = "Blizzard" },
	{ key = "both", label = "Both" } }
local ROWS = { { key = "mine", label = "Your step and the one picked" }, { key = "open", label = "Unfinished steps" },
	{ key = "all", label = "Every step" } }
local BEADS = { { key = "num", label = "Numbered" }, { key = "flat", label = "Plain" } }
-- The XP bar's dividers (db.xpDividers).
local DIVIDERS = { { key = "posts", label = "Bronze posts" }, { key = "lines", label = "Hairlines" } }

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

local GROUPS = {
	{ "Layout", function(sub)
		radios(sub, nil, SIDES, ns.MapSide, ns.SetMapSide)
		radios(sub, "Picking a quest", SELS, ns.MapSel, ns.SetMapSel)
		radios(sub, "Swap opens and goes back", MOTIONS, ns.SwapMotion, ns.SetSwapMotion, true)
		check(sub, "Sound on open and back", ns.SwapSound, ns.SetSwapSound, nil, nil, function()
			return ns.SwapMotion() ~= "instant" -- "At once" is silent
		end)
	end },
	{ "Look", function(sub)
		radios(sub, "Quest list", LOOKS, ns.MapList, ns.SetMapList, true)
		radios(sub, "Quest page", LOOKS, ns.MapPage, ns.SetMapPage, true)
		radios(sub, "Rewards", REWARDS, ns.MapRewards, ns.SetMapRewards, true)
		check(sub, "Pin rewards to the bottom", ns.MapRwPin, ns.SetMapRwPin, "pin", "flow") -- ours and Blizzard's block
		radios(sub, "XP bar dividers", DIVIDERS, ns.XPDividers, ns.SetXPDividers, true)
	end },
	{ "Quest chain", function(sub)
		radios(sub, "Show it", CHAINS, ns.MapChain, ns.SetMapChain)
		radios(sub, "Step text", LINES, ns.ChainLine, ns.SetChainLine, true)
		radios(sub, "Show step text on", ROWS, ns.ChainRows, ns.SetChainRows, true)
		radios(sub, "Step markers", BEADS, ns.ChainBeads, ns.SetChainBeads, true)
		check(sub, "XP on each step", ns.ChainXP, ns.SetChainXP)
	end },
	{ "Map", function(sub)
		if ns.Questie.Loaded() then
			radios(sub, "Show quest areas with", AREAS, ns.MapAreas, ns.SetMapAreas, true)
			sub:CreateDivider()
		else
			note(sub, "Quest areas: the game's own (Questie adds every quest)")
		end
		check(sub, "Hovering a quest in the list shows it on the map", ns.MapHover, ns.SetMapHover, "on", "off")
		note(sub, "The game's map can't be zoomed by add-ons") -- why: docs/decisions.md, "the map is Blizzard's own"
	end },
	{ "Quest list", function(sub)
		check(sub, "Show quest XP", ns.ListXP, ns.SetListXP)
	end },
}

function ns.BuildIdeaMenu(root)
	root:CreateTitle("Clean Quest Log")
	for _, g in ipairs(GROUPS) do
		local sub = root:CreateButton(g[1])
		if sub then
			g[2](sub)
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
