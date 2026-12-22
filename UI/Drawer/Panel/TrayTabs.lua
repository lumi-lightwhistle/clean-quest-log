-- Clean Quest Log: the chain's tabbed panel. With a chain shown and nothing picked, the selection panel (Tray.lua) is
-- four tabs: Overview, Route, Rewards and XP & rep (TrayLists.lua draws the last three in a scrolling body). The picked
-- tab is db.chainTab; TrayOverview.lua draws the Overview, its content from OverviewRules.lua; sizes are Layout tray.tabs.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U

local TABS = { { "over", "Overview" }, { "route", "Route" }, { "rw", "Rewards" }, { "gain", "XP & Rep" } }

----------------------------------------
-- Building: the strip and the bodies
----------------------------------------
local function tabClick(self)
	ns.SetChainTab(self.id)
end

local function tabEnter(self)
	self.fs:SetTextColor(1, 1, 1)
end

local function tabLeave(self)
	local c = self.on and C.gold or C.trayLabel
	self.fs:SetTextColor(c[1], c[2], c[3])
end

-- The lists' scroll: S.tabOff, via ns.SlimScroll (wheel glide and thumb drag as the chain pane's).
local function tabOff()
	return ns.S.tabOff or 0
end

local function setTabOff(v)
	ns.S.tabOff = ns.SlimScroll(F.tabContent, F.tabArea, F.tabThumb, nil, v, F.tabTotal or 0, K.BodyH())
	ns.CentreSlimThumb(F.tabThumb)
	return ns.S.tabOff
end

function K.BuildTabs(card)
	local T, TB = L.tray, L.tray.tabs
	local tabs = CreateFrame("Frame", nil, card)
	F.trayTabs = tabs
	tabs:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
	tabs:SetSize(U(T.w), U(T.h))
	tabs:Hide()
	F.tabButtons = {}
	for i, t in ipairs(TABS) do
		local b = CreateFrame("Button", nil, tabs)
		b.id = t[1]
		b.fs = ns.Text(tabs, TB.font, C.trayLabel)
		b:SetScript("OnClick", tabClick)
		b:SetScript("OnEnter", tabEnter)
		b:SetScript("OnLeave", tabLeave)
		F.tabButtons[i] = b
	end
	F.tabRule = K.MakeRule(tabs)
	F.tabLine = ns.PaintSolid(tabs:CreateTexture(nil, "ARTWORK", nil, 2), C.gold)
	local over = CreateFrame("Frame", nil, tabs)
	F.tabOver = over
	ns.Place(over, tabs, 0, TB.body, T.w, TB.bodyH)
	F.tabOverPool = K.Pool(over)
	F.tabStrip = CreateFrame("Frame", nil, over) -- the number strip, over the foot you see (K.PlaceStrip)
	F.tabStripPool = K.Pool(F.tabStrip)
	-- the lists' body is the panel's own child so its thumb's grip stays under the seams (L+20)
	local area = CreateFrame("Frame", nil, F.tray)
	F.tabArea = area
	ns.Place(area, F.tray, 0, TB.body, T.w, TB.bodyH)
	area:Hide()
	area:SetClipsChildren(true)
	local content = CreateFrame("Frame", nil, area)
	F.tabContent = content
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	content:SetSize(U(T.w), U(TB.bodyH))
	F.tabListPool = K.Pool(content)
	-- the lists' scroll bar: slim as the chain's (L.lbar), its grip wider, shown only under the pointer
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.tabThumb = thumb
	ns.PaintSolid(thumb, C.thumb)
	thumb:SetWidth(U(L.lbar.w))
	thumb:Hide()
	F.tabGrip = ns.ThumbDrag(area, thumb, "tabs", tabOff, setTabOff, function()
		return F.tabTotal or 0, K.BodyH()
	end)
	F.tabGrip:SetHitRectInsets(-U(L.lbar.gap), -U(L.lbar.hit), 0, 0) -- not over the rows
	ns.HoverThumb(area, thumb)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta)
		ns.Glide("tabs", tabOff, setTabOff, -delta * TB.wheel, math.max(0, (F.tabTotal or 0) - K.BodyH()))
	end)
end

-- Every line of the selection panel's card hidden (the tabs replace it).
function K.HideCard()
	for _, fs in pairs(F.trayText) do
		fs:Hide()
	end
	for _, r in pairs(F.trayRule) do
		r:Hide()
	end
	for _, fs in ipairs(F.trayRepLines) do
		fs:Hide()
	end
	F.trayXPIcon:Hide()
	K.TrayParty(nil)
	K.TrayClose(false)
	K.TrayChips({}, 0)
	K.TrayItems({}, {}, 0)
end

function K.HideTabs()
	if F.trayTabs then
		F.trayTabs:Hide()
		F.tabArea:Hide()
	end
end

