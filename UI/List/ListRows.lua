-- Clean Quest Log: the list's row pool (PLAN.md 4.5): making a row, filling a quest or zone row, hover, click, and
-- the game's difficulty colour. UI/List/ListPane.lua draws them through ns.ListKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max, min = math.max, math.min
local K = ns.ListKit -- created in UI/List/ListPane.lua

local PLUS, MINUS = "Interface\\Buttons\\UI-PlusButton-UP", "Interface\\Buttons\\UI-MinusButton-UP"
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
-- The mock's selband.png: that highlight as the log draws it for an orange quest (as the drawer's current row).
local SEL_BAND = { 1, 0.5, 0.25 }
local ICON_MEDIA = { dungeon = "DungeonIcon", pvp = "PvPIcon", elite = "EliteIcon", chain = "ChainLink" }

local U = ns.U

-- The game's difficulty colour for a quest level (the mock's col() is a stand-in for it).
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

------------------------------------------------------------------------------------------------------------------------
-- Rows
------------------------------------------------------------------------------------------------------------------------
local function rowEnter(row)
	local r = row.data
	if not r then
		return
	end
	local light = ns.Idea("light")
	if r.kind == "zone" then
		row.hover:SetColorTexture(1, 1, 1, 0.07) -- alpha: the hover band
		row.hover:Show()
		if light then
			row.name:SetTextColor(1, 1, 1)
		end
	elseif r.kind == "quest" and r.q.id ~= ns.S.sel then
		if light then
			-- .fx-light .qr:hover: the quest's colour, 19% at the left, 6% at 70%, clear at the end; the title
			-- brighter (filter: brightness(1.25)).
			local cr, cg, cb = ns.QuestRGB(r.q.level)
			row.title:SetTextColor(min(1, cr * C.lightBright), min(1, cg * C.lightBright), min(1, cb * C.lightBright))
			row.hover:SetColorTexture(1, 1, 1, 1)
			local ok = CreateColor and pcall(row.hover.SetGradient, row.hover, "HORIZONTAL",
				CreateColor(cr, cg, cb, 0.19), CreateColor(cr, cg, cb, 0.02)) -- alpha 19% to 2%
			if not ok then
				row.hover:SetColorTexture(cr, cg, cb, 0.12) -- alpha
			end
		else
			row.hover:SetColorTexture(1, 1, 1, 0.07) -- alpha: the hover band
		end
		row.hover:Show()
	end
end

local function rowLeave(row)
	row.hover:Hide()
	local r = row.data
	if r and r.kind == "zone" then
		row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	elseif r and r.kind == "quest" and r.q.id ~= ns.S.sel then
		row.title:SetTextColor(ns.QuestRGB(r.q.level))
	end
end

-- A click, as the game's quest log takes one: right opens the row menu (UI/List/Selection.lua); on a quest, the
-- chat-link click with the chat box open links it and a shift-click tracks or untracks it (and selects it).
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

local function makeRow(area, i)
	local row = CreateFrame("Button", nil, area)
	row:SetHeight(U(L.row.h))
	row:SetPoint("TOPLEFT", area, "TOPLEFT", 0, -U((i - 1) * L.row.h))
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.hover:SetAllPoints(row)
	row.hover:Hide()
	row.sel = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.sel:SetAllPoints(row)
	row.sel:SetTexture(SELBAND)
	row.sel:SetBlendMode("ADD")
	row.sel:Hide()
	-- zone header parts
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(U(L.zone.icon.w), U(L.zone.icon.h))
	row.icon:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row.name = ns.Text(row, L.row.font, C.zone)
	row.name:SetPoint("LEFT", row.icon, "RIGHT", U(L.zone.gap), 0)
	row.count = ns.Text(row, L.zone.countFont, C.count)
	row.count:SetJustifyH("RIGHT")
	row.count:SetPoint("RIGHT", row, "RIGHT", -U(L.zone.padR), 0)
	-- quest row parts
	local Q = L.quest
	row.ready = row:CreateTexture(nil, "ARTWORK")
	row.ready:SetSize(U(Q.ready.w), U(Q.ready.h))
	row.ready:SetPoint("LEFT", row, "LEFT", U(Q.padL), 0)
	ns.ReadyIcon(row.ready)
	row.title = ns.Text(row, L.row.font)
	row.title:SetPoint("LEFT", row, "LEFT", U(Q.padL + Q.ready.w + Q.ready.gap), 0)
	row.check = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.check, "TrackedCheck")
	row.check:SetSize(U(Q.check.w), U(Q.check.h))
	row.check:SetPoint("LEFT", row.title, "RIGHT", U(Q.check.gap), 0)
	row.types = {}
	for n = 1, 3 do
		local t = row:CreateTexture(nil, "ARTWORK")
		t:SetSize(U(Q.icons.size), U(Q.icons.size))
		row.types[n] = t
	end
	row.right = ns.Text(row, Q.right.font, C.right)
	row.right:SetJustifyH("RIGHT")
	row.right:SetPoint("RIGHT", row, "RIGHT", -U(Q.padR), 0)
	-- the empty / no-match row
	row.none = ns.Text(row, L.row.font, C.count)
	row.none:SetPoint("LEFT", row, "LEFT", U(L.zone.padL), 0)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnClick", rowClick)
	row:Hide()
	return row
