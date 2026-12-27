-- Clean Quest Log: the settings (the cog, or /cql options; round 82, 25 Dec 2026, docs/decisions/settings.md): they open over the map, so the quest
-- chain, the list or the quest beside them shows each change. The pages stand in a menu on the left, in four groups; under the page
-- Undo, Reset and Done. Made on first use, each page on its first visit; a frame of UIParent's at the log's scale and strata, over the
-- docked map (ns.Stack), shut with the log: one Esc shuts both.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P

local W = K.Win -- its parts, and how they move: OptionsTurn.lua
local panel

----------------------------------------
-- Showing a page
----------------------------------------
local function showPage(i, snap)
	K.Rest()
	W.Ask(false)
	W.Turn(i, snap)
	K.ShowLog()
	K.Refresh()
end

----------------------------------------
-- The menu
----------------------------------------
-- Page i's name at y: a light under the pointer.
local function nameButton(i, y)
	local N = O.nav
	local b = K.Frame("Button", W.nav, 0, y, N.w, N.row)
	b.padSkip = true -- LB and RB turn the pages
	b.y, b.label = y, K.Text(b, O.font.nav, ns.OPTION_PAGES[i].name, N.x, N.row / 2, OC.page)
	local light = K.Fill(b, OC.gold, 1)
	light:SetAlpha(0)
	b.hot = K.Hot(b, function()
		light:SetAlpha(A.navHot * b.hot.x)
		W.DrawNames()
	end)
	local function go()
		if W.current ~= i then
			showPage(i)
		end
	end
	K.Presses(b, go, go)
	return b
end

local function buildNav()
	local N = O.nav
	W.nav = K.Frame("Frame", W.inner, 0, 0, N.w, O.h)
	K.Fill(W.nav, K.BLACK, A.side)
	local mark = K.Frame("Frame", W.nav, 0, 0, N.w, N.row)
	local light = mark:CreateTexture(nil, "BACKGROUND")
	light:SetAllPoints()
	K.Fade(light, "HORIZONTAL", OC.gold, A.navOn[1], A.navOn[2])
	K.Put(K.Solid(mark, "ARTWORK", OC.gold), mark, N.bar[1], 0, N.bar[2], N.row)
	W.mark = mark
	local y = N.y
	for i, d in ipairs(ns.OPTION_PAGES) do
		if d.group then
			y = y + (i > 1 and N.apart or 0)
			K.Text(W.nav, O.font.group, d.group, N.x, y + N.head / 2, OC.dim)
			y = y + N.head + N.gap
		end
		W.names[i] = nameButton(i, y)
		y = y + N.row
	end
	panel.nav = W.names
end

----------------------------------------
-- The foot: Undo, Reset, which asks what first, and Done
----------------------------------------
local function reset(page)
	K.Change({}, function()
		K.Kept()
		ns.ResetSettings(page)
	end)
	W.Ask(false)
	K.Refresh()
end

local function buildFoot()
	local B, w = O.foot, O.w - O.nav.w
	local foot = K.Frame("Frame", W.inner, O.nav.w, O.h - B.h, w, B.h)
	K.Put(K.Solid(foot, "BORDER", OC.line), foot, 0, 0, w, 1)
	local mid = B.h / 2 + 0.5
	local usual, ask = CreateFrame("Frame", nil, foot), CreateFrame("Frame", nil, foot)
	usual:SetAllPoints()
	ask:SetAllPoints()
	local undo = K.Word(usual, O.font.foot, "Undo", B.x, mid, B.h, false, K.Undo)
	local again = K.Word(usual, O.font.foot, "Reset", B.x + undo.w + B.gap, mid, B.h, false, function()
		W.Ask(true)
	end)
	local D = B.done
	local done = ns.RedButton(usual, ns.Px(D[1]), ns.Px(D[2]), "Done", O.font.done)
	K.Put(done, usual, w - B.r - D[1], mid - D[2] / 2, D[1], D[2])
	done:SetScript("OnClick", W.Go)
	local Q = B.ask
	local what = K.Text(ask, O.font.foot, "Reset what?", B.x, mid, OC.name)
	local x = B.x + math.ceil(K.WordsW(what)) + Q.after
	local this = K.Small(ask, "This page", x, mid, function()
		reset(ns.OPTION_PAGES[W.current])
	end)
	local all = K.Small(ask, "Everything", x + this.w + Q.between, mid, function()
		reset(nil)
	end)
	local no = K.Word(ask, O.font.foot, "Cancel", w - B.r, mid, B.h, false, function()
		W.Ask(false)
	end, true)
	local asks -- the one is gone before the other comes
	asks = ns.Spring(0, function()
		for f, a in pairs({ [usual] = 1 - 2 * asks.x, [ask] = 2 * asks.x - 1 }) do
			f:SetShown(a > 0)
			f:SetAlpha(ns.Clamp(a, 0, 1))
			f.padOut = (asks.to == 1) == (f == usual)
		end
	end, 0.01, 1, foot)
	function W.Ask(on)
		asks:Go(on and 1 or 0)
		asks.draw()
	end
	W.Ask(false)
	panel.undo, panel.reset, panel.done, panel.ask, panel.this, panel.all, panel.no = undo, again, done, ask, this, all, no
	K.Live(foot, "Foot", function()
		undo.Can(K.CanUndo())
		again.Can(ns.Differs())
		all.Can(ns.Differs())
		this.Can(ns.Differs(ns.OPTION_PAGES[W.current]))
	end)
