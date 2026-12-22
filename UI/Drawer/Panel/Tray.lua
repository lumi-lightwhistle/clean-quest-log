-- Clean Quest Log: the foot of the chain's panel (round 44 part 2, docs/decisions/chain-panel.md): under the steps, what
-- the chain's last step gives: its icon and name over "Final reward", or its icons and "Choose 1 of 3" over it. No foot
-- when the last step gives no item (or Questie doesn't know yet), nor on the Rewards view, which lists it.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- Building
----------------------------------------
function ns.BuildTray()
	local tray = CreateFrame("Frame", nil, F.drawerBody)
	F.tray = tray
	tray:EnableMouse(true)
	local bg = tray:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(K.WHITE)
	bg:SetAllPoints(tray)
	ns.PaintGradient(bg, C.prizeTop, C.prizeFoot)
	tray.line = K.MakeLine(tray, C.chainRule)
	F.trayPool = K.Pool(tray)
	ns.LevelNew(tray)
	tray:Hide()
end

----------------------------------------
-- The final reward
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

-- The foot's height for chain under its steps, 0 with none; what it shows is kept for the draw.
function K.PrizeH(chain)
	F.trayModel = finalGroup(chain)
	return F.trayModel and L.tray.h or 0
end

-- The foot on the panel's foot (F.trayLift high).
function K.PlaceTray()
	local T, h = L.tray, F.trayLift or 0
	F.tray:SetShown(h > 0)
	if h > 0 then
		ns.Place(F.tray, F.drawerBody, 0, L.wing.h - h, L.wing.w, h)
		K.SetLine(F.tray.line, F.tray, 0, 0, L.wing.w, T.line, T.ends, T.mid, T.fade)
	end
end

function K.RenderPrize()
	local g, T, p = F.trayModel, L.tray, F.trayPool
	K.Begin(p)
	if g then
		local right = L.wing.w - T.padR
		local y = (T.h - T.icon) / 2
		local function line(s, c, top, lh, x)
			return select(2, K.Put(p, s, T.font, c, top + (lh - T.font) / 2 + L.head.ink * T.font, nil, x, nil, right - x))
		end
		local words = Logic.ChoiceWords(g)
		local n = math.min(#g.items, T.max)
		if words then -- as many icons as leave the words their room
			local need = K.Width(select(1, K.Put(p, words, T.font, C.chainTitle, 0, nil, 0)))
			K.Begin(p)
			while n > 1 and T.padL + n * T.icon + (n - 1) * T.between + T.gap + need > right do
				n = n - 1
			end
		end
		for i = 1, n do
			K.Reward(p, g.items[i], T.padL + (i - 1) * (T.icon + T.between), y, T.icon)
		end
		local x = T.padL + n * T.icon + (n - 1) * T.between + T.gap
		line(words or K.ItemName(g.items[1]), words and C.chainTitle or K.ItemColour(g.items[1]), y, T.lh, x)
		line("Final reward", C.prizeSub, y + T.lh, T.lh2, x)
	end
	K.Done(p)
end
