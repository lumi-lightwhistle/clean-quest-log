-- Clean Quest Log: the foot of the chain's panel (round 49, 23 Dec 2026, docs/decisions/chain-panel.md): under the steps, what
-- the chain's last step gives: its icon and name over "Final reward", or its icons and "Choose 1 of 3" over it. With no item
-- there: the chain's experience and its biggest reputation (at the maximum level the reputation alone). No foot on the
-- Rewards view, which lists it all, nor when Questie knows of nothing.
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
	tray.line = K.MakeLine(tray, C.chainLine)
	F.trayPool = K.Pool(tray)
	ns.LevelNew(tray)
	tray:Hide()
end

----------------------------------------
-- What it says
----------------------------------------
-- The last step's reward group (Logic.RewardGroups), or nil.
local function finalGroup(chain)
	for _, g in ipairs(K.RewardGroups(chain)) do
		if g.n == chain.total then
			return g
		end
	end
	return nil
end

-- What the whole chain gives in its place: { xp (nil: none of it is yours), name, amount, more (factions beside it) }, or nil.
local function allOfIt(chain)
	local you, xp, best, more = ns.M and ns.M.player, Logic.ChainXP(chain), nil, -1
	for _, f in ipairs(K.Factions(chain)) do
		if f.whole > 0 then
			best, more = (not best or f.whole > best.whole) and f or best, more + 1
		end
	end
	xp = xp > 0 and not (you and you.atMax) and xp or nil
	return (xp or best) and { xp = xp, name = best and best.name, amount = best and best.whole, more = more } or nil
end

-- The foot's height for chain under its steps, 0 with none; what it shows is kept for the draw.
function K.PrizeH(chain)
	local g = finalGroup(chain)
	F.trayModel = g or allOfIt(chain)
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
		K.SetLine(F.tray.line, F.tray, 0, 0, L.wing.w, T.line.h, T.line.ends, T.line.mid, T.line.fade)
	end
end

local function drawItems(p, g)
	local T, right = L.tray, L.wing.w - L.tray.padR
	local words = Logic.ChoiceWords(g)
	local n = math.min(#g.items, T.max)
	if words then -- as many icons as leave the words their room
		local need = K.Width((K.PutMid(p, words, T.font, C.trayText, 0, 0)))
		K.Begin(p)
		while n > 1 and T.padL + n * T.icon + (n - 1) * T.between + T.gap + need > right do
			n = n - 1
		end
	end
	local y, x = (T.h - T.icon) / 2, T.padL + n * T.icon + (n - 1) * T.between + T.gap
	for i = 1, n do
		K.Reward(p, g.items[i], T.padL + (i - 1) * (T.icon + T.between), y, T.icon)
	end
	K.PutMid(p, words or K.ItemName(g.items[1]), T.font, words and C.trayText or K.ItemColour(g.items[1]), T.h / 2 - T.up, x,
		nil, right - x)
	K.PutMid(p, "Final reward", T.font, C.prizeSub, T.h / 2 + T.down, x, nil, right - x)
end

local function drawAll(p, m)
	local T, right = L.tray, L.wing.w - L.tray.padR
	-- a number and its words after it, their middle y down
	local function line(s, c, size, y, after)
		local _, w = K.PutMid(p, s, size, c, y, T.x)
		local x = T.x + w + T.word
		K.PutMid(p, after, size, C.prizeSub, y, x, nil, right - x)
	end
	if m.xp then
		line(Logic.Fmt(m.xp), C.xpWhite, T.font, T.h / 2 - (m.name and T.up or 0), "experience")
	end
	if m.name then
		line(Logic.Signed(m.amount), C.repGain, T.font, T.h / 2 + (m.xp and T.down or 0),
			m.name .. (m.more > 0 and " and " .. m.more .. " more" or ""))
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
