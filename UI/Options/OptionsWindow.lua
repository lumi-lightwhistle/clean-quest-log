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

local function whole(v)
	return math.floor(v + 0.5)
end

local W = K.Win -- its parts, and how they move: OptionsTurn.lua
local panel
local pages = W.pages
local current = 1

----------------------------------------
-- Showing a page
----------------------------------------
-- Its name and note, in the window's head.
local function head(p)
	local f = CreateFrame("Frame", nil, W.ink)
	f:SetAllPoints()
	f.title = K.Text(f, O.font.title, p.name, O.x, O.head.mid, WHITE, A.text)
	f.sub = K.Text(f, O.font.sub, p.note, O.x + K.WordsW(f.title) + O.head.subGap, O.head.mid + 1, WHITE, A.cap)
	return f
end

-- Built on its first visit, with the levels the window's own parts have.
local function pageFrame(i)
	if not pages[i] then
		local p = ns.OPTION_PAGES[i]
		local page = K.Frame("Frame", p.low and W.strip or W.body, 0, 0, O.w, p.low and O.low.h or O.h)
		pages[i] = page
		page.head = not p.low and head(p) or nil
		page.Turn = K.Turns(page, panel, true)
		p.build(page)
		ns.LevelNew(page)
		if page.head then
			ns.LevelNew(page.head)
		end
	end
	return pages[i]
end

local function showPage(i, snap)
	local p = ns.OPTION_PAGES[i]
	K.Rest()
	K.Untip()
	local was = pages[current]
	current = i
	local page = pageFrame(i)
	if page.Tab and (snap or was ~= page) then
		page.Tab(1, true)
	end
	for _, list in ipairs({ panel.nav, panel.tabs }) do
		for n, b in ipairs(list) do
			b.on = n == i
		end
	end
	if page.head then
		panel.title, panel.sub = page.head.title, page.head.sub
	end
	W.Turn(i, snap)
	ns.MapChainRoom(p.low and O.low.h or 0)
	K.ShowLog(p.shows)
	K.Refresh()
	return page
end

----------------------------------------
-- The full window: the column, the head, the foot
----------------------------------------
-- A page's button: its words, a light under the pointer (`foot`: from its foot up).
local function navButton(parent, i, x, y, w, h, inset, size, foot)
	local p = ns.OPTION_PAGES[i]
	local b = K.Frame("Button", parent, x, y, w, h)
	b.x, b.y, b.w = x, y, w
	b.over = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.over:SetAllPoints()
	b.way = foot and "VERTICAL" or "HORIZONTAL" -- how its light fades out: W.DrawNav
	b.label = K.Text(b, size, p.name, inset, h / 2, WHITE, A.nav)
	b.hot = K.Hot(b, foot and W.DrawTabs or W.DrawNav)
	local function go()
		if current ~= i then
			showPage(i)
		end
	end
	K.Presses(b, go, go)
	return b
end

-- What lies on the name of the page on show, and glides to the next: its light, and a mark at its edge (`foot`: along its foot).
local function glide(parent, w, h, foot)
	local N, m = O.side, K.Frame("Frame", parent, 0, 0, w, h)
	local light = K.Free(m:CreateTexture(nil, "BACKGROUND"))
	light:SetAllPoints()
	K.Fade(light, foot and "VERTICAL" or "HORIZONTAL", OC.accent, A.navOn, 0)
	local mark = K.Free(K.Solid(m, "ARTWORK", OC.accent))
	if foot then
		mark:SetPoint("BOTTOMLEFT", P(O.low.mark), 0)
		mark:SetPoint("BOTTOMRIGHT", -P(O.low.mark), 0)
		mark:SetHeight(P(N.mark))
	else
		K.Put(mark, m, 0, N.markIn, N.mark, h - 2 * N.markIn)
	end
	return m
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
	local side = K.Frame("Frame", W.full, e, e, S.w + e, h)
	K.Put(K.Solid(side, "BACKGROUND", OC.side), side, 0, 0, S.w, h)
	K.Put(K.Solid(side, "BORDER", OC.sideLine), side, S.w, 0, e, h)
	line(side, 0, S.brand - e, S.w, OC.line)
	local on = K.Frame("Frame", W.ink, e, e, S.w + e, h)
	local name = K.Text(on, O.font.brand, "Clean Quest Log", nil, nil, OC.accent)
	name:ClearAllPoints()
	name:SetPoint("CENTER", on, "TOPLEFT", P(S.w / 2), -P((S.brand - e) / 2))
	for i, text in ipairs({ "WINDOW", "QUESTS AND MAP" }) do
		K.Text(on, O.font.cap, text, S.x - e, S.caps[i] - e, WHITE, A.cap)
	end
	W.mark = glide(on, S.w, S.navH)
	for i in ipairs(ns.OPTION_PAGES) do
		panel.nav[i] = navButton(on, i, 0, S.navs[i] - e, S.w, S.navH, S.x - e, O.font.nav)
	end