end

----------------------------------------
-- Making it, opening and shutting
----------------------------------------
-- The settings' ground, darker from its top down; the line and the shadow by the chain (placed: OptionsTurn.lua).
local function ground(box)
	local G, cut = OC.ground, O.cut
	for i = 1, 2 do
		local t = box:CreateTexture(nil, "BACKGROUND", nil, -7)
		K.Fade(t, "VERTICAL", G[i + 1], 1, 1, G[i])
		t:SetPoint("TOPLEFT", 0, -(i - 1) * cut * P(O.h))
		t:SetPoint("RIGHT")
		t:SetHeight((i == 1 and cut or 1 - cut) * P(O.h))
	end
	local over = CreateFrame("Frame", nil, box)
	over:SetAllPoints()
	over.raise = 40
	W.line = K.Solid(over, "OVERLAY", OC.edge)
	W.line:SetWidth(P(O.edge))
	W.shade = box:CreateTexture(nil, "BACKGROUND", nil, -8)
	W.shade:SetWidth(P(O.shadow))
end

-- It shuts: what went with it goes, once.
local open
function W.Left()
	if open then
		open = nil
		F.cog.Light(false)
		F.listToggle:Show()
		K.Rest()
		K.ShowLog(true) -- the log as the player left it
	end
end

local function hookShowHide(f)
	panel:SetScript("OnShow", function()
		open = true
		F.cog.Light(true)
		F.listToggle:Hide() -- "Hide quest list": the settings need the list, and their "Show" bar lies over it
		panel:SetScale(f:GetScale())
		K.CheckUndo()
		K.ShowExamples()
		W.Come()
		showPage(W.current, true)
		ns.PlaceOptions()
		ns.Stack(true)
	end)
	panel:SetScript("OnHide", W.Shut)
	f:HookScript("OnHide", W.Shut) -- the log shut: this goes with it, and stays shut as it comes back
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
	panel:SetAllPoints(f)
	panel:Hide()
	W.beside = CreateFrame("Frame", nil, panel)
	W.beside:SetAllPoints()
	W.show = K.ShowBar(W.beside)
	W.show.raise = 10
	W.box = CreateFrame("Frame", nil, panel)
	W.box.raise = 40
	W.box:EnableMouse(true) -- the map under it takes no click or wheel
	W.box:EnableMouseWheel(true)
	W.box:SetScript("OnMouseWheel", function() end)
	ground(W.box)
	W.inner = CreateFrame("Frame", nil, W.box)
	W.inner:SetAllPoints()
	W.Arm()
	W.body = K.Frame("Frame", W.inner, O.page.x, O.page.y, O.page.w, 1)
	buildNav()
	buildFoot()
	panel.show, panel.box = W.show, W.box
	hookShowHide(f)
	ns.SetTreeLevel(panel, f:GetFrameLevel() + 12)
end

-- The cog's click: opens the settings over the map, or shuts them.
function ns.ToggleOptions()
	if not (ns.db and ns.frame) then
		return false
	end
	if not panel then
		create()
	end
	if open then
		W.Go()
	elseif panel:IsShown() then -- on their way out: here again
		panel:GetScript("OnShow")(panel)
	else
		panel:Show()
	end
	return true
end

-- The settings open at the page of that name (nil: the one they were left on).
function ns.OpenOptions(name)
	local to = W.current
	for i, d in ipairs(ns.OPTION_PAGES) do
		to = d.name == name and i or to
	end
	if open then
		showPage(to)
	else
		W.current = to
		ns.ToggleOptions()
	end
end

-- Redraws every control (after a change made elsewhere: the header's buttons).
function ns.RefreshOptions()
	if panel and panel:IsShown() then
		K.Refresh()
	end
end
