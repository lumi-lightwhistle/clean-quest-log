-- Clean Quest Log: the chain's tabbed panel. With a chain shown and nothing picked, the selection panel (Tray.lua) is
-- four tabs: Overview, Route, Rewards and XP & rep (TrayLists.lua draws the last three in a scrolling body). The picked
-- tab is db.chainTab; content comes from OverviewRules.lua; sizes are Layout tray.tabs.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U

local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01"

local TABS = { { "over", "Overview" }, { "route", "Route" }, { "rw", "Rewards" }, { "gain", "XP & Rep" } }

local code = K.Code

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
	F.tabLine = ns.Solid(tabs, "ARTWORK", C.gold[1], C.gold[2], C.gold[3], 1, 2)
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
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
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
-- for `gapMin` starts at `padL`. Labels only, no counts (the user, 14 Dec 2026).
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
	for i, t in ipairs(TABS) do
		local b = F.tabButtons[i]
		local on, w = b.on, ws[i]
		local c = on and C.gold or C.trayLabel
		b.fs:SetTextColor(c[1], c[2], c[3])
		b.fs:ClearAllPoints()
		b.fs:SetPoint("TOPLEFT", F.trayTabs, "TOPLEFT", U(x), -U(TB.y))
		ns.Place(b, F.trayTabs, x - 2, TB.y - 3, w + 4, TB.font + 6)
		if on then
			ns.Place(F.tabLine, F.trayTabs, x - TB.out, TB.ruleY, w + 2 * TB.out, T.rule.h)
		end
		x = x + w + gap
	end
	K.SetRule(F.tabRule, F.trayTabs, T.padL, TB.ruleY, T.w - T.padL - T.padR, T.rule.h, 0)
end

----------------------------------------
-- Overview
----------------------------------------
-- The strip's hovers: XP, factions, dungeons or zones with their steps.
local function xpTip(d)
	return function()
		local g, w = C.gold, C.white
		GameTooltip:AddLine("Experience", g[1], g[2], g[3])
		GameTooltip:AddDoubleLine("The whole chain", Logic.Fmt(d.xp), 1, 1, 1, w[1], w[2], w[3])
		if d.xpLeft < d.xp then
			GameTooltip:AddDoubleLine("Earned so far", Logic.Fmt(d.xp - d.xpLeft), 0.25, 0.75, 0.25, 0.25, 0.75, 0.25)
		end
		GameTooltip:AddDoubleLine("Still to come", Logic.Fmt(d.xpLeft), g[1], g[2], g[3], g[1], g[2], g[3])
		local x = d.xpLine
		if x then
			GameTooltip:AddDoubleLine("Your level " .. tostring(x.level), x.from .. "%", 0.67, 0.67, 0.67, 0.67, 0.67, 0.67)
			GameTooltip:AddDoubleLine("After the chain", x.up and ("level " .. (x.level + 1)) or (x.to .. "% of " .. x.level),
				0.67, 0.67, 0.67, 1, 1, 1)
		end
	end
end

