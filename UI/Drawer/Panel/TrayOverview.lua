-- Clean Quest Log: the chain panel's Overview tab (TrayTabs.lua shows it): the lead reward (round 42, Showcase),
-- Earlier rewards and the number strip on the foot. Content from OverviewRules.lua; sizes are Layout tray.tabs.over.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local REP_ICON = "Interface\\Icons\\Achievement_Reputation_01"

local code = K.Code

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

-- One item's type line (Logic.ItemKind): the game's instant info, else what it has cached; nil while unknown.
local function itemKind(id)
	local instant = rawget(_G, "GetItemInfoInstant") or (C_Item and C_Item.GetItemInfoInstant)
	if id and type(instant) == "function" then
		local ok, _, itype, sub, loc = pcall(instant, id)
		if ok and itype then
			return Logic.ItemKind(itype, sub, loc)
		end
	end
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	if id and type(get) == "function" then
		local ok, _, _, _, _, _, itype, sub, _, loc = pcall(get, id)
		if ok and itype then
			return Logic.ItemKind(itype, sub, loc)
		end
	end
end

-- A reward icon: the game's tooltip on hover, its modified clicks (K.ItemClick) as any item's.
local function reward(p, it, x, y, s, dim)
	local b = K.Item(p, it, x, y, s, dim)
	if not b.clicks then
		b.clicks = true
		b:SetScript("OnClick", K.ItemClick)
	end
	return b
end

-- `s` beside the icons from x, `room` wide, in c: one line centred on them, else broken at a space onto the name and
-- type lines (the playground's two-line box); cut when no break fits.
local function besideWords(p, s, c, x, ry, room)
	local TB = L.tray.tabs
	local O = TB.over
	local fs, w = K.Put(p, s, TB.font, c, ry + O.wordsY, nil, x)
	if w <= room then
		return
	end
	for i = #s - 1, 2, -1 do
		if s:sub(i, i) == " " and K.PlaceText(fs, p.parent, s:sub(1, i - 1), TB.font, c, ry + O.nameY, nil, x) <= room then
			K.Put(p, s:sub(i + 1), TB.font, c, ry + O.subY, nil, x, nil, room)
			return
		end
	end
	K.PlaceText(fs, p.parent, s, TB.font, c, ry + O.wordsY, nil, x, nil, room)
end

local function someTip()
	local g, s = C.gold, C.traySub
	GameTooltip:AddLine("One or more of these", g[1], g[2], g[3])
	GameTooltip:AddLine("The game tells choose-one from get-all", s[1], s[2], s[3])
	GameTooltip:AddLine("only for a quest in your log.", s[1], s[2], s[3])
end

-- The lead (round 42, Showcase, 17 Dec 2026): caps "Final reward" (else "Step N reward"), every item's icon under it
-- (O.max, then "+N"; a choice and what comes besides split by a faint line), beside them the choice's words alone
-- ("Just the choice"), or one item's name and type.
local function drawLead(p, d, lead)
	local T, TB = L.tray, L.tray.tabs
	local O = TB.over
	local R = T.w - T.padR
	K.Caps(p, Logic.LeadLine(lead, d.total, d.cur), TB.top, T.padL, R - T.padL)
	local ry = TB.top + O.rowY
	local items, x = lead.items, T.padL
	local split = lead.kind == "split" and lead.nChoice or 0
	for i, it in ipairs(items) do
		if i > O.max then
			local rest = { unpack(items, O.max + 1) }
			local _, mw = K.Put(p, "+" .. #rest, TB.font, C.trayLabel, ry + O.wordsY, nil, x)
			K.Hit(p, x, ry, mw, O.icon, function()
				K.ItemsTip(#rest .. " more in the Rewards tab", rest)
			end)
			x = x + mw + O.gap
			break
		end
		if split > 0 and i == split + 1 then
			local D = L.tray.item.div
			local prev = x - O.gap
			K.Solid(p, C.mapLine, D.a, prev + (O.split - D.w) / 2, ry + (O.icon - O.divH) / 2, D.w, O.divH)
			x = prev + O.split
		end
		reward(p, it, x, ry, O.icon)
		x = x + O.icon + O.gap
	end
	local tx = x - O.gap + O.textGap
	local room = R - tx
	local words = Logic.ChoiceWords(lead)
	if words then
		besideWords(p, words, lead.kind == "some" and C.trayLabel or C.white, tx, ry, room)
		if lead.kind == "some" then
			K.Hit(p, tx, ry, room, O.icon, someTip)
		end
		return
	end
	local it = items[1]
	K.Put(p, it.name or "", TB.font, K.ItemColour(it), ry + O.nameY, nil, tx, nil, room)
	local kind = itemKind(it.itemID)
	if kind then
		K.Put(p, kind, TB.font, C.traySub, ry + O.subY, nil, tx, nil, room)
	end
end

-- Earlier rewards: one icon per item the earlier steps give, the first B.max, then "+N"; no row when they give
-- nothing (the chain panel round, 14 Dec 2026: "Before it · None" read like a missing value).
local function drawEarlier(p, before, by)
	local T, TB = L.tray, L.tray.tabs
	local B = TB.over.before
	local all = {}
	for _, g in ipairs(before) do
		for _, it in ipairs(g.items) do
			all[#all + 1] = { it = it, dim = g.state == "done", g = g }
		end
	end
	if #all == 0 then
		return
	end
	local _, lw = K.Caps(p, "Earlier rewards", by + B.labelY, T.padL)
	local bx = T.padL + math.max(B.label, lw + B.labelGap)
	for k, e in ipairs(all) do
		if k > B.max then
			local more = #all - B.max
			local _, mw = K.Put(p, "+" .. more, TB.font, C.trayLabel, by + (B.icon - TB.font) / 2, nil, bx)
			K.Hit(p, bx, by, mw, B.icon, function()
				K.ItemsTip(more .. " more in the Rewards tab", { unpack(all, B.max + 1) }, true)
			end)
			break
		end
		reward(p, e.it, bx, by, B.icon, e.dim)
		bx = bx + B.icon + B.gap
	end
end

-- The Overview: the lead reward, Earlier rewards, and the strip; with no items, the steps line.
function K.DrawOverview(d)
	local p = F.tabOverPool
	K.Begin(p)
	local T, TB = L.tray, L.tray.tabs
	local lead, before = Logic.LeadReward(d.groups, d.total)
	if lead then
		drawLead(p, d, lead)
		drawEarlier(p, before, Logic.OverviewLow(lead, 0, TB) + TB.over.after)
	else
		K.Put(p, Logic.LeadLine(nil, d.total, d.cur), TB.font, C.trayText, TB.top, nil, T.padL, nil,
			T.w - T.padR - T.padL)
	end
	drawNumbers(d)
	K.Done(p)
end