----------------------------------------
-- The strip
----------------------------------------
-- Spread across the rule: the first label `out` in from its left end, the last `out` in from its right, the gaps
-- even, the rule's ends square as the gold's (the user, 14 Dec 2026: the same room each side); a panel too narrow
-- for `gapMin` starts at `padL`. Labels only, no counts (the user, 14 Dec 2026). A tab's button is its whole cell (the
-- user, 21 Dec 2026): from the panel's top to the rule's foot, meeting the next tab in the middle of the gap, the
-- first and last out to the panel's edges.
local function drawStrip(cur)
	local T, TB = L.tray, L.tray.tabs
	local ws, sum = {}, 0
	for i, t in ipairs(TABS) do
		local b = F.tabButtons[i]
		local on = t[1] == cur
		b.on = on
		ns.SetFontSize(b.fs, TB.font)
		ws[i] = K.Fit(b.fs, t[2], 9999)
		sum = sum + ws[i]
	end
	local x = T.padL + TB.out
	local gap = (T.w - T.padR - TB.out - x - sum) / (#TABS - 1)
	if gap < TB.gapMin then
		gap, x = TB.gapMin, T.padL
	end
	local x0 = 0 -- where the tab's cell starts
	for i in ipairs(TABS) do
		local b = F.tabButtons[i]
		local on, w = b.on, ws[i]
		local c = on and C.gold or C.trayLabel
		b.fs:SetTextColor(c[1], c[2], c[3])
		b.fs:ClearAllPoints()
		b.fs:SetPoint("TOPLEFT", F.trayTabs, "TOPLEFT", U(x), -U(TB.y))
		local x1 = i < #TABS and x + w + gap / 2 or T.w
		ns.Place(b, F.trayTabs, x0, 0, x1 - x0, TB.ruleY + T.rule.h)
		x0 = x1
		if on then
			ns.Place(F.tabLine, F.trayTabs, x - TB.out, TB.ruleY, w + 2 * TB.out, T.rule.h)
		end
		x = x + w + gap
	end
	K.SetRule(F.tabRule, F.trayTabs, T.padL, TB.ruleY, T.w - T.padL - T.padR, T.rule.h, 0)
end

----------------------------------------
-- Rendering
----------------------------------------
-- What every tab reads for the chain (rw: Logic.ChainRewards).
local function tabData(chain, rw)
	local Q = ns.Questie
	local steps = Logic.ChainSteps(chain, Q.StepPlaces)
	local places = Logic.ChainPlaces(steps)
	-- K.TabsHeight's read, unless an item had no name then: the motion draws later, and a name that loaded in between
	-- would be missed (its GET_ITEM_INFO_RECEIVED comes before F.tabWant names it)
	local had = F.tabsGroups or {}
	local groups, count = had.groups, had.count
	if had.chain ~= chain or had.unnamed then
		groups, count = Logic.RewardGroups(chain, Q.PanelItems, chain.current)
	end
	F.tabWant = {} -- items drawn without a name: the tabs are drawn again when one loads
	for _, g in ipairs(groups) do
		for _, it in ipairs(g.items) do
			if not it.name and it.itemID then
				F.tabWant[it.itemID] = true
			end
		end
	end
	local raid = false
	for _, pl in ipairs(places) do
		raid = raid or pl.k == 2
	end
	local xp, xpLeft = rw.xp or Logic.ChainXP(chain), Logic.XPLeft(chain)
	local you = ns.M.player -- as the window's bar reads it, its maximum level too
	local rep = {}
	for _, e in ipairs(rw.rep or {}) do
		if K.RealFaction(e.id) then
			rep[#rep + 1] = e
		end
	end
	return { chain = chain, steps = steps, places = places, groups = groups, count = count, total = chain.total,
		cur = chain.current, xp = xp, xpLeft = xpLeft, rep = rep, raid = raid, levels = Logic.ChainLevels(chain),
		xpLine = Logic.XPLine(you, you.atMax and xp or xpLeft) }
end

-- An item drawn without its name has loaded (Forever's cache answers late): redraw.
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	if F.tabWant and F.tabWant[id] and F.trayTabs and F.trayTabs:IsVisible() then
		F.tabWant[id] = nil
		ns.RenderTray()
	end
end)

-- The list tabs' area; while one shows, the body the tabs fitted to the Overview leave it (shorter than the Overview's).
function ns.PlaceTabArea()
	local TB = L.tray.tabs
	ns.Place(F.tabArea, F.tray, 0, TB.body, L.tray.w, F.tabArea:IsShown() and K.BodyH() or TB.bodyH)
end

-- Draws the tabs for chain (q: the selected quest; rw: Logic.ChainRewards). Lists open scrolled to your step when the
-- quest or tab changes.
function K.RenderTabs(chain, q, rw)
	local TB = L.tray.tabs
	local d = tabData(chain, rw or {})
	local cur = ns.ChainTab()
	F.trayTabs:Show()
	F.tabState = cur
	drawStrip(cur)
	local list = cur ~= "over"
	F.tabOver:SetShown(not list)
	F.tabArea:SetShown(list)
	local key = tostring(q and q.id) .. ":" .. cur
	local new = F.tabFor ~= key
	F.tabFor = key
	if not list then
		K.DrawOverview(d)
		return
	end
	ns.PlaceTabArea()
	local total, jump = K.DrawList(cur, d)
	F.tabTotal = total
	if new then
		ns.StopGlide("tabs")
		ns.S.tabOff = math.max(0, math.min(jump or 0, total - K.BodyH()))
	end
	setTabOff(ns.S.tabOff)
end
