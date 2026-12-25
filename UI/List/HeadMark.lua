-- Clean Quest Log: the mark on a dungeon's, a raid's or a battleground's heading in the quest list, whichever heading is picked: its kind's
-- icon or its word, by the name or at the right (round 74, the user, 24 Dec 2026, docs/decisions/simple-headings.md; Settings >
-- Quest list > Zone headings). At the right it stands in the quests' column of chain icons, before the count; on a "Simple" heading,
-- which has no count there, over the tick boxes. "You are here" goes before it (HereArt.lua). Which kind a heading is: HeadPlace.lua;
-- sizes: L.headPlace.icon, .mark, L.simple.mark.
local _, ns = ...
local L, C = ns.Layout, ns.C
local U = ns.U
local K = ns.ListKit

local ICON, WORD = { "DungeonMark", "RaidMark", "PvPBadge" }, { "Dungeon", "Raid", "PvP" } -- by kind

----------------------------------------
-- The two of them, made when first needed
----------------------------------------
local function iconOf(row)
	local t = row.placeIcon
	if not t then
		t = row:CreateTexture(nil, "ARTWORK")
		row.placeIcon = t
	end
	return t
end

local function ink(row)
	local c, k = C.zone, L.headPlace.mark.ink
	if row.simple then
		c, k = C.count, 1
	end
	row.placeWord:SetTextColor(c[1] * k, c[2] * k, c[3] * k)
end

local function wordOf(row)
	local w = row.placeWord
	if not w then
		w = ns.Text(row, L.zone.countFont)
		row.placeWord = w
		ns.Paint(function()
			ink(row)
		end)
	end
	return w
end

----------------------------------------
-- Placing one
----------------------------------------
-- How far from the row's right an icon's middle is, and a word's end.
local function rightOf(row, k)
	local Q, P = L.quest, L.headPlace
	if row.simple then
		return Q.padR + Q.box.w / 2, Q.padR
	end
	local x = Q.padR + Q.box.w + Q.box.gap + Q.chain / 2
	return x, x - P.icon.size[k] / 2 + P.mark.over
end

local MEMO = { "k", "as", "at", "from", "up", "simple", "font", "scale" }

-- Heading row's mark for kind k (nil: none): by the name, after what ends `from` units from the row's left, or at the right; an icon
-- `up` over the row's middle, a word level with the name. Returns where that ends now; row.markLeft: how far from the row's right one at
-- the right starts, or nil.
function K.PutMark(row, k, from, up)
	local m, t, w = row.mark, row.placeIcon, row.placeWord
	if not (m or k) then
		return from
	end
	m = m or {}
	row.mark = m
	local plain = row.heads and not row.still -- a group's in the sort panel, a small settings picture's: as it comes
	local as, at = plain and "icon" or ns.Setting("headMark"), plain and "right" or ns.Setting("headMarkAt")
	if K.MemoSame(m, MEMO, k or false, as, at, k and at == "name" and from or 0, up or 0, row.simple or false, L.zone.countFont, L.k) then
		return k and at == "name" and m.ends or from
	end
	row.markLeft = nil
	if t then
		t:SetShown(k ~= nil and as == "icon")
	end
	if w then
		w:SetShown(k ~= nil and as == "word")
	end
	if not k then
		return from
	end
	local M, size = row.simple and L.simple.mark or L.headPlace.mark, row.simple and L.simple.mark.size or L.headPlace.icon.size[k]
	local icon, wide = as == "icon", size
	if icon then
		t = iconOf(row)
		ns.SetIcon(t, ICON[k])
		t:SetSize(U(size), U(size))
	else
		t = wordOf(row)
		ns.SetFontSize(t, L.zone.countFont)
		t:SetText(WORD[k])
		ink(row)
		wide, up = t:GetStringWidth() / L.k, row.simple and -L.simple.drop or 0
	end
	t:ClearAllPoints()
	if at == "name" then
		local x = from + (icon and M.icon or M.word)
		t:SetPoint("LEFT", row, "LEFT", U(x), U(up))
		m.ends = x + wide
		return m.ends
	end
	local middle, edge = rightOf(row, k)
	if icon then
		t:SetPoint("CENTER", row, "RIGHT", -U(middle), U(up))
		row.markLeft = middle + size / 2
	else
		t:SetPoint("RIGHT", row, "RIGHT", -U(edge), U(up))
		row.markLeft = edge + wide
	end
	return from
end

-- Heading r's on row, once its name and its picture are there (K.FillMap): only one with a picture, or a carved one's, is told apart;
-- a "Simple" one has its count and its arrow to place with it (Simple.lua). row.headEnd: where its words end.
function K.FillMark(row, r)
	if row.simple then
		K.FillSimple(row, r)
		return
	end
	local k = row.map and row.map.cut and row.map.kind or nil
	if not (k or row.mark or r.here) then
		return
	end
	row.headEnd = K.PutMark(row, k, L.zone.x + row.name:GetStringWidth() / L.k, r.here and L.here.up or 0)
end