local function repTip(d)
	return function()
		local g = C.gold
		GameTooltip:AddLine("Reputation from the whole chain", g[1], g[2], g[3])
		local list = {}
		for _, e in ipairs(d.rep) do
			list[#list + 1] = e
		end
		table.sort(list, function(a, b)
			return a.amount > b.amount
		end)
		for _, e in ipairs(list) do
			local st = K.Standing(e.id)
			local name = e.name .. (st and (" " .. code(C.standing[st.i]) .. Logic.STANDING[st.i] .. "|r") or "")
			local c = e.amount < 0 and C.repLoss or C.white
			GameTooltip:AddDoubleLine(name, Logic.Signed(e.amount), 1, 1, 1, c[1], c[2], c[3])
		end
	end
end

K.XPTip, K.RepTip = xpTip, repTip

-- The number strip on the foot: boxes as wide as their words, a rule between; the words centred between the rule and
-- the foot (strip `gap` each side of their ink).
local function drawNumbers(d)
	local T, O, p = L.tray, L.tray.tabs.over.strip, F.tabStripPool
	K.Begin(p)
	K.PlaceStrip()
	local boxes = Logic.OverviewStrip({ xp = d.xp, rep = d.rep, places = d.places, levels = d.levels })
	if #boxes == 0 then
		K.Done(p)
		return
	end
	local room = T.w - T.padL - T.padR
	local ink = (F.tabsH or T.h) - L.tray.tabs.body - O.gap - O.inkH -- over the panel's foot (K.PlaceStrip: a line)
	local sy = ink - O.inkTop
	K.SetRule(K.Get(p, "rule"), p.parent, T.padL, ink - O.gap - T.rule.h, room, T.rule.h)
	local made, widths = {}, {}
	for i, b in ipairs(boxes) do
		local a, aw = K.Caps(p, b.label, sy, 0)
		local num = b.red and C.repLoss or C.white
		local v, vw = K.Put(p, b.text, L.tray.tabs.font, num, sy + O.keyAdv, nil, 0)
		local mo, mw
		if b.more then
			mo, mw = K.Put(p, "+" .. b.more, L.tray.tabs.font, C.trayLabel, sy + O.keyAdv, nil, 0)
		end
		local iw = b.icon and (O.inl + O.inlGap) or 0
		local w = iw + vw + (mo and (O.moreGap + mw) or 0)
		made[i] = { a = a, v = v, mo = mo, iw = iw, vw = vw, w = w }
		widths[i] = math.max(aw, w)
	end
	local xs = Logic.StripX(widths, room, O.gutter, T.padL)
	local ny = sy + O.keyAdv
	for i, b in ipairs(boxes) do
		local m, x = made[i], xs[i]
		K.Move(p, m.a, x, sy)
		if b.icon == "Dungeon" then
			K.Swirl(p, d.raid and 2 or 1, x, ny, O.inl)
		elseif b.icon then
			K.Icon(p, b.icon == "xp" and K.XP_ICON or REP_ICON, x, ny, O.inl)
		end
		K.Move(p, m.v, x + m.iw, ny)
		if m.mo then
			K.Move(p, m.mo, x + m.iw + m.vw + O.moreGap, ny)
		end
		if i > 1 then
			K.Solid(p, C.mapLine, 0.45, x - O.gutter / 2 - O.vrule / 2, sy + O.vruleY, O.vrule, O.vruleH) -- alpha: rules
		end
		local tip = (b.key == "xp" and xpTip(d)) or ((b.key == "rep" or b.key == "loss") and repTip(d))
			or (b.list and K.PlacesTip(b)) or nil
		if tip then
			K.Hit(p, x, sy, widths[i], O.keyAdv + L.tray.tabs.adv, tip)
		end
	end
	K.Done(p)
end

-- The Overview: the reward with its line, Along the way, and the strip.
local function drawOverview(d)
	local p = F.tabOverPool
	K.Begin(p)
	local T, TB = L.tray, L.tray.tabs
	local O = TB.over
	local R = T.w - T.padR
	local y = TB.top
	local lead, before = Logic.LeadReward(d.groups, d.total)
	if lead then
		local x = T.padL
		-- the first item with its tooltip, "+N" after it (the chain panel round, 14 Dec 2026), every one in its hover
		local it = lead.items[1]
		K.Item(p, it, x, y + O.iconY, O.icon)
		x = x + O.icon + O.nameGap
		local mfs, mw
		if #lead.items > 1 then
			mfs, mw = K.Put(p, "+" .. (#lead.items - 1), TB.font, C.trayLabel, y + O.nameY, nil, x)
		end
		local _, nw = K.Put(p, it.name or "", TB.font, K.ItemColour(it), y + O.nameY, nil, x, nil,
			R - x - (mfs and (mw + O.moreGap) or 0))
		if mfs then
			K.Move(p, mfs, x + nw + O.moreGap, y + O.nameY)
			K.Hit(p, x + nw + O.moreGap, y + O.nameY - 2, mw, TB.font + 4, function()
				local words = Logic.KindWords(lead) -- "One of" / "One or more": "One of these", "One or more of these"
				K.ItemsTip((words and words:gsub(" of$", "") or "All") .. " of these", lead.items)
			end)
		end
		K.Put(p, Logic.LeadLine(lead, d.total, d.cur), TB.font, C.traySub, y + O.subY, nil, x, nil, R - x)
		-- Along the way: one icon per item the earlier steps give, the first B.max, then "+N"; no row when they give
		-- nothing (the chain panel round, 14 Dec 2026: "Before it · None" read like a missing value)
		local B = O.before
		local by = B.y
		local all = {}
		for _, g in ipairs(before) do
			for _, it2 in ipairs(g.items) do
				all[#all + 1] = { it = it2, dim = g.state == "done", g = g }
			end
		end
		local bx = T.padL + B.label
		if #all > 0 then
			local _, lw = K.Caps(p, "Along the way", by + B.labelY, T.padL)
			bx = T.padL + math.max(B.label, lw + B.labelGap)
		end
		for k, e in ipairs(all) do
			if k > B.max then
				local more = #all - B.max
				local _, mw = K.Put(p, "+" .. more, TB.font, C.trayLabel, by + B.iconY + (B.icon - TB.font) / 2, nil, bx)
				K.Hit(p, bx, by + B.iconY, mw, B.icon, function()
					K.ItemsTip(more .. " more in the Rewards tab", { unpack(all, B.max + 1) }, true)
				end)
				break
			end
			K.Item(p, e.it, bx, by + B.iconY, B.icon, e.dim)
			bx = bx + B.icon + B.gap
		end
	else
		K.Put(p, Logic.LeadLine(nil, d.total, d.cur), TB.font, C.trayText, y, nil, T.padL, nil, R - T.padL)
	end
	drawNumbers(d)
	K.Done(p)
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
	local xpLeft = Logic.XPLeft(chain)
	local rep = {}
	for _, e in ipairs(rw.rep or {}) do
		if K.RealFaction(e.id) then
			rep[#rep + 1] = e
		end
	end
	return { chain = chain, steps = steps, places = places, groups = groups, count = count, total = chain.total,
		cur = chain.current, xp = rw.xp or Logic.ChainXP(chain), xpLeft = xpLeft, rep = rep, raid = raid,
		levels = Logic.ChainLevels(chain),
		xpLine = Logic.XPLine(UnitLevel("player"), UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player"),
			xpLeft) }
end

-- An item drawn without its name has loaded (Forever's cache answers late): redraw.
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	if F.tabWant and F.tabWant[id] and F.trayTabs and F.trayTabs:IsVisible() then
		F.tabWant[id] = nil
		ns.RenderTray()
	end
end)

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
		drawOverview(d)
		return
	end
	ns.Place(F.tabArea, F.tray, 0, TB.body, L.tray.w, K.BodyH()) -- the tabs fitted to the Overview: a shorter body
	local total, jump = K.DrawList(cur, d)
	F.tabTotal = total
	if new then
		ns.StopGlide("tabs")
		ns.S.tabOff = math.max(0, math.min(jump or 0, total - K.BodyH()))
	end
	setTabOff(ns.S.tabOff)
end
