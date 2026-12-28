-- Clean Quest Log: the foot of the chain's panel (round 49, 23 Dec 2026, docs/decisions/chain-panel.md): under the steps, what
-- the chain's last step gives: its icon and name over "Final reward", or its icons and "Choose 1 of 3" over it. With no item
-- there: the chain's experience and its biggest reputation (at the maximum level the reputation alone). At the right the
-- gold (round 77): the last quest's own beside its item, else the whole chain's. No foot on the Rewards view, which lists
-- it all, nor when there is nothing to say.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

----------------------------------------
-- Building
----------------------------------------
function ns.BuildTray()
	local tray = CreateFrame("Frame", nil, F.drawerBody)
	F.tray = tray
	tray:EnableMouse(true)
	local bg, T = tray:CreateTexture(nil, "BACKGROUND"), L.tray
	bg:SetTexture(K.WHITE)
	bg:SetAllPoints(tray)
	ns.Gradient(bg, "VERTICAL", 0, 0, 0, T.foot, 0, 0, 0, T.top)
	-- its top edge: `mid` strong, fading to `ends` over the share `fade` of its width at each end (PlaceTray)
	local N, line = T.line, {}
	for i = 1, 3 do
		line[i] = tray:CreateTexture(nil, "ARTWORK")
		line[i]:SetTexture(K.WHITE)
	end
	ns.Paint(function()
		local c = C.chainLine
		for i, a in ipairs({ { N.ends, N.mid }, { N.mid, N.mid }, { N.mid, N.ends } }) do
			ns.Gradient(line[i], "HORIZONTAL", c[1], c[2], c[3], a[1], c[1], c[2], c[3], a[2])
		end
	end)
	tray.line = line
	F.trayPool = K.Pool(tray)
	ns.LevelNew(tray)
	tray:Hide()
end

