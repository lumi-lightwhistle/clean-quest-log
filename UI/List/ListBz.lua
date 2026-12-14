-- Clean Quest Log: Map mode's "Blizzard's bars" list (MM3, db.mapList "bz"; the mock's listHTML, mm.css .zb / .bq):
-- each zone a bar from the client's Options_ListExpand atlases, each quest a row with its POI button, "[lvl] Title",
-- the chain link, "(Dungeon)" and the tracked tick, its objectives on goal rows under it (Logic.GoalRows), all at the
-- list's row pitch. The parts are made on a row's first bz fill, so the default list builds nothing more.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max = math.max
local K = ns.ListKit

local U = ns.U

local BAR = { "Options_ListExpand_Left", "_Options_ListExpand_Middle", "Options_ListExpand_Right",
	"Options_ListExpand_Right_Expanded" }
local POI, POI_READY = "UI-QuestPoi-QuestNumber", "UI-QuestPoi-QuestBangTurnIn"
local CHECK = "questlog-icon-checkmark-yellow"

----------------------------------------
-- The parts (a child frame of the row, shown only while it is a bz row)
----------------------------------------
local function tex(f, layer, sub)
	local t = f:CreateTexture(nil, layer, nil, sub)
	t:Hide()
	return t
end

-- The band's fill and its four 1-unit edges (the mock's inset gold box round the selected quest and its goals).
local function makeBand(f)
	local b = { fill = tex(f, "BACKGROUND", 1) }
	local e = C.bzSelEdge
	for _, k in ipairs({ "top", "bottom", "left", "right" }) do
		b[k] = tex(f, "BACKGROUND", 2)
		b[k]:SetColorTexture(e[1], e[2], e[3], e[4])
	end
	b.fill:SetColorTexture(C.bzSel[1], C.bzSel[2], C.bzSel[3], C.bzSel[4])
	return b
end

local function makeParts(row)
	local B = L.bz.list
	local f = CreateFrame("Frame", nil, row)
	f:SetAllPoints(row)
	f:EnableMouse(false)
	row.bz = f
	f.barL, f.barM, f.barR = tex(f, "ARTWORK"), tex(f, "ARTWORK"), tex(f, "ARTWORK")
	ns.Atlas(f.barL, BAR[1])
	ns.Atlas(f.barM, BAR[2])
	f.barM:SetPoint("TOPLEFT", f.barL, "TOPRIGHT", 0, 0)
	f.barM:SetPoint("BOTTOMRIGHT", f.barR, "BOTTOMLEFT", 0, 0)
	f.name = ns.Text(f, B.bar.font, C.bzZone)
	f.band = makeBand(f)
	f.poi = tex(f, "ARTWORK")
	f.title = ns.Text(f, B.font, C.gold)
	f.chain = tex(f, "ARTWORK")
	ns.Media(f.chain, "ChainLink")
	f.chain:SetSize(U(B.chain), U(B.chain))
	f.tag = ns.Text(f, B.font, C.gold)
	f.check = tex(f, "ARTWORK")
	ns.Atlas(f.check, CHECK, ns.MEDIA .. "TrackedCheck")
	f.check:SetSize(U(B.check), U(B.check))
	f.goal = ns.Text(f, B.goalFont, C.bzGoal)
	return f
end

----------------------------------------
-- Filling a row
----------------------------------------
local function hideAll(f)
	for _, k in ipairs({ "barL", "barM", "barR", "name", "poi", "title", "chain", "tag", "check", "goal" }) do
		f[k]:Hide()
	end
	for _, t in pairs(f.band) do
		t:Hide()
	end
end

-- The bar across the row (bar.x in from each end), the right cap's +/- by the zone's state, the name on it.
local function fillZone(f, r, rowW)
	local B = L.bz.list.bar
	local y = -(L.row.h - B.h) / 2
	f.barL:SetSize(U(B.l), U(B.h))
	f.barL:ClearAllPoints()
	f.barL:SetPoint("TOPLEFT", f, "TOPLEFT", U(B.x), U(y))
	ns.Atlas(f.barR, r.open and BAR[4] or BAR[3])
	f.barR:SetSize(U(B.r), U(B.h))
	f.barR:ClearAllPoints()
	f.barR:SetPoint("TOPLEFT", f, "TOPLEFT", U(rowW - B.x - B.r), U(y))
	f.name:SetText(r.zone)
	f.name:SetWidth(U(max(0, rowW - B.x - B.textX - B.r)))
	f.name:ClearAllPoints()
	f.name:SetPoint("LEFT", f, "LEFT", U(B.x + B.textX), 0)
	f.name:SetTextColor(C.bzZone[1], C.bzZone[2], C.bzZone[3])
	for _, k in ipairs({ "barL", "barM", "barR", "name" }) do
		f[k]:Show()
	end
end

-- The selected quest's band: fill and sides on each of its rows, the top edge on the quest's, the bottom on its last.
local function fillBand(f, top, bottom)
	local b, B = f.band, L.bz.list
	local e, inset = B.edge, B.band
	b.fill:ClearAllPoints()
	b.fill:SetPoint("TOPLEFT", f, "TOPLEFT", U(inset), 0)
	b.fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -U(inset), 0)
	b.left:ClearAllPoints()
	b.left:SetPoint("TOPLEFT", b.fill, "TOPLEFT", 0, 0)
	b.left:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMLEFT", 0, 0)
	b.left:SetWidth(U(e))
	b.right:ClearAllPoints()
	b.right:SetPoint("TOPRIGHT", b.fill, "TOPRIGHT", 0, 0)
	b.right:SetPoint("BOTTOMRIGHT", b.fill, "BOTTOMRIGHT", 0, 0)
	b.right:SetWidth(U(e))
	b.top:ClearAllPoints()
	b.top:SetPoint("TOPLEFT", b.fill, "TOPLEFT", 0, 0)
	b.top:SetPoint("TOPRIGHT", b.fill, "TOPRIGHT", 0, 0)
	b.top:SetHeight(U(e))
	b.bottom:ClearAllPoints()
	b.bottom:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMLEFT", 0, 0)
	b.bottom:SetPoint("BOTTOMRIGHT", b.fill, "BOTTOMRIGHT", 0, 0)
	b.bottom:SetHeight(U(e))
	b.fill:Show()
	b.left:Show()
	b.right:Show()
	b.top:SetShown(top)
	b.bottom:SetShown(bottom)
