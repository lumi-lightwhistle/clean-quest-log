-- Clean Quest Log: the settings window (the cog, or /cql options; round 66, 23 Dec 2026, docs/decisions/settings.md): it opens
-- over the map, exactly, so the list or the quest beside it shows each change. Its pages stand in a column under "Window"
-- and "Quests and map"; for the pages about the map itself (Quest chain, Map) it drops to a low strip at the map's foot, the page
-- names along its top. Made on first use, each page on its first visit; a frame of UIParent's at the log's scale and
-- strata, over the docked map (ns.Stack), shut with the log: one Esc shuts both.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local WHITE = C.white

local panel, full, low
local pages = {}
local current = 1

----------------------------------------
-- Showing a page
----------------------------------------
local function lit(b, on)
	b.on = on
	b.fill:SetShown(on)
	b.mark:SetShown(on)
	K.Ink(b.label, on and OC.accent or WHITE, on and 1 or A.nav)
end

-- Built on its first visit, with the levels the window's own parts have.
local function pageFrame(i)
	if not pages[i] then
		local page = CreateFrame("Frame", nil, panel)
		page:SetAllPoints()
		pages[i] = page
		ns.OPTION_PAGES[i].build(page)
		ns.LevelNew(page)
	end
	return pages[i]
end

local function showPage(i)
	local p = ns.OPTION_PAGES[i]
	K.Rest()
	current = i
	local page = pageFrame(i)
	for n, f in pairs(pages) do
		f:SetShown(n == i)
	end
	full:SetShown(not p.low)
	low:SetShown(p.low or false)
	for n, b in ipairs(p.low and panel.tabs or panel.nav) do
		lit(b, n == i)
	end
	panel.title:SetText(p.name)
	panel.sub:SetText(p.note)
	panel.hint:SetShown(p.tries or false)
	panel.sub:SetPoint("LEFT", panel, "TOPLEFT", P(O.x + K.WordsW(panel.title) + O.head.subGap), -P(O.head.mid + 1))
	ns.PlaceOptions()
	ns.MapChainRoom(p.low and O.low.h or 0)
	K.ShowLog(p.shows)
	K.Refresh()
	return page
end

----------------------------------------
-- The full window: the column, the head, the foot
----------------------------------------
-- A page's button: its words, what lights it, a mark at its edge (`foot`: along its foot).
local function navButton(parent, i, x, y, w, h, inset, size, foot)
	local p = ns.OPTION_PAGES[i]
	local b = K.Frame("Button", parent, x, y, w, h)
	local dir = foot and "VERTICAL" or "HORIZONTAL"
	b.fill = b:CreateTexture(nil, "BACKGROUND")
	b.fill:SetAllPoints()
	K.Fade(b.fill, dir, OC.accent, A.navOn, 0)
	local over = b:CreateTexture(nil, "HIGHLIGHT")
	over:SetAllPoints()
	K.Fade(over, dir, OC.accent, A.hot, 0)
	b.mark = K.Solid(b, "ARTWORK", OC.accent)
	local N = O.side
	if foot then
		K.Put(b.mark, b, O.low.mark, h - N.mark, w - 2 * O.low.mark, N.mark)
	else
		K.Put(b.mark, b, 0, N.markIn, N.mark, h - 2 * N.markIn)
	end
	b.label = K.Text(b, size, p.name, inset, h / 2, WHITE, A.nav)
	b:SetScript("OnClick", function()
		if current ~= i then
			showPage(i)
		end
	end)
	return b
end

local function line(parent, x, y, w, c)
	return K.Put(K.Solid(parent, "BORDER", c), parent, x, y, w, O.edge)
end

-- Bronze to teal: the line under the head and the low bar.
local function rule(parent, x, y, w)
	line(parent, x, y, w * 0.35, OC.line)
	local t = parent:CreateTexture(nil, "BORDER")
	K.Fade(t, "HORIZONTAL", OC.line, 1, 1, OC.teal)
	K.Put(t, parent, x + w * 0.35, y, w * 0.65, O.edge)
end
K.Rule, K.Line = rule, line -- Edit mode's boxes too (UI/Edit/EditBox.lua)