----------------------------------------
-- What it says
----------------------------------------
-- The last step's reward group (Logic.RewardGroups), or nil. When you do only one of its quests: their items, of which you get one; nil
-- when one of them gives none, or several.
local function finalGroup(chain)
	local last, of = nil, 0
	for _, g in ipairs(K.RewardGroups(chain)) do
		if g.n == chain.total then
			last = last or {}
			last[#last + 1] = g
		end
	end
	for _, r in ipairs(chain.steps) do
		of = of + (r.choice and r.step == chain.total and 1 or 0)
	end
	if not last or of == 0 then
		return last and last[1]
	end
	local one = { id = last[1].id, items = {}, kind = "one" }
	for _, g in ipairs(last) do
		one.items[#one.items + 1] = #g.items == 1 and g.items[1] or nil
	end
	return #one.items == of and one or nil
end

-- What the whole chain gives in its place: { xp (nil: none of it is yours), name, amount, more (factions beside it), gold }, or
-- nil. pays: ns.ChainGold's.
local function allOfIt(chain, pays)
	local you, xp, best, more = ns.M and ns.M.player, Logic.ChainXP(chain), nil, -1
	for _, f in ipairs(K.Factions(chain)) do
		if f.whole > 0 then
			best, more = (not best or f.whole > best.whole) and f or best, more + 1
		end
	end
	xp = xp > 0 and not (you and you.atMax) and xp or nil
	local gold = pays and pays.all or 0
	return (xp or best or gold > 0) and { xp = xp, name = best and best.name, amount = best and best.whole, more = more,
		gold = gold } or nil
end

-- The foot's height for chain under its steps, 0 with none; what it shows is kept for the draw.
function K.PrizeH(chain)
	local g, pays = finalGroup(chain), ns.ChainGold(chain)
	F.trayModel = g or allOfIt(chain, pays)
	if g then
		g.gold = pays and ns.GoldOf(g.id) or 0
	end
	F.trayPays = pays
	return F.trayModel and L.tray.h or 0
end

----------------------------------------
-- Drawing it
----------------------------------------
-- The foot on the panel's foot (F.trayLift high).
function K.PlaceTray()
	local T, h = L.tray, F.trayLift or 0
	F.tray:SetShown(h > 0)
	if h > 0 then
		ns.Place(F.tray, F.drawerBody, 0, L.wing.h - h, L.wing.w, h)
		local w, f = L.wing.w, L.wing.w * T.line.fade
		for i, at in ipairs({ { 0, f }, { f, w - 2 * f }, { w - f, f } }) do
			ns.Place(F.tray.line[i], F.tray, at[1], 0, at[2], T.line.h)
		end
	end
end

-- How wide s is, tried on the pool's first line: only before anything is drawn (K.Begin hands that line out again).
local function widthOf(p, s)
	local w = K.Width((K.PutMid(p, s, L.tray.font, C.trayText, 0, 0)))
	K.Begin(p)
	return w
end

-- Under the pointer: the last quest's (beside its item), the whole chain's, what you have had of it, what is to come.
local function goldTip(m, pays)
	return function()
		local g, w, h = C.gold, C.white, C.rowTitle.done
		GameTooltip:AddLine("Gold", g[1], g[2], g[3])
		if m.items then
			GameTooltip:AddDoubleLine("The last quest", ns.MoneyText(m.gold), w[1], w[2], w[3], w[1], w[2], w[3])
		end
		GameTooltip:AddDoubleLine("The whole chain", ns.MoneyText(pays.all), w[1], w[2], w[3], w[1], w[2], w[3])
		if pays.left < pays.all then
			GameTooltip:AddDoubleLine("Earned so far", ns.MoneyText(pays.all - pays.left), h[1], h[2], h[3], h[1], h[2], h[3])
		end
		if pays.left > 0 then
			GameTooltip:AddDoubleLine("Still to come", ns.MoneyText(pays.left), g[1], g[2], g[3], g[1], g[2], g[3])
		end
	end
end

-- The gold, w wide, its middle y down: from `left`, else ending at the right.
local function putGold(p, m, w, y, left)
	local T, right = L.tray, L.wing.w - L.tray.padR
	K.PutMid(p, ns.MoneyText(m.gold), T.font, C.xpWhite, y, left, not left and right or nil)
	K.Hit(p, left or right - w, y - T.font, w, 2 * T.font, goldTip(m, F.trayPays))
end

local function drawItems(p, g)
	local T, right = L.tray, L.wing.w - L.tray.padR
	local words = Logic.ChoiceWords(g)
	local n = math.min(#g.items, T.max)
	local pays = g.gold > 0 and widthOf(p, ns.MoneyText(g.gold))
	local need = math.max(words and widthOf(p, words) or 0, pays or 0) -- as many icons as leave both their room
	while n > 1 and T.padL + n * T.icon + (n - 1) * T.between + T.gap + need > right do
		n = n - 1
	end
	local beside = pays and right - pays - T.clear - widthOf(p, "Final reward") -- where the two would start on one line
	local y, x = (T.h - T.icon) / 2, T.padL + n * T.icon + (n - 1) * T.between + T.gap
	for i = 1, n do
		K.Reward(p, g.items[i], T.padL + (i - 1) * (T.icon + T.between), y, T.icon)
	end
	K.PutMid(p, words or K.ItemName(g.items[1]), T.font, words and C.trayText or K.ItemColour(g.items[1]), T.h / 2 - T.up, x,
		nil, right - x)
	if not pays or x <= beside then
		K.PutMid(p, "Final reward", T.font, C.prizeSub, T.h / 2 + T.down, x, nil, right - x)
	end
	if pays then -- with no room for the two, in its place
		putGold(p, g, pays, T.h / 2 + T.down, x > beside and x or nil)
	end
end

local function drawAll(p, m)
	local T, right = L.tray, L.wing.w - L.tray.padR
	local mid, up, down = T.h / 2, T.h / 2 - T.up, T.h / 2 + T.down
	local pays = m.gold > 0 and widthOf(p, ns.MoneyText(m.gold))
	local upto = pays and right - pays - T.clear or right -- where the words beside the gold end
	local rep, more = m.name and Logic.Signed(m.amount), m.name and m.more > 0 and "and " .. m.more .. " more"
	local all = more and m.name .. " " .. more or m.name
	-- at the maximum level, a reputation and the gold that don't fit on one line: on two, the other factions beside the gold
	local two = pays and rep and not m.xp and T.x + widthOf(p, rep .. " " .. all) + T.word > upto
	-- a number and its words after it, their middle y down, as far as `to`
	local function line(s, c, y, after, to)
		local _, w = K.PutMid(p, s, T.font, c, y, T.x)
		local x = T.x + w + T.word
		K.PutMid(p, after, T.font, C.prizeSub, y, x, nil, to - x)
	end
	if m.xp then
		line(Logic.Fmt(m.xp), C.xpWhite, rep and up or mid, "experience", upto)
	end
	if two then
		line(rep, C.repGain, up, m.name, right)
		if more then
			K.PutMid(p, more, T.font, C.prizeSub, down, T.x)
		end
	elseif rep then
		line(rep, C.repGain, m.xp and down or mid, all, m.xp and right or upto)
	elseif not m.xp then
		K.PutMid(p, "The whole chain", T.font, C.prizeSub, mid, T.x)
	end
	if pays then -- on the experience's line: a reputation under it keeps the whole width
		putGold(p, m, pays, two and down or m.xp and rep and up or mid)
	end
end

function K.RenderPrize()
	local m, p = F.trayModel, F.trayPool
	K.Begin(p)
	if m then
		(m.items and drawItems or drawAll)(p, m)
	end
	K.Done(p)
end
