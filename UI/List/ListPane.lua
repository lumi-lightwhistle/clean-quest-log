-- Clean Quest Log: the list pane: its art, a virtual list of pooled 18-unit rows over Logic.Rows (scrolled by whole
-- rows plus the wheel's glide), and a draggable thumb. Creates ns.ListKit for the UI/List files.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local max, min = math.max, math.min

-- The pooled rows: enough for the list at its tallest (Core/Layout's own list box, taller than Map mode's), plus one
-- for the row a glide lifts in at the foot.
local POOL = math.ceil(L.ls.h / L.row.h) + 1
local WHEEL = 3 -- rows per wheel notch
local WHEEL_TIME = 0.2 -- seconds a notch's glide takes, eased out

local U = ns.U

local K = {}
ns.ListKit = K

----------------------------------------
-- The fades
----------------------------------------
-- The page's soft fade, for the list's two ends (the user, 21 Dec 2026: the foot, then "add the top fade too"): two
-- rows' height fades into the list's own background while more rows lie that way, and ends flush. A copy of its art
-- (its plain fill where the art ends short), over the rows and short of the bar's lane: a gradient, clear toward the
-- rows, on a solid end that reaches 1 unit past the area. Outside the area, or its clip would leave a pixel row of
-- the cut row bright beside it.
local function fadeH()
	return 2 * L.row.h
end

local function buildFade(holder, top)
	local fr = CreateFrame("Frame", nil, holder)
	fr.top = top
	fr.raise = 7 -- over the rows and their buttons (the area is the holder's + 1); kept by ns.SetTreeLevel
	fr:SetFrameLevel(holder:GetFrameLevel() + fr.raise)
	fr.tex, fr.foot = fr:CreateTexture(nil, "BACKGROUND"), fr:CreateTexture(nil, "BACKGROUND")
	local inner, outer = "TOPLEFT", "BOTTOMLEFT"
	if top then
		inner, outer = outer, inner
	end
	fr.tex:SetPoint(inner, fr, inner, 0, 0)
	fr.foot:SetPoint(outer, fr, outer, 0, 0)
	fr:Hide()
	return fr
end

-- A strip of the list's background, from y0 to y1 under the pane's top, w units wide (the rows' width unless given)
-- from the area's left: the fades', and the held panel's (ListHere.lua).
local function cut(tex, y0, y1, w)
	local P, x = L.list, L.ls.x - L.list.x
	w = w or L.row.wScroll
	tex:SetSize(U(w), U(y1 - y0))
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestLogBackground")
	local file = info and (info.file or info.filename)
	local artH = file and info.leftTexCoord and info.topTexCoord and P.w * info.height / info.width
	if artH and artH >= y1 then
		local u, v = info.leftTexCoord, info.topTexCoord
		local du, dv = info.rightTexCoord - u, info.bottomTexCoord - v
		tex:SetTexture(file)
		tex:SetTexCoord(u + du * x / P.w, u + du * (x + w) / P.w, v + dv * y0 / artH, v + dv * y1 / artH)
	else
		tex:SetTexCoord(0, 1, 0, 1)
		tex:SetColorTexture(C.listFill[1], C.listFill[2], C.listFill[3], 1)
	end
end

-- Placed and cut again when the list's size or spacing changes (Map mode, the widths). `left` is the units of scroll
-- still to go that way: full while a row or more, thinning over the last row's, gone on arrival (so nothing pops as the
-- glide ends; the user, 21 Dec 2026). On a whole row it is full or gone; a dragged thumb can rest it part-thinned.
-- Under the held panel (K.heldH, ListHere.lua) the top fade starts at the panel's foot, not over it.
local function placeFade(fr, left)
	if left <= 0.5 then
		fr:Hide()
		return
	end
	local a = min(1, left / L.row.h)
	if fr.a ~= a then
		fr.a = a
		fr:SetAlpha(a)
	end
	local fade, A, w, top = fadeH(), L.ls, L.row.wScroll, fr.top
	local held = top and K.heldH or 0
	local edge = A.y - L.list.y + (top and held or A.h) -- the area's end it covers
	local s = held > 0 and 0 or 1 -- how far past that end its solid end reaches: none into the panel
	local key = edge .. "/" .. w .. "/" .. fade
	if fr.key ~= key then
		fr.key = key
		local at = top and "TOPLEFT" or "BOTTOMLEFT"
		fr:ClearAllPoints()
		fr:SetPoint(at, F.listArea, at, 0, U(top and s - held or -1))
		fr:SetSize(U(w), U(fade))
		if top then
			cut(fr.tex, edge - s + 2, edge - s + fade)
			cut(fr.foot, edge - s, edge - s + 2)
		else
			cut(fr.tex, edge + 1 - fade, edge - 1)
			cut(fr.foot, edge - 1, edge + 1)
		end
		ns.Gradient(fr.tex, "VERTICAL", 1, 1, 1, top and 0 or 1, 1, 1, 1, top and 1 or 0)
	end
	fr:Show()
end

----------------------------------------
-- Building and drawing
----------------------------------------
function ns.BuildList()
	local f = ns.frame
	local pane = CreateFrame("Frame", nil, f)
	F.list = pane
	ns.PlaceBox(pane, f, L.list)
	pane:EnableMouse(true)
	local fill = pane:CreateTexture(nil, "BACKGROUND", nil, -7)
	fill:SetAllPoints(pane)
	fill:SetColorTexture(C.listFill[1], C.listFill[2], C.listFill[3], 1)
	-- QuestLogBackground, 391.9 wide at its own aspect, anchored top, clipped to the pane.
	local clip = CreateFrame("Frame", nil, pane)
	clip:SetAllPoints(pane)
	clip:SetClipsChildren(true)
	F.listClip = clip
	-- Clipping applies to a frame's child frames, so the art sits on a child of the clipping frame.
	local holder = CreateFrame("Frame", nil, clip)
	F.listHolder = holder
	holder:SetAllPoints(clip)
	holder:EnableMouse(false)
	local art = holder:CreateTexture(nil, "BACKGROUND", nil, -6)
	F.listArt = art
	ns.Atlas(art, "QuestLogBackground")
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestLogBackground")
	local h = L.list.h
	if info and info.width and info.width > 0 then
		h = L.list.w * info.height / info.width
	end
	art:SetPoint("TOP", pane, "TOP", 0, 0)
	art:SetSize(U(L.list.w), U(h))
	F.listLine = ns.InnerLine(pane, 0, 0, 0, 0.8, "OVERLAY", 7)
	-- The scroll area: inset 4 / 2 / 4 / 0, clips its rows. A child of the art's holder, so rows sit a level above the
	-- art (siblings would tie, and the opaque art could draw over the rows).
	local area = CreateFrame("Frame", nil, holder)
	F.listArea = area
	ns.Place(area, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	area:SetClipsChildren(true)
	F.rows = {}
	for i = 1, POOL do
		F.rows[i] = K.MakeRow(area)
	end
	F.listFade = buildFade(holder)
	F.listFadeTop = buildFade(holder, true)
	-- The slim bar (L.lbar) on the area's right edge, in the lane the rows leave (L.thumb.w); its grip, wider than the
	-- bar, drags the list (ns.ThumbDrag: directly, no glide).
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.listThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.lbar.w))
	thumb:Hide()
	F.listGrip = ns.ThumbDrag(area, thumb, "list", K.ListPos, K.SetListPos, K.ListRange)
	F.listGrip:SetHitRectInsets(-U(L.lbar.gap), -U(L.lbar.hit), 0, 0) -- not over the rows
	ns.HoverThumb(pane, thumb) -- shown only while the pointer is on the list, as the page's
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		K.Wheel(-delta * WHEEL * L.row.h)
	end)
