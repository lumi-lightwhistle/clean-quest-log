-- Clean Quest Log: the settings window (the cog, or /cql options): Clean Quest Tracker's own settings window (its
-- UI/Options.lua), docked beside the log and as tall as it (the user's pick, 15 Dec 2026). The side column lists the
-- pages under "Window" and "Parts", the open page's section links under its button (the Show sections switch at the
-- column's foot); the top bar the page's name; the foot Reset to defaults (a second click confirms) and Done. Made on
-- first use as a child of the log, so it shows, hides and scales with it: one Esc shuts both (ns.Stack's one piece).
-- Each page and its section links are built on the page's first visit (ensurePage; SP6, 16 Dec 2026).
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt

local panel, scroll, child, thumb, title, note
local nav, pages = {}, {}
local current, jumped = 1, nil
local WHITE = C.white

----------------------------------------
-- The page and its section links
----------------------------------------
local function offset()
	return scroll:GetVerticalScroll() / L.k
end

local function range()
	return scroll:GetVerticalScrollRange() / L.k
end

-- The lit link: the last section whose label is at or above the view's top (the last one at the page's end), or the
-- one last clicked until the page is scrolled by hand.
local function litSections()
	local links = nav[current] and nav[current].links
	if not links or not ns.ShowSections() then
		return
	end
	local top, max = offset(), range()
	local lit = 1
	for i, link in ipairs(links) do
		if link.offset <= top + 8 then
			lit = i
		end
	end
	if max > 1 and top >= max - 2 then
		lit = #links
	end
	lit = jumped or lit
	for i, link in ipairs(links) do
		local on = i == lit
		link.tick:SetShown(on)
		local c = on and OC.accent or WHITE
		link.label:SetTextColor(c[1], c[2], c[3], on and 1 or OC.note)
	end
end

local function placeThumb()
	litSections()
	local max = range()
	thumb:SetShown(max > 1)
	if max <= 1 then
		return
	end
	local view = scroll:GetHeight() / L.k
	local size = math.max(O.thumb.min, view * view / (view + max))
	thumb:SetHeight(U(size))
	thumb:ClearAllPoints()
	thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", U(O.thumb.x), -U((view - size) * offset() / max))
end

local function setOffset(v)
	v = math.max(0, math.min(range(), v))
	scroll:SetVerticalScroll(U(v))
	placeThumb()
	return v
end

-- The page glides there as the wheel does (ns.Glide).
local function glideTo(v)
	ns.Glide("options", offset, setOffset, v - offset(), range(), O.glide)
end

----------------------------------------
-- The side column: page buttons, the open page's section links (Show sections on), the group labels
----------------------------------------
local function layoutNav()
	local N = O.nav
	local y, group = O.top + N.y, nil
	for i, b in ipairs(nav) do
		if b.group ~= group then
			if group then
				y = y + N.gapG
			end
			group = b.group
			b.groupLabel:ClearAllPoints()
			b.groupLabel:SetPoint("BOTTOMLEFT", panel.side, "TOPLEFT", U(N.groupX), -U(y + N.group - N.groupB))
			y = y + N.group + (N.step - N.h)
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", 0, -U(y))
		y = y + N.step
		local links = b.links
		if links then
			local open = ns.ShowSections() and i == current
			links.guide:SetShown(open)
			for _, link in ipairs(links) do
				link:SetShown(open)
				if open then
					link:ClearAllPoints()
					link:SetPoint("TOPLEFT", 0, -U(y))
					y = y + N.link
				end
			end
			if open then
				y = y + N.after
			end
		end
	end
end

local buildPage, sectionLinks

-- A page is built on its first visit (its rows, then its section links), not all 8 at the first cog click, and
-- takes the levels the window's tree rule gave the rest at create (ns.LevelNew). Returns the index of its first new
-- row in K.controls, or nil when it was built already.
local function ensurePage(i)
	if pages[i] then
		return nil
	end
	local first = #K.controls + 1
	pages[i] = buildPage(ns.OPTION_PAGES[i])
	ns.LevelNew(pages[i])
	if #pages[i].sections > 1 then
		nav[i].links = sectionLinks(panel.side, pages[i].sections)
	end
	return first
end

-- shown: the window's own OnShow, which redraws every row next; a page button redraws only the rows it just built.
local function showPage(i, shown)
	current, jumped = i, nil
	ns.StopGlide("options")
	local first = ensurePage(i)
	if first and not shown then
		for n = first, #K.controls do
			K.controls[n]:Refresh()
		end
	end
	layoutNav()
	for n, page in pairs(pages) do
		page:SetShown(n == i)
	end
	child:SetHeight(U(pages[i].height))
	scroll:SetVerticalScroll(0)
	local P = ns.OPTION_PAGES[i]
	title:SetText(P.name)
	note:SetText(P.note or "")
	for n, b in ipairs(nav) do
		local on = n == i
		b.fill:SetShown(on)
		b.accent:SetShown(on)
		local c = on and OC.accent or WHITE
		b.label:SetTextColor(c[1], c[2], c[3], on and 1 or OC.navText)
	end
	K.Light(nil)
	C_Timer.After(0, placeThumb)
end

function buildPage(P)
	local page = CreateFrame("Frame", nil, child)
	page:SetPoint("TOPLEFT")
	page:SetSize(U(K.pageW), U(1))
	page.y, page.sections = 0, {}
	if P.questieNote and not ns.Questie.Loaded() then
		K.Build(page, { kind = "inset", notice = true, parts = { { "text", P.questieNote } } })
		page.y = page.y + O.groupLabel.gap
	end
	for _, g in ipairs(P.groups) do
		K.Group(page, g.t, g.side)
		for _, spec in ipairs(g.rows) do
			K.Build(page, spec)
		end
	end
	page.height = page.y + O.gap
	page:SetHeight(U(page.height))
	return page
end

function sectionLinks(side, sections)
	local N = O.nav
	local links = {}
	for i, s in ipairs(sections) do
		local link = CreateFrame("Button", nil, side)
		link:SetSize(U(O.side - 1), U(N.link))
		K.Solid(link, "HIGHLIGHT", WHITE, A.linkHover):SetAllPoints()
		link.label = K.Text(link, O.font.link, OC.note)
		link.label:SetPoint("LEFT", U(N.linkX), 0)
		link.label:SetWidth(U(O.side - 1 - N.linkX - N.linkEnd))
		link.label:SetText(s.title)
		link.tick = K.Solid(link, "ARTWORK", OC.accent)
		link.tick:SetSize(U(N.tick), U(N.link - 2 * N.tickIn))
		link.tick:SetPoint("LEFT", U(N.tickX), 0)
		link.offset = s.offset
		link:SetScript("OnClick", function()
			jumped = i
			glideTo(s.offset)
			litSections()
		end)
		link:Hide()
		links[i] = link
	end
	links.guide = K.Solid(side, "BORDER", OC.accent, A.guide)
	links.guide:SetWidth(U(1))
	links.guide:SetPoint("TOPLEFT", links[1], "TOPLEFT", U(N.guideX), -U(N.guideIn))
	links.guide:SetPoint("BOTTOMLEFT", links[#links], "BOTTOMLEFT", U(N.guideX), U(N.guideIn))
	links.guide:Hide()
	return links
end

-- Show sections: the small switch at the column's foot (db.showSections); Reset puts it back with the rest.
local function sectionsSwitch(side)
	local N = O.nav
	local r = CreateFrame("Button", nil, side)
	r:SetPoint("BOTTOMLEFT")
	r:SetPoint("BOTTOMRIGHT", -U(1), 0)
	r:SetHeight(U(N.pin))
	local rule = K.Solid(r, "BORDER", OC.accent, A.pinRule)
	rule:SetPoint("TOPLEFT")
	rule:SetPoint("TOPRIGHT")
	rule:SetHeight(U(1))
	K.Solid(r, "HIGHLIGHT", WHITE, A.linkHover):SetAllPoints()
	local label = K.Text(r, O.font.pin, OC.note)
	label:SetPoint("LEFT", U(N.pinX), 0)
	label:SetText("Show sections")
	local sw = K.Pill(r, O.pinPill)
	sw:SetPoint("RIGHT", -U(N.pinR), 0)
	local function flip()
		ns.SetShowSections(not ns.ShowSections())
		r:Refresh()
	end
	r:SetScript("OnClick", flip)
	sw:SetScript("OnClick", flip)
	function r:Refresh()
		sw:SetOn(ns.ShowSections() and true or false)
		layoutNav()
		litSections()
	end
	K.controls[#K.controls + 1] = r
end

local function buildSide()
	local N = O.nav
	local side = CreateFrame("Frame", nil, panel)
	panel.side = side
	side:SetPoint("TOPLEFT", U(1), -U(1))
	side:SetPoint("BOTTOMLEFT", U(1), U(O.foot))
	side:SetWidth(U(O.side))
	K.Solid(side, "BACKGROUND", OC.side, 1, 1):SetAllPoints()
	local edge = K.Solid(side, "BORDER", OC.accent, A.sideEdge)
	edge:SetPoint("TOPRIGHT")
	edge:SetPoint("BOTTOMRIGHT")
	edge:SetWidth(U(1))
	local rule = K.Solid(side, "BORDER", OC.accent, A.rule)
	rule:SetPoint("TOPLEFT", 0, -U(O.top))
	rule:SetPoint("TOPRIGHT", 0, -U(O.top))
	rule:SetHeight(U(1))
	local name = K.Text(side, O.font.brand, 1, OC.accent)
	name:SetText("Clean Quest Log")
	name:SetPoint("TOP", side, "TOPLEFT", U((O.side - 1) / 2), -U(O.brand.y))
	local meta = C_AddOns and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
	local version = K.Text(side, O.font.version, OC.label)
	version:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -U(O.brand.gap))
	version:SetText(meta and meta("CleanQuestLog", "Version") or "")
	local labels = {}
	for i, P in ipairs(ns.OPTION_PAGES) do
		local b = CreateFrame("Button", nil, side)
		b:SetSize(U(O.side - 1), U(N.h))
		b.fill = b:CreateTexture(nil, "BACKGROUND", nil, 2)
		b.fill:SetAllPoints()
		K.Fade(b.fill, "HORIZONTAL", OC.accent, A.navFill, 0)
		b.accent = K.Solid(b, "ARTWORK", OC.accent)
		b.accent:SetPoint("TOPLEFT", 0, -U(N.accentIn))
		b.accent:SetPoint("BOTTOMLEFT", 0, U(N.accentIn))
		b.accent:SetWidth(U(N.accent))
		K.Solid(b, "HIGHLIGHT", WHITE, A.navHover):SetAllPoints()
		b.label = K.Text(b, O.font.nav, OC.navText)
		b.label:SetPoint("LEFT", U(N.x), 0)
		b.label:SetText(P.name)
		b:SetScript("OnClick", function()
			showPage(i)
		end)
		b.group = P.group
		if not labels[P.group] then
			labels[P.group] = K.Text(side, O.font.group, OC.label)
			labels[P.group]:SetText(P.group == "window" and "WINDOW" or "PARTS")
		end
		b.groupLabel = labels[P.group]
		nav[i] = b
	end
	sectionsSwitch(side)
end

----------------------------------------
-- Building, docking, opening
----------------------------------------
local function buildScroll() -- the pages' scroll frame beside the side column, its wheel and its thumb
	scroll = CreateFrame("ScrollFrame", nil, panel)
	scroll:SetPoint("TOPLEFT", U(O.side + 1 + O.pad), -U(O.top + O.gap))
	scroll:SetPoint("BOTTOMRIGHT", -U(O.pad + O.bar - 1), U(O.foot + O.footGap))
	scroll:SetClipsChildren(true)
	child = CreateFrame("Frame", nil, scroll)
	child:SetSize(U(K.pageW), U(1))
	scroll:SetScrollChild(child)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta)
		jumped = nil
		ns.Glide("options", offset, setOffset, -delta * O.wheel, range(), O.glide)
	end)
	scroll:SetScript("OnSizeChanged", function()
		placeThumb()
	end)
	thumb = K.Solid(panel, "ARTWORK", OC.accent, A.thumb)
	thumb:SetWidth(U(O.thumb.w))
	thumb:Hide()
end

-- Shown: beside the log at its scale, the page redrawn, raised; hidden: no row left lit; shut with the log.
local function hookShowHide(f)
	panel:SetScript("OnShow", function()
		panel:SetScale(f:GetScale())
		ns.PlaceOptions()
		showPage(current, true)
		K.Refresh()
		ns.Stack(true)
	end)
	panel:SetScript("OnHide", function()
		ns.StopGlide("options")
		for _, r in ipairs(K.controls) do -- a row under the pointer gets no OnLeave as the window shuts
			if r.tint then
				r.tint:Hide()
				r.edge:Hide()
			end
		end
		K.Light(nil)
		GameTooltip_Hide()
	end)
	f:HookScript("OnHide", function() -- the log shut: this goes with it, and stays shut when the log opens again
		panel:Hide()
	end)
end

local function create()
	local f = ns.frame
	-- A toplevel on UIParent, not the log's child: a child never draws above its window's strata here, and where this
	-- overlaps the log (no room either side) it must sit over the docked map (ns.Stack raises it after the map).
	panel = CreateFrame("Frame", nil, UIParent)
	F.options = panel
	panel:SetToplevel(true)
	panel:SetFrameStrata(f:GetFrameStrata())
	panel:SetScale(f:GetScale())
	panel:SetWidth(U(O.w))
	panel:EnableMouse(true)
	panel:Hide()
	K.Solid(panel, "BACKGROUND", OC.window, A.win):SetAllPoints()
	K.Outline(panel, OC.accent, A.outline, "OVERLAY")
	for _, corner in ipairs({ "BOTTOMLEFT", "BOTTOMRIGHT" }) do -- the teal rim light in the lower corners
		local glow = panel:CreateTexture(nil, "BORDER")
		glow:SetSize(U(O.glow.w), U(O.glow.h))
		glow:SetPoint(corner, corner == "BOTTOMLEFT" and U(1) or -U(1), U(1))
		K.Fade(glow, "VERTICAL", OC.teal, A.glow, 0)
	end
	buildScroll()
	buildSide()
	title, note = K.BuildBars(panel)
	panel.nav, panel.title, panel.scroll = nav, title, scroll
	hookShowHide(f)
	ns.SetTreeLevel(panel, f:GetFrameLevel() + 12)
end

-- The cog's click: opens the window beside the log, or shuts it.
function ns.ToggleOptions()
	if not (ns.db and ns.frame) then
		return false
	end
	if not panel then
		create()
	end
	panel:SetShown(not panel:IsShown())
	return true
end

-- Redraws every control (after a change made elsewhere, ns.ApplyAllSettings).
function ns.RefreshOptions()
	jumped = nil
	if panel and panel:IsShown() then
		K.Refresh()
		layoutNav()
		placeThumb()
	end
end
