-- Clean Quest Log: rendering the chain's panel: where every place and step goes, which finished ones fold (ChainFold.lua), the
-- panel's height, and the pane's render (ns.RenderDrawer).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

----------------------------------------
-- Who of the party is on each step
----------------------------------------
-- { [row index] = { who, size } } for the rows someone is on, and a signature of it all.
local function partyOn(chain)
	local on, parts = {}, {}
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

-- The part your step is in; nil with none.
local function mineOf(chain)
	for i, pt in ipairs(chainParts(chain)) do
		if pt.state == "cur" then
			return i, pt
		end
	end
end

-- The plan of the steps from part `from` on: { total, high (how far down your place starts), heads = { { part, y } },
-- rows = { [row index] = { y, h, two } } } (units in the content; two: with its second line); pick: the row with its second line
-- shown beside yours.
local function plan(chain, from, pick)
	local R, P = L.chainRow, L.chainPlace
	local out, all = { heads = {}, rows = {} }, chainParts(chain)
	local one = #all == 1 and all[1].name ~= nil -- all done in one place: its steps a little apart
	local y = 0
	for i = from, #all do
		local pt = all[i]
		if i == mineOf(chain) then
			out.high = y
		end
		if pt.name then
			out.heads[#out.heads + 1] = { part = pt, y = y }
			y = y + P.h + P.under
		end
		for k = pt.first, pt.last do
			local h, two = K.RowH(chain.rows[k], pick == k)
			h = h + (one and P.one.row or 0)
			out.rows[k] = { y = y, h = h, two = two }
			y = y + h
		end
		if one then
			y = y + P.one.foot
		end
		y = y + P.after
	end
	out.total = y + R.foot
	return out
end

-- The finished steps to fold ({ part (the first one shown), n, names, party }): the places before yours, when the whole chain
-- is higher than the panel can be; else nil. on: who is on each row (partyOn).
local function foldOf(chain, on)
	local i = mineOf(chain)
	if not i or i < 2 or L.chainTabs.h + (F.trayLift or 0) + plan(chain, 1).total <= L.MapChainBox(ns.MapChainPlace()).h then
		return nil
	end
	local out, seen, met = { part = i, n = 0, names = {} }, {}, {}
	for p = 1, i - 1 do
		local pt = chainParts(chain)[p]
		out.n = out.n + #pt.steps
		if pt.name and not seen[pt.name] then
			seen[pt.name] = true
			out.names[#out.names + 1] = pt.name
		end
		for k = pt.first, pt.last do
			for _, m in ipairs(on[k] and on[k].who or {}) do
				out.party = out.party or { who = {}, size = on[k].size }
				if not met[m.name] then
					met[m.name] = true
					out.party.who[#out.party.who + 1] = m
				end
			end
		end
	end
	return out
end

----------------------------------------
-- Drawing the steps
----------------------------------------
local function pooled(pool, n, make)
	return K.Pooled(pool, n, make, F.drawerContent)
end

-- The rows, places and line of plan p; on: who is on each row.
local function drawSteps(chain, p, on)
	local w = L.wing.w
	K.DrawFoldGround(p.folded and K.FoldOpen() and p.high or 0)
	for i, h in ipairs(p.heads) do
		local to = p.heads[i + 1] and p.heads[i + 1].y or p.total
		K.FillHead(pooled(F.chainHeads, i, K.MakeHead), h.part, F.drawerContent, h.y, w, to - h.y)
	end
	K.HideFrom(F.chainHeads, #p.heads + 1)
	local marks, far = {}, {}
	for k, r in ipairs(chain.rows) do
		local at, row = p.rows[k], F.chainRows[k]
		if at then
			far[k] = K.FillRow(pooled(F.chainRows, k, K.MakeRow), r, k, at.y, w, at.h, at.two, ns.S.pick == k, on[k])
			marks[#marks + 1] = { at.y + L.chainRow.mid, r.state }
		else -- folded away
			row = pooled(F.chainRows, k, K.MakeRow)
			row:Hide()
			row.data = nil
		end
	end
	K.HideFrom(F.chainRows, #chain.rows + 1, "data")
	for i, h in ipairs(p.heads) do
		K.ShadeHead(F.chainHeads[i], math.max(0, unpack(far, h.part.first, h.part.last)))
	end
	local top = p.heads[1]
	K.DrawBar(F.chainLine, marks, p.folded, top and top.y == 0 and L.chainPlace.mid or nil)
end

function K.BuildSteps()
	local content = F.drawerContent
	F.chainRows = {}
	F.chainHeads = {}
	local over = CreateFrame("Frame", nil, content) -- the line, over the rows' lights
	over:SetAllPoints(content)
	over.raise = 4
	ns.LevelNew(over)
	F.chainLine = K.MakeBar(over)
	K.BuildMeasure(content)
end

----------------------------------------
-- Scrolling to a step
----------------------------------------
-- When the chain comes into view it scrolls to the quest you are on (L.wing.jump under the view's top; the scroll holds it
-- back at the chain's end), its finished steps folded again; on Rewards, once the steps are shown again.
function ns.JumpChain()
	F.chainJump = true
	K.ShutFold()
end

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
	local S, v, E = ns.S, K.StepsView, L.chainFade
	local key = S.pick and chain.rows[S.pick] and tostring(S.sel) .. ":" .. S.pick
	local was = F.chainKept
	F.chainKept = key
	local at, H, off = key and p.rows[S.pick], K.ChainAreaH(), v.off()
	if not at or key == was then -- (none: folded away)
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
		ns.RenderDrawer()
	end
end

----------------------------------------
-- A show keeps the rows (lean-down SP3, IG5): when nothing they read changed since they were drawn
----------------------------------------
-- Setters saved while the window was shut don't draw (they draw a shown window; the show does): every plain value of
-- ns.db and of its ideas, by key.
local function settingsPrint()
	local db, keys, parts = ns.db, {}, {}
	if not db then
		return "-"
	end
	for _, t in ipairs({ db, db.ideas or {} }) do
		for k, v in pairs(t) do
			if type(v) ~= "table" then
				keys[#keys + 1] = tostring(k) .. "=" .. tostring(v)
			end
		end
		table.sort(keys)
		parts[#parts + 1] = table.concat(keys, ",")
		keys = {}
	end
	return table.concat(parts, ";")
end

-- partyOn's signature for the check below: out of a group (and no P.fake) every row is "0/0:" (ns.Party.Who), read once.
local function partySig(chain)
	if ns.Party.fake or (IsInGroup and IsInGroup()) then
		return (select(2, partyOn(chain)))
	end
	local out = {}
	for i = 1, #chain.rows do
		out[i] = "0/0:"
	end
	return table.concat(out, "|")
end

-- Everything the panel's draw reads besides its scroll (kept in range by every draw); party: the party signature.
local function drawKey(chain, party)
	local S, W = ns.S, L.wing
	return table.concat({ tostring(S.sel), tostring(chain), tostring(S.pick), tostring(S.chainView),
		tostring(K.FoldOpen()), W.w, L.k, party, ns.M and ns.M.player.level or 0, settingsPrint() }, "|")
end

----------------------------------------
-- The panel's render
----------------------------------------
-- The panel for the chain: the view's content is laid out first, the box sized to it (as tall as its content, never past
-- the map, with room for a picture at its foot when one is picked, ns.ChainFootRoom; the Chain tab: the page's own box),
-- then all is placed and drawn. The Rewards view never makes the panel
-- shorter than the steps do.
local function drawPanel(chain)
	if L.MapChainBox(ns.MapChainPlace()).w ~= L.wing.w then
		ns.PlaceMapChain() -- another place, another width: the words are measured at it
	end
	K.EndFold() -- drawn mid-slide: where it was going
	local on, sig = partyOn(chain)
	F.chainPartySig = sig
	F.trayLift = K.PrizeH(chain)
	local fold = foldOf(chain, on)
	K.SetFold(fold)
	local p = plan(chain, fold and not K.FoldOpen() and fold.part or 1, ns.S.pick)
	p.folded = fold ~= nil
	local need = L.chainTabs.h + (fold and L.chainFold.h or 0) + F.trayLift + p.total
	if K.OnRewards() then
		local steps = need
		F.trayLift = 0
		need = math.max(steps, K.HeadH() + K.DrawGains(chain))
	end
	F.chainNeed = need + ns.ChainFootRoom()
	if not ns.PlaceMapChain(F.chainNeed) then
		ns.PlacePane() -- the box stays: what is in it may still have moved (its foot, its view)
	end
	K.RenderTabs()
	K.RenderFold(fold)
	K.RenderPrize()
	F.chainPlan = p
	drawSteps(chain, p, on)
	-- only the view shown: Rewards has no foot under it, and its taller area would cut the steps' scroll short
	if K.OnRewards() then
		K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)
		F.chainKept = nil
		return
	end
	K.SetTotal(K.StepsView, p.total, L.chainPlace.after + L.chainRow.foot)
	if F.chainJump then
		ns.StopGlide("chain")
		K.StepsView.set(jumpOff(chain, p))
		F.chainJump = nil
	end
	keepPick(chain, p)
end

-- On a show (F.showing, App/Lifecycle.lua) the panel stays as it is when its key is the last draw's.
local function mapChain(chain)
	if not chain then
		return
	end
	local party = partySig(chain)
	if F.showing and F.chainRowsKey and drawKey(chain, party) == F.chainRowsKey then
		if F.chainJump and not K.OnRewards() then
			K.StepsView.set(jumpOff(chain, F.chainPlan))
			F.chainJump = nil
		end
	else
		ns.Try("chain panel", drawPanel, chain)
		-- keyed only when drawn shown: a hidden draw (the warm-up) is measured again on the first show
		F.chainRowsKey = ns.frame:IsShown() and drawKey(chain, party) or nil
	end
end

ns.Paint(function()
	F.chainRowsKey = nil -- another look: all of it is drawn again
end)

-- The panel again after what it gives changed (App/Lifecycle.lua: items named, XP, a standing): not the map.
function ns.RenderTray()
	local chain = ns.DrawerIsOpen() and ns.SelectedChain()
	if chain then
		F.chainRowsKey = nil
		ns.Try("chain panel", drawPanel, chain)
	end
end

-- The zone headings' look or strength changed (Settings/Textures.lua): the quest list's and the chain's, which are the same.
function ns.RenderHeads()
	ns.RenderList()
	ns.RenderDrawer()
end

function ns.RenderHeadsStrong()
	ns.RenderHeadMaps()
	ns.RenderTray()
end

-- What ns.MapContext reads that can change: the quest, the pick, the place and the zone (the model and the chain are
-- compared by reference: F.mapCtxM, ctx.chain).
local function ctxKey()
	local S = ns.S
	return table.concat({ tostring(S.sel), tostring(S.pick), tostring(S.obj), tostring(S.mapZ) }, "|")
end

-- The pane for the selected quest, and what goes with it: the page's chain header, the docked map and its band.
function ns.RenderDrawer()
	local S = ns.S
	ns.SettlePick()
	local chain = ns.SelectedChain()
	F.drawerChain = chain
	ns.SyncDrawer()
	if not ns.InMapMode() then -- before Boot's lay-out (UI/Frame/Mode.lua)
		F.mapCtx, F.chainRowsKey = nil, nil
		return
	end
	-- A show keeps the map's context when the quest, its model, chain and pick are the same (lean-down SP3)
	local ready = ns.Questie.QuestieReady()
	local old, ctx = F.mapCtx, nil
	if F.showing and ready and old and old.chain == chain and F.mapCtxM == ns.M and ctxKey() == F.mapCtxKey then
		ctx = F.mapCtx
	else
		ctx = ready and ns.MapContext() or nil
	end
	if ctx and S.obj ~= nil and ctx.obj == nil then -- the picked place is gone
		ns.SetPick(S.pick, nil, S.mapZ)
	end
	if ctx and S.mapZ and not ns.MapZoneKnown(ctx, S.mapZ) then -- the chosen zone left the quest
		ns.SetPick(S.pick, S.obj, nil)
		ctx = ns.MapContext()
	end
	F.mapCtx = ctx
	F.mapCtxM = ctx and ns.M
	F.mapCtxKey = ctx and ctxKey() or nil
	ns.MapDock.Render(ctx) -- Blizzard's map, docked (UI/Frame/MapDock.lua)
	ns.RenderMapBand(ctx)
	if ns.DrawerIsOpen() then
		mapChain(chain)
	else
		F.chainRowsKey = nil -- the rows aren't drawn: the next draw is a full one
	end
	ns.RenderMapChainBits(chain)
end
