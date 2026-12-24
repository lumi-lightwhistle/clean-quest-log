-- Clean Quest Log: the chain panel's Rewards view (round 49, the approved pictures, 23 Dec 2026,
-- docs/decisions/chain-panel.md): under a heading each, the items a step at a time, the gold a quest at a time (round 77), the
-- experience on your own bar, and every faction's reputation, all of the chain with what is still to come; the bars lie in the
-- header's groove (UI/Frame/Groove.lua).
-- Drawn into the panel's second scroll (UI/Drawer/Pane/DrawerScroll.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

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

local function standing(d)
	if not (d and type(d.reaction) == "number") then
		return nil
	end
	local lo, hi = d.currentReactionThreshold or 0, d.nextReactionThreshold or 0
	return { i = math.max(1, math.min(8, d.reaction)), v = (d.currentStanding or lo) - lo, max = hi - lo }
end

-- False for a header-only faction (the database gives "Alliance" a share of every capital; no bar).
local function real(d)
	return not (d and d.isHeader and not d.isHeaderWithRep)
end

----------------------------------------
-- Lines
----------------------------------------
-- Text s in the view's font, its middle y down, from `left` or ending at `right`, cut to `room`.
-- Returns the font string and its width.
local function put(p, s, c, y, left, right, room)
	return K.PutMid(p, s, L.chainGains.font, c, y, left, right, room)
end

-- A heading, `more` at its right. Returns the y under it.
local function heading(p, s, y, more)
	K.FillPlainHead(K.Get(p, "head"), p.parent, y, s, more)
	return y + L.chainPlace.h + L.chainGains.under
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

-- The steps' names as drawn, { their words, the quest }: the chat-link click on one links it.
local names = {}
local function named()
	for _, n in ipairs(F.tabArea:IsVisible() and F.tabArea:IsMouseOver() and names or {}) do
		if n.fs:IsMouseOver() then
			return n.id
		end
	end
end

local WORD = { done = { "Done", "done" }, cur = { "This step", "chainYou" } } -- at a step's right, in this colour

