-- Clean Quest Log: the chain panel's Rewards view (round 44 part 2, the approved picture, docs/decisions/chain-panel.md):
-- under a heading each, the items a step at a time, the experience on your own bar, and every faction's reputation, all
-- of the chain with what is still to come. Drawn into the panel's second scroll (UI/Drawer/Pane/DrawerScroll.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local BLACK = { 0, 0, 0 }

----------------------------------------
-- The game's factions
----------------------------------------
-- C_Reputation.GetFactionDataByID's table for a faction id (Forever has no GetFactionInfoByID), or nil.
local function factionData(id)
	local rep = rawget(_G, "C_Reputation")
	if type(rep) ~= "table" or type(rep.GetFactionDataByID) ~= "function" then
		return nil
	end
	local ok, d = pcall(rep.GetFactionDataByID, id)
	return ok and type(d) == "table" and d or nil
end

function K.Standing(id)
	local d = factionData(id)
	if not (d and type(d.reaction) == "number") then
		return nil
	end
	local lo, hi = d.currentReactionThreshold or 0, d.nextReactionThreshold or 0
	return { i = math.max(1, math.min(8, d.reaction)), v = (d.currentStanding or lo) - lo, max = hi - lo }
end

-- False for a header-only faction (the database gives "Alliance" a share of every capital; no bar).
function K.RealFaction(id)
	local d = factionData(id)
	return not (d and d.isHeader and not d.isHeaderWithRep)
end

----------------------------------------
-- Lines
----------------------------------------
-- A text of the view's font on a line `lh` high at y, its capitals on the line's middle; from `left` or ending at
-- `right`, cut to `room`. Returns the font string and its width.
local function put(p, s, c, y, lh, left, right, room)
	local f = L.chainGains.font
	return K.Put(p, s, f, c, y + (lh - f) / 2 + L.head.ink * f, nil, left, right, room)
end

-- A heading, its thin line to the panel's right edge (or to `more`, in white there). Returns the y under it.
local function heading(p, s, y, more)
	local G, T, P = L.chainGains.head, L.tray, L.chainPlace
	local right = L.wing.w - T.padR
	local _, w = put(p, s, C.placeName.ahead, y, G.h, T.padL)
	local mw = 0
	if more then
		_, mw = put(p, more, C.white, y, G.h, nil, right)
		mw = mw + G.gap
	end
	local x = T.padL + w + G.gap
	if right - mw - x > 1 then
		K.SetLine(K.Get(p, "line"), p.parent, x, y + G.h / 2, right - mw - x, P.line, P.a, (P.a + P.to) / 2, 0.5, P.to)
	end
	return y + G.h
end

----------------------------------------
-- Items, a step at a time
----------------------------------------
-- What each step gives (Logic.RewardGroups); the ones drawn without a name are looked out for (F.tabWant).
function K.RewardGroups(chain)
	local groups = Logic.RewardGroups(chain, ns.Questie.PanelItems, chain.current)
	F.tabWant = {}
	for _, g in ipairs(groups) do
		for _, it in ipairs(g.items) do
			if not it.name and it.itemID then
				F.tabWant[it.itemID] = true
			end
		end
	end
	return groups
end

-- An item drawn without its name has loaded (Forever's cache answers late): drawn again.
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	if F.tabWant and F.tabWant[id] and F.drawer and F.drawer:IsVisible() then
		F.tabWant[id] = nil
		ns.RenderTray()
	end
end)

local LOOK = { done = { "Yours", "rwYours" }, cur = { "This step", "chainTabOn" } }

local function drawItems(p, y, groups)
	local G, T = L.chainGains, L.tray
	local S = G.step
	local left, right = T.padL, L.wing.w - T.padR
	y = heading(p, "Items", y)
	for _, g in ipairs(groups) do
		local dim, look = g.state == "done", LOOK[g.state]
		local rw = 0
		if look then
			_, rw = put(p, look[1], C[look[2]], y, S.lh, nil, right)
			rw = rw + S.gap
		end
		local c = dim and C.rowTitle.done or (g.state == "cur" and C.chainTabOn or C.rwStep)
		local _, w = put(p, "Step " .. g.n, c, y, S.lh, left)
		local x = left + w + S.gap
		put(p, g.title or "?", C.prizeSub, y, S.lh, x, nil, right - rw - x)
		y = y + S.lh + S.after
		local words = g.kind and Logic.ChoiceWords(g)
		if words then
			put(p, words, C.placeName.ahead, y, S.lh2, left, nil, right - left)
			y = y + S.also
		end
		for _, it in ipairs(g.items) do
			K.Reward(p, it, left, y + (S.row - S.icon) / 2, S.icon, dim)
			local nx = left + S.icon + S.name
			local fs = put(p, K.ItemName(it), K.ItemColour(it), y, S.row, nx, nil, right - nx)
			fs:SetAlpha(dim and S.dim or 1)
			y = y + S.row
		end
		y = y + S.next
	end
	return y
