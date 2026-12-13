-- Clean Quest Log: the chain's tabbed panel (the chain overview round, all picked 13 Dec 2026: ..\CQL-session-prompts\
-- 24-chain-overview\BUILD-PLAN.md; the mock's r3.js strip(), tabbed() and O8). With a chain shown and no step or map
-- place picked, the selection panel (UI/Drawer/Tray.lua) is four tabs on its card: Overview (the reward, Before it
-- and the number strip on the foot), Route, Rewards and XP & rep (UI/Drawer/TrayLists.lua draws those three, in a
-- body that scrolls as the chain pane does). The picked tab is saved (db.chainTab, Settings/Settings.lua). What they
-- say comes from UI/Drawer/OverviewRules.lua; every size is Layout tray.tabs.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U

local XP_ICON = "Interface\\Icons\\XP_Icon"
local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01" -- the game's handshake (the user, 13 Dec 2026)
K.XP_ICON, K.REP_ICON = XP_ICON, REP_ICON

local TABS = { { "over", "Overview" }, { "route", "Route" }, { "rw", "Rewards" }, { "gain", "XP & Rep" } }

local function code(c)
	return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end
K.Code = code

------------------------------------------------------------------------------------------------------------------------
-- Building: the strip, the Overview's body and the lists' scrolling body
------------------------------------------------------------------------------------------------------------------------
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

-- The lists' scroll: S.tabOff, through ns.SlimScroll, the wheel's glide and the thumb's drag as the chain pane's.
local function tabOff()
	return ns.S.tabOff or 0
end

local function setTabOff(v)
	ns.S.tabOff = ns.SlimScroll(F.tabContent, F.tabArea, F.tabThumb, nil, v, F.tabTotal or 0, L.tray.tabs.bodyH)
	return ns.S.tabOff
end
K.SetTabOff = setTabOff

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
	F.tabLine = ns.Solid(tabs, "ARTWORK", C.gold[1], C.gold[2], C.gold[3], 1, 2) -- the picked tab's part of the rule
	local over = CreateFrame("Frame", nil, tabs)
	F.tabOver = over
	ns.Place(over, tabs, 0, TB.body, T.w, TB.bodyH)
	F.tabOverPool = K.Pool(over)
	-- the lists' body is the panel's own child, one level less deep than the card's, so its thumb's grip stays under
	-- the seams (L+20); the motion fades it with the card (UI/Drawer/TrayMotion.lua)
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
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.tabThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.thumb.w))
	thumb:Hide()
	F.tabGrip = ns.ThumbDrag(area, thumb, "tabs", tabOff, setTabOff, function()
		return F.tabTotal or 0, TB.bodyH
	end)
	area:EnableMouseWheel(true)
	area:SetScript("OnMouseWheel", function(_, delta)
		ns.Glide("tabs", tabOff, setTabOff, -delta * TB.wheel, math.max(0, (F.tabTotal or 0) - TB.bodyH))
	end)
end

-- Every line of the selection panel's card hidden (UI/Drawer/Tray.lua; the chain's tabs take its place).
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
	K.TrayParty(nil) -- the party's icon and hover box
	K.TrayClose(false) -- a pick's X (UI/Drawer/TrayItems.lua)
	K.TrayChips({}, 0)
	K.TrayItems({}, {}, 0)
end

