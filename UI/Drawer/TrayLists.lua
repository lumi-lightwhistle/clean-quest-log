-- Clean Quest Log: the chain panel's three list tabs (the chain overview round, all picked 13 Dec 2026: ..\CQL-session-
-- prompts\24-chain-overview\BUILD-PLAN.md 1.3-1.5): Route R2 (a leg each time the chain moves you, beads on a rail,
-- the swirl for a dungeon; the mock's r3.js R2), Rewards W1 (a row per step that gives items; r2.js stepRows()) and
-- XP & rep G1 (your XP bar and standing with the chain's part on them; r2.js xpBarRow(), standing()). Drawn into the
-- scrolling body UI/Drawer/TrayTabs.lua builds; each returns the height it takes and where it opens (your step).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local TO = " to " -- the game's fonts have no arrow (13 Dec 2026: "->" drew as a box)
local BLACK = { 0, 0, 0 }

-- Faction id as the game knows it: C_Reputation.GetFactionDataByID's table (Forever has no GetFactionInfoByID), or nil.
local function factionData(id)
	local rep = rawget(_G, "C_Reputation")
	if type(rep) ~= "table" or type(rep.GetFactionDataByID) ~= "function" then
		return nil
	end
	local ok, d = pcall(rep.GetFactionDataByID, id)
	return ok and type(d) == "table" and d or nil
end

-- Your standing with faction id from the game: { i (reaction 1-8), v (into it), max (its size) }, or nil.
function K.Standing(id)
	local d = factionData(id)
	if not (d and type(d.reaction) == "number") then
		return nil
	end
	local lo, hi = d.currentReactionThreshold or 0, d.nextReactionThreshold or 0
	return { i = math.max(1, math.min(8, d.reaction)), v = (d.currentStanding or lo) - lo, max = hi - lo }
end

-- False for a faction that is only a header with no standing of its own (the database gives "Alliance" a share of
-- every capital's reputation; the game has no bar for it).
function K.RealFaction(id)
	local d = factionData(id)
	return not (d and d.isHeader and not d.isHeaderWithRep)
end

-- "Questie knows no places for this chain." and the like: one line in the sub colour.
local function nothing(p, s)
	local TB = L.tray.tabs
	K.Put(p, s, TB.font, C.traySub, TB.top, nil, L.tray.padL, nil, L.tray.w - L.tray.padL - L.tray.padR)
	return TB.top + TB.adv, 0
end

------------------------------------------------------------------------------------------------------------------------
-- Route R2
------------------------------------------------------------------------------------------------------------------------
local function legTip(l, d)
	return function()
		local g = C.gold
		GameTooltip:AddLine(l.name, g[1], g[2], g[3])
		local kind = l.k == 2 and "Raid" or (l.k == 1 and "Dungeon" or nil)
		GameTooltip:AddDoubleLine(Logic.StepRange(l.steps), kind, 1, 1, 1, g[1], g[2], g[3])
		for _, n in ipairs(l.steps) do
			for _, s in ipairs(d.steps) do
				if s.n == n then
					local c = n < d.cur and C.trayTitle.done or C.white
					GameTooltip:AddLine(n .. ". " .. (s.title or "?"), c[1], c[2], c[3])
					local function nm(pl)
						return pl and pl.name or "?"
					end
					GameTooltip:AddLine("Pick up " .. nm(s.from) .. ", do it in " .. nm(s.at) .. ", hand in " .. nm(s.to), 0.67,
						0.67, 0.67, true)
				end
			end
		end
	end
end

local function drawRoute(p, d)
	local legs = Logic.Legs(d.steps, d.cur)
	if not legs then
		return nothing(p, "Questie knows no places for this chain.")
	end
	local T, TB, R = L.tray, L.tray.tabs, L.tray.tabs.route
	local right = T.w - T.padR
	local y, jump = TB.top, 0
	-- the list's beads and rail (the beads round, 13 Dec 2026: "the route tab's beads will match the list"), `route`
	-- times the list's size; a numbered bead shows the leg's first step (as the list: a number is a step's); a
	-- dungeon's swirl stops the rail as a bead would
	local B = K.BeadLook()
	local function stop(l)
		return l.k > 0 and R.swirlStop + B.gap or K.BeadStop(B, l.state, B.route)
	end
	for i, l in ipairs(legs) do
		if l.state == "cur" then
			jump = y - R.adv - TB.top
		end
		local cy = y + R.railY
		if legs[i + 1] then
			K.SetRail(K.Get(p, "rail"), B, l.state, p.parent, R.railX, cy + stop(l), cy + R.adv - stop(legs[i + 1]))
		end
		if l.k > 0 then
			K.Swirl(p, l.k, R.railX - R.swirl / 2, y + R.swirlY, R.swirl, l.state == "done")
		else
			K.SetBead(K.Get(p, "icon"), B.font and K.Get(p, "digit"), B, l.state, l.steps[1], p.parent, R.railX, cy,
				B.route)
		end
		local rw = 0
		if l.state ~= "ahead" then
			local _, w = K.Put(p, l.state == "cur" and "You're here" or "Done", TB.font,
				l.state == "cur" and C.gold or C.trayTitle.done, y + R.rightY, TB.font, nil, right, R.rightRoom)
			rw = w + 6
		end
		local c = l.state == "done" and C.trayTitle.done or (l.state == "cur" and C.white or C.trayText)
		K.Put(p, l.name, TB.font, c, y, nil, R.x, nil, right - R.x - rw)
		K.Put(p, l.line, TB.font, C.traySub, y + R.subY, nil, R.x, nil, right - R.x)
		K.Hit(p, T.padL, y, right - T.padL, R.adv, legTip(l, d))
		y = y + R.adv
	end
	return y - R.adv + R.tail, math.max(0, jump)
end

------------------------------------------------------------------------------------------------------------------------
-- Rewards W1
------------------------------------------------------------------------------------------------------------------------
local function drawRewards(p, d)
	if #d.groups == 0 then
		return nothing(p, "Questie knows no item rewards for this chain.")
	end
	local T, TB, W = L.tray, L.tray.tabs, L.tray.tabs.rewards
	local right = T.w - T.padR
	local y, jump = TB.top, nil
	for _, g in ipairs(d.groups) do
		if not jump and g.n >= d.cur then
			jump = y - TB.top
		end
		local dim = g.state == "done"
		local c = dim and C.trayTitle.done or (g.state == "cur" and C.white or C.trayLabel)
		K.Put(p, ("Step " .. g.n):upper(), TB.caps, c, y + W.stepY, nil, T.padL, nil, W.labelW)
		K.Put(p, g.n == d.total and "The end" or "Yours", TB.font, C.traySub, y + W.subY, nil, T.padL, nil, W.labelW)
		-- the choices, then (a "split": one of them plus the rest) a faint line centred in a wider gap (take B, 13 Dec)
		local x = W.x
		for k, it in ipairs(g.items) do
			if g.kind == "split" and k == g.nChoice + 1 then
				local prev = x - W.gap
				local D = L.tray.item.div
				K.Solid(p, C.mapLine, D.a, prev + (W.split - D.w) / 2, y + W.iconY + (W.icon - W.divH) / 2, D.w, W.divH)
				x = prev + W.split
			end
			K.Item(p, it, x, y + W.iconY, W.icon, dim)
			x = x + W.icon + W.gap
		end
		-- right of the icons: a lone item's name, else the group's words ("One of", ...: the column was too narrow)
		local nx = x - W.gap + W.nameGap
		if not g.choice then
			K.Put(p, g.items[1].name or "", TB.font, K.ItemColour(g.items[1]), y + W.nameY, nil, nx, nil, right - nx)
		else
			K.Put(p, Logic.KindWords(g), TB.font, C.traySub, y + W.nameY, nil, nx, nil, right - nx)
		end
		y = y + W.adv
	end
	return y, jump or 0
end

------------------------------------------------------------------------------------------------------------------------
-- XP & rep G1
------------------------------------------------------------------------------------------------------------------------
-- A value bar (r2.js bar()): a black edge, the back, the fill (0-1), the chain's part after it (0-1 more), ticks.
local function bar(p, x, y, w, h, fill, ghost, col, gcol, ticks)
	local G = L.tray.tabs.gain
	K.Solid(p, BLACK, 0.85, x - G.edge, y - G.edge, w + 2 * G.edge, h + 2 * G.edge, -2) -- alpha: the bar's edge
	K.Solid(p, C.gainBack, 1, x, y, w, h, -1)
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

local function drawGain(p, d)
	local T, TB, G = L.tray, L.tray.tabs, L.tray.tabs.gain
	local right, room = T.w - T.padR, T.w - T.padL - T.padR
	local lab, wh = K.Code(C.trayLabel), K.Code(C.white)
	local y = TB.top
	local x = d.xpLine
	if x then
		local s = x.up and ("Level " .. x.level .. lab .. TO .. "|r" .. wh .. (x.level + 1) .. "|r" .. lab .. ", " .. x.to
			.. "% in|r") or ("Level " .. x.level .. lab .. ", " .. x.from .. "%" .. TO .. "|r" .. wh .. x.to .. "%|r")
		K.Put(p, s, TB.font, C.traySub, y, G.xp, T.padL, nil, room - G.xpRoom)
		local _, nw = K.Put(p, Logic.Fmt(d.xpLeft), G.xp, C.white, y, G.xp, nil, right)
		K.Icon(p, K.XP_ICON, right - nw - G.iconGap - G.icon, y, G.icon)
		bar(p, T.padL, y + G.barY, room, G.barH, x.frac, x.ghost, C.gainXP, C.gainXPGhost, G.ticks)
		K.Hit(p, T.padL, y, room, G.barY + G.barH, K.XPTip(d))
		y = y + G.barY + G.barH + G.xpAfter
	end
	-- every faction the chain gives reputation, its whole amount shown; the part still to come is the bar's ghost
	local facs, left = {}, {}
	for _, e in ipairs(Logic.RepLeft(d.chain, ns.Questie.RepOf)) do
		left[e.id] = e.amount
	end
	for _, e in ipairs(Logic.RepLeft(d.chain, ns.Questie.RepOf, 0)) do
		if K.RealFaction(e.id) then
			local st = K.Standing(e.id) or { i = 4, v = 0, max = Logic.SMAX[4] } -- unknown to the game: Neutral
			facs[#facs + 1] = { id = e.id, name = e.name or "?", i = st.i, v = st.v, max = st.max > 0 and st.max or
				Logic.SMAX[st.i], gain = left[e.id] or 0, whole = e.amount }
		end
	end
	local rows, rest = Logic.StandRows(facs, G.top)
	for _, f in ipairs(rows) do
		local sc = C.standing[f.i]
		K.Put(p, f.name .. " " .. K.Code(sc) .. Logic.STANDING[f.i] .. "|r", TB.font, C.trayText, y, nil, T.padL, nil,
			room - G.nameRoom)
		local up = f.up and (lab .. TO .. "|r" .. K.Code(C.standing[f.after]) .. Logic.STANDING[f.after] .. "|r") or ""
		local gc = f.whole < 0 and C.repLoss or (f.gain ~= 0 and C.trayRep or C.traySub) -- all earned: dim
		K.Put(p, Logic.Signed(f.whole) .. up, TB.font, gc, y, nil, nil, right, G.gainRoom)
		bar(p, T.padL, y + G.standY, room, G.standH, f.v / f.max, f.gain / f.max, sc,
			f.up and C.standing[f.after] or C.gainRepGhost)
		K.Hit(p, T.padL, y, room, G.standY + G.standH, factionTip(f))
		y = y + G.standY + G.standH + G.standAfter
	end
	if rest then
		K.Put(p, rest, TB.font, C.traySub, y, nil, T.padL, nil, room)
		K.Hit(p, T.padL, y, room, TB.adv, K.RepTip(d))
		y = y + TB.adv
	end
	if not x and #rows == 0 then
		return nothing(p, "Nothing more to gain from this chain.")
	end
	return y, 0
end

------------------------------------------------------------------------------------------------------------------------
-- Drawing a list tab
------------------------------------------------------------------------------------------------------------------------
local DRAW = { route = drawRoute, rw = drawRewards, gain = drawGain }

-- Draws list tab `tab` ("route", "rw" or "gain") for the tabs' data d into the scrolling body; returns the height it
-- takes and the offset it opens at (your step).
function K.DrawList(tab, d)
	local p = F.tabListPool
	K.Begin(p)
	local total, jump = DRAW[tab](p, d)
	K.Done(p)
	F.tabContent:SetHeight(ns.U(math.max(total, L.tray.tabs.bodyH)))
	return total, jump
end
