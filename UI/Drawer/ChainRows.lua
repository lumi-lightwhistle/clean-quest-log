-- Clean Quest Log: the chain's rows (quest-chain option C round 4, the mock's chainHTML .cr): a bead, "[lvl] Title"
-- with the step's XP, "NPC · Zone" under it; the current row's band, hover, and the picked step (S.pick). UI/Drawer/
-- ChainRender.lua lays them out through ns.DrawerKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- The list's selected band as the log draws it for an orange quest (UI/List/ListRows.lua's SEL_BAND).
local BAND = { 1, 0.5, 0.25 }
local BEAD = { done = "BeadDone", current = "BeadCurrent", next = "BeadNext", future = "BeadLater" }

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- A row's look: hover, pick
------------------------------------------------------------------------------------------------------------------------
-- The picked step (.cr.pick): gold 16 % -> 5 % at 70 % -> clear, with a 1.2 gold edge at the left.
local function showPick(row, on)
	row.pickA:SetShown(on)
	row.pickB:SetShown(on)
	row.pickEdge:SetShown(on)
end

local function rowEnter(row)
	row.hover:Show()
end

local function rowLeave(row)
	row.hover:Hide()
end

-- A click picks the row's step (the map goes to its place); a second click lets it go. A picked place lets go.
local function rowClick(row)
	local S = ns.S
	if S.pick == row.index then
		S.pick = nil
	else
		S.pick = row.index
	end
	S.obj, S.mapZ = nil, nil
	ns.RenderDrawer()
end

------------------------------------------------------------------------------------------------------------------------
-- Making and filling a row
------------------------------------------------------------------------------------------------------------------------
local function makeRow(parent)
	local R = L.chainRow
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(U(R.h))
	row:RegisterForClicks("LeftButtonUp")
	row.band = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.band:SetAllPoints(row)
	row.band:SetTexture(SELBAND)
	row.band:SetBlendMode("ADD")
	row.pickA = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.pickA:SetTexture(WHITE)
	row.pickA:SetPoint("TOPLEFT")
	row.pickA:SetPoint("BOTTOMLEFT")
	K.Gradient(row.pickA, "HORIZONTAL", { 1, 209 / 255, 0, 0.16 }, { 1, 209 / 255, 0, 0.05 })
	row.pickB = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.pickB:SetTexture(WHITE)
	row.pickB:SetPoint("TOPLEFT", row.pickA, "TOPRIGHT")
	row.pickB:SetPoint("BOTTOMRIGHT")
	K.Gradient(row.pickB, "HORIZONTAL", { 1, 209 / 255, 0, 0.05 }, { 1, 209 / 255, 0, 0 })
	row.pickEdge = row:CreateTexture(nil, "BACKGROUND", nil, 3)
	row.pickEdge:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
	row.pickEdge:SetPoint("TOPLEFT")
	row.pickEdge:SetPoint("BOTTOMLEFT")
	row.pickEdge:SetWidth(U(R.pick))
	showPick(row, false)
	row.hover = row:CreateTexture(nil, "BACKGROUND", nil, 4)
	row.hover:SetAllPoints(row)
	row.hover:SetColorTexture(1, 1, 1, 0.05) -- alpha: the row's hover light
	row.hover:Hide()
	local B = R.bead
	row.bead = row:CreateTexture(nil, "ARTWORK")
	row.bead:SetSize(U(B.size + 2 * B.rim), U(B.size + 2 * B.rim))
	row.bead:SetPoint("TOPLEFT", row, "TOPLEFT", U(B.x - B.rim), -U(B.y - B.rim))
	row.title = ns.Text(row, R.title.font, C.rowTitle.next)
	row.title:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.title.x), -U(R.title.y))
	row.xp = ns.Text(row, R.xp.font, C.ice)
	row.xp:SetJustifyH("RIGHT")
	row.xp:SetPoint("TOPRIGHT", row, "TOPRIGHT", -U(R.xp.r), -U(R.xp.y))
	row.sub = ns.Text(row, R.sub.font, C.paneSec)
	row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.sub.x), -U(R.sub.y))
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- Fills a row for chain row r (index i in chain.rows) at width w (units); picked: S.pick is this row.
local function fillRow(row, r, i, w, picked)
	local R = L.chainRow
	row.index, row.data = i, r
	local state = r.state
	local done = state == "done"
	if state == "current" then
		if ns.Idea("light") then
			local cr, cg, cb = ns.QuestRGB(r.level)
			row.band:SetVertexColor(cr, cg, cb, 1)
		else
			row.band:SetVertexColor(BAND[1], BAND[2], BAND[3], 1)
		end
		row.band:Show()
	else
		row.band:Hide()
	end
	row.pickA:SetWidth(U(w * 0.7))
	showPick(row, picked)
	ns.Media(row.bead, BEAD[state] or BEAD.future)
	local tc = C.rowTitle[state] or C.rowTitle.future
	row.title:SetTextColor(tc[1], tc[2], tc[3])
	K.Fit(row.title, Logic.StepTitle(r), w - R.title.x - (done and R.title.rest or R.title.room))
	row.xp:SetText(not done and r.xp and ("+" .. Logic.Fmt(r.xp)) or "")
	row.xp:SetShown(not done and r.xp ~= nil)
	local sc = done and C.rowSubDone or C.paneSec
	row.sub:SetTextColor(sc[1], sc[2], sc[3])
	K.Fit(row.sub, Logic.StepWho(r), w - R.sub.x - R.title.rest)
	row:Show()
end

K.MakeRow, K.FillRow = makeRow, fillRow