end

----------------------------------------
-- Experience
----------------------------------------
-- fill nil: the maximum level's bar, full in the window's bar's grey stone.
local function bar(p, x, y, w, h, fill, ghost, col, gcol, ticks)
	local G = L.chainGains
	K.Solid(p, BLACK, 0.85, x - G.edge, y - G.edge, w + 2 * G.edge, h + 2 * G.edge, -2) -- alpha: the bar's edge
	K.Solid(p, C.gainBack, 1, x, y, w, h, -1)
	if not fill then
		local t = K.Get(p, "stone")
		ns.XPStone(t, w)
		ns.Place(t, p.parent, x, y, w, h)
	end
	local f = math.max(0, math.min(1, fill or 0))
	if f > 0 then
		K.Solid(p, col, 1, x, y, w * f, h, 0)
	end
	local gw = math.max(0, math.min(1, f + (ghost or 0)) - f)
	if gw > 0 then
		K.Solid(p, gcol, gcol[4] or 1, x + w * f, y, w * gw, h, 1)
	end
	for i = 1, (ticks or 0) - 1 do
		K.Solid(p, BLACK, 0.55, x + w * i / ticks, y, G.tick, h, 3) -- alpha: the bar's dividers
	end
end

-- Under the pointer: the whole chain's, what you have had of it, what is to come (at the maximum level the total alone).
local function xpTip(x, all, left)
	return function()
		local g, w, d, h = C.gold, C.white, C.trayLabel, C.rowTitle.done
		GameTooltip:AddLine("Experience", g[1], g[2], g[3])
		GameTooltip:AddDoubleLine("The whole chain", Logic.Fmt(all), w[1], w[2], w[3], w[1], w[2], w[3])
		if x.capped then
			GameTooltip:AddLine("Maximum level: none of it is yours", d[1], d[2], d[3])
			return
		end
		if left < all then
			GameTooltip:AddDoubleLine("Earned so far", Logic.Fmt(all - left), h[1], h[2], h[3], h[1], h[2], h[3])
		end
		GameTooltip:AddDoubleLine("Still to come", Logic.Fmt(left), g[1], g[2], g[3], g[1], g[2], g[3])
	end
end

-- Your level and what the chain still brings it to; at the maximum level the chain's XP is none of yours.
local function drawXP(p, y, x, all, left)
	local G, T = L.chainGains, L.tray
	local X, from, right = G.xp, T.padL, L.wing.w - T.padR
	y = heading(p, "Experience", y, Logic.Fmt(all) .. " in all")
	local lab, wh = K.Code(C.trayLabel), K.Code(C.white)
	local rw = 0
	if not x.capped then
		local _, w = put(p, Logic.Fmt(left) .. " to come", C.white, y, X.lh, nil, right)
		K.Icon(p, K.XP_ICON, right - w - X.iconGap - X.icon, y + (X.lh - X.icon) / 2, X.icon)
		rw = w + X.iconGap + X.icon + X.iconGap
	end
	local s = x.capped and "Maximum level"
		or x.up and ("Level %d to %s%d|r, %d%% in"):format(x.level, wh, x.level + 1, x.to)
		or ("Level %d, %d%% to %s%d%%|r"):format(x.level, x.from, wh, x.to)
	put(p, lab .. s .. "|r", C.trayLabel, y, X.lh, from, nil, right - from - rw)
	bar(p, from, y + X.lh, right - from, X.barH, x.frac, x.ghost, C.gainXP, C.gainXPGhost, G.ticks)
	K.Hit(p, from, y, right - from, X.lh + X.barH, xpTip(x, all, left))
	return y + X.lh + X.barH + X.next
end

