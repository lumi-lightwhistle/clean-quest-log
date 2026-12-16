-- Clean Quest Log: the list's row pool: making a row, filling a quest or zone row (the colours: Core/QuestColors.lua;
-- hover and clicks: RowInput.lua). UI/List/ListPane.lua draws them through ns.ListKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max = math.max
local K = ns.ListKit

local PLUS, MINUS = "Interface\\Buttons\\UI-PlusButton-UP", "Interface\\Buttons\\UI-MinusButton-UP"
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
-- The highlight as the log draws it for an orange quest (as the drawer's current row).
local SEL_BAND = { 1, 0.5, 0.25 }
local ICON_MEDIA = { pvp = "PvPIcon", chain = "ChainLink" }
local XP_ICON = "Interface\\Icons\\XP_Icon" -- a ready quest's XP

local U = ns.U

----------------------------------------
-- Rows
----------------------------------------
local function textW(fs)
	return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()) / L.k
end

-- Cuts a name to the longest start (whole letters, trailing spaces dropped) that fits `room` units with "..." after it,
-- and sizes the font string to it, so " (Complete)" sits right after the dots. The client's own cut leaves its "..."
-- up to 11 units short of the width and still measures the whole name.
local function cutName(fs, name, room)
	local ends = {}
	for pos, ch in name:gmatch("()([%z\1-\127\194-\244][\128-\191]*)") do
		ends[#ends + 1] = pos + #ch - 1
	end
	local function try(n)
		fs:SetText((name:sub(1, ends[n] or 0):gsub("%s+$", "")) .. "...")
		return textW(fs)
	end
	local lo, hi = 0, #ends -- the most letters that fit: lo fits (or is none), hi + 1 doesn't
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if try(mid) <= room then
			lo = mid
		else
			hi = mid - 1
		end
	end
	local w = try(lo)
	fs:SetWidth(U(w + 0.1))
end

local function titleRGB(row, r, g, b)
	row.title:SetTextColor(r, g, b)
	row.tag:SetTextColor(r, g, b)
end

local function makeRow(area)
	local row = CreateFrame("Button", nil, area)
	row:SetHeight(U(L.row.h))
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.hover:SetAllPoints(row)
	row.hover:Hide()
	row.sel = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.sel:SetAllPoints(row)
	row.sel:SetTexture(SELBAND)
	row.sel:SetBlendMode("ADD")
	row.sel:Hide()
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(U(L.zone.icon.w), U(L.zone.icon.h))
	row.icon:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row.name = ns.Text(row, L.row.font, C.zone)
	row.name:SetPoint("LEFT", row.icon, "RIGHT", U(L.zone.gap), 0)
	row.count = ns.Text(row, L.zone.countFont, C.count)
	row.count:SetPoint("LEFT", row.name, "RIGHT", U(L.zone.countGap), 0) -- beside the name (no rule since 15 Dec 2026)
	-- quest row parts: the left slot holds the game's quest icon, the row's end its tick box (UI/List/RowFocus.lua); the
	-- chain icon sits before the box; a complete quest shows by its title's colour
	local Q = L.quest
	row.chain = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.chain, ICON_MEDIA.chain)
	row.chain:SetSize(U(Q.chain), U(Q.chain))
	row.title = ns.Text(row, L.row.font)
	row.title:SetPoint("LEFT", row, "LEFT", U(Q.padL + Q.ready.w + Q.ready.gap), 0)
	row.tag = ns.Text(row, L.row.font)
	row.tag:SetPoint("LEFT", row.title, "RIGHT", 0, 0)
	row.types = {}
	for n = 1, 3 do
		local t = row:CreateTexture(nil, "ARTWORK")
		t:SetSize(U(Q.icons.size), U(Q.icons.size))
		row.types[n] = t
	end
	row.right = ns.Text(row, Q.right.font, C.right)
	row.right:SetJustifyH("RIGHT")
	row.right:SetPoint("RIGHT", row, "RIGHT", -U(Q.padR + Q.box.w + Q.box.gap), 0)
	row.xpIcon = row:CreateTexture(nil, "ARTWORK")
	row.xpIcon:SetTexture(XP_ICON)
	row.xpIcon:SetSize(U(Q.right.icon), U(Q.right.icon))
	row.xpIcon:SetPoint("RIGHT", row.right, "LEFT", -U(Q.right.iconGap), 0)
	row.none = ns.Text(row, L.row.font, C.count)
	row.none:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row:SetScript("OnEnter", K.RowEnter) -- RowInput.lua
	row:SetScript("OnLeave", K.RowLeave)
	row:SetScript("OnClick", K.RowClick)
	row:SetScript("OnMouseDown", K.RowDown)
	row:SetScript("OnMouseUp", K.RowUp)
	row:Hide()
	return row
