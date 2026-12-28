-- Clean Quest Log: rendering the chain's panel: where every place and step goes (drawn: ChainSteps.lua), which finished ones fold
-- (ChainFold.lua), the panel's height, and the pane's render (ns.RenderDrawer).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

----------------------------------------
-- Who of the party is on each step
----------------------------------------
-- { [row index] = { who, size } } for the rows someone is on, and a signature of it all; out of a group nothing is asked.
local function partyOn(chain)
	local on, parts = {}, {}
	if not ns.Party.InGroup() then
		return on, ""
	end
	for i, r in ipairs(chain.rows) do
		local who, size = ns.Party.Who(r)
		local names = {}
		for k, m in ipairs(who) do
			names[k] = m.name
		end
		on[i] = #who > 0 and { who = who, size = size } or nil
		parts[i] = #who .. "/" .. size .. ":" .. table.concat(names, ",") -- names: the hover lists them
	end
	return on, table.concat(parts, "|")
end

-- Everyone on the rows `from` to `to`, each once: as one row's, or nil.
local function together(on, from, to)
	local out, met = nil, {}
	for k = from, to do
		for _, m in ipairs(on[k] and on[k].who or {}) do
			out = out or { who = {}, size = on[k].size }
			if not met[m.name] then
				met[m.name] = true
				out.who[#out.who + 1] = m
			end
		end
	end
	return out
end

----------------------------------------
-- Where everything goes
----------------------------------------
-- The chain's places (Logic.ChainParts), worked out again when the chain or its places are other ones.
local partsFor, parts
local function chainParts(chain)
	if partsFor ~= chain then
		partsFor, parts = chain, ns.Logic.ChainParts(chain.rows, ns.Questie.StepPlaces)
	end
	return parts
end

-- The place a step of the chain is done in: r a row of it, or a step's number (its first row's).
function ns.ChainPart(chain, r)
	for _, pt in ipairs(chainParts(chain)) do
		for i = pt.first, pt.last do
			if chain.rows[i] == r or chain.rows[i].step == r then
				return pt
			end
		end
	end
	return nil
end

-- The index of the part your step is in; nil with none.
local function mineOf(chain)
	for i, pt in ipairs(chainParts(chain)) do
		if pt.state == "cur" then
			return i
		end
	end
end

