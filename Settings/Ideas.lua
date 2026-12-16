-- Clean Quest Log: the 13 ideas: the registry, what each re-applies and switching them live (the settings window's
-- switches, UI/Options/OptionsPages.lua). The switch writes db.ideas (Settings/ owns the saved variables).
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
-- What each idea redraws when it is switched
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