-- The window's ground: its shadow, its fill and its edge.
function K.Ground(f, h)
	local shade = ns.Round(f, "BACKGROUND", -8, "CardShade", 27 / 64)
	ns.ShadeRound(shade, function()
		return 0, 0, 0, A.shadow
	end)
	ns.HangRound(shade, ns.Px(h or O.shadow), ns.Px(1.5 * (h or O.shadow)))
	K.Fill(f, OC.window, 1, "BACKGROUND", -7)
	local over = CreateFrame("Frame", nil, f) -- its edge, over all that is in it
	over:SetAllPoints()
	over.raise = 40
	K.Edge(over, OC.edge, 1, nil, nil, "OVERLAY")
end

local function buildSide()
	local S, e = O.side, O.edge
	local h = O.foot.y - e
	local side = K.Frame("Frame", full, e, e, S.w + e, h)
	K.Put(K.Solid(side, "BACKGROUND", OC.side), side, 0, 0, S.w, h)
	K.Put(K.Solid(side, "BORDER", OC.sideLine), side, S.w, 0, e, h)
	line(side, 0, S.brand - e, S.w, OC.line)
	local name = K.Text(side, O.font.brand, "Clean Quest Log", nil, nil, OC.accent)
	name:ClearAllPoints()
	name:SetPoint("CENTER", side, "TOPLEFT", P(S.w / 2), -P((S.brand - e) / 2))
	for i, text in ipairs({ "WINDOW", "QUESTS AND MAP" }) do
		K.Text(side, O.font.cap, text, S.x - e, S.caps[i] - e, WHITE, A.cap)
	end
	for i in ipairs(ns.OPTION_PAGES) do
		panel.nav[i] = navButton(side, i, 0, S.navs[i] - e, S.w, S.navH, S.x - e, O.font.nav)
	end
end

----------------------------------------
-- Reset all settings: asks first, its words "Click again to reset" until a second click, or a click elsewhere
----------------------------------------
local function ask(on)
	local b = panel.reset
	b.asking = on
	pcall(on and b.RegisterEvent or b.UnregisterEvent, b, "GLOBAL_MOUSE_DOWN")
	b.text:SetText(on and "Click again to reset" or "Reset all settings")
	K.Ink(b.text, on and OC.accent or WHITE, on and 1 or A.reset)
	K.Recolor(b.edges, on and OC.accent or WHITE, on and A.done or A.btn)
end

local function done(parent, box, h)
	return K.Button(parent, "Done", box[1], box[2], box[3], h, true, O.font.done, 1, function()
		panel:Hide()
	end)
end

local function buildFoot()
	local B, e = O.foot, O.edge
	local foot = K.Frame("Frame", full, e, B.y, O.w - 2 * e, B.h)
	K.Fill(foot, OC.side, 1)
	line(foot, 0, 0, O.w - 2 * e, OC.footLine)
	local b = K.Button(full, "Reset all settings", B.reset[1], B.btnY, B.reset[2], B.btnH, false, O.font.reset, A.reset, function(self)
		if not self.asking then
			ask(true)
			return
		end
		ask(false)
		ns.ResetSettings() -- every setting, then the log and this window redrawn (ns.ApplyAllSettings)
	end)
	panel.reset = b
	b:SetScript("OnHide", function()
		ask(false)
	end)
	b:SetScript("OnEvent", function(self)
		if not self:IsMouseOver() then
			ask(false)
		end
	end)
	panel.hint = K.Text(foot, O.font.sub, "Point at a choice to try it. Click to keep it.", B.hint, B.h / 2, WHITE, A.note)
	panel.done = done(full, { B.done[1], B.btnY, B.done[2] }, B.btnH)
end

local function buildFull()
	full = CreateFrame("Frame", nil, panel)
	full:SetAllPoints()
	local glow = full:CreateTexture(nil, "BACKGROUND", nil, 1) -- a breath of teal at the foot
	K.Fade(glow, "VERTICAL", OC.glow, A.glow, 0)
	K.Put(glow, full, O.edge, O.h * 0.82, O.w - 2 * O.edge, O.h * 0.18 - O.edge)
	local H = O.head
	panel.title = K.Text(full, O.font.title, "", O.x, H.mid, WHITE, A.text)
	panel.sub = K.Text(full, O.font.sub, "", O.x, H.mid, WHITE, A.cap)
	rule(full, H.x, O.edge + H.h - O.edge, O.w - H.x - O.edge)
	buildSide()
	buildFoot()
