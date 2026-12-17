-- Clean Quest Log: a quest row's party pill (round 43-party-count, 17 Dec 2026; decisions/party.md): Clean Quest
-- Tracker's pill, its icon and number in one colour whatever the count, just left of the chain icon, every pill one width
-- and lined up in one column. Its tooltip names who shares the quest. Who: Data/Party.lua (ns.Party.ListEntry); the
-- row: ListRows.lua; its hover: RowInput.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U
local K = ns.ListKit
local max, floor = math.max, math.floor

----------------------------------------
-- The pill
----------------------------------------
local slotW, slotK -- the widest of "1" to "4" at the pill's size (units), per scale: so every pill is one width

local function slot(fs)
	if slotK ~= L.k then
		local w = 0
		for n = 1, 4 do
			fs:SetText(tostring(n))
			w = max(w, fs:GetStringWidth() / L.k)
		end
		slotW, slotK = math.ceil(w), L.k
	end
	return slotW
end

-- The pill's tooltip: who is on the row's quest now (shown again by K.FillParty when the row's count or quest changes
-- under it); none when nobody is.
local function tip(pill)
	local r = pill.row.data
	local pt = r and r.kind == "quest" and ns.Party.ListEntry(r.q.id)
	if not pt then
		if GameTooltip:IsOwned(pill) then
			GameTooltip:Hide()
		end
		return
	end
	GameTooltip:SetOwner(pill, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	GameTooltip:AddLine("On this quest", C.gold[1], C.gold[2], C.gold[3])
	local d = C.trayLabel
	for _, m in ipairs(pt.who) do
		local cc = m.file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.file]
		GameTooltip:AddDoubleLine(m.name, m.class or "", cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1, d[1], d[2],
			d[3])
	end
	local group = IsInRaid and IsInRaid() and "group" or "party"
	GameTooltip:AddLine(#pt.who >= pt.size and ("The whole " .. group) or (#pt.who .. " of " .. pt.size .. " in your "
		.. group), d[1], d[2], d[3])
	GameTooltip:Show()
end

-- Pointing at the pill keeps its row's hover (as the row's own buttons do, RowFocus.lua) and lists who is on the quest.
local function enter(pill)
	K.RowEnter(pill.row, true)
	tip(pill)
end

local function leave(pill)
	if GameTooltip:IsOwned(pill) then
		GameTooltip:Hide()
	end
	if not pill.row:IsMouseOver() then -- back on the row's body, the row keeps its hover
		K.RowLeave(pill.row)
	end
end

-- A press, release or click on the pill is the row's own (RowInput.lua): it selects the quest, opens its menu, presses.
local function forward(handler)
	return function(pill, ...)
		handler(pill.row, ...)
	end
end

-- The pill's fill and edge, each three pieces (round ends `cap` of its height, a stretched middle), the icon and the
-- number; its clicks are the row's (a frame that only lets them through still kept them, in game). Made on the row's
-- first count.
local function make(row)
	local P = L.quest.party
	local pill = CreateFrame("Button", nil, row)
	pill.row = row
	pill:SetHeight(U(P.h))
	pill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pill:SetScript("OnEnter", enter)
	pill:SetScript("OnLeave", leave)
	pill:SetScript("OnClick", forward(K.RowClick))
	pill:SetScript("OnMouseDown", forward(K.RowDown))
	pill:SetScript("OnMouseUp", forward(K.RowUp))
	local capW = U(P.cap * P.h)
	for i, name in ipairs({ "BadgePill", "BadgePillEdge" }) do
		local a = i == 1 and P.fill or P.edge
		local l, m, r = pill:CreateTexture(nil, "ARTWORK", nil, i - 1), pill:CreateTexture(nil, "ARTWORK", nil, i - 1),
			pill:CreateTexture(nil, "ARTWORK", nil, i - 1)
		for _, t in ipairs({ l, m, r }) do
			ns.Media(t, name)
			t:SetVertexColor(C.party[1], C.party[2], C.party[3], a)
		end
		l:SetTexCoord(0, P.cap, 0, 1)
		l:SetPoint("TOPLEFT")
		l:SetPoint("BOTTOMLEFT")
		l:SetWidth(capW)
		r:SetTexCoord(1 - P.cap, 1, 0, 1)
		r:SetPoint("TOPRIGHT")
		r:SetPoint("BOTTOMRIGHT")
		r:SetWidth(capW)
		m:SetTexCoord(P.cap, 1 - P.cap, 0, 1)
		m:SetPoint("TOPLEFT", l, "TOPRIGHT")
		m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	end
	pill.icon = pill:CreateTexture(nil, "ARTWORK", nil, 2)
	ns.Media(pill.icon, "PartyIcon") -- Clean Quest Tracker's person icon, as the chain pane's
	pill.icon:SetSize(U(P.icon), U(P.icon))
	pill.icon:SetVertexColor(C.party[1], C.party[2], C.party[3], 1)
	pill.icon:SetPoint("LEFT", pill, "LEFT", U(P.padL), 0)
	pill.label = ns.Text(pill, P.font, C.partyText)
	row.pill = pill
	return pill
end

-- Row `row`'s pill for pt (ns.Party.ListEntry; nil: none), ending where the chain icon's slot starts (x: where the
-- row's room ends after its right parts, ListRows.lua placeRight; without a chain its slot stays empty, so the pills
-- line up). Returns where the title's room ends.
function K.FillParty(row, pt, x, chainOn)
	if not pt then
		if row.pill then
			row.pill:Hide()
			if GameTooltip:IsOwned(row.pill) then
				GameTooltip:Hide()
			end
		end
		return x
	end
	local P, Q = L.quest.party, L.quest
	local pill = row.pill or make(row)
	local s = slot(pill.label)
	pill.label:SetText(tostring(#pt.who))
	local w = P.padL + P.slot + P.gap + s + P.padR
	-- the number centred in its slot after the drawn icon (12; the width counts 13), as the tracker draws it
	local nudge = floor((s - pill.label:GetStringWidth() / L.k) / 2)
	pill.label:ClearAllPoints()
	pill.label:SetPoint("LEFT", pill, "LEFT", U(P.padL + P.icon + P.gap + nudge), 0)
	local right = chainOn and x or x - Q.chain - Q.box.gap
	pill:SetWidth(U(w))
	pill:ClearAllPoints()
	pill:SetPoint("RIGHT", row, "LEFT", U(right), 0)
	pill:Show()
	if GameTooltip:IsOwned(pill) then -- another count or quest under a still pointer
		tip(pill)
	end
	return right - w - Q.box.gap
end

-- The once-a-second party check (App/Lifecycle.lua's ticker): the rows drawn again when who shares a quest changed.
-- Nothing read while the list is out of sight (Swap's page in its place) or Blizzard's bars draw it (no pill).
function ns.CheckListParty()
	local list = ns.F.list
	if not (list and list:IsVisible()) or ns.MapList() == "bz" then
		return
	end
	if ns.Party.ReadList(ns.M) then
		ns.DrawRows()
	end
end
