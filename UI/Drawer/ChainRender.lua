-- Clean Quest Log: rendering the chain pane (build 2, the mock P's drawer() and chainHTML): the header's zone, the
-- map (build 3, UI/Drawer/MapView.lua), the sub-header's step, the rows and their threads, "Where to go" (build 3,
-- UI/Drawer/Places.lua), the scroll, and the tray (UI/Drawer/Tray.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local WHITE = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Rows and threads
------------------------------------------------------------------------------------------------------------------------
-- The rows shown (indexes into chain.rows): every row, but done rows are left out when more than three are done.
local function shown(chain)
	local done = 0
	for _, r in ipairs(chain.rows) do
		if r.state == "done" then
			done = done + 1
		end
	end
	local out = {}
	for i, r in ipairs(chain.rows) do
		if not (done > 3 and r.state == "done") then
			out[#out + 1] = i
		end
	end
	return out
end
K.Shown = shown

-- The thread below a row's bead, down to the next bead (the mock's .thread, the path idea): solid green after a done
-- row, gold dots after the current one, grey dots after the others. In the row's own space, so it scrolls with it.
local function setThread(row, state, on)
	local R = L.chainRow
	local T = R.thread
	local t = row.thread
	if not t then
		t = row:CreateTexture(nil, "ARTWORK", nil, -1)
		row.thread = t
	end
	if not on then
		t:Hide()
		return
	end
	local rad = R.bead.size / 2
	local cy = R.bead.y + rad -- the bead's centre, in this row and (R.h lower) in the next
	local top = cy + rad + T.gap
	local len = R.h + cy - rad - T.gap - top
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", row, "TOPLEFT", U(T.x - R.inset), -U(top))
	t:SetSize(U(T.w), U(len))
	local c
	if state == "done" then
		t:SetTexture(WHITE)
		t:SetTexCoord(0, 1, 0, 1)
		c = C.thread.done
	else
		t:SetTexture(ns.MEDIA .. "PathDot", "REPEAT", "REPEAT")
		t:SetTexCoord(0, 1, 0, len / T.dot)
		c = state == "current" and C.thread.current or C.thread.future
	end
	t:SetVertexColor(c[1], c[2], c[3], 1)
	t:Show()
end

-- Lays the rows out at content width w; returns the content's height. F.chainEnd: where the rows end (build 3's
-- "Where to go" goes there).
local function layoutChain(chain, w)
	local R = L.chainRow
	local content = F.drawerContent
	local list = shown(chain)
	local pathOn = ns.Idea("path")
	local pick = ns.S.pick
	for k, i in ipairs(list) do
		local row = F.chainRows[k]
		if not row then
			row = K.MakeRow(content)
			F.chainRows[k] = row
		end
		local y = R.y0 + (k - 1) * R.h
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", U(R.inset), -U(y))
		local rw = w - 2 * R.inset
		row:SetWidth(U(rw))
		local r = chain.rows[i]
		K.FillRow(row, r, i, rw, pick == i)
		setThread(row, r.state, pathOn and k < #list)
	end
	for k = #list + 1, #F.chainRows do
		F.chainRows[k]:Hide()
		F.chainRows[k].data, F.chainRows[k].index = nil, nil
	end
	F.chainEnd = R.y0 + #list * R.h
	return F.chainEnd + R.foot
end

------------------------------------------------------------------------------------------------------------------------
-- Scrolling and rendering
------------------------------------------------------------------------------------------------------------------------
-- The scroll area's height: the pane under its header, the map slot and the sub-header.
local function areaH()
	local W, H = L.wing, L.head
	return W.h - H.cap - H.line - (F.mapH or 0) - W.sub.h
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

-- The header: the quest's zone, cut short before "World map"; its items on the headers' centre line for the frame
-- (ns.HeadAt), the icon and World map 6.67 in from its ends, as every header's.
local function renderHead(q)
	local W, H = L.wing, L.head
	local h = F.wingHead
	local x = W.zoneL + W.icon + W.iconGap
	ns.HeadAt(h.icon, h, W.zoneL)
	ns.HeadAt(h.zone, h, x)
	ns.HeadAt(h.world, h, W.worldR, true)
	ns.HeadAt(h.world.label, h, W.worldR, true)
	local room = W.w - x - H.pad - W.worldR - K.Width(h.world.label)
	K.Fit(h.zone, q and q.zone or "", room)
end

-- The rows (and "Where to go" after them) at content width w; returns the content's height.
local function layoutAll(chain, ctx, w)
	if chain then
		local total = layoutChain(chain, w)
		local more = K.LayoutPlaces(ctx, total, w, true)
		return more > 0 and total + more or total
	end
	return K.LayoutPlaces(ctx, 0, w, false)
end

local function renderChain(chain, ctx)
	local W = L.wing
	local sub = F.chainSub
	sub:Show()
	if chain then
		sub.label:SetText("Quest chain")
		sub.step:SetText(("Step %d of %d"):format(chain.current, chain.total))
	else
		sub.label:SetText("Where to go")
		sub.step:SetText("")
		for _, row in ipairs(F.chainRows) do
			row:Hide()
			row.data, row.index = nil, nil
		end
		F.chainEnd = 0
	end
	local total = layoutAll(chain, ctx, W.w)
	if total > areaH() then
		total = layoutAll(chain, ctx, W.w - L.thumb.w)
	end
	F.drawerTotal = total
	F.drawerContent:SetHeight(U(math.max(total, 1)))
	drawScroll(total)
end

local function chainSig(chain)
	local parts = {}
	for i, r in ipairs(chain.rows) do
		parts[i] = (r.range or "") .. ":" .. (r.title or "")
	end
	return table.concat(parts, "|")
end

-- The pane for the selected quest: a new quest lets the picked step, the picked place, the chosen zone and the
-- scroll go; then the pane opens or shuts (syncDrawer) and, when open, draws its header, map, rows and tray.
function ns.RenderDrawer()
	local S = ns.S
	if F.drawerFor ~= S.sel then
		F.drawerFor = S.sel
		S.pick, S.obj, S.mapZ = nil, nil, nil
		S.drawerOff = 0
	end
	local chain = ns.SelectedChain()
	F.drawerChain = chain
	-- The chain's rows changed (Questie ready, another quest): the pick goes. Compared by the rows' ranges and titles,
	-- not the table, which every model rebuild makes anew (Q.Reset), so a kill credit keeps the pick.
	local sig = chain and chainSig(chain) or false
	if F.drawerChainSig ~= sig then
		F.drawerChainSig = sig
		S.pick = nil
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
	renderChain(chain, ctx)
	ns.RenderTray()
end
