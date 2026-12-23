-- Clean Quest Log: a quest row's party pill (UI/Frame/PartyPill.lua; decisions/party.md): right before the tick box, so the
-- pills stand in one column whatever else a row has (round 49, 23 Dec 2026). Its tooltip names who shares the quest. Who:
-- Data/Party.lua (ns.Party.ListEntry); the row: ListRows.lua; its hover: RowInput.lua.
local _, ns = ...
local L = ns.Layout
local U = ns.U
local K = ns.ListKit

----------------------------------------
-- The pill
----------------------------------------
-- The pill's tooltip: who is on the row's quest now (shown again by K.FillParty when the row's count or quest changes
-- under it); none when nobody is.
local function tip(pill)
	local r = pill.row.data
	local pt = r and r.kind == "quest" and ns.Party.ListEntry(r.q.id)
	if pt then
		ns.PartyTip(pill, "On this quest", pt)
	elseif GameTooltip:IsOwned(pill) then
		GameTooltip:Hide()
	end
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

-- Its clicks are the row's (a frame that only lets them through still kept them, in game). Made on the row's first count.
local function make(row)
	local pill = ns.PartyPill(row)
	pill.row = row
	pill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pill:SetScript("OnEnter", enter)
	pill:SetScript("OnLeave", leave)
	pill:SetScript("OnClick", forward(K.RowClick))
	pill:SetScript("OnMouseDown", forward(K.RowDown))
	pill:SetScript("OnMouseUp", forward(K.RowUp))
	row.pill = pill
	return pill
end

-- Row `row`'s pill for pt (ns.Party.ListEntry; nil: none), ending at x, where the row's room ends before its tick box. Returns
-- where it ends now.
function K.FillParty(row, pt, x)
	if not pt then
		if row.pill then
			row.pill:Hide()
			if GameTooltip:IsOwned(row.pill) then
				GameTooltip:Hide()
			end
		end
		return x
	end
	local pill = row.pill or make(row)
	ns.SetPartyPill(pill, #pt.who)
	pill:SetPoint("RIGHT", row, "LEFT", U(x), 0)
	pill:Show()
	if GameTooltip:IsOwned(pill) then -- another count or quest under a still pointer
		tip(pill)
	end
	return x - ns.PartyPillW() - L.quest.box.gap
end

-- The once-a-second party check (App/Lifecycle.lua's ticker): the rows drawn again when who shares a quest changed.
-- Nothing read while the list is out of sight (Swap's page in its place).
function ns.CheckListParty()
	local list = ns.F.list
	if not (list and list:IsVisible()) then
		return
	end
	if ns.Party.ReadList(ns.M) then
		ns.DrawRows()
	end
end