end

----------------------------------------
-- The buttons: Reset all settings, which asks first (its words "Click again to reset" until a second click, or a click elsewhere),
-- Undo, there while there is a change to take back, and Done
----------------------------------------
local function ask(on)
	local b = panel.reset
	b.asking = on
	pcall(on and b.RegisterEvent or b.UnregisterEvent, b, "GLOBAL_MOUSE_DOWN")
	b.text:SetText(on and "Click again to reset" or "Reset all settings")
	b.Lit(on)
end

local function done(parent, box)
	return K.Button(parent, "Done", box[1], box[2], box[3], box[4], true, O.font.done, 1, W.Go)
end

-- Left of Done (its box), `gap` before it.
local function undo(parent, box, gap)
	local b = K.Button(parent, "Undo", 0, box[2], 1, box[4], false, O.font.back, A.mid, K.Undo)
	local w = whole(K.WordsW(b.text)) + O.undo.pad
	K.Put(b, parent, box[1] - gap - w, box[2], w, box[4])
	b.See(false, true)
	local r = CreateFrame("Frame", nil, parent) -- drawn while the button isn't there
	r:SetSize(1, 1)
	r:SetPoint("TOPLEFT")
	function r:Refresh(snap)
		b.See(K.CanUndo(), snap)
	end
	K.Add(r, { label = "Undo" })
	return b
end

local function buildFoot()
	local B, e = O.foot, O.edge
	local foot = K.Frame("Frame", W.full, e, B.y, O.w - 2 * e, B.h)
	K.Fill(foot, OC.side, 1)
	line(foot, 0, 0, O.w - 2 * e, OC.footLine)
	local b = K.Button(W.ink, "Reset all settings", B.reset[1], B.btnY, B.reset[2], B.btnH, false, O.font.reset, A.reset, function(self)
		if not self.asking then
			ask(true)
			return
		end
		ask(false)
		K.Kept()
		K.Change({}, ns.ResetSettings) -- every setting, then the log and this window redrawn (ns.ApplyAllSettings)
		K.Refresh()
	end)
	panel.reset = b
	b:HookScript("OnHide", function()
		ask(false)
	end)
	b:SetScript("OnEvent", function(self)
		if not self:IsMouseOver() then
			ask(false)
		end
	end)
	W.hint = K.Text(W.ink, O.font.sub, "Point at a choice to try it. Click to keep it.", B.hint + e, B.y + B.h / 2, WHITE, A.note)
	local box = { B.done[1], B.btnY, B.done[2], B.btnH }
	panel.hint, panel.done, panel.undo = W.hint, done(W.ink, box), undo(W.ink, box, O.undo.gap)
end

-- Past the usual width, while the settings cover both sides of the map: the head's line and the foot go on.
local function buildMore()
	local f = CreateFrame("Frame", nil, W.full)
	W.more = f
	f:SetPoint("TOPLEFT", P(O.w - O.edge), 0)
	f:SetSize(1, P(O.h))
	f:Hide()
	local function strip(y, h, c)
		local t = K.Solid(f, "BORDER", c)
		t:SetPoint("TOPLEFT", 0, -P(y))
		t:SetPoint("TOPRIGHT", 0, -P(y))
		t:SetHeight(P(h))
	end
	strip(O.head.h, O.edge, OC.teal)
	strip(O.foot.y + O.edge, O.foot.h - O.edge, OC.side)
	strip(O.foot.y, O.edge, OC.footLine)
end

local function buildFull()
	local f = CreateFrame("Frame", nil, W.inner)
	W.full = f
	f:SetPoint("BOTTOMLEFT")
	f:SetSize(P(O.w), P(O.h))
	W.ink = CreateFrame("Frame", nil, f)
	W.ink:SetAllPoints()
	W.ink.raise = 2 -- over its grounds
	local glow = f:CreateTexture(nil, "BACKGROUND", nil, 1) -- a breath of teal at the foot
	K.Fade(glow, "VERTICAL", OC.glow, A.glow, 0)
	K.Put(glow, f, O.edge, O.h * 0.82, O.w - 2 * O.edge, O.h * 0.18 - O.edge)
	rule(f, O.head.x, O.edge + O.head.h - O.edge, O.w - O.head.x - O.edge)
	buildSide()
	buildFoot()
	buildMore()
	W.body = CreateFrame("Frame", nil, W.inner)
	W.body:SetAllPoints(f)
