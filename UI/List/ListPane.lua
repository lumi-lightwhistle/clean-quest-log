-- Clean Quest Log: the list pane (PLAN.md 4.5): its art (fill, QuestLogBackground, inner line, trim rings), a
-- virtual list of pooled 18-unit rows over Logic.Rows, whole-row scrolling with a slim thumb, and the list ideas.
-- Creates ns.ListKit, the helpers the UI/List files share (the rows are UI/List/ListRows.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local max, min = math.max, math.min

local POOL = 26 -- ceil(439.66 / 18) + 1
local WHEEL = 3 -- rows per wheel notch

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
	F.listTrim = ns.TrimRings(pane)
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
	-- The slim thumb at the area's right edge (scrollbar-color #6d5a38 transparent).
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.listThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.thumb.w))
	thumb:Hide()
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", function(_, delta)
		ns.ScrollList(-delta * WHEEL)
	end)
end

local function visibleH()
	return L.ls.h
end

-- Draw the pooled rows from ns.rows at the whole-row offset S.offset.
function ns.DrawRows()
	local rows = ns.rows or {}
	local S = ns.S
	local H = visibleH()
	S.offset = max(0, min(S.offset or 0, Logic.MaxOffset(#rows, H, L.row.h)))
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
	local thumb = F.listThumb
	if overflow then
		local total = #rows * L.row.h
		local th = max(L.thumb.minH, H * H / total)
		local top = (S.offset * L.row.h) / (total - H) * (H - th)
		thumb:ClearAllPoints()
		thumb:SetPoint("TOPRIGHT", F.listArea, "TOPRIGHT", 0, -U(min(top, H - th)))
		thumb:SetHeight(U(th))
		thumb:Show()
	else
		thumb:Hide()
	end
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
	ns.DrawRows()
end

-- reveal(): scroll by whole rows so the selected row shows.
function ns.Reveal()
	ns.S.offset = Logic.Reveal(ns.rows or {}, ns.S.sel, ns.S.offset or 0, visibleH(), L.row.h)
	ns.DrawRows()
end

function ns.ApplyListIdeas()
	for _, t in ipairs(F.listTrim) do
		t:SetShown(ns.Idea("trim"))
	end
end
