-- Clean Quest Log: the objectives heading the selection panel once had for a quest with no chain (the pane opens only
-- on a chain now): built hidden and never shown. It stays in the goldens until their next refresh.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- Building: the heading, the objective's words, the rule (hidden)
----------------------------------------
function ns.BuildPlaces(tray)
	local G = L.tray.goals
	local f = CreateFrame("Frame", nil, tray)
	F.placesHead = f
	f:SetPoint("TOPLEFT", tray, "TOPLEFT", 0, 0)
	f:SetPoint("TOPRIGHT", tray, "TOPRIGHT", 0, 0)
	f:SetHeight(U(1))
	f.label = ns.Text(f, G.head, C.gold)
	f.label:SetText("Objectives")
	f.sec = ns.Text(f, G.sec, C.trayLabel)
	f.sec:SetJustifyH("RIGHT")
	f.text = ns.Text(f, G.text, C.traySub)
	f.rule = K.MakeRule(f)
	f:Hide()
	F.placeRows = {}
end