end

-- The title's colour: the game's gold, white when selected or under the pointer.
local function titleColour(f, white)
	local c = white and C.white or C.gold
	f.title:SetTextColor(c[1], c[2], c[3])
	f.tag:SetTextColor(c[1], c[2], c[3])
end

-- POI button, "[lvl] Title" (cut to the room the chain link, the tag word and the tick leave), the chain link, the
-- tag word, the tick at the row's end.
local function fillQuest(row, f, q, rowW, isSel)
	local B = L.bz.list
	local pad = (L.row.h - B.poi) / 2
	ns.Atlas(f.poi, q.ready and POI_READY or POI)
	f.poi:SetSize(U(B.poi), U(B.poi))
	f.poi:ClearAllPoints()
	f.poi:SetPoint("TOPLEFT", f, "TOPLEFT", U(B.poiX), -U(pad))
	f.poi:Show()
	local chainOn = ns.Questie and ns.Questie.HasChain(q.id) or false
	local tag = Logic.BzTag(q)
	f.tag:SetText(tag)
	local tagW = tag ~= "" and (B.tagGap + f.tag:GetStringWidth() / L.k) or 0
	local checkW = q.tracked and (B.gap + B.check + B.checkR) or B.checkR
	local chainW = chainOn and (B.gap + B.chain) or 0
	f.title:SetText("[" .. (q.level or 0) .. "] " .. (q.title or ""))
	local natural = f.title:GetStringWidth() / L.k
	local room = max(0, rowW - B.titleX - chainW - tagW - checkW)
	row.cut = natural > room + 0.5
	f.title:SetWidth(U(row.cut and room or natural + 0.1))
	f.title:ClearAllPoints()
	f.title:SetPoint("LEFT", f, "LEFT", U(B.titleX), 0)
	f.title:Show()
	titleColour(f, isSel)
	f.chain:ClearAllPoints()
	f.chain:SetPoint("LEFT", f.title, "RIGHT", U(B.gap), 0)
	f.chain:SetShown(chainOn)
	f.tag:ClearAllPoints()
	f.tag:SetPoint("LEFT", chainOn and f.chain or f.title, "RIGHT", U(B.tagGap), 0)
	f.tag:SetShown(tag ~= "")
	f.check:ClearAllPoints()
	f.check:SetPoint("RIGHT", f, "RIGHT", -U(B.checkR), 0)
	f.check:SetShown(q.tracked and true or false)
	return chainOn
end

local function fillGoal(f, r, rowW)
	local B = L.bz.list
	local c = r.ready and C.bzReady or C.bzGoal
	f.goal:SetText(r.text)
	f.goal:SetTextColor(c[1], c[2], c[3])
	f.goal:SetWidth(U(max(0, rowW - B.titleX - B.checkR)))
	f.goal:ClearAllPoints()
	f.goal:SetPoint("LEFT", f, "LEFT", U(B.titleX), 0)
	f.goal:Show()
end

-- One bz row (zone, quest or goal). The memo: the rows are rebuilt each render, but the model records they point at
-- are never changed once built, so these fields say everything the fill reads.
function K.FillBz(row, r, rowW)
	local f = row.bz or makeParts(row)
	f:Show()
	local isSel = r.q ~= nil and r.q.id == ns.S.sel
	local chainOn = r.kind == "quest" and ns.Questie and ns.Questie.HasChain(r.q.id) or false
	local m = row.memo
	if m and m.kind == r.kind and m.q == r.q and m.zone == r.zone and m.open == r.open and m.text == r.text
		and m.isSel == isSel and m.last == r.last and m.goals == r.goals and m.chain == chainOn and m.rowW == rowW
		and m.k == L.k then
		return
	end
	row.memo = { kind = r.kind, q = r.q, zone = r.zone, open = r.open, text = r.text, isSel = isSel, last = r.last,
		goals = r.goals, chain = chainOn, rowW = rowW, k = L.k }
	hideAll(f)
	row.cut = false
	if r.kind == "zone" then
		fillZone(f, r, rowW)
	elseif r.kind == "quest" then
		fillQuest(row, f, r.q, rowW, isSel)
		if isSel then
			fillBand(f, true, (r.goals or 0) == 0)
		end
	elseif r.kind == "goal" then
		fillGoal(f, r, rowW)
		if isSel then
			fillBand(f, false, r.last and true or false)
		end
	end
end

----------------------------------------
-- Hover
----------------------------------------
-- A zone's name lightens; a quest's title turns white and a cut one shows its whole name (the game's tooltip).
function K.BzHover(row, on)
	local r, f = row.data, row.bz
	if not (r and f) then
		return
	end
	if r.kind == "zone" then
		local c = on and C.bzZoneHover or C.bzZone
		f.name:SetTextColor(c[1], c[2], c[3])
	elseif r.kind == "quest" then
		titleColour(f, on or r.q.id == ns.S.sel)
		if on and row.cut then
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			GameTooltip:ClearLines()
			GameTooltip:AddLine(f.title:GetText() or "", C.gold[1], C.gold[2], C.gold[3])
			GameTooltip:Show()
		end
	end
end
