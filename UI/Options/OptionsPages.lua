-- Clean Quest Log: the settings window's pages in their order (24 Dec 2026, docs/decisions/settings.md): name, hint (what the window's
-- foot says meanwhile), high (how high the window is for it; none: as the map), shows (what the log shows beside it, a view of
-- OptionsShow.lua's) and build(page, its line here), called on its first visit. General, Quest page, Quest chain and Map are lists of
-- settings (a setting's row: Settings/Rows.lua); Theme: PageTheme.lua; Quest list: PageList.lua.
-- Nothing the log has a button for is here.
local _, ns = ...
local O = ns.Layout.opt
local K = ns.Opt

K.TRY = "Point at a choice to try it. Click to keep it."

----------------------------------------
-- What the pages are made of
----------------------------------------
-- Groups of settings, one under the other: groups = { { name, its settings } ... }.
local function groups(page, def)
	local T, y = O.first, O.first.head
	for _, g in ipairs(def.groups) do
		K.Head(page, 0, y, g[1])
		y = y + T.after
		for i, one in ipairs(g[2]) do
			K.Setting(page, y, one, i == #g[2])
			y = y + O.set.h
		end
		y = y + T.apart
	end
end

-- A few settings, the chain or the map in sight over them: rows.
local function low(page, def)
	for i, one in ipairs(def.rows) do
		K.Setting(page, O.rows + (i - 1) * O.set.h, one, i == #def.rows)
	end
end

-- What the foot says of a page about the chain: `own` (a function), or why there is none without Questie.
function K.ChainHint(page, own)
	K.Hint(page, function()
		return ns.Questie.Loaded() and own() or "Quest chains come from Questie."
	end)
end

local function chain(page, def)
	low(page, def)
	K.ChainHint(page, function()
		return def.hint
	end)
end

----------------------------------------
-- The pages. A setting: its name, or { its name, wide = how wide its choices are }
----------------------------------------
ns.OPTION_PAGES = {
	{ name = "General", hint = "Changes show at once.", build = groups, groups = {
		{ "Window", { { "mapSide", wide = 104 }, "scale", "xpShow" } },
		{ "Sounds", { "soundWindow", "soundFocus" } } } },
	{ name = "Theme", build = K.ThemePage },
	{ name = "Quest list", build = K.ListPage },
	{ name = "Quest page", hint = "Shown on an example quest until you leave this page.", shows = "example", build = groups, groups = {
		{ "Opening a quest", { { "swapMotion", wide = 92 } } },
		{ "Rewards", { "repMedal", "chooseStrong" } } } },
	{ name = "Quest chain", hint = "Shown on an example chain until you leave this page.", shows = "chain", build = chain, rows = {
		{ "mapChain", wide = 126 }, { "chainLine", wide = 126 }, { "chainRows", wide = { 116, 146, 116 } } } },
	{ name = "Map", hint = "Point at a choice to see what it does.", shows = "map", build = low, rows = {
		{ "mapIcons", wide = 126 }, "dimOthers" } },
}
for _, p in ipairs(ns.OPTION_PAGES) do
	p.high = p.rows and O.low + #p.rows * O.set.h
end
