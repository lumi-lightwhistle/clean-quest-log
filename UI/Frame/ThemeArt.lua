-- Clean Quest Log: the painted frame themes (THEMES-PLAN.md section 8): the theme table, the art layer over the
-- window (corners, baked rails, boss, plaque, crest, placed from Core/ThemeGeom.lua), and ns.ApplyTheme, which
-- switches between `classic` (today's frame, the default) and a painted theme at its detail level (Full / Trimmed).
-- Nothing is built while the theme is classic, so classic's frame tree is today's. The XP bar's painted look is
-- UI/Footer/XPBar.lua's (it asks ns.ThemeOn); the settings and setters are Settings/Settings.lua's.
local _, ns = ...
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
-- close box and the cog beside it, and the toast (the crest reaches above the window's top). The pane headers are
-- part of the panes: they stay under the art, as the panes mock draws them.
function ns.ThemeRaised()
	local f = ns.frame
	local out = {}
	for _, fr in ipairs({ F.chrome, f and f.TitleContainer, F.close, F.cog, F.toast }) do
		if fr then
			out[#out + 1] = fr
		end
	end
	return out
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

-- The pieces for the detail level; while the window is wide (build 2) its `wide` table overrides the pieces that
-- move or are baked longer (the right side +dx, the plaque, crest and boss +dx / 2, the top and bottom rails).
local function placeArt(id, detail)
	local g = ns.THEME_GEOM[id]
	local set = g[detail]
	local wide = ns.IsWide() and set.wide or {}
	for _, key in ipairs(g.order) do
		local p, t = wide[key] or set[key], F.themeParts[key]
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
-- levels, the frame ideas (the knots) and the XP bar follow. The art follows the window's width (ns.PlaceWide).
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
	ns.PlaceRing()
	if F.headTopLine then
		F.headTopLine:SetShown(not on) -- Classic's top line over the headers; a painted frame has its own
	end
	ns.ApplyFrameIdeas()
	if ns.M and ns.RenderXP then
		ns.RenderXP()
	end
	if ns.M and F.listHead then
		ns.RenderToolbar() -- the headers' centre line is the frame's (ns.HeadMid); RenderDrawer moves the pane's
		ns.RenderDrawer()
	end
end
