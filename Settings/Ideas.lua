-- Clean Quest Log: the 19 ideas (PLAN.md 4.10): the registry and what each one re-applies, side by side, reading
-- and switching them (live), and the cog's menu. The switch writes db.ideas (Settings/ owns the saved variables).
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- The 19 ideas (PLAN.md 4.10, without the mock's Drop shadow: removed by the user, docs/decisions.md). Labels are the
-- mock's chip names; every idea defaults on.
------------------------------------------------------------------------------------------------------------------------
ns.IDEAS = {
	{ key = "spark", label = "Spark", group = "in" },
	{ key = "caps", label = "End caps", group = "in" },
	{ key = "shimmer", label = "Shimmer", group = "in" },
	{ key = "light", label = "Row light", group = "in" },
	{ key = "icons", label = "Type icons", group = "in" },
	{ key = "rules", label = "Ink rules", group = "in" },
	{ key = "dropcap", label = "Drop cap", group = "in" },
	{ key = "burn", label = "Edge burn", group = "in" },
	{ key = "path", label = "Chain path", group = "in" },
	{ key = "seal", label = "Wax seal", group = "in" },
	{ key = "trim", label = "Panel trim", group = "in" },
	{ key = "tidy", label = "Tidy toolbar", group = "fr" },
	{ key = "search", label = "Search box", group = "fr" },
	{ key = "badge", label = "Ready badge", group = "fr" },
	{ key = "warm", label = "Warm stone", group = "fr" },
	{ key = "shade", label = "Top light", group = "fr" },
	{ key = "edges", label = "Dark edges", group = "fr" },
	{ key = "gild", label = "Polished frame", group = "fr" },
	{ key = "knots", label = "Title knots", group = "fr" },
}

function ns.Idea(key)
	return ns.db and ns.db.ideas[key] ~= false
end

------------------------------------------------------------------------------------------------------------------------
-- Live switching (PLAN.md 4.10): an idea re-applies only what it touches. Rendering functions are named, not held,
-- so they're looked up when the switch happens (and the tests can count the calls).
------------------------------------------------------------------------------------------------------------------------
ns.IDEA_APPLY = {
	spark = { "RenderXP" }, caps = { "RenderXP" }, shimmer = { "RenderXP" },
	light = { "RenderList" }, -- selected row band and title; hovers and the page fade read it when they happen
	icons = { "RenderList", "RenderPage" },
	rules = { "RenderPage" }, dropcap = { "RenderPage" },
	burn = { "ApplyPageIdeas" },
	path = { "RenderDrawer" }, seal = { "RenderDrawer" },
	trim = { "ApplyListIdeas", "ApplyPageIdeas" },
	tidy = { "RenderToolbar" }, search = { "RenderToolbar" }, badge = { "RenderBadge", "RenderToolbar" },
	warm = { "ApplyFrameIdeas" }, shade = { "ApplyFrameIdeas" }, edges = { "ApplyFrameIdeas" },
	gild = { "ApplyFrameIdeas" }, knots = { "ApplyFrameIdeas" },
}

-- Runs each applier once for the ideas in `keys`. The page keeps its quest and scroll and doesn't fade. A hidden
-- window is left alone: showing it renders everything.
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

------------------------------------------------------------------------------------------------------------------------
-- The cog's menu (PLAN.md 4.10): a title, "Inside the window" with its 11 ideas, a divider, "Frame and toolbar" with
-- its 8, and "Turn all on". Labels are the mock's chip names. A tick switches its idea live and the menu stays open.
-- Then a divider and "Frame" (THEMES-PLAN.md 8.2): one radio row per theme, then the detail level, greyed in
-- classic (a function, so the menu's refresh after a theme click updates it).
------------------------------------------------------------------------------------------------------------------------
local GROUPS = { { key = "in", title = "Inside the window" }, { key = "fr", title = "Frame and toolbar" } }
local DETAILS = { { key = "full", label = "Full detail" }, { key = "trimmed", label = "Trimmed" } }

local function keepOpen()
	local R = rawget(_G, "MenuResponse")
	return R and R.Refresh
end

function ns.BuildIdeaMenu(root)
	root:CreateTitle("Clean Quest Log")
	for n, g in ipairs(GROUPS) do
		if n > 1 then
			root:CreateDivider()
		end
		root:CreateTitle(g.title)
		for _, idea in ipairs(ns.IDEAS) do
			if idea.group == g.key then
				root:CreateCheckbox(idea.label, function()
					return ns.Idea(idea.key)
				end, function()
					ns.SetIdea(idea.key, not ns.Idea(idea.key))
					return keepOpen()
				end)
			end
		end
	end
	root:CreateDivider()
	root:CreateButton("Turn all on", function()
		ns.SetAllIdeas(true)
		return keepOpen()
	end)
	root:CreateDivider()
	root:CreateTitle("Frame")
	for _, id in ipairs(ns.THEMES.order) do
		root:CreateRadio(ns.THEMES[id].name, function()
			return (ns.Theme()) == id
		end, function()
			ns.SetTheme(id)
			return keepOpen()
		end, id)
	end
	for _, d in ipairs(DETAILS) do
		local row = root:CreateRadio(d.label, function()
			return select(2, ns.Theme()) == d.key
		end, function()
			ns.SetThemeDetail(d.key)
			return keepOpen()
		end, d.key)
		if row and row.SetEnabled then
			row:SetEnabled(function()
				return ns.ThemeOn()
			end)
		end
	end
end

-- Opens the menu at the cursor; false when the client has no MenuUtil.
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
