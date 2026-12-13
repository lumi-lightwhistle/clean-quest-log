-- Clean Quest Log: rendering the chain pane (build 2, the mock P's drawer() and chainHTML): the header's zone, the
-- map (build 3, UI/Drawer/MapView.lua), the sub-header's step, the rows and their threads, the scroll, and the
-- selection panel at its foot (the design round's P3, UI/Drawer/Tray.lua; it replaced the tray and "Where to go").
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Rows and threads
------------------------------------------------------------------------------------------------------------------------
-- The thread below a row's bead, down to the next row's (the path idea; the beads round, 13 Dec 2026: dim green behind
-- you, dashes from yours on; UI/Drawer/ChainBeads.lua). In the row's own space, so it scrolls with it; h: the row's
-- height (the next bead sits as far down the next row), nextState: the next row's.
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

-- The party on each row (Data/Party.lua): counts[i], sizes[i] and their signature (the watchdog's check).
local function partyOn(chain)
	local counts, sizes, parts = {}, {}, {}
	for i, r in ipairs(chain.rows) do
		counts[i], sizes[i] = ns.Party.OnStep(r)
		parts[i] = counts[i] .. "/" .. sizes[i]
	end
	return counts, sizes, table.concat(parts, "|")
end

-- Lays every row of the chain out at content width w (the whole chain since 12 Dec 2026: the user's ask, no done
-- steps left out); returns the content's height. F.chainEnd: where the rows end.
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

------------------------------------------------------------------------------------------------------------------------
-- Scrolling and rendering
------------------------------------------------------------------------------------------------------------------------
-- The scroll area's height: the pane under its header, the map slot and the sub-header, above the selection
-- panel's seam (F.trayLift: how far the panel reaches up into the pane, its seam included; UI/Drawer/Tray.lua).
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

-- The wheel: the chain glides by d units (ns.Glide).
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

-- The thumb's drag (ns.ThumbDrag, UI/Drawer/DrawerFrame.lua) reads and sets the same offset.
K.ChainOff, K.SetChainOff, K.ChainAreaH = chainOff, setChainOff, areaH

-- The header: the quest's zone, cut short before "World map"; its items on the headers' centre line for the frame
-- (ns.HeadAt), the zone and World map 6.67 in from its ends, as every header's (no icon since design round build C).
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

-- The once-a-second watchdog (App/Lifecycle.lua): the open pane is drawn again when the party on its steps changed
-- (a member took, handed in or dropped a quest; Questie's sync arrived; someone joined or left).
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

-- Whenever the chain comes into view (the window shown, the pane opened, another quest or its chain changed) it is
-- scrolled to the quest you are on (the user, 12 Dec 2026): that row at the top, as the first row sits (drawScroll
-- holds it back at the content's end).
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

-- A new pick (a step, or a place on it) is kept in view (the user, 13 Dec 2026: a step near the bottom was hidden
-- under the selection panel as it grew): when its row would end under the panel's seam, or start above the area,
-- the rows glide to show it, `foot` clear of the seam, in step with the panel (the same 0.2 s ease-out, so the row
-- rides up with the seam). Any other draw (a kill credit, the party) leaves the scroll where you put it.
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

-- The rows at content width w; returns the content's height (0 with no chain: the panel runs up to the map).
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

-- The pane for the selected quest: a new quest lets the picked step, the picked place, the chosen zone and the
-- scroll go; then the pane opens or shuts (syncDrawer) and, when open, draws its header, map, the selection panel
-- (first: the rows' scroll area ends at its seam) and the rows.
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
	-- The chain's rows changed (Questie ready, another quest): the pick goes. Compared by the rows' ranges and titles,
	-- not the table, which every model rebuild makes anew (Q.Reset), so a kill credit keeps the pick.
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
	if not ns.DrawerIsOpen() then
		F.mapCtx = nil
		return
	end
	local M = ns.M
	renderHead(M and S.sel and M.byId[S.sel])
	local ctx = ns.MapContext()
	if ctx and S.obj ~= nil and ctx.obj == nil then -- the picked place is gone (the quest's places changed)
		S.obj = nil
	end
	if ctx and S.mapZ and not ns.MapZoneKnown(ctx, S.mapZ) then -- the chosen zone left the quest (an objective done)
		S.mapZ = nil
		ctx = ns.MapContext()
	end
	F.mapCtx = ctx
	ns.RenderMap(ctx)
	F.inDrawerRender = true
	ns.RenderTray()
	F.inDrawerRender = false
	renderChain(chain)
end
