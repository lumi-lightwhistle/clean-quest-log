-- Clean Quest Log: the list's row pool: making a row, filling a quest or zone row, hover, click, and the difficulty
-- colour. UI/List/ListPane.lua draws them through ns.ListKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min
local K = ns.ListKit

local PLUS, MINUS = "Interface\\Buttons\\UI-PlusButton-UP", "Interface\\Buttons\\UI-MinusButton-UP"
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
-- The highlight as the log draws it for an orange quest (as the drawer's current row).
local SEL_BAND = { 1, 0.5, 0.25 }
local ICON_MEDIA = { pvp = "PvPIcon", chain = "ChainLink" }
local XP_ICON = "Interface\\Icons\\XP_Icon" -- a ready quest's XP

local U = ns.U

-- The game's difficulty colour for a quest level.
function ns.QuestRGB(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level or 0)
		if c and c.r then
			return c.r, c.g, c.b
		end
	end
	local pl = ns.M and ns.M.player and ns.M.player.level or 1
	return Logic.DifficultyRGB(level or 0, pl)
end

-- A quest row's title colour, as CQT's T.Title (Tracker/Tracker.lua): a complete quest in CQT's finished colour
-- (C.done); else the difficulty the game gives the player (C_PlayerInfo.GetContentDifficultyQuestForPlayer, coloured by
-- GetDifficultyColor); where the client has neither, the level's colour (ns.QuestRGB).
function ns.QuestTitleRGB(q)
	if q.ready then
		return C.done[1], C.done[2], C.done[3]
	end
	local PI = rawget(_G, "C_PlayerInfo")
	local get, colour = PI and PI.GetContentDifficultyQuestForPlayer, rawget(_G, "GetDifficultyColor")
	if get and colour and q.id then
		local ok, d = pcall(get, q.id)
		d = ok and ns.Public(d) or nil
		if d ~= nil then
			local c = colour(d)
			if type(c) == "table" and c.r then
				return c.r, c.g, c.b
			end
		end
	end
	return ns.QuestRGB(q.level)
end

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

-- A cut title's whole name, in the game's tooltip, in the title's colour; a title that fits gets none.
local function fullName(row, q)
	if not row.cut then
		return
	end
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	local r, g, b = ns.QuestTitleRGB(q)
	GameTooltip:AddLine(Logic.RowTitle(q, rawget(_G, "COMPLETE")), r, g, b)
	GameTooltip:Show()
end

local function rowEnter(row)
	local r = row.data
	if not r then
		return
	end
	local light = ns.Idea("light")
	if r.kind == "zone" then
		row.hover:SetColorTexture(1, 1, 1, 0.07) -- alpha
		row.hover:Show()
		if light then
			row.name:SetTextColor(1, 1, 1)
		end
	elseif r.kind == "quest" then
		fullName(row, r.q)
	end
	row.memo = nil -- hover changed the title: the next draw fills the row again
	if r.kind == "quest" and r.q.id ~= ns.S.sel then
		if light then
			-- The quest's colour, 19% at the left, 6% at 70%, clear at the end; the title brighter (brightness 1.25).
			local cr, cg, cb = ns.QuestTitleRGB(r.q)
			titleRGB(row, min(1, cr * C.lightBright), min(1, cg * C.lightBright), min(1, cb * C.lightBright))
			row.hover:SetColorTexture(1, 1, 1, 1)
			local ok = CreateColor and pcall(row.hover.SetGradient, row.hover, "HORIZONTAL",
				CreateColor(cr, cg, cb, 0.19), CreateColor(cr, cg, cb, 0.02)) -- alpha
			if not ok then
				row.hover:SetColorTexture(cr, cg, cb, 0.12) -- alpha
			end
		else
			row.hover:SetColorTexture(1, 1, 1, 0.07) -- alpha
		end
		row.hover:Show()
	end
end

local function rowLeave(row)
	row.hover:Hide()
	if GameTooltip:IsOwned(row) then
		GameTooltip:Hide()
	end
	local r = row.data
	if r and r.kind == "zone" then
		row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	elseif r and r.kind == "quest" and r.q.id ~= ns.S.sel then
		titleRGB(row, ns.QuestTitleRGB(r.q))
	end
end

-- A click as the game's quest log takes it: right opens the row menu (UI/List/Selection.lua); on a quest, a chat-link
-- click links it into the open chat box, a shift-click tracks or untracks it (and selects it).
local function rowClick(row, button)
	local r = row.data
	if not r then
		return
	end
	if button == "RightButton" then
		ns.OpenRowMenu(row, r)
		return
	end
	local modified = rawget(_G, "IsModifiedClick")
	if r.kind == "quest" and modified and modified("CHATLINK") and ns.ChatBox() then
		ns.LinkQuest(r.q.id)
		return
	end
	-- the game's quest-watch click (shift unless rebound)
	if r.kind == "quest" and (modified and modified("QUESTWATCHTOGGLE") or not modified and IsShiftKeyDown()) then
		ns.ToggleTrack(r.q.id)
	end
	if r.kind == "zone" then
		Logic.ToggleZone(ns.S, ns.cdb.closed, r.zone)
		ns.RenderList()
	elseif r.kind == "quest" then
		ns.SelectQuest(r.q.id)
	end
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
	row.count:SetJustifyH("RIGHT")
	row.count:SetPoint("RIGHT", row, "RIGHT", -U(L.zone.padR), 0)
	-- quest row parts: the left slot holds only the chain icon; a complete quest shows by its title's colour
	local Q = L.quest
	row.chain = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.chain, ICON_MEDIA.chain)
	row.chain:SetSize(U(Q.chain), U(Q.chain))
	row.chain:SetPoint("LEFT", row, "LEFT", U(Q.padL + (Q.ready.w - Q.chain) / 2), 0)
	row.title = ns.Text(row, L.row.font)
	row.title:SetPoint("LEFT", row, "LEFT", U(Q.padL + Q.ready.w + Q.ready.gap), 0)
	row.tag = ns.Text(row, L.row.font)
	row.tag:SetPoint("LEFT", row.title, "RIGHT", 0, 0)
	row.check = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.check, "TrackedCheck")
	row.check:SetSize(U(Q.check.w), U(Q.check.h))
	row.types = {}
	for n = 1, 3 do
		local t = row:CreateTexture(nil, "ARTWORK")
		t:SetSize(U(Q.icons.size), U(Q.icons.size))
		row.types[n] = t
	end
	row.right = ns.Text(row, Q.right.font, C.right)
	row.right:SetJustifyH("RIGHT")
	row.right:SetPoint("RIGHT", row, "RIGHT", -U(Q.padR), 0)
	row.xpIcon = row:CreateTexture(nil, "ARTWORK")
	row.xpIcon:SetTexture(XP_ICON)
	row.xpIcon:SetSize(U(Q.right.icon), U(Q.right.icon))
	row.xpIcon:SetPoint("RIGHT", row.right, "LEFT", -U(Q.right.iconGap), 0)
	row.none = ns.Text(row, L.row.font, C.count)
	row.none:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnClick", rowClick)
	row:Hide()
	return row