local function drawItems(p, y, groups)
	local G = L.chainGains
	local S, x, right = G.step, G.x, L.wing.w - G.r
	y = heading(p, "Items", y)
	for _, g in ipairs(groups) do
		local dim, word, mid = g.state == "done", WORD[g.state], y + S.mid
		local own = dim and C.rowTitle.done or word and C[word[2]] or C.chainInk
		local rw = 0
		if word then
			rw = select(2, K.PutMid(p, word[1], S.font, own, mid, nil, right)) + G.gap
		end
		local nx = x + select(2, K.PutMid(p, "Step " .. g.n, S.font, own, mid, x)) + G.gap
		local fs = K.PutMid(p, g.title or "?", S.font, dim and C.rowLevel.done or C.rowTitle.ahead, mid, nx, nil, right - rw - nx)
		names[#names + 1] = { fs = fs, id = g.id }
		y = y + S.lh
		local words = g.kind and Logic.ChoiceWords(g)
		if words then
			put(p, words, C.chainPick, mid + S.also, x, nil, right - x):SetAlpha(dim and S.dimWord or 1)
			y = y + S.also
		end
		for _, it in ipairs(g.items) do
			K.Reward(p, it, S.x, y, S.icon, dim)
			local ix = S.x + S.icon + S.name
			put(p, K.ItemName(it), K.ItemColour(it), y + S.icon / 2, ix, nil, right - ix):SetAlpha(dim and S.dim or 1)
			y = y + S.row
		end
		y = y + S.after
	end
	return y + G.next
end

----------------------------------------
-- Gold, a line for each quest that pays
----------------------------------------
-- under: how high all under it is. When the view would be higher than the panel can be the finished steps are one line.
local function drawGold(p, y, chain, all, under)
	local G = L.chainGains
	local V, x, right = G.gold, G.x, L.wing.w - G.r
	y = heading(p, "Gold", y, ns.MoneyText(all) .. " in all")
	local lines = Logic.GoldLines(chain, ns.GoldOf)
	if K.HeadH() + y + #lines * V.row + V.after + under > L.MapChainBox(ns.MapChainPlace()).h then
		lines = Logic.GoldLines(chain, ns.GoldOf, true)
	end
	for _, e in ipairs(lines) do
		local done, mid = e.state == "done", y + G.bar.mid
		local w = select(2, put(p, ns.MoneyText(e.gold), done and C.prizeSub or C.chainInk, mid, nil, right))
		local c = done and C.rowTitle.done or e.state == "current" and C.chainYou or C.rowTitle.ahead
		local fs = put(p, e.title or e.done and (e.done == 1 and "1 step done" or e.done .. " steps done") or "?", c, mid, x, nil,
			right - w - G.gap - x)
		if e.id then
			names[#names + 1] = { fs = fs, id = e.id }
		end
		y = y + V.row
	end
	return y + V.after
end

----------------------------------------
-- A bar
----------------------------------------
-- What you have (`fill` of it, 0 to 1) and what is to come (`ghost`) in colour c, its middle y down; fill nil: a full one, quiet.
local function bar(p, y, fill, ghost, c)
	local B, G = L.chainGains.bar, L.chainGains
	local g = K.Get(p, "groove").groove
	local x, to = G.x + B.inset, L.wing.w - G.r - B.inset
	local w, n = to - x, 0
	ns.PlaceGroove(g, x, to, y)
	local function part(share, a, col)
		if share > 0 and to - x > 0.3 then
			local upto = math.min(to, x + math.max(B.least, w * share))
			n = n + 1
			ns.GrooveStep(g, n, x, upto, col or c, a)
			x = upto + B.gap
		end
	end
	if fill then
		fill = math.max(0, math.min(1, fill))
		part(fill, 1)
		part(math.max(0, math.min(1 - fill, ghost or 0)), G.ghost)
	else
		part(1, L.chainBar.bar.ahead, C.chainEmpty)
	end
	ns.GrooveSteps(g, n)
end

----------------------------------------
-- Experience
----------------------------------------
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
	local G = L.chainGains
	local B, from, right = G.bar, G.x, L.wing.w - G.r
	y = heading(p, "Experience", y, Logic.Fmt(all) .. " in all")
	local rw = 0
	if not x.capped then
		rw = select(2, put(p, Logic.Fmt(left) .. " to come", C.chainInk, y + B.mid, nil, right)) + G.gap
	end
	local s = x.capped and "Maximum level"
		or x.up and ("Level %d to %d, %d%% in"):format(x.level, x.level + 1, x.to)
		or ("Level %d, %d%% to %d%%"):format(x.level, x.from, x.to)
	put(p, s, C.prizeSub, y + B.mid, from, nil, right - from - rw)
	bar(p, y + B.y, x.frac, x.ghost, C.gainXP)
	K.Hit(p, from, y - B.over, right - from, B.hit, xpTip(x, all, left))
	return y + B.nextX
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
function K.Factions(chain)
	local out, left = {}, {}
	for _, e in ipairs(Logic.RepLeft(chain, ns.Questie.RepOf)) do
		left[e.id] = e.amount
	end
	for _, e in ipairs(Logic.RepLeft(chain, ns.Questie.RepOf, 0)) do
		local d = factionData(e.id)
		if real(d) then
			local st = standing(d) or { i = 4, v = 0, max = Logic.SMAX[4] }
			out[#out + 1] = { id = e.id, name = e.name or "?", i = st.i, v = st.v, max = st.max > 0 and st.max or
				Logic.SMAX[st.i], gain = left[e.id] or 0, whole = e.amount }
		end
	end
	return Logic.StandRows(out)
end

local function drawRep(p, y, rows)
	local G = L.chainGains
	local B, x, right = G.bar, G.x, L.wing.w - G.r
	y = heading(p, "Reputation", y)
	for _, f in ipairs(rows) do
		local c = f.whole < 0 and C.repLoss or (f.gain ~= 0 and C.repGain or C.trayLabel) -- all earned: dim
		local s = Logic.Signed(f.whole) .. (f.up and " to " .. Logic.STANDING[f.after] or "")
		local room = right - x - select(2, put(p, s, c, y + B.mid, nil, right)) - G.gap
		local w = select(2, put(p, f.name, C.chainInk, y + B.mid, x, nil, room))
		put(p, Logic.STANDING[f.i], C.prizeSub, y + B.mid, x + w + G.gap, nil, room - w - G.gap)
		bar(p, y + B.y, f.v / f.max, f.gain / f.max, C.chainDone)
		K.Hit(p, x, y - B.over, right - x, B.hit, factionTip(f))
		y = y + B.next
	end
	return y
end

----------------------------------------
-- The view
----------------------------------------
-- Draws the Rewards view for chain; returns its height (kept: K.GainsView.need).
function K.DrawGains(chain)
	local G = L.chainGains
	if not F.tabPool then
		F.tabPool = K.Pool(F.tabContent)
		ns.LinkNames(F.drawer, named, true)
	end
	local p = F.tabPool
	K.Begin(p)
	names = {}
	local y = G.top
	local groups, rows = K.RewardGroups(chain), K.Factions(chain)
	if #groups > 0 then
		y = drawItems(p, y, groups)
	end
	local you, all, left = ns.M.player, Logic.ChainXP(chain), Logic.XPLeft(chain)
	local x, pays = Logic.XPLine(you, all), ns.ChainGold(chain)
	if pays and pays.all > 0 then
		local head = L.chainPlace.h + G.under
		y = drawGold(p, y, chain, pays.all, (x and head + G.bar.nextX or 0) + (#rows > 0 and head + #rows * G.bar.next or 0) + G.foot)
	end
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
	if y == G.top then -- nothing known of
		put(p, "Nothing from this chain", C.traySub, y + G.bar.mid, G.x)
		y = y + G.bar.next
	end
	K.Done(p)
	K.GainsView.need = y + G.foot
	return K.GainsView.need
end