end

-- The scrolled part: under the held panel (your zone's block, ListHere.lua: K.heldH units, K.scroll the rows after it),
-- else the whole list; a scrolling block's line takes K.flowGap after its K.hereN rows (as if the list were that much
-- shorter: the rows after it sit that much lower).
K.heldH, K.flowGap, K.hereN = 0, 0, 0
local function visibleH()
	return L.ls.h - K.heldH - K.flowGap
end

local function scrollRows()
	return K.scroll or ns.rows or {}
end

-- The pooled rows lifted by S.frac units (the wheel's glide; 0 at rest), the thumb and the fades.
local function placeRows()
	local rows = scrollRows()
	local S = ns.S
	local H = visibleH()
	local frac = S.frac or 0
	local gap, n = K.flowGap, K.hereN
	for _, row in ipairs(F.rows) do
		local i = row.idx or 1
		local y = -U(K.heldH + (i - 1 - (S.offset or 0)) * L.row.h - frac + (i > n and gap or 0))
		if row.y ~= y then
			row.y = y
			row:SetPoint("TOPLEFT", F.listArea, "TOPLEFT", 0, y)
		end
	end
	local thumb = F.listThumb
	local on = #rows * L.row.h > H
	if on then
		local total = #rows * L.row.h
		local th = max(L.thumb.minH, H * H / total)
		local top = (S.offset * L.row.h + frac) / (total - H) * (H - th)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOPRIGHT", F.listArea, "TOPRIGHT", 0, -U(K.heldH + min(top, H - th)))
		thumb:SetHeight(U(th))
		thumb:Show()
	else
		thumb:Hide()
	end
	ns.ShowGrip(thumb, on)
	local pos = (S.offset or 0) * L.row.h + frac
	K.PlaceFlow(pos) -- a scrolling block's wash and line (ListHere.lua)
	placeFade(F.listFadeTop, pos)
	placeFade(F.listFade, Logic.MaxOffset(#rows, H, L.row.h) * L.row.h - pos)
end
K.CutArt = cut

-- Fills one row from its data r at width rowW (the pool's and the held panel's).
local function fillRow(row, r, rowW)
	if row.w ~= rowW then
		row.w = rowW
		row:SetWidth(U(rowW))
	end
	if row.pitch ~= L.row.h then -- the quest spacing changed (ns.ApplyListGap): the row, its parts, a fresh fill
		row.pitch, row.memo = L.row.h, nil
		row:SetHeight(U(L.row.h))
		for _, part in ipairs({ row.poi, row.box }) do
			part:SetHeight(U(L.row.h))
		end
	end
	K.ShowParts(row, r.kind)
	if r.kind == "zone" then
		K.FillZone(row, r)
	elseif r.kind == "quest" then
		K.FillQuest(row, r.q, rowW)
	else
		row.none:SetText(r.text)
	end
	K.FillHere(row, r)
	if row ~= K.Hovered() then -- the hovered row's tint stays (RowInput.lua)
		row.hover:Hide()
	end
	if not row.on then
		row.on = true
		row:Show()
	end
end
K.FillRow = fillRow

-- Draws the held panel (ListHere.lua), then the pooled rows from the scrolled part at the whole-row offset S.offset
-- (and S.frac). The pool is a ring: each row keeps its list index while the offset moves, so a wheel step refills only
-- the rows that wrap; rows past the visible height stay hidden; a row whose content is unchanged skips its fill
-- (K.FillQuest's memo).
function ns.DrawRows()
	K.DrawHeld()
	local rows = scrollRows()
	local S = ns.S
	local H = visibleH()
	local last = Logic.MaxOffset(#rows, H, L.row.h)
	local o = max(0, min(S.offset or 0, last))
	if o ~= S.offset or o == last then
		S.frac = 0
	end
	S.offset = o
	local rowW = L.row.wScroll -- the bar's lane kept whether the list scrolls or not: the tick boxes never move
	local need = math.ceil(H / L.row.h) + 1
	local pool = #F.rows
	for k, row in ipairs(F.rows) do
		local idx = S.offset + ((k - 1 - S.offset) % pool) + 1
		local r = idx - S.offset <= need and rows[idx] or nil
		row.idx = idx
		row.data = r
		if r then
			fillRow(row, r, rowW)
		elseif row.on ~= false then
			row.on = false
			row:Hide()
		end
	end
	K.Rehover()
	placeRows()
end

-- Rebuilds the visible rows from the model and draws them once (reveal: scrolled so the selected row shows, as
-- ns.Reveal); your zone's block held at the top (ns.Here, ListHere.lua); the headers follow.
function ns.RenderList(reveal)
	local M = ns.M
	if not M then
		return
	end
	local rows, allOn, held = Logic.Rows(M, ns.S, ns.cdb.closed, ns.Here())
	ns.rows = rows
	K.Hold(rows, held)
	ns.Party.ReadList(M) -- the rows' party pills (RowParty.lua); nothing read out of a group
	if reveal then
		local S = ns.S
		local last = Logic.MaxOffset(#K.scroll, visibleH(), L.row.h)
		local o = max(0, min(S.offset or 0, last))
		S.offset = Logic.Reveal(K.scroll, S.sel, o, visibleH(), L.row.h, fadeH())
		S.frac = 0
	end
	ns.DrawRows()
	ns.RenderToolbar(allOn)
end

-- The wheel: glides the list by d units (ns.Glide), refilling rows only when the whole-row offset changes.
local function listPos()
	return (ns.S.offset or 0) * L.row.h + (ns.S.frac or 0)
end

local function setListPos(v)
	local S = ns.S
	local o = math.floor(v / L.row.h)
	S.frac = v - o * L.row.h
	if o ~= S.offset then
		S.offset = o
		ns.DrawRows()
	else
		placeRows()
	end
	return listPos()
end

local function maxPos()
	return Logic.MaxOffset(#scrollRows(), visibleH(), L.row.h) * L.row.h
end

function K.Wheel(d)
	ns.Glide("list", listPos, setListPos, d, maxPos(), WHEEL_TIME)
end

-- The thumb's drag (ns.ThumbDrag) sets the same position, clamped to the wheel's range.
K.ListPos, K.SetListPos = listPos, setListPos
function K.ListRange()
	return #scrollRows() * L.row.h, visibleH(), maxPos()
end

-- reveal(): scroll by whole rows so the selected row shows.
function ns.Reveal()
	ns.S.offset = Logic.Reveal(scrollRows(), ns.S.sel, ns.S.offset or 0, visibleH(), L.row.h, fadeH())
	ns.S.frac = 0
	ns.DrawRows()
end

-- The settings window's Quest spacing (db.listGap): the rows' pitch, then the list again with the pick in view.
function ns.ApplyListGap()
	L.SetRowGap(ns.ListGap())
	if ns.frame and ns.frame:IsShown() and ns.M then
		ns.RenderList(true)
	end
end