-- The plan of the steps from part `from` on: { total, high (how far down your place starts), heads = { { part, y } },
-- rows = { [row index] = { y, h, two } } (none for one shut in), more = { n (how many), [index of the first row under it] = a line of
-- ChainMore.lua: { nth, y, h, n, under, open, party } }, places = { { part, head (its index in heads; nil: no name), top, foot } }, apart (what
-- each row is higher by) } (units in the content; two: with its second line); high: down to part `mine`. on: who is on each row;
-- pick: the row with its second line shown beside yours. Once drawn (ChainSteps.lua) it has far, need (the panel's height), box (its
-- left) and off (the steps' scroll) too. open: which "more" lines you opened or shut (S.panel.more).
local function plan(chain, from, pick, on, mine, open)
	local R, P, S = L.chainRow, L.chainPlace, L.chainSide
	local all = chainParts(chain)
	local hidden, more = ns.Logic.SidesShown(chain.rows, open, S.most, S.first)
	local out = { chain = chain, parts = all, heads = {}, rows = {}, places = {}, more = { n = 0 } }
	local one = #all == 1 and all[1].name ~= nil -- all done in one place: its steps a little apart
	out.apart = one and P.one.row or 0
	local y = 0
	for i = from, #all do
		local pt = all[i]
		if i == mine then
			out.high = y
		end
		local place = { part = pt, top = y }
		out.places[#out.places + 1] = place
		if pt.name then
			out.heads[#out.heads + 1] = { part = pt, y = y }
			place.head = #out.heads
			y = y + P.h + P.under
		end
		for k = pt.first, pt.last do
			local m = more[k]
			if m then
				m.y, m.h, m.party = y, R.h + out.apart, not m.open and together(on, k, k + m.n - 1) or nil
				out.more.n = out.more.n + 1
				m.nth, out.more[k] = out.more.n, m
				y = y + m.h
			end
			if not hidden[k] then
				local h, two = K.RowH(chain.rows[k], pick == k)
				h = h + out.apart
				out.rows[k] = { y = y, h = h, two = two }
				y = y + h
			end
		end
		place.foot = y
		if one then
			y = y + P.one.foot
		end
		y = y + P.after
	end
	out.total = y + R.foot
	return out
end

-- The finished steps to fold ({ part (the first one shown), n, names, party }) when the whole chain is higher than the panel can be: the
-- places from the top on, down to yours or to one with a side quest you haven't done (the user, 28 Dec 2026); else nil. on: partyOn's.
-- As high as it is before you open a "more" line: opening one folds nothing away.
local function foldOf(chain, on)
	local mine, all, i = mineOf(chain), chainParts(chain), 1
	while mine and i < mine and not all[i].left do
		i = i + 1
	end
	if i < 2 or L.chainTabs.h + (F.trayLift or 0) + plan(chain, 1, nil, on, nil, {}).total <= L.mmBox.map.h then
		return nil
	end
	local out, seen = { part = i, n = 0, names = {}, party = together(on, 1, all[i].first - 1) }, {}
	for p = 1, i - 1 do
		local pt = all[p]
		out.n = out.n + #pt.steps
		if pt.name and not seen[pt.name] then
			seen[pt.name] = true
			out.names[#out.names + 1] = pt.name
		end
	end
	return out
end

----------------------------------------
-- Scrolling to a step
----------------------------------------
-- As the chain comes into view (S.panel.jump, ns.JumpChain) it scrolls to the quest you are on: L.wing.jump under the view's top; the
-- scroll holds it back at the chain's end; on Rewards, once the steps are shown again.
local function jumpOff(chain, p)
	for k, r in ipairs(chain.rows) do
		if r.state == "current" and p.rows[k] then
			return math.max(0, p.rows[k].y - L.wing.jump)
		end
	end
	return 0
end

-- A new pick is kept in view: the rows glide until it clears both ends' fades; other draws keep the scroll.
local function keepPick(chain, p)
	local P, v, E = ns.S.panel, K.StepsView, L.chainFade
	local was = P.kept
	P.kept = P.pick and chain.rows[P.pick] and P.pick or nil
	local at, H, off = P.kept and p.rows[P.kept], K.ChainAreaH(), v.off()
	if not at or P.kept == was then -- (none: folded away)
		return
	end
	local to = off
	if at.y + at.h + E.foot > off + H then
		to = at.y + at.h + E.foot - H
	end
	if at.y - E.top < to then
		to = math.max(0, at.y - E.top)
	end
	if to ~= off then
		ns.WheelDrawer(to - off)
	end
end

-- The once-a-second party check (App/Lifecycle.lua's ticker): redraws the pane when the party on its steps changed.
function ns.CheckChainParty()
	local chain = F.drawerChain
	if not (chain and ns.DrawerIsOpen()) then
		return
	end
	local _, sig = partyOn(chain)
	if sig ~= F.chainPartySig then
		ns.Redraw({ chain = true })
	end
end

----------------------------------------
-- A show keeps the rows (lean-down SP3, IG5): when nothing they read changed since they were drawn
----------------------------------------
-- Setters saved while the window was shut don't draw (they draw a shown window; the show does): every plain value of
-- ns.db, by key.
local function settingsPrint()
	local db, keys = ns.db, {}
	if not db then
		return "-"
	end
	for k, v in pairs(db) do
		if type(v) ~= "table" then
			keys[#keys + 1] = tostring(k) .. "=" .. tostring(v)
		end
	end
	table.sort(keys)
	return table.concat(keys, ",")
end

-- Everything the panel's draw reads besides its scroll (kept in range by every draw), what the chain gives (S.missed) and the height
-- it gave its box (a new lay-out undoes it); party: the party signature.
local function drawKey(chain, party)
	local S, W, M = ns.S, L.wing, ns.M
	local ready = {} -- the second line of yours, and of its side quests in your log: ready to turn in
	for i, r in ipairs(M and chain and chain.rows or {}) do
		ready[#ready + 1] = M.byId[r.id] and M.byId[r.id].ready and i or nil
	end
	return table.concat({ tostring(S.sel), table.concat(ready, ","), tostring(chain), tostring(S.panel.pick), tostring(S.panel.view),
		tostring(K.FoldOpen()), W.w, W.h, L.k, party, M and M.player.level or 0, settingsPrint() }, "|")
end

----------------------------------------
-- The panel's render
----------------------------------------
-- The Rewards view drawn: how high the panel is with it; p: the plan of the steps, never higher than it.
local function gainsHigh(chain, p)
	return math.max(p.steps, K.HeadH() + K.DrawGains(chain))
end

-- The panel for the chain: the view's content is laid out first, the box sized to it (as tall as its content, never past
-- the map), then all is placed and drawn. The Rewards view never makes the panel shorter than the steps do.
-- on, sig: partyOn's, read already. turn: the steps in sight now, the rest in the frames after (ChainSteps.lua).
local function drawPanel(chain, on, sig, turn)
	K.EndFold() -- drawn mid-slide: where it was going
	K.EndBlend()
	F.chainPartySig = sig
	F.trayLift = K.PrizeH(chain)
	local fold = foldOf(chain, on)
	K.SetFold(fold)
	local p = plan(chain, fold and not K.FoldOpen() and fold.part or 1, ns.S.panel.pick, on, fold and fold.part, ns.S.panel.more)
	p.folded, p.foot = fold ~= nil, F.trayLift
	p.steps = L.chainTabs.h + (fold and L.chainFold.h or 0) + F.trayLift + p.total
	F.chainNeed = p.steps
	if K.OnRewards() then
		F.trayLift = 0
		F.chainNeed = gainsHigh(chain, p)
	end
	p.need = F.chainNeed
	if not ns.PlaceMapChain(F.chainNeed) then
		ns.PlacePane() -- the box stays: what is in it may still have moved (its foot, its view)
	end
	p.box = L.wing.x
	K.RenderTabs()
	K.RenderFold(fold)
	K.RenderPrize()
	F.chainPlan = p
	K.DrawSteps(p, on, turn)
	-- only the view shown: Rewards has no foot under it, and its taller area would cut the steps' scroll short
	if K.OnRewards() then
		K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)
		ns.S.panel.kept, p.off = nil, ns.S.panel.off
		return
	end
	if ns.S.panel.jump then
		ns.StopGlide("chain")
		ns.S.panel.off, ns.S.panel.jump = jumpOff(chain, p), nil
	end
	K.SetSteps(p)
	keepPick(chain, p)
	p.off = ns.S.panel.off
end

local function drawWhole(chain)
	F.chainRowsKey = nil
	drawPanel(chain, partyOn(chain))
end

-- What the chain gives (App/Lifecycle.lua: an item named, your XP, a standing, gold), where the panel stands as it is: the Rewards
-- view, or the foot under the steps. Where one is another height now, all of the panel.
local function drawGives(chain)
	local p, all = F.chainPlan, K.OnRewards()
	local foot = K.PrizeH(chain)
	if foot ~= p.foot or all and gainsHigh(chain, p) ~= F.chainNeed then
		drawWhole(chain)
	elseif all then
		K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)
	else
		K.RenderPrize()
	end
end

-- Another chain than the panel was last drawn for: what is in sight of it comes first (K.DrawSteps).
local function isAnother(chain)
	return not F.chainPlan or F.chainPlan.chain ~= chain
end

-- As the window opens (how: "show") or its view turns ("turn") the panel stays as it is when its key is the last draw's.
local function mapChain(chain, how)
	if not chain then
		return
	end
	local on, party = partyOn(chain)
	if how and F.chainRowsKey and drawKey(chain, party) == F.chainRowsKey then
		if ns.S.panel.jump and not K.OnRewards() then
			K.StepsView.set(jumpOff(chain, F.chainPlan))
			ns.S.panel.jump = nil
		end
		if ns.Snapshot.missed then
			ns.Try("chain gives", drawGives, chain)
		end
	else
		local ok = ns.Try("chain panel", drawPanel, chain, on, party, how == "turn" or isAnother(chain))
		-- keyed only when drawn shown: a hidden draw (the warm-up) is measured again on the first show
		F.chainRowsKey = ok and ns.frame:IsShown() and drawKey(chain, party) or nil
	end
end

ns.Paint(function()
	F.chainRowsKey = nil -- another look: all of it is drawn again
end)

-- The panel alone, not the map: all of it, or what the chain gives (Core/Draw.lua). Nothing with the pane shut.
local function openChain()
	return ns.DrawerIsOpen() and ns.SelectedChain() or nil
end

function ns.RenderChainPanel()
	local chain = openChain()
	F.chainRowsKey = nil
	if chain then
		drawWhole(chain)
	end
end

function ns.RenderGives()
	local chain, p = openChain(), F.chainPlan
	if chain then
		(p and p.chain == chain and drawGives or drawWhole)(chain)
	else
		F.chainRowsKey = nil
	end
end

-- What ns.MapContext reads that can change: the quest, the pick, the place and the zone (the quest's and the chain's tables are
-- compared themselves: ctx.q, ctx.chain).
local function ctxKey()
	local S = ns.S
	return table.concat({ tostring(S.sel), tostring(S.panel.pick), tostring(S.panel.obj), tostring(S.panel.mapZ) }, "|")
end

-- The pane for the selected quest, and what goes with it: the page's chain header, the docked map and its band. how: "show", the window
-- opens; "turn", its view turns; nil: something in it changed (Core/Draw.lua).
function ns.RenderDrawer(how)
	local S = ns.S
	ns.SettlePick()
	local chain = ns.SelectedChain()
	F.drawerChain = chain
	if ns.MapChainOpen() and isAnother(chain) and not F.drawer:IsVisible() then
		F.chainRowsKey = nil
		K.ClearSteps() -- or the game lays the last quest's out as the pane shows (7 ms for 29 steps, 25 Dec 2026), to be hidden at once
	end
	ns.SyncDrawer()
	-- A show keeps the map's context when the quest, its model, chain and pick are the same (lean-down SP3)
	local ready = ns.PlaceReady()
	local old, ctx = F.mapCtx, nil
	if how == "show" and ready and old and old.chain == chain and old.q == ns.MapQuest() and ctxKey() == F.mapCtxKey then
		ctx = F.mapCtx
	else
		ctx = ready and ns.MapContext() or nil
	end
	if ctx and S.panel.obj ~= nil and ctx.obj == nil then -- the picked place is gone
		ns.SetPick(S.panel.pick, nil, S.panel.mapZ)
	end
	if ctx and S.panel.mapZ and not ns.MapZoneKnown(ctx, S.panel.mapZ) then -- the chosen zone left the quest
		ns.SetPick(S.panel.pick, S.panel.obj, nil)
		ctx = ns.MapContext()
	end
	F.mapCtx = ctx
	F.mapCtxKey = ctx and ctxKey() or nil
	ns.Try("docked map", ns.MapDock.Render, ctx) -- Blizzard's map, docked (UI/Map/MapDock.lua)
	ns.Try("map band", ns.RenderMapBand, ctx)
	if ns.DrawerIsOpen() then
		mapChain(chain, how)
	elseif not how then
		F.chainRowsKey = nil -- the rows aren't drawn: the next draw is a full one
	end
	ns.RenderMapChainBits()
end