-- The tabs are hidden (any panel state but the chain's).
function K.HideTabs()
	if F.trayTabs then
		F.trayTabs:Hide()
		F.tabArea:Hide()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The strip (r3.js strip(); one rule under it, the picked tab's part of it gold: the user, 13 Dec 2026)
------------------------------------------------------------------------------------------------------------------------
local function drawStrip(cur, counts)
	local T, TB = L.tray, L.tray.tabs
	local x = TB.x
	for i, t in ipairs(TABS) do
		local b = F.tabButtons[i]
		local on = t[1] == cur
		local n = counts[t[1]]
		local s = t[2] .. ((n and n > 0) and (code(on and C.traySub or C.tabCountDim) .. " " .. n .. "|r") or "")
		b.on = on
		ns.SetFontSize(b.fs, TB.font)
		local c = on and C.gold or C.trayLabel
		b.fs:SetTextColor(c[1], c[2], c[3])
		b.fs:ClearAllPoints()
		b.fs:SetPoint("TOPLEFT", F.trayTabs, "TOPLEFT", U(x), -U(TB.y))
		local w = K.Fit(b.fs, s, 9999)
		ns.Place(b, F.trayTabs, x - 2, TB.y - 3, w + 4, TB.font + 6)
		if on then
			ns.Place(F.tabLine, F.trayTabs, x - TB.out, TB.ruleY, w + 2 * TB.out, T.rule.h)
		end
		x = x + w + TB.gap
	end
	K.SetRule(F.tabRule, F.trayTabs, T.padL, TB.ruleY, T.w - T.padL - T.padR, T.rule.h)
end

------------------------------------------------------------------------------------------------------------------------
-- Overview O8 (r3.js lead4(), beforeIcons(), O8)
------------------------------------------------------------------------------------------------------------------------
-- The strip's hovers: the XP, every faction, the dungeons or zones with their steps.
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

local function placesTip(box)
	return function()
		local g = C.gold
		GameTooltip:AddLine(box.key == "zones" and (#box.list == 1 and "Zone" or "Zones") or box.label, g[1], g[2], g[3])
		for _, pl in ipairs(box.list) do
			local kind = pl.k == 2 and "Raid" or (pl.k == 1 and "Dungeon" or nil)
			GameTooltip:AddDoubleLine(pl.name .. (kind and (" " .. code(C.gold) .. kind .. "|r") or ""),
				Logic.StepRange(pl.steps), 1, 1, 1, 0.67, 0.67, 0.67)
		end
	end
end

-- The number strip on the foot: a rule, then the boxes, each as wide as its words, a gutter (and a thin rule) between.
local function drawNumbers(p, d, low)
	local T, O = L.tray, L.tray.tabs.over.strip
	local boxes = Logic.OverviewStrip({ xp = d.xp, rep = d.rep, places = d.places, levels = d.levels })
	if #boxes == 0 then
		return
	end
	local room = T.w - T.padL - T.padR
	local sy = math.max(O.sy, low + 6)
	K.SetRule(K.Get(p, "rule"), p.parent, T.padL, sy - O.ruleUp, room, T.rule.h)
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
			K.Icon(p, b.icon == "xp" and XP_ICON or REP_ICON, x, ny, O.inl)
		end
		K.Move(p, m.v, x + m.iw, ny)
		if m.mo then
			K.Move(p, m.mo, x + m.iw + m.vw + O.moreGap, ny)
		end
		if i > 1 then
			K.Solid(p, C.mapLine, 0.45, x - O.gutter / 2 - O.vrule / 2, sy + O.vruleY, O.vrule, O.vruleH) -- alpha: the
			-- strip's rules (rgba(154,122,68,.45))
		end
		local tip = (b.key == "xp" and xpTip(d)) or ((b.key == "rep" or b.key == "loss") and repTip(d))
			or (b.list and placesTip(b)) or nil
		if tip then
			K.Hit(p, x, sy, widths[i], O.keyAdv + L.tray.tabs.adv, tip)
		end
	end
end

-- The Overview: the reward (the end's, else the last) with its line, Before it, and the strip on the foot.
local function drawOverview(d)
	local p = F.tabOverPool
	K.Begin(p)
	local T, TB = L.tray, L.tray.tabs
	local O = TB.over
	local R = T.w - T.padR
	local y = TB.top
	local lead, before = Logic.LeadReward(d.groups, d.total)
	local low
	if lead then
		local x = T.padL
		-- the first item, its own tooltip and name, "+N more" after it (the user, 13 Dec 2026: not the group's list)
		local it = lead.items[1]
		K.Item(p, it, x, y + O.iconY, O.icon)
		x = x + O.icon + O.nameGap
		local mfs, mw
		if #lead.items > 1 then
			mfs, mw = K.Put(p, "+" .. (#lead.items - 1) .. " more", TB.font, C.trayLabel, y + O.nameY, nil, x)
		end
		local _, nw = K.Put(p, it.name or "", TB.font, K.ItemColour(it), y + O.nameY, nil, x, nil,
			R - x - (mfs and (mw + O.moreGap) or 0))
		if mfs then
			K.Move(p, mfs, x + nw + O.moreGap, y + O.nameY)
		end
		K.Put(p, Logic.LeadLine(lead, d.total, d.cur), TB.font, C.traySub, y + O.subY, nil, x, nil, R - x)
		-- Before it: every item the steps before give, one icon each side by side, the first B.max; then "+N"
		-- (the user, 13 Dec 2026: "up to 4 ... then a plus and how many other rewards", the Rewards tab has them all)
		local B = O.before
		local by = B.y
		K.Caps(p, "Before it", by + B.labelY, T.padL, B.label)
		local bx = T.padL + B.label
		local all = {}
		for _, g in ipairs(before) do
			for _, it2 in ipairs(g.items) do
				all[#all + 1] = { it = it2, dim = g.state == "done", g = g }
			end
		end
		if #all == 0 then
			K.Put(p, "None", TB.font, C.trayLabel, by + B.noneY, nil, bx, nil, 80)
		end
		for k, e in ipairs(all) do
			if k > B.max then
				local more = #all - B.max
				local _, mw = K.Put(p, "+" .. more, TB.font, C.trayLabel, by + B.iconY + (B.icon - TB.font) / 2, nil, bx)
				K.Hit(p, bx, by + B.iconY, mw, B.icon, function()
					local gc = C.gold
					GameTooltip:AddLine(more .. " more in the Rewards tab", gc[1], gc[2], gc[3])
					for j = B.max + 1, #all do
						local c = K.ItemColour(all[j].it)
						GameTooltip:AddDoubleLine(K.ItemName(all[j].it), "Step " .. all[j].g.n, c[1], c[2], c[3], 0.67, 0.67,
							0.67)
					end
				end)
				break
			end
			K.Item(p, e.it, bx, by + B.iconY, B.icon, e.dim)
			bx = bx + B.icon + B.gap
		end
		low = by + B.iconY + B.icon
	else
		K.Put(p, Logic.LeadLine(nil, d.total, d.cur), TB.font, C.trayText, y, nil, T.padL, nil, R - T.padL)
		low = y + TB.adv
	end
	drawNumbers(p, d, low)
	K.Done(p)
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------------------------------------------------------
-- What every tab reads, for the chain: its steps and places, rewards, XP and reputation (rw: Logic.ChainRewards').
local function tabData(chain, rw)
	local Q = ns.Questie
	local steps = Logic.ChainSteps(chain, Q.StepPlaces)
	local places = Logic.ChainPlaces(steps)
	local groups, count = Logic.RewardGroups(chain, Q.PanelItems, chain.current)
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

-- An item the tabs drew without its name has loaded (Forever's cache answers late; 13 Dec 2026, in game the names
-- stayed "?" until the next draw): draw them again.
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	if F.tabWant and F.tabWant[id] and F.trayTabs and F.trayTabs:IsShown() then
		F.tabWant[id] = nil
		ns.RenderTray()
	end
end)

-- Draws the tabs for chain (q: the selected quest; rw: the chain's rewards, Logic.ChainRewards). The lists open
-- scrolled to your step whenever the quest or the tab changes; an ordinary redraw keeps their scroll.
function K.RenderTabs(chain, q, rw)
	local TB = L.tray.tabs
	local d = tabData(chain, rw or {})
	local cur = ns.ChainTab()
	F.trayTabs:Show()
	F.tabState = cur
	drawStrip(cur, { route = #d.places, rw = d.count })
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
	local total, jump = K.DrawList(cur, d)
	F.tabTotal = total
	if new then
		ns.StopGlide("tabs")
		ns.S.tabOff = math.max(0, math.min(jump or 0, total - TB.bodyH))
	end
	setTabOff(ns.S.tabOff)
end
