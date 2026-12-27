-- Clean Quest Log: the list pane: its surface, a virtual list of pooled rows over Logic.Rows (a zone's heading with
-- room over it, a quest's row as high as Quest spacing has it: L.zone, L.row; Logic.RowTops says where each lies),
-- scrolled by S.listPos units, and a draggable thumb. Creates ns.ListKit for the UI/List files.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local max, min = math.max, math.min

-- The pooled rows: enough for the list all of quests, or all of folded headings where those lie closer, plus one for the row a
-- glide lifts in at the foot; lower rows picked: more (ns.ApplyListSize).
local function poolFor()
	return math.ceil(L.ls.h / min(L.row.h, L.zone.h + L.zone.above)) + 1
end
local WHEEL = 3 -- quest rows per wheel notch
local WHEEL_TIME = 0.2 -- seconds a notch's glide takes, eased out
local OPEN_TIME = 0.3 -- and the one that shows a zone just opened

local U = ns.U

local K = {}
ns.ListKit = K

----------------------------------------
-- The fades
----------------------------------------
-- The page's soft fade, for the list's two ends (the user, 21 Dec 2026: the foot, then "add the top fade too"): two
-- rows' height fades into the list's own background while more rows lie that way, and ends flush. A slice of its
-- surface (UI/Frame/Surface.lua) as wide as the pane, over the rows and your zone's card (HereArt.lua), under the bar:
-- clear toward the rows, on a solid end that reaches the pane's own. Outside the area, or its clip would leave a pixel
-- row of the cut row bright beside it.
function K.FadeH()
	return 2 * L.row.h
end

local function buildFade(holder, top)
	local fr = CreateFrame("Frame", nil, holder)
	fr.top = top
	fr.raise = 5 -- over the rows (the holder's + 3) and their buttons (+ 4), under the held panel; kept by ns.SetTreeLevel
	fr:SetFrameLevel(holder:GetFrameLevel() + fr.raise)
	fr.at = fr:CreateTexture() -- where its solid end and its fading part meet (draws nothing)
	fr.at:SetSize(1, 1)
	local first, second = top and fr.at or fr, top and fr or fr.at
	fr.tex, fr.foot = ns.Surface(fr, "BACKGROUND", -8, "list", first), ns.Surface(fr, "BACKGROUND", -8, "list", second)
	fr:Hide()
	return fr
end

-- A slice of the list's surface as wide as the pane, from y0 to y1 under its top, a0 to a1 strong: the fades', and the
-- held panel's (ListHere.lua).
local function cut(surf, y0, y1, a0, a1)
	local P = L.list
	ns.PlaceSurface(surf, P.w, P.h, 0, P.w, y0, y1, a0, a1)
end

-- Placed and cut again when the list's size or spacing changes (Map mode, the widths). `left` is the units of scroll
-- still to go that way: full while a row or more, thinning over the last row's, gone on arrival (so nothing pops as the
-- glide ends; the user, 21 Dec 2026).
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
	local P, A, top = L.list, L.ls, fr.top
	local held = top and K.heldH or 0
	local edge = A.y - P.y + (top and held or A.h) -- the area's end it covers
	local h = K.FadeH() - 2 -- the part that fades
	local y0, mid, y1
	if top then
		y0, mid = held > 0 and edge or 0, edge + (held > 0 and 2 or 1) -- solid to `mid`, not over the held panel
		y1 = mid + h
	else
		y0, mid, y1 = edge - 1 - h, edge - 1, P.h
	end
	local key = table.concat({ y0, mid, y1, P.w, P.h }, "/")
	if fr.key ~= key then
		fr.key = nil
		ns.Place(fr, F.listHolder, 0, y0, P.w, y1 - y0)
		fr.at:SetPoint("TOPLEFT", fr, "TOPLEFT", 0, -U(mid - y0))
		cut(top and fr.foot or fr.tex, y0, mid, top and 1 or 0, 1)
		cut(top and fr.tex or fr.foot, mid, y1, 1, top and 0 or 1)
		fr.key = key
	end
	fr:Show()
end

----------------------------------------
-- Building and drawing
----------------------------------------
-- The pool grown to what the rows' height asks for.
function K.AddRows()
	for i = #F.rows + 1, max(poolFor(), #F.rows) do
		F.rows[i] = K.MakeRow(F.listArea)
	end
end

function ns.BuildList()
	local f = ns.frame
	local pane = CreateFrame("Frame", nil, f)
	F.list = pane
	ns.PlaceBox(pane, f, L.list)
	pane:EnableMouse(true)
	-- What lies on the pane is clipped to it (your zone's card as it scrolls: ListHere.lua).
	local clip = CreateFrame("Frame", nil, pane)
	clip:SetAllPoints(pane)
	clip:SetClipsChildren(true)
	F.listClip = clip
	-- Clipping applies to a frame's child frames, so the surface sits on a child of the clipping frame.
	local holder = CreateFrame("Frame", nil, clip)
	F.listHolder = holder
	holder:SetAllPoints(clip)
	holder:EnableMouse(false)
	F.listSurf = ns.Surface(holder, "BACKGROUND", -8, "list")
	ns.PlaceSurface(F.listSurf, L.list.w, L.list.h)
	F.listLine = ns.InnerLine(pane, 0, 0, 0, 0.8, "OVERLAY", 7)
	-- The scroll area: inset 2 at its foot, clips its rows. A child of the surface's holder, so rows sit a level above
	-- it (siblings would tie, and the opaque surface could draw over the rows); over your zone's scrolling card (ListHere.lua:
	-- the holder's + 1), as the game draws a clipping frame with all in it at that frame's own level.
	local area = CreateFrame("Frame", nil, holder)
	F.listArea = area
	area.raise = 2
	area:SetFrameLevel(holder:GetFrameLevel() + area.raise)
	ns.Place(area, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	area:SetClipsChildren(true)
	F.rows = {}
	K.AddRows()
	F.listFade = buildFade(holder)
	F.listFadeTop = buildFade(holder, true)
	-- The slim bar (L.lbar) in from the area's right edge (L.thumb.r), in the lane the rows leave (L.thumb.w); its grip, wider than the
	-- bar, drags the list (ns.ThumbDrag: directly, no glide).
	local rail = CreateFrame("Frame", nil, holder) -- over the fades and your zone's card
	rail.raise = 9 -- kept by ns.SetTreeLevel
	rail:SetFrameLevel(holder:GetFrameLevel() + rail.raise)
	rail:SetAllPoints(area)
	local thumb = rail:CreateTexture(nil, "OVERLAY")
	F.listThumb = thumb
	ns.PaintSolid(thumb, C.thumb)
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
-- else the whole list. K.tops: where its rows start, K.foot: where the last one ends (Logic.RowTops).
K.heldH = 0
local function visibleH()
	return L.ls.h - K.heldH
end

local function scrollRows()
	return K.scroll or ns.rows or {}
end

function K.RowH(r)
	return Logic.RowH(r, L.zone, L.row.h)
end

-- How tall the scrolled part is: with room under its last row when it is taller than the pane.
local function contentH()
	local foot, H = K.foot or 0, visibleH()
	return foot > H and foot + L.listPad.foot or foot
end

local function maxPos()
	return max(0, contentH() - visibleH())
end

local function listPos()
	return ns.S.listPos or 0
end

-- The scroll bar's track, from the scroll area's top: where it starts and how long it is. As clear of your held card (else
-- of the pane's top) and of the pane's foot as that card is of all round it (the user, 23 Dec 2026): it is the list's alone.
function K.Track()
	local P, A, gap = L.list, L.ls, L.here.card.pad
	local top = (K.heldH > 0 and K.heldH or P.y - A.y) + gap
	return top, P.y + P.h - A.y - gap - top
end

-- The pooled rows where S.listPos puts them, the thumb and the fades. All that scrolls goes by whole pixels of the screen, as the page and
-- the chain do (ns.ScrollTo): the client keeps text on one, not art, so between two the names hop while their icons glide.
local function placeRows()
	local tops, pos, H = K.tops or {}, listPos(), visibleH()
	local drawn = ns.Whole(pos)
	for _, row in ipairs(F.rows) do
		local top = row.on and tops[row.idx]
		local y = top and -U(K.heldH + top - drawn)
		if y and row.y ~= y then
			row.y = y
			row:SetPoint("TOPLEFT", F.listArea, "TOPLEFT", 0, y)
		end
	end
	ns.PlaceThumb(F.listThumb, F.listArea, pos, contentH(), H, L.thumb.r, K.Track())
	ns.Try("list picture", K.PlaceCard, drawn) -- your zone's card (ListHere.lua)
	ns.Try("list picture", K.PlaceBeds, drawn) -- what lies behind an opened zone's quests (OpenZone.lua)
	placeFade(F.listFadeTop, pos)
	placeFade(F.listFade, maxPos() - pos)
end
K.CutArt = cut

local function fill(row, r, rowW)
	if row.look ~= K.look and not row.fixed then
		K.DressRow(row) -- ListRows.lua
	end
	if row.w ~= rowW then
		row.w = rowW
		row:SetWidth(U(rowW))
	end
	local h = K.RowH(r)
	if row.h ~= h then -- another kind of row, or another size picked (K.DressRow): the row, its parts
		row.h, row.memo = h, nil
		row:SetHeight(U(h))
		for _, part in ipairs({ row.poi, row.box }) do
			part:SetHeight(U(h))
		end
	end
	K.ShowParts(row, r.kind)
	if r.kind == "zone" then
		local simple = K.IsSimple(row, r) -- Simple.lua
		if (row.simple or false) ~= simple then
			row.memo = nil
			K.PlaceHeading(row, simple)
		end
		K.FillZone(row, r)
		ns.Try("list picture", K.FillMap, row, r) -- HeadMap.lua; a heading reads without its picture
		K.LightCard(row) -- HereMap.lua
		K.FitMouse(row, r) -- Simple.lua
		K.FillMark(row, r) -- HeadMark.lua
	elseif r.kind == "quest" then
		K.FillQuest(row, r.q, rowW, r.here)
	else
		row.none:SetText(r.text)
	end
	K.FillHere(row, r)
	K.KeepLight(row) -- RowInput.lua
	if not row.on then
		row.on = true
		row:Show()
	end
end

-- Fills one row from its data r at width rowW (the pool's and the held panel's). One that can't be is left out; the others show.
local function fillRow(row, r, rowW)
	if not ns.Try("list row", fill, row, r, rowW) then
		row.on, row.memo = false, nil
		row:Hide()
	end
end
K.FillRow = fillRow

-- Draws the held panel (ListHere.lua), then the pooled rows from the first in view (K.first). The pool is a ring: each
-- row keeps its list index while the first one moves, so a wheel step refills only the rows that wrap; rows that can't
-- come into view before the next refill stay hidden; a row whose content is unchanged skips its fill (K.FillQuest's memo).
function ns.DrawRows()
	K.NoteLook()
	K.DrawHeld()
	local rows, tops = scrollRows(), K.tops or {}
	ns.S.listPos = max(0, min(listPos(), maxPos()))
	local first = Logic.FirstRow(tops, ns.S.listPos)
	K.first = first
	local rowW = L.row.wScroll -- the bar's lane kept whether the list scrolls or not: the tick boxes never move
	local reach = (tops[first + 1] or K.foot or 0) + visibleH() -- the furthest down seen while `first` is the first
	local pool = #F.rows
	for k, row in ipairs(F.rows) do
		local idx = first + (k - first) % pool
		local r = (tops[idx] or reach) < reach and rows[idx] or nil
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
	K.drawn = true -- (ListTwin.lua)
	local from = L.ls.y - L.list.y + K.heldH
	K.PlaceFall(from) -- the shadow under a short list, and its own picture (OpenZone.lua)
	K.PlaceArt(from)
end

-- Scrolled as little as shows the picked quest clear of the fades (not one of the held panel's, always in view).
function K.RevealPick()
	local S, last = ns.S, maxPos()
	local pos = max(0, min(listPos(), last))
	for i, r in ipairs(scrollRows()) do
		if r.kind == "quest" and r.q.id == S.sel then
			pos = Logic.Reveal(pos, K.tops[i], K.tops[i] + K.RowH(r), visibleH(), K.FadeH(), last)
		end
	end
	S.listPos = pos
end

-- Rebuilds the visible rows from the model and draws them once (reveal: scrolled so the selected row shows); your zone's block held
-- at the top (ns.Here, ListHere.lua); the headers follow.
function ns.RenderList(reveal)
	local M = ns.M
	if not M then
		return
	end
	local rows, allOn, held = K.ShownRows(M)
	ns.rows = rows
	K.Hold(rows, held)
	ns.Party.ReadList(M, true) -- the rows' party pills (RowParty.lua); nothing read out of a group
	if reveal then
		K.RevealPick()
	end
	ns.DrawRows()
	K.NoteHere() -- ListHere.lua
	ns.RenderToolbar(allOn)
end

-- The wheel: glides the list by d units (ns.Glide), refilling rows only when another is the first in view; what slides by under
-- the pointer meanwhile stays unlit (RowInput.lua).
local function setListPos(v)
	ns.S.listPos = v
	if Logic.FirstRow(K.tops or {}, v) ~= K.first then
		ns.DrawRows()
	else
		placeRows()
	end
	return listPos()
end

function K.Wheel(d)
	ns.Glide("list", listPos, setListPos, d, maxPos(), WHEEL_TIME)
	K.WaitLight()
end

-- A zone just opened (RowInput.lua, RowMenu.lua): the list glides until its quests are all in view (the user, 23 Dec 2026).
-- Not your zone's held block, nor one shut.
function K.ShowZone(zone)
	local top, foot
	for i, r in ipairs(scrollRows()) do
		if r.kind == "zone" then
			if top then
				break
			end
			top = r.zone == zone and r.open and K.tops[i] - L.zone.over or nil
		elseif top then
			foot = K.tops[i] + K.RowH(r) + L.openZone.under
		end
	end
	ns.StopGlide("list")
	local pos = listPos()
	local to = foot and Logic.RevealZone(pos, top, foot, visibleH(), K.FadeH(), maxPos()) or pos
	if to ~= pos then
		ns.Glide("list", listPos, setListPos, to - pos, maxPos(), OPEN_TIME)
		K.WaitLight()
	end
end

function K.Moving()
	return ns.GlideLeft("list") > L.rowFade.near
end

-- The thumb's drag (ns.ThumbDrag) sets the same position, clamped to the wheel's range.
K.ListPos, K.SetListPos, K.ContentH = listPos, setListPos, contentH
function K.ListRange()
	local _, run = K.Track()
	return contentH(), visibleH(), maxPos(), run
end