end

----------------------------------------
-- The low strip's bar
----------------------------------------
local function buildLow()
	local B, e = O.low, O.edge
	local f = K.Frame("Frame", W.inner, 0, 0, O.w, B.h)
	W.low = f
	W.lowInk = CreateFrame("Frame", nil, f)
	W.lowInk:SetAllPoints()
	W.lowInk.raise = 2
	local bar = K.Frame("Frame", f, e, e, O.w - 2 * e, B.bar)
	K.Fill(bar, OC.side, 1)
	rule(bar, 0, B.bar - e, O.w - 2 * e)
	local on = K.Frame("Frame", W.lowInk, e, e, O.w - 2 * e, B.bar)
	W.tab = glide(on, 1, B.bar - e, true)
	local x = B.x - e
	for i in ipairs(ns.OPTION_PAGES) do
		local b = navButton(on, i, x, 0, 10, B.bar - e, B.pad, O.font.strip, true)
		b.w = math.ceil(K.WordsW(b.label)) + 2 * B.pad
		K.Put(b, on, x, 0, b.w, B.bar - e)
		panel.tabs[i], x = b, x + b.w
	end
	done(W.lowInk, B.done)
	panel.undoLow = undo(W.lowInk, B.done, O.undo.low)
	W.strip = K.Frame("Frame", W.inner, 0, 0, O.w, B.h)
end

----------------------------------------
-- Making it, opening and shutting
----------------------------------------
-- It shuts: what went with it goes, once.
local open
function W.Left()
	if open then
		open = nil
		F.cog.Light(false)
		K.Rest()
		K.Untip()
		ns.MapChainRoom(0)
		K.ShowLog(nil) -- the log as the player left it
	end
end

local function hookShowHide(f)
	panel:SetScript("OnShow", function()
		open = true
		F.cog.Light(true)
		ns.EndEdit() -- one of the two at a time (UI/Edit/EditMode.lua)
		panel:SetScale(f:GetScale())
		K.CheckUndo()
		W.Come()
		showPage(current, true)
		ns.Stack(true)
	end)
	local function gone()
		W.Land()
		W.Left()
	end
	panel:SetScript("OnHide", gone)
	f:HookScript("OnHide", function() -- the log shut: this goes with it, and stays shut when the log opens again
		panel:Hide()
		gone() -- the whole UI hidden (Alt+Z): the panel's own OnHide may not run
	end)
end

local function create()
	local f = ns.frame
	-- A toplevel on UIParent, not the log's child: a child never draws above its window's strata here, and this lies over
	-- the docked map (ns.Stack raises it after the map).
	panel = CreateFrame("Frame", nil, UIParent)
	F.options = panel
	W.panel = panel
	panel.nav, panel.tabs = W.nav, W.tabs
	panel:SetToplevel(true)
	panel:SetFrameStrata(f:GetFrameStrata())
	panel:SetScale(f:GetScale())
	panel:EnableMouse(true) -- the map under it takes no click or wheel
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function() end)
	panel:Hide()
	K.Ground(panel)
	W.inner = CreateFrame("Frame", nil, panel)
	W.inner:SetAllPoints()
	W.Arm()
	buildFull()
	buildLow()
	hookShowHide(f)
	ns.SetTreeLevel(panel, f:GetFrameLevel() + 12)
end

-- The cog's click: opens the window over the map, or shuts it.
function ns.ToggleOptions()
	if not (ns.db and ns.frame) then
		return false
	end
	if not panel then
		create()
	end
	if open then
		W.Go()
	elseif panel:IsShown() then -- on its way out: here again
		panel:GetScript("OnShow")(panel)
	else
		panel:Show()
	end
	return true
end

-- The settings open at the page of that name, on its tab of that number: Edit mode's "More settings".
function ns.OpenOptions(name, tab)
	for i, p in ipairs(ns.OPTION_PAGES) do
		current = p.name == name and i or current
	end
	if not open then
		ns.ToggleOptions()
	else
		showPage(current)
	end
	local page = pages[current]
	if tab and page and page.Tab then
		page.Tab(tab, true)
		K.Refresh()
	end
end

-- Redraws every control (after a change made elsewhere: the header's buttons, a reset).
function ns.RefreshOptions()
	if panel and panel:IsShown() then
		K.Refresh()
	end
end
