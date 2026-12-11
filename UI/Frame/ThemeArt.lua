-- Clean Quest Log: the painted frame themes (THEMES-PLAN.md section 8): the theme table, the art layer over the
-- window (corners, baked rails, boss, plaque, crest, placed from Core/ThemeGeom.lua), and ns.ApplyTheme, which
-- switches between `classic` (today's frame, the default) and a painted theme at its detail level (Full / Trimmed).
-- Nothing is built while the theme is classic, so classic's frame tree is today's. The XP bar's painted look is
-- UI/Footer/XPBar.lua's (it asks ns.ThemeOn); the settings and setters are Settings/Settings.lua's.
local _, ns = ...
local L = ns.Layout
local F = ns.F

------------------------------------------------------------------------------------------------------------------------
-- The themes: id -> name and texture folder; `order` is the cog menu's
------------------------------------------------------------------------------------------------------------------------
ns.THEMES = {
	order = { "classic", "default" },
	classic = { name = "Classic" },
	default = { name = "Default", dir = ns.MEDIA .. "Themes\\default\\" },
}

-- Each piece's draw layer and sub-layer, in the mock's order: rails, boss, corners, plaque, crest.
local LAYER = {
	rail_top = { "BORDER", 0 }, rail_bottom = { "BORDER", 1 }, rail_left = { "BORDER", 2 },
	rail_right = { "BORDER", 3 }, bottom_boss = { "ARTWORK", 0 }, corner_tl = { "ARTWORK", 1 },
	corner_tr = { "ARTWORK", 1 }, corner_bl = { "ARTWORK", 1 }, corner_br = { "ARTWORK", 1 },
	title_plaque = { "OVERLAY", 0 }, title_crest = { "OVERLAY", 1 },
}

------------------------------------------------------------------------------------------------------------------------
-- The picked theme
------------------------------------------------------------------------------------------------------------------------
-- The saved theme id and detail ("classic" / "full" when unknown, as ns.LoadSettings keeps them).
function ns.Theme()
	local db = ns.db or {}
	local id = (ns.THEMES[db.theme] and db.theme ~= "order") and db.theme or "classic"
	local detail = db.themeDetail == "trimmed" and "trimmed" or "full"
	return id, detail
end

-- True when a painted theme is picked.
function ns.ThemeOn()
	return (ns.Theme()) ~= "classic"
end

-- A painted theme's texture path; nil for classic.
function ns.ThemeTex(name)
	local t = ns.THEMES[(ns.Theme())]
	return t and t.dir and (t.dir .. name) or nil
end

-- The frames a painted theme lifts over its art (ns.ApplyLevels): the title chrome and the template's title, the
-- close box, the toolbar and the toast (the crest reaches above the window's top).
function ns.ThemeRaised()
	local f = ns.frame
	local out = {}
	for _, fr in ipairs({ F.chrome, f and f.TitleContainer, F.close, F.all, F.pill, F.search, F.cog, F.toast }) do
		if fr then
			out[#out + 1] = fr
		end
	end
	return out
end

-- How far right the closed drawer's tab moves in a painted theme: from today's place (2 under the window's right
-- edge) to 2 under the painted frame's edge beside it (THEMES-PLAN.md 8.3). 0 in classic.
function ns.ThemeTabShift()
	local id, detail = ns.Theme()
	local g = ns.THEME_GEOM[id]
	if not g then
		return 0
	end
	return math.max(0, g[detail].tabEdge - L.win.w)
end

------------------------------------------------------------------------------------------------------------------------
-- Building (the first time a painted theme is applied) and placing
------------------------------------------------------------------------------------------------------------------------
function ns.BuildThemeArt()
	local f = ns.frame
	local art = CreateFrame("Frame", nil, f)
	F.themeArt = art
	art:SetAllPoints(f)
	art:EnableMouse(false)
	F.themeParts = {}
	for _, key in ipairs(ns.THEME_GEOM.default.order) do
		local lay = LAYER[key]
		F.themeParts[key] = art:CreateTexture(nil, lay[1], nil, lay[2])
	end
	art:Hide()
end

local function placeArt(id, detail)
	local g = ns.THEME_GEOM[id]
	local set = g[detail]
	for _, key in ipairs(g.order) do
		local p, t = set[key], F.themeParts[key]
		t:SetTexture(ns.THEMES[id].dir .. p.tex)
		local b = p.box
		ns.Place(t, ns.frame, b[1], b[2], b[3], b[4])
		if p.mirror then
			t:SetTexCoord(1, 0, 0, 1)
		else
			t:SetTexCoord(0, 1, 0, 1)
		end
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Applying (at build, from App/Boot.lua, and on every change in the cog menu)
------------------------------------------------------------------------------------------------------------------------
-- Shows the picked theme: a painted one builds its art the first time, places it for the detail level and hides the
-- template's NineSlice (its gild is drawn inside it); classic hides the art and shows the NineSlice again. Then the
-- levels, the frame ideas (the knots), the drawer's tab and the XP bar follow.
function ns.ApplyTheme()
	local f = ns.frame
	if not f then
		return
	end
	local id, detail = ns.Theme()
	local on = id ~= "classic"
	if not on and not F.themeArt then
		return -- classic and never painted: today's frame, untouched
	end
	if on then
		if not F.themeArt then
			ns.BuildThemeArt()
		end
		placeArt(id, detail)
	end
	if F.themeArt then
		F.themeArt:SetShown(on)
	end
	if f.NineSlice then
		f.NineSlice:SetShown(not on)
	end
	ns.ApplyLevels()
	ns.ApplyFrameIdeas()
	if F.drawerState and ns.PlaceDrawer then
		ns.PlaceDrawer()
	end
	if ns.M and ns.RenderXP then
		ns.RenderXP()
	end
end
