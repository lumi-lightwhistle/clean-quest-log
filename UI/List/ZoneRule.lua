-- Clean Quest Log: the list's zone row rule (the page review's Z3, 14 Dec 2026): after the zone's name, a line
-- to a diamond before the count, in C.zoneRule; made on a row's first zone fill (UI/List/ListRows.lua's fillZone).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.ListKit

local U = ns.U

----------------------------------------
-- The zone row's rule
----------------------------------------
local function make(row)
	local ZR, c = L.zone.rule, C.zoneRule
	local d = row:CreateTexture(nil, "ARTWORK")
	ns.Media(d, "ZoneDiamond")
	d:SetVertexColor(c[1], c[2], c[3])
	d:SetSize(U(ZR.diamond), U(ZR.diamond))
	d:SetPoint("RIGHT", row.count, "LEFT", -U(ZR.dgap), 0)
	local l = ns.Solid(row, "ARTWORK", c[1], c[2], c[3], 1)
	l:SetHeight(U(ZR.h))
	l:SetPoint("LEFT", row.name, "RIGHT", U(ZR.gap), 0)
	l:SetPoint("RIGHT", d, "CENTER", 0, 0)
	row.zdia, row.zline, row.zroom = d, l, true
end

-- Shows the rule on a filled zone row `w` units wide where it has room (L.zone.rule.min) between the name and the
-- count; a row that never had room never makes one.
function K.ZoneRule(row, w)
	local Z, ZR = L.zone, L.zone.rule
	local nameR = Z.padL + Z.icon.w + Z.gap + row.name:GetStringWidth() / L.k + ZR.gap
	local diaL = w - Z.padR - row.count:GetStringWidth() / L.k - ZR.dgap - ZR.diamond
	local room = diaL + ZR.diamond / 2 - nameR >= ZR.min
	if not row.zline then
		if not room then
			return
		end
		make(row)
	end
	if room ~= row.zroom then
		row.zroom = room
		row.zline:SetShown(room)
		row.zdia:SetShown(room)
	end
end