end

local function showParts(row, kind)
	local zone, quest = kind == "zone", kind == "quest"
	row.icon:SetShown(zone)
	row.name:SetShown(zone)
	row.count:SetShown(zone)
	row.ready:SetShown(false)
	row.title:SetShown(quest)
	row.check:SetShown(false)
	for _, t in ipairs(row.types) do
		t:Hide()
	end
	row.right:SetShown(quest)
	row.none:SetShown(kind == "none")
	row.sel:Hide()
end

-- One quest row, laid out as the mock's flex row (rowHTML): pad 24, ready slot, title (ellipsised), check 5 after
-- the title, type icons pushed right (pad 8, gap 3), right text (pad 10, or 6 after icons), pad 12.
local function fillQuest(row, q, rowW)
	local Q = L.quest
	local iconsOn = ns.Idea("icons")
	row.ready:SetShown(q.ready and true or false)
	local cr, cg, cb = ns.QuestRGB(q.level)
	local isSel = q.id == ns.S.sel
	local text = "[" .. (q.level or 0) .. "] " .. (q.title or "")
	row.title:SetText(text)
	if isSel and ns.Idea("light") then
		row.title:SetTextColor(1, 1, 1)
	else
		row.title:SetTextColor(cr, cg, cb)
	end
	local rt, ready = Logic.RightText(q, iconsOn)
	row.right:SetText(rt)
	if ready then
		row.right:SetTextColor(C.ice[1], C.ice[2], C.ice[3])
	else
		row.right:SetTextColor(C.right[1], C.right[2], C.right[3])
	end
	local rightW = rt ~= "" and row.right:GetStringWidth() / L.k or 0
	local icons = iconsOn and Logic.RowIcons(q, ns.Questie and ns.Questie.Chain(q.id) ~= nil) or {}
	local tyW = 0
	if #icons > 0 then
		tyW = Q.icons.padL + #icons * Q.icons.size + (#icons - 1) * Q.icons.gap
	end
	local rPad = #icons > 0 and Q.icons.after or Q.right.padL
	local checkW = q.tracked and (Q.check.gap + Q.check.w) or 0
	local avail = rowW - Q.padL - Q.ready.w - Q.ready.gap - checkW - tyW - rPad - rightW - Q.padR
	avail = max(0, avail)
	local natural = (row.title.GetUnboundedStringWidth and row.title:GetUnboundedStringWidth()
		or row.title:GetStringWidth()) / L.k
	row.title:SetWidth(U(min(natural, avail)))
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
	if isSel then
		-- .qr.sel is the title highlight as the log draws an orange quest; with `light` it takes the quest's colour.
		if ns.Idea("light") then
			row.sel:SetVertexColor(cr, cg, cb, 1)
		else
			row.sel:SetVertexColor(SEL_BAND[1], SEL_BAND[2], SEL_BAND[3], 1)
		end
		row.sel:Show()
	end
end

local function fillZone(row, r)
	row.icon:SetTexture(r.open and MINUS or PLUS)
	row.name:SetText(r.zone)
	row.name:SetTextColor(C.zone[1], C.zone[2], C.zone[3])
	row.count:SetText(tostring(r.count))
end

K.MakeRow, K.ShowParts, K.FillQuest, K.FillZone = makeRow, showParts, fillQuest, fillZone
