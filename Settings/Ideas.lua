-- Clean Quest Log: the ideas (switches kept from the mock): the registry, what each re-applies and switching them live
-- (the settings window's switches, UI/Options/OptionsPages.lua). The switch writes db.ideas (Settings/ owns the saved
-- variables).
local _, ns = ...

----------------------------------------
-- The ideas (each defaults on; old saved switches for removed ideas are dropped at load: Title knots went 16 Dec 2026;
-- the settings review, 17 Dec 2026, took 11 more: Warm stone, Top light and Dark edges changed nothing on screen, and
-- Row light, Type icons, Ink rules, Edge burn, Chain path, Panel trim's corners, Search box and the gild are always
-- on: docs/decisions/settings.md)
----------------------------------------
ns.IDEAS = {
	{ key = "dropcap", label = "Drop cap", group = "in" },
}

function ns.Idea(key)
	return ns.db and ns.db.ideas[key] ~= false
end

----------------------------------------
-- What each idea redraws when it is switched
----------------------------------------
ns.IDEA_APPLY = {
	dropcap = { "RenderPage" },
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