end

local function showParts(row, kind)
	if row.kind == kind then
		return
	end
	row.kind, row.memo = kind, nil
	local zone, quest = kind == "zone", kind == "quest"
	row.icon:SetShown(zone)
	row.name:SetShown(zone)
	row.count:SetShown(zone)
	row.chain:SetShown(false)
	row.title:SetShown(quest)
	row.tag:SetShown(false)
	row.check:SetShown(false)
	for _, t in ipairs(row.types) do
		t:Hide()
	end
	row.right:SetShown(quest)
	row.xpIcon:Hide()
	row.none:SetShown(kind == "none")
	row.sel:Hide()
end

-- One quest row: pad 24, the chain-icon slot, title ("[59D] Name", cut with "..."; a ready quest's " (Complete)" after
-- it, always whole), check 5 after it, type icons pushed right (pad 8, gap 3), right text (pad 10, or 6 after icons),
-- pad 12. With the list XP setting on, a ready quest's right text is its XP: the game's XP icon, 2.5, a white number.
local function fillQuest(row, q, rowW)
	local Q = L.quest
	local iconsOn = ns.Idea("icons")
	local chainOn = ns.Questie and ns.Questie.HasChain(q.id) or false
	local isSel = q.id == ns.S.sel
	local light, listXP = ns.Idea("light"), ns.ListXP()
	-- The memo: a model record is never changed once built (a real change builds new ones), so the record, the
	-- selection, the settings, the width and the scale say everything the fill reads.
	local m = row.memo
	if m and m.q == q and m.isSel == isSel and m.chain == chainOn and m.iconsOn == iconsOn and m.light == light
		and m.listXP == listXP and m.rowW == rowW and m.k == L.k then
		return
	end
	m = m or {}
	row.memo = m
	m.q, m.isSel, m.chain, m.iconsOn, m.light, m.listXP, m.rowW, m.k = q, isSel, chainOn, iconsOn, light, listXP, rowW, L.k
	row.chain:SetShown(chainOn)
	local cr, cg, cb = ns.QuestTitleRGB(q)
	local name, tag = Logic.RowTitleParts(q, rawget(_G, "COMPLETE"))
	row.title:SetText(name)
	row.tag:SetText(tag)
	row.tag:SetShown(tag ~= "")
	if isSel and ns.Idea("light") then
		titleRGB(row, 1, 1, 1)
	else
		titleRGB(row, cr, cg, cb)
	end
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
	local icons = iconsOn and Logic.RowIcons(q) or {}
	local tyW = 0
	if #icons > 0 then
		tyW = Q.icons.padL + #icons * Q.icons.size + (#icons - 1) * Q.icons.gap
	end
	local rPad = #icons > 0 and Q.icons.after or Q.right.padL
	local checkW = q.tracked and (Q.check.gap + Q.check.w) or 0
	local tagW = tag ~= "" and row.tag:GetStringWidth() / L.k or 0
	local avail = rowW - Q.padL - Q.ready.w - Q.ready.gap - checkW - tyW - rPad - rightW - Q.padR - tagW
	avail = max(0, avail)
	local natural = textW(row.title)
	row.cut = natural > avail + 0.5 -- cut: the full name shows on hover
	if row.cut then
		cutName(row.title, name, avail)
	else
		row.title:SetWidth(U(natural))
	end
	row.check:ClearAllPoints()
	row.check:SetPoint("LEFT", tag ~= "" and row.tag or row.title, "RIGHT", U(Q.check.gap), 0)
	row.check:SetShown(q.tracked and true or false)
	-- icons, right to left from the right text's padding
	local x = rowW - Q.padR - rightW - rPad
	for n = #icons, 1, -1 do
		local t = row.types[n]
		ns.Media(t, ICON_MEDIA[icons[n]])
		t:ClearAllPoints()
		t:SetPoint("LEFT", row, "LEFT", U(x - Q.icons.size), 0)
		t:Show()
		x = x - Q.icons.size - Q.icons.gap
	end
	for n = #icons + 1, #row.types do
		row.types[n]:Hide()
	end
	row.sel:SetShown(isSel)
	if isSel then
		-- The title highlight as the log draws an orange quest; with `light` it takes the quest's colour.
		if ns.Idea("light") then
			row.sel:SetVertexColor(cr, cg, cb, 1)
		else
			row.sel:SetVertexColor(SEL_BAND[1], SEL_BAND[2], SEL_BAND[3], 1)
		end
		row.sel:Show()
	end
end

local function fillZone(row, r)
	local m = row.memo
	if m and m.zone == r.zone and m.open == r.open and m.count == r.count then
		return
	end
	row.memo = { zone = r.zone, open = r.open, count = r.count }
	row.icon:SetTexture(r.open and MINUS or PLUS)
	row.name:SetText(r.zone)
	row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	row.count:SetText(tostring(r.count))
end

K.MakeRow, K.ShowParts, K.FillQuest, K.FillZone = makeRow, showParts, fillQuest, fillZone
