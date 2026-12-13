-- Clean Quest Log: the 16 ideas (PLAN.md 4.10): the registry and what each one re-applies, side by side, reading
-- and switching them (live), and the cog's menu. The switch writes db.ideas (Settings/ owns the saved variables).
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- The 16 ideas (PLAN.md 4.10, without the mock's Drop shadow: removed by the user, docs/decisions.md; without Tidy
-- toolbar and Ready badge since the pane headers replaced the toolbar and the badge, build 1, 11 Dec 2026; without
-- Wax seal since the chain pane replaced the drawer's tab, build 2, 12 Dec 2026). Labels
-- are the mock's chip names; every idea defaults on. Old saved switches for the removed ideas are ignored.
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
	path = { "RenderDrawer" },
	trim = { "ApplyListIdeas", "ApplyPageIdeas" },
	search = { "RenderToolbar" },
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
-- The cog's menu (PLAN.md 4.10): a title, then "Quest list": "Show quest XP in the list" (db.listXP, off by default;
-- 12 Dec 2026). Then a divider and "Quest chain": "Show quest XP on each step" (db.chainXP, on by default; 13 Dec
-- 2026), the step beads, numbered or plain (db.chainBeads, the beads round), the step line, "What to do" or "Where" (db.chainLine), and which rows have it (db.chainRows: yours and the
-- picked one, every step not completed, every step; 12 Dec 2026). The "Frame" group (Classic, Default, Full detail,
-- Trimmed) went with the painted theme, 13 Dec 2026. A tick switches its setting live and the menu stays open. The two idea groups ("Inside the window",
-- "Frame and headers") and "Turn all on" left the menu at the user's word, 13 Dec 2026: every idea keeps its saved
-- switch (all on by default) and ns.SetIdea / ns.SetAllIdeas still work, from /run and the tests.
------------------------------------------------------------------------------------------------------------------------
local LINES = { { key = "todo", label = "Step line: what to do" }, { key = "where", label = "Step line: where" } }
local BEADS = { { key = "num", label = "Step beads: numbered" }, { key = "flat", label = "Step beads: plain" } }
local ROWS = { { key = "mine", label = "On your step and the picked one" },
	{ key = "open", label = "On steps not completed" }, { key = "all", label = "On every step" } }

local function keepOpen()
	local R = rawget(_G, "MenuResponse")
	return R and R.Refresh
end

function ns.BuildIdeaMenu(root)
	root:CreateTitle("Clean Quest Log")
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
