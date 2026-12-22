-- Clean Quest Log: rendering the chain pane: header, map, sub-header, rows and threads, scroll, selection panel.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- Rows and threads
----------------------------------------
-- The thread below a row's bead down to the next row's (row's own space); h: row height, nextState: next row's.
local function setThread(row, state, nextState, on, h)
	local t = row.thread
	if not t then
		t = row:CreateTexture(nil, "ARTWORK", nil, -1)
		row.thread = t
	end
	if not on then
		t:Hide()
		return
	end
	local B, P = K.BeadLook(), L.chainRow.bead
	K.SetRail(t, B, state, row, P.cx, P.cy + K.BeadStop(B, state), h + P.cy - K.BeadStop(B, nextState))
end

local function partyOn(chain)
	local counts, sizes, parts = {}, {}, {}
	for i, r in ipairs(chain.rows) do
		local who, size = ns.Party.Who(r)
		counts[i], sizes[i] = #who, size
		local names = {}
		for k, m in ipairs(who) do
			names[k] = m.name
		end
		parts[i] = counts[i] .. "/" .. sizes[i] .. ":" .. table.concat(names, ",") -- names: the panel lists them
	end
	return counts, sizes, table.concat(parts, "|")
end

-- Lays every row out at width w; returns the content's height. F.chainEnd: where the rows end.
local function layoutChain(chain, w)
	local R = L.chainRow
	local content = F.drawerContent
	local list = chain.rows
	local pick = ns.S.pick
	local counts, sizes, sig = partyOn(chain)
	F.chainPartySig = sig
	local y = R.y0
	for k, r in ipairs(list) do
		local row = F.chainRows[k]
		if not row then
			row = K.MakeRow(content)
			F.chainRows[k] = row
		end
		local h = K.RowH(r, pick == k)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", U(R.inset), -U(y))
		local rw = w - 2 * R.inset
		row:SetWidth(U(rw))
		K.FillRow(row, r, k, rw, pick == k, counts[k], sizes[k])
		setThread(row, r.state, list[k + 1] and list[k + 1].state, k < #list, h)
		y = y + h
	end
	for k = #list + 1, #F.chainRows do
		F.chainRows[k]:Hide()
		F.chainRows[k].data, F.chainRows[k].index = nil, nil
	end
	F.chainEnd = y
	return F.chainEnd + R.foot
end

----------------------------------------
-- Scrolling and rendering
----------------------------------------
-- The scroll area's height: under header, map and sub-header, above the panel's seam (F.trayLift).
local function areaH()
	local W = L.wing
	return W.h - W.sub.h - (F.trayLift or 0)
end

local function drawScroll(total)
	local S = ns.S
	S.drawerOff = ns.SlimScroll(F.drawerContent, F.drawerArea, F.drawerThumb, nil, S.drawerOff, total, areaH())
	ns.CentreSlimThumb(F.drawerThumb)
end

function ns.ScrollDrawer(d) -- test hook
	ns.S.drawerOff = (ns.S.drawerOff or 0) + d
	drawScroll(F.drawerTotal or 0)
end

local function chainOff()
	return ns.S.drawerOff or 0
end

local function setChainOff(v)
	ns.S.drawerOff = v
	drawScroll(F.drawerTotal or 0)
	return ns.S.drawerOff
end

function ns.WheelDrawer(d)
	ns.Glide("chain", chainOff, setChainOff, d, math.max(0, (F.drawerTotal or 0) - areaH()))
end

K.ChainOff, K.SetChainOff, K.ChainAreaH = chainOff, setChainOff, areaH

-- The once-a-second party check (App/Lifecycle.lua's ticker): redraws the pane when the party on its steps changed.
function ns.CheckChainParty()
	local chain = F.drawerChain
	if not (chain and ns.DrawerIsOpen()) then
		return
	end
	local _, _, sig = partyOn(chain)
	if sig ~= F.chainPartySig then
		ns.RenderDrawer()
	end
end

-- When the chain comes into view it scrolls to the quest you are on (drawScroll holds it back at the end).
function ns.JumpChain()
	F.chainJump = true
end

local function jumpOff(chain)
	local y = 0
	for k, r in ipairs(chain.rows) do
		if r.state == "current" then
			return y
		end
		y = y + K.RowH(r, ns.S.pick == k)
	end
	return 0
end

-- A new pick is kept in view: the rows glide (0.2 s ease-out) to clear the seam by `foot`; other draws keep the scroll.
local function keepPick(chain)
	local S, R = ns.S, L.chainRow
	local key = S.pick and chain and chain.rows[S.pick] and S.pick .. ":" .. tostring(S.obj)
	local was = F.chainKept
	F.chainKept = key
	if not key or key == was then
		return
	end
	local top = R.y0
	for k = 1, S.pick - 1 do
		top = top + K.RowH(chain.rows[k], false)
	end
	local bottom = top + K.RowH(chain.rows[S.pick], true)
	local off, H = chainOff(), areaH()
	local to = off
	if bottom + R.foot > off + H then
		to = bottom + R.foot - H
	end
	if top - R.y0 < to then
		to = top - R.y0
	end
	if to ~= off then
		ns.Glide("chain", chainOff, setChainOff, to - off, math.max(0, (F.drawerTotal or 0) - H), L.tray.motion.dur)
	end
end

local function layoutAll(chain, w)
	return chain and layoutChain(chain, w) or 0
end

-- What layoutChain returns, without filling a row: a row's height doesn't depend on the width, so the scroll bar's
-- need (and the rows' width) is known before the one layout.
local function heightOf(chain)
	if not chain then
		return 0
	end
	local R, pick, y = L.chainRow, ns.S.pick, L.chainRow.y0
	for k, r in ipairs(chain.rows) do
		y = y + K.RowH(r, pick == k)
	end
	return y + R.foot
end

local function renderChain(chain)
	local W = L.wing
	local sub = F.chainSub
	sub:SetShown(chain ~= nil)
	F.drawerArea:SetPoint("BOTTOMRIGHT", F.drawerBody, "BOTTOMRIGHT", 0, U(F.trayLift or 0))
	if chain then
		sub.label:SetText("Quest chain")
		sub.step:SetText(("Step %d of %d"):format(chain.current, chain.total))
	else
		for _, row in ipairs(F.chainRows) do
			row:Hide()
			row.data, row.index = nil, nil
		end
		F.chainEnd = 0
	end
	-- one layout, narrower when the rows overflow (a drawer sized to its rows matches them only to float rounding): the
	-- rows' bands then stop lbar.gap before the bar, lbar.r in from the seam
	local B = L.lbar
	local lane = math.max(0, B.r + B.w + B.gap - L.chainRow.inset)
	local total = layoutAll(chain, heightOf(chain) > areaH() + 0.01 and W.w - lane or W.w)
	F.drawerTotal = total
	F.drawerContent:SetHeight(U(math.max(total, 1)))
	if F.chainJump then
		F.chainJump = nil
		ns.S.drawerOff = chain and jumpOff(chain) or 0
	end
	drawScroll(total)
	keepPick(chain)
end

local function chainSig(chain)
	local parts = {}
	for i, r in ipairs(chain.rows) do
		parts[i] = (r.range or "") .. ":" .. (r.title or "")
	end
	return table.concat(parts, "|")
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

-- Everything the rows, their threads and the scroll read; party: the party signature (partyOn's third value). The
-- scroll twice, clamped as ns.SlimScroll does: where it is (a wheel moves it without a draw) and where the draw would
-- leave it (a pending jump).
local function rowsKey(chain, party)
	local S, W = ns.S, L.wing
	local H, total = areaH(), F.drawerTotal or 0
	local function clamp(off)
		return math.max(0, math.min(off, total - H > 0.01 and total - H or 0))
	end
	local off = clamp(S.drawerOff or 0)
	local to = off
	if F.chainJump then
		to = clamp(chain and jumpOff(chain) or 0)
	end
	return table.concat({ tostring(S.sel), tostring(chain), tostring(S.pick), tostring(S.obj), off, to, H, W.w,
		L.lbar.r, L.lbar.gap, L.k, party or "-", ns.M and ns.M.player.level or 0, settingsPrint() }, "|")
end

----------------------------------------
-- Map mode's chain and the pane's render
----------------------------------------
-- Map mode's chain (UI/Frame/MapChain.lua): the panel drawn, the box sized to it and the rows (a drawer: as tall as
-- its content, never past the map; the tab: the page under its tabs), the rows drawn, the box again. The box goes
-- first from the rows' last total, so a panel that changed height (the chain tabs fit the Overview) moves it before
-- the rows draw; a moved box takes the chain's panel along (ns.ShiftTray) without drawing it again.
local function trayNow() -- the flag set, the draw guarded (ST1), the flag cleared: an error can't leave it set
	F.inDrawerRender = true
	ns.Try("chain panel", ns.RenderTray)
	F.inDrawerRender = false
end

local function placeBox() -- true when it moved
	if not ns.PlaceMapChain(L.wing.sub.h + (F.drawerTotal or 0) + (F.trayLift or 0)) then
		return false
	end
	if not ns.ShiftTray() then
		trayNow()
	end
	return true
end

local function drawRows(chain)
	for _ = 1, 3 do
		renderChain(chain)
		if not placeBox() then
			return
		end
	end
	renderChain(chain)
end

-- partyOn's signature for the check below: out of a group (and no P.fake) every row is "0/0:" (ns.Party.Who), read once.
local function partySig(chain)
	if not chain then
		return nil
	end
	if ns.Party.fake or (IsInGroup and IsInGroup()) then
		return (select(3, partyOn(chain)))
	end
	local parts = {}
	for i = 1, #chain.rows do
		parts[i] = "0/0:"
	end
	return table.concat(parts, "|")
end

-- On a show (F.showing, App/Lifecycle.lua) the rows stay when their key is the last draw's and the box didn't move.
local function mapChain(chain)
	trayNow()
	local keep = F.showing and F.drawerTotal and F.chainRowsKey and rowsKey(chain, partySig(chain)) == F.chainRowsKey
	if F.drawerTotal and not placeBox() and keep then
		F.chainJump = nil -- taken: the rows are where it would put them
		return
	end
	drawRows(chain)
	-- keyed only when drawn shown: a hidden draw (the warm-up) is measured again on the first show
	F.chainRowsKey = ns.frame:IsShown() and rowsKey(chain, chain and F.chainPartySig) or nil
end

ns.Paint(function()
	F.chainRowsKey = nil -- another look: the rows are drawn again
end)

-- What ns.MapContext reads that can change: the quest, the pick, the place and the zone (the model and the chain are
-- compared by reference: F.mapCtxM, ctx.chain).
local function ctxKey()
	local S = ns.S
	return table.concat({ tostring(S.sel), tostring(S.pick), tostring(S.obj), tostring(S.mapZ) }, "|")
end

-- The pane for the selected quest: a new quest drops pick, place, zone and scroll; draws the panel before the rows.
function ns.RenderDrawer()
	local S = ns.S
	if F.drawerFor ~= S.sel then
		F.drawerFor = S.sel
		ns.SetPick(nil, nil, nil)
		S.drawerOff = 0
		F.chainJump = true
	end
	local chain = ns.SelectedChain()
	F.drawerChain = chain
	-- The chain's rows changed: the pick goes (compared by ranges and titles; the table is rebuilt every time).
	local sig = chain and chainSig(chain) or false
	if F.drawerChainSig ~= sig then
		F.drawerChainSig = sig
		ns.SetPick(nil, S.obj, S.mapZ)
		F.chainJump = true
	end
	if S.pick and not (chain and chain.rows[S.pick]) then
		ns.SetPick(nil, S.obj, S.mapZ)
	end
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
