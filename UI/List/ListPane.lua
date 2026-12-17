-- Clean Quest Log: the list pane: its art, a virtual list of pooled 18-unit rows over Logic.Rows (scrolled by whole
-- rows plus the wheel's glide), a draggable thumb, and the list ideas. Creates ns.ListKit for the UI/List files.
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
	F.listTrim = ns.TrimRings(pane, "left")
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

local function visibleH()
	return L.ls.h
end

-- The pooled rows lifted by S.frac units (the wheel's glide; 0 at rest) and the thumb.
local function placeRows()
	local rows = ns.rows or {}
	local S = ns.S
	local H = visibleH()
	local frac = S.frac or 0
	for _, row in ipairs(F.rows) do
		local y = -U(((row.idx or 1) - 1 - (S.offset or 0)) * L.row.h - frac)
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
		thumb:SetPoint("TOPRIGHT", F.listArea, "TOPRIGHT", 0, -U(min(top, H - th)))
		thumb:SetHeight(U(th))
		thumb:Show()
	else
		thumb:Hide()
	end
	ns.ShowGrip(thumb, on)
end

-- Draws the pooled rows from ns.rows at the whole-row offset S.offset (and S.frac). The pool is a ring: each row keeps
-- its list index while the offset moves, so a wheel step refills only the rows that wrap; rows past the visible
-- height stay hidden; a row whose content is unchanged skips its fill (K.FillQuest's memo).
function ns.DrawRows()
	local rows = ns.rows or {}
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
	local bz = ns.MapList() == "bz" -- Blizzard's bars (UI/List/ListBz.lua)
	for k, row in ipairs(F.rows) do
		local idx = S.offset + ((k - 1 - S.offset) % pool) + 1
		local r = idx - S.offset <= need and rows[idx] or nil
		row.idx = idx
		row.data = r
		if r then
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
			K.ShowParts(row, (bz and r.kind ~= "none") and "bz" or r.kind)
			if bz and r.kind ~= "none" then
				K.FillBz(row, r, rowW)
			elseif r.kind == "zone" then
				K.FillZone(row, r)
			elseif r.kind == "quest" then
				K.FillQuest(row, r.q, rowW)
			else
				row.none:SetText(r.text)
			end
			if row ~= K.Hovered() then -- the hovered row's tint stays (RowInput.lua)
				row.hover:Hide()
			end
			if not row.on then
				row.on = true
				row:Show()
			end
		elseif row.on ~= false then
			row.on = false
			row:Hide()
		end
	end
	K.Rehover()
	placeRows()
end

-- Rebuilds the visible rows from the model and draws them once (reveal: scrolled so the selected row shows, as
-- ns.Reveal); the headers follow.
function ns.RenderList(reveal)
	local M = ns.M
	if not M then
		return
	end
	local rows, allOn = Logic.Rows(M, ns.S, ns.cdb.closed, ns.MapList() == "bz")
	ns.rows = rows
	if reveal then
		local S = ns.S
		local last = Logic.MaxOffset(#rows, visibleH(), L.row.h)
		local o = max(0, min(S.offset or 0, last))
		S.offset = Logic.Reveal(rows, S.sel, o, visibleH(), L.row.h)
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
	return Logic.MaxOffset(#(ns.rows or {}), visibleH(), L.row.h) * L.row.h
end

function K.Wheel(d)
	ns.Glide("list", listPos, setListPos, d, maxPos(), WHEEL_TIME)
end

-- The thumb's drag (ns.ThumbDrag) sets the same position, clamped to the wheel's range.
K.ListPos, K.SetListPos = listPos, setListPos
function K.ListRange()
	return #(ns.rows or {}) * L.row.h, visibleH(), maxPos()
end

-- reveal(): scroll by whole rows so the selected row shows.
function ns.Reveal()
	ns.S.offset = Logic.Reveal(ns.rows or {}, ns.S.sel, ns.S.offset or 0, visibleH(), L.row.h)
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

function ns.ApplyListIdeas()
	for _, t in ipairs(F.listTrim) do
		t:SetShown(ns.Idea("trim"))
	end
end
