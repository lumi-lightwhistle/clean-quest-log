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
	local pathOn = ns.Idea("path")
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
		setThread(row, r.state, list[k + 1] and list[k + 1].state, pathOn and k < #list, h)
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
	local W, H = L.wing, L.head
	return W.h - H.cap - H.line - (F.mapH or 0) - W.sub.h - (F.trayLift or 0)
end

local function drawScroll(total)
	local S = ns.S
	S.drawerOff = ns.SlimScroll(F.drawerContent, F.drawerArea, F.drawerThumb, nil, S.drawerOff, total, areaH())
end

function ns.ScrollDrawer(d)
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

-- The header: the quest's zone, cut short before "World map"; items 6.67 in from its ends (ns.HeadAt).
local function renderHead(q)
	local W, H = L.wing, L.head
	local h = F.wingHead
	local x = W.zoneL
	ns.HeadAt(h.zone, h, x)
	ns.HeadAt(h.world, h, W.worldR, true)
	ns.HeadAt(h.world.label, h, W.worldR, true)
	local room = W.w - x - H.pad - W.worldR - K.Width(h.world.label)
	K.Fit(h.zone, q and q.zone or "", room)
end

-- The once-a-second watchdog (App/Lifecycle.lua): redraws the pane when the party on its steps changed.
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
	local total = layoutAll(chain, W.w)
	if total > areaH() then
		total = layoutAll(chain, W.w - L.thumb.w)
	end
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

-- Map mode's chain (UI/Frame/MapChain.lua): the panel and rows drawn, then the box sized to them (a drawer: as tall
-- as its content, never past the map; the tab: the page under its tabs) and drawn again when it moved.
local function mapChain(chain)
	if F.mapH ~= L.mm.chain.slot then -- the pane's map slot shut: Map mode's map is elsewhere
		K.SizeMapSlot(L.mm.chain.slot)
	end
	for _ = 1, 3 do
		F.inDrawerRender = true
		ns.RenderTray()
		F.inDrawerRender = false
		renderChain(chain)
		local need = F.mapH + L.wing.sub.h + (F.drawerTotal or 0) + (F.trayLift or 0)
		if not ns.PlaceMapChain(need) then
			return
		end
	end
	renderChain(chain)
end

-- The pane for the selected quest: a new quest drops pick, place, zone and scroll; draws the panel before the rows.
function ns.RenderDrawer()
	local S = ns.S
	if F.drawerFor ~= S.sel then
		F.drawerFor = S.sel
		S.pick, S.obj, S.mapZ = nil, nil, nil
		S.drawerOff = 0
		F.chainJump = true
	end
	local chain = ns.SelectedChain()
	F.drawerChain = chain
	-- The chain's rows changed: the pick goes (compared by ranges and titles; the table is rebuilt every time).
	local sig = chain and chainSig(chain) or false
	if F.drawerChainSig ~= sig then
		F.drawerChainSig = sig
		S.pick = nil
		F.chainJump = true
	end
	if S.pick and not (chain and chain.rows[S.pick]) then
		S.pick = nil
	end
	ns.SyncDrawer()
	-- Map mode (UI/Frame/Mode.lua): the pane stays shut, the map draws in Map mode's place when Questie is ready.
	local mm = ns.InMapMode()
	if not (mm or ns.DrawerIsOpen()) then
		F.mapCtx = nil
		return
	end
	local M = ns.M
	if not mm then
		renderHead(M and S.sel and M.byId[S.sel])
	end
	local ctx = (not mm or ns.Questie.QuestieReady()) and ns.MapContext() or nil
	if ctx and S.obj ~= nil and ctx.obj == nil then -- the picked place is gone
		S.obj = nil
	end
	if ctx and S.mapZ and not ns.MapZoneKnown(ctx, S.mapZ) then -- the chosen zone left the quest
		S.mapZ = nil
		ctx = ns.MapContext()
	end
	F.mapCtx = ctx
	if not (mm and ns.MapDock.Render(ctx)) then -- Map mode: Blizzard's map docked (UI/Frame/MapDock.lua), else ours
		ns.RenderMap(ctx)
	end
	if mm then
		ns.RenderMapBand(ctx)
		if ns.DrawerIsOpen() then
			mapChain(chain)
		end
		ns.RenderMapChainBits(chain)
		return
	end
	F.inDrawerRender = true
	ns.RenderTray()
	F.inDrawerRender = false
	renderChain(chain)
end