end

----------------------------------------
-- The low strip's bar
----------------------------------------
local function buildLow()
	local B, e = O.low, O.edge
	low = CreateFrame("Frame", nil, panel)
	low:SetAllPoints()
	local bar = K.Frame("Frame", low, e, e, O.w - 2 * e, B.bar)
	K.Fill(bar, OC.side, 1)
	rule(bar, 0, B.bar - e, O.w - 2 * e)
	local x = B.x - e
	for i in ipairs(ns.OPTION_PAGES) do
		local b = navButton(bar, i, x, 0, 10, B.bar - e, B.pad, O.font.strip, true)
		local w = math.ceil(K.WordsW(b.label)) + 2 * B.pad
		K.Put(b, bar, x, 0, w, B.bar - e)
		K.Put(b.mark, b, B.mark, B.bar - e - O.side.mark, w - 2 * B.mark, O.side.mark)
		panel.tabs[i], x = b, x + w
	end
	done(low, B.done, B.done[4])
end

----------------------------------------
-- Making it, opening and shutting
----------------------------------------
local function hookShowHide(f)
	panel:SetScript("OnShow", function()
		F.cog.Light(true)
		ns.EndEdit() -- one of the two at a time (UI/Edit/EditMode.lua)
		panel:SetScale(f:GetScale())
		showPage(current)
		ns.Stack(true)
	end)
	panel:SetScript("OnHide", function()
		F.cog.Light(false)
		K.Rest()
		ns.MapChainRoom(0)
		K.ShowLog(nil) -- the log as the player left it
		GameTooltip_Hide()
	end)
	f:HookScript("OnHide", function() -- the log shut: this goes with it, and stays shut when the log opens again
		panel:Hide()
		F.cog.Light(false) -- the whole UI hidden (Alt+Z): the panel's own OnHide may not run
	end)
end

local function create()
	local f = ns.frame
	-- A toplevel on UIParent, not the log's child: a child never draws above its window's strata here, and this lies over
	-- the docked map (ns.Stack raises it after the map).
	panel = CreateFrame("Frame", nil, UIParent)
	F.options = panel
	panel.nav, panel.tabs = {}, {}
	panel:SetToplevel(true)
	panel:SetFrameStrata(f:GetFrameStrata())
	panel:SetScale(f:GetScale())
	panel:EnableMouse(true) -- the map under it takes no click or wheel
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function() end)
	panel:Hide()
	K.Ground(panel)
	buildFull()
	buildLow()
	hookShowHide(f)
	ns.SetTreeLevel(panel, f:GetFrameLevel() + 12)
end

-- Over the map, from the window's metal to the gold of the seam beside the list, or along its foot (UI/Frame/Mode.lua calls it
-- whenever the map moves in the window).
function ns.PlaceOptions()
	local m = L.mmBox and L.mmBox.map
	if not (panel and m) then
		return
	end
	local h = low:IsShown() and O.low.h or O.h
	panel:SetSize(P(O.w), P(h))
	panel:ClearAllPoints()
	panel:SetPoint("BOTTOMLEFT", ns.frame, "TOPLEFT", ns.U(m.x) + P(L.mmBox.side == "left" and 0 or 1), -ns.U(m.y + m.h) - P(1))
end

-- The cog's click: opens the window over the map, or shuts it.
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

-- The settings open at the page of that name, on its tab of that number: Edit mode's "More settings".
function ns.OpenOptions(name, tab)
	for i, p in ipairs(ns.OPTION_PAGES) do
		current = p.name == name and i or current
	end
	if not (panel and panel:IsShown()) then
		ns.ToggleOptions()
	else
		showPage(current)
	end
	local page = pages[current]
	if tab and page and page.Tab then
		page.Tab(tab)
		K.Refresh()
	end
end

-- Redraws every control (after a change made elsewhere: the header's buttons, a reset).
function ns.RefreshOptions()
	if panel and panel:IsShown() then
		K.Refresh()
	end
end