----------------------------------------
-- Reputation
----------------------------------------
local function factionTip(f)
	return function()
		local S, N, g = Logic.SMAX, Logic.STANDING, C.gold
		GameTooltip:AddLine(f.name, 1, 1, 1)
		local cn = C.standing[f.i]
		GameTooltip:AddDoubleLine("The whole chain", Logic.Signed(f.whole), 0.67, 0.67, 0.67, 1, 1, 1)
		if f.whole ~= f.gain then
			GameTooltip:AddDoubleLine("Earned so far", Logic.Signed(f.whole - f.gain), 0.67, 0.67, 0.67, 0.25, 0.75, 0.25)
		end
		GameTooltip:AddDoubleLine("You now", N[f.i] .. " " .. Logic.Fmt(f.v) .. " / " .. Logic.Fmt(f.max), 0.67, 0.67, 0.67,
			cn[1], cn[2], cn[3])
		if f.gain ~= 0 then
			local a, av = Logic.StandAfter(f.i, f.v, f.gain)
			local ca = C.standing[a]
			GameTooltip:AddDoubleLine("Still to come", Logic.Signed(f.gain), 0.67, 0.67, 0.67, g[1], g[2], g[3])
			GameTooltip:AddDoubleLine("After the chain", N[a] .. " " .. Logic.Fmt(av) .. " / " .. Logic.Fmt(S[a]), 0.67,
				0.67, 0.67, ca[1], ca[2], ca[3])
		end
	end
end

-- The chain's factions with your standing with each (Neutral when the game knows none): { id, name, i, v, max, whole, gain
-- (what is still to come) }, in Logic.StandRows' order.
local function factions(chain)
	local out, left = {}, {}
	for _, e in ipairs(Logic.RepLeft(chain, ns.Questie.RepOf)) do
		left[e.id] = e.amount
	end
	for _, e in ipairs(Logic.RepLeft(chain, ns.Questie.RepOf, 0)) do
		if K.RealFaction(e.id) then
			local st = K.Standing(e.id) or { i = 4, v = 0, max = Logic.SMAX[4] }
			out[#out + 1] = { id = e.id, name = e.name or "?", i = st.i, v = st.v, max = st.max > 0 and st.max or
				Logic.SMAX[st.i], gain = left[e.id] or 0, whole = e.amount }
		end
	end
	return Logic.StandRows(out)
end

local function drawRep(p, y, rows)
	local G, T = L.chainGains, L.tray
	local R, left, right = G.rep, T.padL, L.wing.w - T.padR
	y = heading(p, "Reputation", y)
	for _, f in ipairs(rows) do
		local sc = C.standing[f.i]
		local c = f.whole < 0 and C.repLoss or (f.gain ~= 0 and C.repGain or C.trayLabel) -- all earned: dim
		local s = Logic.Signed(f.whole) .. (f.up and " to " .. Logic.STANDING[f.after] or "")
		local _, w = put(p, s, c, y, R.lh, nil, right)
		put(p, f.name .. " " .. K.Code(sc) .. Logic.STANDING[f.i] .. "|r", C.trayText, y, R.lh, left, nil,
			right - left - w - G.step.gap)
		bar(p, left, y + R.lh, right - left, R.barH, f.v / f.max, f.gain / f.max, sc,
			f.up and C.standing[f.after] or C.gainRepGhost)
		K.Hit(p, left, y, right - left, R.lh + R.barH, factionTip(f))
		y = y + R.lh + R.barH + R.next
	end
	return y
end

----------------------------------------
-- The view
----------------------------------------
-- Draws the Rewards view for chain; returns its height (kept: K.GainsView.need).
function K.DrawGains(chain)
	local G = L.chainGains
	local p = F.tabPool or K.Pool(F.tabContent)
	F.tabPool = p
	K.Begin(p)
	local y = G.top
	local groups, rows = K.RewardGroups(chain), factions(chain)
	if #groups > 0 then
		y = drawItems(p, y, groups)
	else
		put(p, "No items from this chain", C.traySub, y, G.head.h, L.tray.padL)
		y = y + G.head.h
	end
	local you, all, left = ns.M.player, Logic.ChainXP(chain), Logic.XPLeft(chain)
	local x = Logic.XPLine(you, all)
	if x then
		if not x.capped then
			x = Logic.XPLine(you, left) or { level = you.level, frac = you.xp / you.max, ghost = 0,
				from = math.floor(100 * you.xp / you.max + 0.5) }
			x.to = x.to or x.from
		end
		y = drawXP(p, y, x, all, left)
	end
	if #rows > 0 then
		y = drawRep(p, y, rows)
	end
	K.Done(p)
	K.GainsView.need = y + G.foot
	return K.GainsView.need
end
