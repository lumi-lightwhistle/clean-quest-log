-- Clean Quest Log: the chain's rows (quest-chain option C round 4, the mock's chainHTML .cr): a bead, "[lvl] Title"
-- with the step's XP (the game's XP icon and a white number, design round build B); on your step's row and the picked
-- one, the step line under it (what to do or where, ns.ChainLine; 12 Dec 2026); the party members on the step at the
-- step line's right, else left of the XP (12 Dec 2026, Data/Party.lua); the picked row's band, hover, and the picked
-- step (S.pick). UI/Drawer/ChainRender.lua lays them out through ns.DrawerKit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local XP_ICON = "Interface\\Icons\\XP_Icon" -- as the page's rewards (UI/Page/PageRewards.lua) and the panel
local PARTY_ICON = "PartyIcon" -- Clean Quest Tracker's Media/PartyIcon.tga, copied (tools/make_art.py)
-- The list's selected band as the log draws it for an orange quest (UI/List/ListRows.lua's SEL_BAND).
local BAND = { 1, 0.5, 0.25 }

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
	row.bead = row:CreateTexture(nil, "ARTWORK") -- placed with its number by K.SetBead (UI/Drawer/ChainBeads.lua)
	row.num = ns.Text(row, L.chainBeads.num.font, C.beadDigit.ahead, nil, "OVERLAY", false)
	row.num:SetJustifyH("CENTER")
	row.title = ns.Text(row, R.title.font, C.rowTitle.next)
	row.title:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.title.x), -U(R.title.y))
	row.xp = ns.Text(row, R.xp.font, C.xpWhite)
	row.xp:SetJustifyH("RIGHT")
	row.xp:SetPoint("TOPRIGHT", row, "TOPRIGHT", -U(R.xp.r), -U(R.xp.y))
	row.xpIcon = row:CreateTexture(nil, "ARTWORK")
	row.xpIcon:SetTexture(XP_ICON)
	row.xpIcon:SetSize(U(R.xp.icon), U(R.xp.icon))
	row.xpIcon:SetPoint("RIGHT", row.xp, "LEFT", -U(R.xp.iconGap), 0)
	row.sub = ns.Text(row, R.sub.font, C.paneSec)
	row.sub:SetPoint("TOPLEFT", row, "TOPLEFT", U(R.sub.x), -U(R.sub.y))
	local P = R.party
	row.party = ns.Text(row, P.font, C.party)
	row.party:SetJustifyH("RIGHT")
	row.partyIcon = row:CreateTexture(nil, "ARTWORK")
	ns.Media(row.partyIcon, PARTY_ICON)
	row.partyIcon:SetSize(U(P.icon), U(P.icon))
	row.partyIcon:SetPoint("RIGHT", row.party, "LEFT", -U(P.gap), 0)
	row:SetScript("OnEnter", rowEnter)
	row:SetScript("OnLeave", rowLeave)
	row:SetScript("OnClick", rowClick)
	ns.LevelNew(row)
	return row
end

-- The party count: n other members on the step of `size`, `r` units from the row's right at line top y; returns the
-- room it takes (units, from the row's right).
local function fillParty(row, n, size, r, y)
	local P = L.chainRow.party
	local on = n > 0
	row.party:SetShown(on)
	row.partyIcon:SetShown(on)
	if not on then
		return 0
	end
	local c = n >= size and C.partyFull or C.party
	row.party:SetText(tostring(n))
	row.party:SetTextColor(c[1], c[2], c[3])
	row.partyIcon:SetVertexColor(c[1], c[2], c[3], 1)
	row.party:ClearAllPoints()
	row.party:SetPoint("TOPRIGHT", row, "TOPRIGHT", -U(r), -U(y))
	return r + row.party:GetStringWidth() / L.k + P.gap + P.icon + P.clear
end

-- True when chain row r has the step line: your step and the picked one; every step not completed, or every step, as
-- the cog menu says (ns.ChainRows).
local function twoLines(r, picked)
	local m = ns.ChainRows()
	return r.state == "current" or picked or m == "all" or (m == "open" and r.state ~= "done")
end

-- The row's height (units).
local function rowH(r, picked)
	return twoLines(r, picked) and L.chainRow.h or L.chainRow.h1
end

-- Fills a row for chain row r (index i in chain.rows) at width w (units); picked: S.pick is this row; n of size: the
-- other party members on the step (Data/Party.lua).
local function fillRow(row, r, i, w, picked, n, size)
	local R = L.chainRow
	row.index, row.data = i, r
	local state = r.state
	local done = state == "done"
	-- the band only on the step you picked (the user, 13 Dec 2026: on your step by default it read as already picked)
	if ns.Idea("light") then
		local cr, cg, cb = ns.QuestRGB(r.level)
		row.band:SetVertexColor(cr, cg, cb, 1)
	else
		row.band:SetVertexColor(BAND[1], BAND[2], BAND[3], 1)
	end
	row.band:SetShown(picked and true or false)
	row.pickA:SetWidth(U(w * 0.7))
	showPick(row, picked)
	-- a numbered bead shows the step's number ("Step N of M"; quests on one step share it), else the row's
	local stepN = r.step and r.step < 999 and r.step or i
	K.SetBead(row.bead, row.num, K.BeadLook(), state, stepN, row, R.bead.cx, R.bead.cy)
	local tc = C.rowTitle[state] or C.rowTitle.future
	row.title:SetTextColor(tc[1], tc[2], tc[3])
	local xpOn = ns.ChainXP() -- the cog menu's "Show quest XP on each step" (on by default, 13 Dec 2026)
	local hasXP = xpOn and not done and r.xp ~= nil
	row.xp:SetText(hasXP and Logic.Fmt(r.xp) or "")
	row.xp:SetShown(hasXP)
	row.xpIcon:SetShown(hasXP)
	-- The title keeps the mock's `room` for the XP, more only when a long number and its icon would reach it. With
	-- the XP switched off it runs to the edge, as a completed step's does.
	local room = (done or not xpOn) and R.title.rest or R.title.room
	local xpRoom = hasXP and R.xp.r + row.xp:GetStringWidth() / L.k + R.xp.iconGap + R.xp.icon + R.xp.clear or 0
	room = math.max(room, xpRoom)
	local two = twoLines(r, picked)
	row:SetHeight(U(rowH(r, picked)))
	row.sub:SetShown(two)
	if two then
		local sc = done and C.rowSubDone or C.paneSec
		row.sub:SetTextColor(sc[1], sc[2], sc[3])
		local pw = fillParty(row, n or 0, size or 0, R.party.r, R.sub.y)
		K.Fit(row.sub, Logic.StepLine(r, ns.ChainLine()), w - R.sub.x - math.max(R.title.rest, pw))
	else
		local pw = fillParty(row, n or 0, size or 0, hasXP and xpRoom - R.xp.clear + R.party.clear or R.party.r,
			R.xp.y)
		room = math.max(room, pw)
	end
	K.Fit(row.title, Logic.StepTitle(r), w - R.title.x - room)
	row:Show()
end

K.MakeRow, K.FillRow, K.RowH = makeRow, fillRow, rowH