end

-- A quest row's own parts (chain, tag, quest icon and tick box, type icons, XP icon, band) are set by K.FillQuest,
-- which always follows for a quest row; they are hidden here whenever a row changes to another kind (not only from a
-- quest: so no part shown out of turn outlasts the change; the list structure review, 15 Dec 2026).
local function showParts(row, kind)
	if row.kind == kind then
		return
	end
	row.kind, row.memo = kind, nil
	if row.bz then -- Blizzard's bars' own parts (UI/List/ListBz.lua), made on the first bz row
		row.bz:SetShown(kind == "bz")
	end
	local zone, quest = kind == "zone", kind == "quest"
	row.icon:SetShown(zone)
	row.name:SetShown(zone)
	row.count:SetShown(zone)
	row.title:SetShown(quest)
	row.right:SetShown(quest)
	row.none:SetShown(kind == "none")
	if not quest then -- every quest part, whatever the row was: nothing of an earlier kind can stay shown
		row.chain:Hide()
		row.tag:Hide()
		K.FillFocus(row, nil)
		for _, t in ipairs(row.types) do
			t:Hide()
		end
		row.xpIcon:Hide()
		row.sel:Hide()
	end
end

-- The title and its tag in the quest's colour (white when selected under `light`); returns name, tag.
local function fillTitle(row, q, isSel, cr, cg, cb)
	local name, tag = Logic.RowTitleParts(q, rawget(_G, "COMPLETE"))
	row.title:SetText(name)
	row.tag:SetText(tag)
	row.tag:SetShown(tag ~= "")
	if isSel and ns.Idea("light") then
		titleRGB(row, 1, 1, 1)
	else
		titleRGB(row, cr, cg, cb)
	end
	return name, tag
end

-- The right text (white XP with its icon, ice when ready, else the right colour); returns its width in units.
local function fillRight(row, q, iconsOn)
	local Q = L.quest
	local rt, ready, isXP = Logic.RightText(q, iconsOn, ns.ListXP())
	row.right:SetText(rt)
	if isXP then
		row.right:SetTextColor(C.xpWhite[1], C.xpWhite[2], C.xpWhite[3])
	elseif ready then
		row.right:SetTextColor(C.ice[1], C.ice[2], C.ice[3])
	else
		row.right:SetTextColor(C.right[1], C.right[2], C.right[3])
	end
	row.xpIcon:SetShown(isXP and true or false)
	local rightW = rt ~= "" and row.right:GetStringWidth() / L.k or 0
	if isXP then
		rightW = rightW + Q.right.iconGap + Q.right.icon
	end
	return rightW
end

-- The title's width: whole, or cut with "..." to the `room` (units) the row's right parts leave.
local function fitTitle(row, name, tag, room)
	local tagW = tag ~= "" and row.tag:GetStringWidth() / L.k or 0
	local avail = max(0, room - L.quest.padL - L.quest.ready.w - L.quest.ready.gap - tagW)
	local natural = textW(row.title)
	row.cut = natural > avail + 0.5 -- cut: the full name shows on hover
	if row.cut then
		cutName(row.title, name, avail)
	else
		row.title:SetWidth(U(natural))
	end
end

