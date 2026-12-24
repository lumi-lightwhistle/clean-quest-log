-- Clean Quest Log: the settings window (the cog, or /cql options; docs/decisions/settings.md): it opens over the map, exactly, so the
-- list or the quest beside it shows each change. The pages' names stand along its top, Undo and Done beside them; what the page
-- says of itself and Reset all settings along its foot. For what is about the map or the chain it is only as high as its settings,
-- so that is in sight over it (24 Dec 2026). Made on first use, each page on its first visit; a frame of UIParent's at the log's scale
-- and strata, over the docked map (ns.Stack), shut with the log: one Esc shuts both.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local WHITE = C.white

local W = K.Win -- its parts, and how they move: OptionsTurn.lua
local panel
local current = 1 -- the page it opens on: the one it was left on

----------------------------------------
-- Showing a page
----------------------------------------
-- What is on show has the height it needs, and the log beside it shows what it is about.
function W.Settle(snap)
	local h = W.Says("high") or O.h
	W.High(h, snap)
	ns.MapChainRoom(h < O.h and h or 0)
	K.ShowLog(W.Says("shows"))
	K.Refresh()
end

local function showPage(i, snap)
	K.Rest()
	K.Untip()
	current = i
	W.body.box.Open(i, snap)
	W.Mark(i, snap)
	W.Settle(snap)
end

----------------------------------------
-- The bar: the pages' names
----------------------------------------
local function line(parent, x, y, w, c)
	return K.Put(K.Solid(parent, "BORDER", c), parent, x, y, w, O.edge)
end

-- Bronze to teal: the line under the bar; returns its far part.
local function rule(parent, x, y, w)
	line(parent, x, y, w * 0.35, OC.line)
	local t = parent:CreateTexture(nil, "BORDER")
	K.Fade(t, "HORIZONTAL", OC.line, 1, 1, OC.teal)
	return K.Put(t, parent, x + w * 0.35, y, w * 0.65, O.edge)
end
K.Rule, K.Line = rule, line -- Edit mode's boxes too (UI/Edit/EditBox.lua)

-- Page i's: its words, a light under the pointer from its foot up.
local function nameButton(i, x)
	local B, h = O.bar, O.bar.h - O.edge
	local b = K.Frame("Button", W.bar, x, 0, 10, h)
	b.over = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.over:SetAllPoints()
	b.label = K.Text(b, O.font.strip, ns.OPTION_PAGES[i].name, B.pad, h / 2, WHITE, A.nav)
	b.x, b.w = x, math.ceil(K.WordsW(b.label)) + 2 * B.pad
	K.Put(b, W.bar, x, 0, b.w, h)
	b.hot = K.Hot(b, W.DrawNames)
	local function go()
		if current ~= i then
			showPage(i)
		end
	end
	K.Presses(b, go, go)
	return b
end

-- What lies on the name of the page on show, and glides to the next: its light, and a mark along its foot.
local function glide()
	local B = O.bar
	local m = K.Frame("Frame", W.bar, 0, 0, 1, B.h - O.edge)
	local light = K.Free(m:CreateTexture(nil, "BACKGROUND"))
	light:SetAllPoints()
	K.Fade(light, "VERTICAL", OC.accent, A.navOn, 0)
	local mark = K.Free(K.Solid(m, "ARTWORK", OC.accent))
	mark:SetPoint("BOTTOMLEFT", P(B.mark), 0)
	mark:SetPoint("BOTTOMRIGHT", -P(B.mark), 0)
	mark:SetHeight(P(B.line))
	return m
end

-- A strip as wide as the window is, along its top or its foot: h high, darker.
local function strip(foot, h)
	local f = CreateFrame("Frame", nil, W.inner)
	local at = foot and "BOTTOM" or "TOP"
	f:SetPoint(at .. "LEFT")
	f:SetPoint(at .. "RIGHT")
	f:SetHeight(P(h))
	K.Fill(f, OC.side, 1)
	return f
end

local function buildBar()
	local B = O.bar
	W.bar = strip(false, B.h)
	rule(W.bar, 0, B.h - O.edge, O.w):SetPoint("TOPRIGHT", W.bar, "TOPRIGHT", 0, -P(B.h - O.edge)) -- on, where the settings are wider
	W.mark = glide()
	local x = O.edge
	for i in ipairs(ns.OPTION_PAGES) do
		W.names[i] = nameButton(i, x)
		x = x + W.names[i].w
	end
	panel.nav = W.names
	panel.done = K.Button(W.bar, "Done", B.done[1], B.y, B.done[2], B.btnH, true, O.font.done, 1, W.Go)
	local undo = K.Button(W.bar, "Undo", B.undo[1], B.y, B.undo[2], B.btnH, false, O.font.back, A.mid, K.Undo)
	undo.See(false, true)
	panel.undo = undo
	K.Live(W.bar, "Undo", function(snap) -- drawn while the button isn't there
		undo.See(K.CanUndo(), snap)
	end)
end

----------------------------------------
-- The foot: Reset all settings, which asks first: its words "Click again to reset" until a second click, or a click elsewhere
----------------------------------------
local function ask(on)
	local b = panel.reset
	b.asking = on
	pcall(on and b.RegisterEvent or b.UnregisterEvent, b, "GLOBAL_MOUSE_DOWN")
	b.text:SetText(on and "Click again to reset" or "Reset all settings")
	b.Lit(on)
end

local function buildFoot()
	local B = O.foot
	W.foot = strip(true, B.h)
	local top = K.Solid(W.foot, "BORDER", OC.footLine)
	top:SetPoint("TOPLEFT")
	top:SetPoint("TOPRIGHT")
	top:SetHeight(P(O.edge))
	local words = CreateFrame("Frame", nil, W.foot) -- what the pages say (K.Stack)
	words:SetAllPoints()
	local b = K.Button(W.foot, "Reset all settings", B.reset[1], B.mid - B.btnH / 2, B.reset[2], B.btnH, false, O.font.back, A.reset, function(self)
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
	return words
end

----------------------------------------
-- Making it, opening and shutting
----------------------------------------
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
	W.body = K.Frame("Frame", W.inner, O.x, O.bar.h, O.wide, 1)
	buildBar()
	W.body.foot = buildFoot()
	K.Stack(W.body, ns.OPTION_PAGES)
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

-- The settings open at the page of that name, at its part of that number (nil: the one it was left on), at that kind of quest or step
-- there: Edit mode's "More settings".
function ns.OpenOptions(name, part, kind)
	for i, p in ipairs(ns.OPTION_PAGES) do
		current = p.name == name and i or current
	end
	if not open then
		ns.ToggleOptions()
	else
		showPage(current)
	end
	local page = W.body.box.leaves[current]
	if part and page.Part then
		page.Part(part, true)
		local at = page.box.leaves[part].At
		if at then
			at(kind) -- (PageNames.lua, PageSteps.lua)
		end
		W.Settle(true)
	end
end

-- Redraws every control (after a change made elsewhere: the header's buttons, a reset).
function ns.RefreshOptions()
	if panel and panel:IsShown() then
		K.Refresh()
	end
end
