-- Clean Quest Log: the list pane (PLAN.md 4.5): its art (fill, QuestLogBackground, inner line, trim rings), a
-- virtual list of pooled 18-unit rows over Logic.Rows, scrolled by whole rows plus the part of a row the wheel's
-- glide is through, a slim thumb you can drag, and the list ideas.
-- Creates ns.ListKit, the helpers the UI/List files share (the rows are UI/List/ListRows.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local max, min = math.max, math.min

-- The pooled rows: enough for the scroll area at the tallest window (M4's corner grip; the height moves ls.h and
-- win.h alike), plus one for the row a glide lifts in at the foot. 39 at 760; the mock's 472.06 needs 28.
local POOL = math.ceil((L.ls.h - L.win.h + L.HEIGHT_LIMITS[2]) / L.row.h) + 1
local WHEEL = 3 -- rows per wheel notch
local WHEEL_TIME = 0.2 -- seconds a notch's glide takes, eased out (Clean Quest Tracker's Motion.SCROLL)

local U = ns.U

local K = {}
ns.ListKit = K

------------------------------------------------------------------------------------------------------------------------
-- Building and drawing
------------------------------------------------------------------------------------------------------------------------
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
	F.listTrim = ns.TrimRings(pane, "left") -- none over the frame's left border
	-- The scroll area (.ls): inset 4 / 2 / 4 / 0, clips its rows. A child of the art's holder, so every row sits a
	-- frame level above the art (ApplyLevels gives each child its parent's level + 1; siblings would tie, and the
	-- opaque art could draw over the rows).
	local area = CreateFrame("Frame", nil, holder)
	F.listArea = area
	ns.Place(area, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	area:SetClipsChildren(true)
	F.rows = {}
	for i = 1, POOL do
		F.rows[i] = K.MakeRow(area, i)
	end
	-- The slim thumb at the area's right edge (scrollbar-color #6d5a38 transparent); its grip drags the list
	-- (ns.ThumbDrag: directly, no glide).
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.listThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.thumb.w))
	thumb:Hide()
	F.listGrip = ns.ThumbDrag(area, thumb, "list", K.ListPos, K.SetListPos, K.ListRange)
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		K.Wheel(-delta * WHEEL * L.row.h)
	end)
end

local function visibleH()
	return L.ls.h
end

-- The pooled rows lifted by S.frac units (the part of a row the wheel's glide is through; 0 at rest) and the thumb.
local function placeRows()
	local rows = ns.rows or {}
	local S = ns.S
	local H = visibleH()
	local frac = S.frac or 0
	for i, row in ipairs(F.rows) do
		row:SetPoint("TOPLEFT", F.listArea, "TOPLEFT", 0, -U((i - 1) * L.row.h - frac))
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

-- Draw the pooled rows from ns.rows at the whole-row offset S.offset (and S.frac: none at the last offset).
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
	local overflow = #rows * L.row.h > H
	local rowW = overflow and L.row.wScroll or L.ls.w
	for i, row in ipairs(F.rows) do
		local r = rows[S.offset + i]
		row.data = r
		if r then
			row:SetWidth(U(rowW))
			K.ShowParts(row, r.kind)
			if r.kind == "zone" then
				K.FillZone(row, r)
			elseif r.kind == "quest" then
				K.FillQuest(row, r.q, rowW)
			else
				row.none:SetText(r.text)
			end
			row.hover:Hide()
			row:Show()
		else
			row:Hide()
		end
	end
	placeRows()
end

-- Rebuild the visible rows from the model and draw them; the headers follow (counts, the fold button's glyph).
function ns.RenderList()
	local M = ns.M
	if not M then
		return
	end
	local rows, allOn = Logic.Rows(M, ns.S, ns.cdb.closed)
	ns.rows = rows
	ns.DrawRows()
	ns.RenderToolbar(allOn)
end

function ns.ScrollList(dRows)
	ns.S.offset = (ns.S.offset or 0) + dRows
	ns.S.frac = 0
	ns.DrawRows()
end

-- The wheel: the list glides by d units (ns.Glide), the rows refilled only when the whole-row offset changes.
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

-- The thumb's drag (ns.ThumbDrag) reads and sets the same position, clamped to the wheel's range.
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

function ns.ApplyListIdeas()
	for _, t in ipairs(F.listTrim) do
		t:SetShown(ns.Idea("trim"))
	end
end