-- Right to left before the tick box, `box.gap` apart: the right text (anchored in makeRow), the type icons (`icons.gap`
-- apart), the chain icon; the unused icons hidden. Returns where the title's room ends (units from the row's left).
local function placeRight(row, icons, chainOn, rowW, rightW)
	local Q = L.quest
	local G = Q.box.gap
	local x = rowW - Q.padR - Q.box.w - G
	if rightW > 0 then
		x = x - rightW - G
	end
	for n = #icons, 1, -1 do
		local t = row.types[n]
		ns.Media(t, ICON_MEDIA[icons[n]])
		t:ClearAllPoints()
		t:SetPoint("LEFT", row, "LEFT", U(x - Q.icons.size), 0)
		t:Show()
		x = x - Q.icons.size - (n > 1 and Q.icons.gap or G)
	end
	for n = #icons + 1, #row.types do
		row.types[n]:Hide()
	end
	if chainOn then
		if row.chainX ~= x then -- placed only when it moves
			row.chainX = x
			row.chain:ClearAllPoints()
			row.chain:SetPoint("LEFT", row, "LEFT", U(x - Q.chain), 0)
		end
		x = x - Q.chain - G
	end
	return x
end

-- The selected row's band: the title highlight as the log draws an orange quest; with `light` the quest's colour.
local function fillBand(row, isSel, cr, cg, cb)
	row.sel:SetShown(isSel)
	if isSel then
		if ns.Idea("light") then
			row.sel:SetVertexColor(cr, cg, cb, 1)
		else
			row.sel:SetVertexColor(SEL_BAND[1], SEL_BAND[2], SEL_BAND[3], 1)
		end
		row.sel:Show()
	end
end

-- A row's memo (C11): each kind of row names its fill's inputs once (QUEST_MEMO, ZONE_MEMO here, BZ_MEMO in ListBz.lua),
-- and both the compare and the keep walk that list, so no input is compared but not kept, or kept but not compared. A
-- model record is never changed once built (a real change builds new ones), so the inputs say everything the fill
-- reads. True when the row already shows these values (in the list's order); else they are kept, in the row's one
-- memo table while its kind stays, and the caller fills the row.
local function memoSame(row, keys, ...)
	local m = row.memo
	if m and m.keys == keys then
		local i, n = 1, #keys
		while i <= n and m[keys[i]] == (select(i, ...)) do
			i = i + 1
		end
		if i > n then
			return true
		end
	else
		m = { keys = keys }
		row.memo = m
	end
	for i = 1, #keys do
		m[keys[i]] = (select(i, ...))
	end
	return false
end
K.MemoSame = memoSame

-- The record, the selection, the focus, the settings, the width and the scale.
local QUEST_MEMO = { "q", "isSel", "chain", "iconsOn", "light", "listXP", "rowW", "k", "isF" }

-- One quest row: the quest icon's slot under the zone's fold button, title ("[59D] Name", cut with "..."; a ready
-- quest's " (Complete)" after it, always whole), then from the right: the tick box (pad 12), the right text, the type
-- icons and the chain, 4 apart (placeRight). With the list XP setting on, a ready quest's right text is its XP: the
-- game's XP icon, 2.5, a white number.
local function fillQuest(row, q, rowW)
	local iconsOn = ns.Idea("icons")
	local chainOn = ns.Questie and ns.Questie.HasChain(q.id) or false
	local isSel = q.id == ns.S.sel
	local light, listXP = ns.Idea("light"), ns.ListXP()
	local isF = ns.FocusedQuest() == q.id
	if memoSame(row, QUEST_MEMO, q, isSel, chainOn, iconsOn, light, listXP, rowW, L.k, isF) then
		return
	end
	K.FillFocus(row, q, isF)
	row.chain:SetShown(chainOn)
	local cr, cg, cb = ns.QuestTitleRGB(q)
	local name, tag = fillTitle(row, q, isSel, cr, cg, cb)
	local rightW = fillRight(row, q, iconsOn)
	local icons = iconsOn and Logic.RowIcons(q) or {}
	fitTitle(row, name, tag, placeRight(row, icons, chainOn, rowW, rightW))
	fillBand(row, isSel, cr, cg, cb)
end

local ZONE_MEMO = { "zone", "open", "count", "w" }

local function fillZone(row, r)
	if memoSame(row, ZONE_MEMO, r.zone, r.open, r.count, row.w or 0) then -- row.w: its width in units (ns.DrawRows)
		return
	end
	row.icon:SetTexture(r.open and MINUS or PLUS)
	row.name:SetText(r.zone)
	row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	row.count:SetText(tostring(r.count))
end

K.MakeRow, K.ShowParts, K.FillQuest, K.FillZone, K.TitleRGB = makeRow, showParts, fillQuest, fillZone, titleRGB
