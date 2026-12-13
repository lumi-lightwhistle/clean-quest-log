-- Clean Quest Log: the objectives that lead the selection panel when the quest has no chain (the design round's P3,
-- dr.js panel()): "Objectives" with "N of M done", each goal with its count and a bar under it (or the objective's
-- words when the log has no goals), then a rule; the card (UI/Drawer/Tray.lua) goes under it. Build 3's "Where to go"
-- lived here. As its rows did, a goal's row picks its place (as the map's pins: UI/Drawer/DrawerSlide.lua's
-- ns.PickPlace); the picked row keeps the hover light.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Building: the heading, the rows (a name, a count, a bar), the objective's words, the rule
------------------------------------------------------------------------------------------------------------------------
local function makeRow(parent)
	local G = L.tray.goals
	local row = {}
	row.name = ns.Text(parent, G.font, C.trayText)
	row.count = ns.Text(parent, G.font, C.trayText)
	row.count:SetJustifyH("RIGHT")
	row.bar = K.MakeBar(parent)
	local hit = CreateFrame("Button", nil, parent)
	row.hit = hit
	hit.light = hit:CreateTexture(nil, "BACKGROUND")
	hit.light:SetAllPoints(hit)
	hit.light:SetColorTexture(1, 1, 1, 0.05) -- alpha: the old "Where to go" row's hover light (.pr:hover)
	hit.light:Hide()
	hit:SetScript("OnEnter", function(self)
		self.light:Show()
	end)
	hit:SetScript("OnLeave", function(self)
		self.light:SetShown(self.key ~= nil and ns.S.obj == self.key)
	end)
	hit:SetScript("OnClick", function(self)
		if self.key then
			ns.PickPlace(self.key, self.z)
		end
	end)
	return row
end

-- On the panel (Tray.lua's ns.BuildTray), under its card.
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

------------------------------------------------------------------------------------------------------------------------
-- Laying out
------------------------------------------------------------------------------------------------------------------------
function ns.HidePlaces()
	if F.placesHead then
		F.placesHead:Hide()
	end
end

-- Lays the objectives out from the panel's top (g: Logic.TrayGoals). Returns where the card starts (units).
function ns.RenderPlaces(g)
	local T = L.tray
	local G = T.goals
	local f = F.placesHead
	local right = T.w - T.padR
	local room = right - T.padL
	local y = G.y
	local function at(fs, text, size, c, top, rowFont, x, toRight, cut)
		ns.SetFontSize(fs, size)
		fs:SetTextColor(c[1], c[2], c[3])
		fs:ClearAllPoints()
		local w = K.Fit(fs, text, cut or room)
		local yy = top + (rowFont - size) * T.base
		if toRight then
			fs:SetPoint("TOPRIGHT", f, "TOPLEFT", U(x), -U(yy))
		else
			fs:SetPoint("TOPLEFT", f, "TOPLEFT", U(x), -U(yy))
		end
		fs:Show()
		return w
	end
	local secText = g.total > 0 and (g.done .. " of " .. g.total .. " done") or ""
	local sw = secText ~= "" and at(f.sec, secText, G.sec, C.trayLabel, y, G.head, right, true) or 0
	f.sec:SetShown(secText ~= "")
	at(f.label, "Objectives", G.head, C.gold, y, G.head, T.padL, false, room - sw - 6)
	y = y + G.adv
	for i, r in ipairs(g.rows) do
		local row = F.placeRows[i] or makeRow(f)
		F.placeRows[i] = row
		local cw = r.count ~= "" and at(row.count, r.count, G.font, C.trayText, y, G.font, right, true) or 0
		row.count:SetShown(r.count ~= "")
		at(row.name, r.name, G.font, r.done and C.trayTitle.done or C.trayText, y, G.font, T.padL, false,
			room - cw - 6)
		K.SetBar(row.bar, f, T.padL, y + G.barY, room, G.barH, r.frac)
		local hit = row.hit
		hit.key, hit.z = r.key, r.z
		hit:ClearAllPoints()
		hit:SetPoint("TOPLEFT", f, "TOPLEFT", U(T.padL - G.hitX), -U(y - G.hitY))
		hit:SetSize(U(room + 2 * G.hitX), U(G.row - 1))
		hit.light:SetShown(r.key ~= nil and ns.S.obj == r.key)
		hit:SetShown(r.key ~= nil)
		y = y + G.row
	end
	for i = #g.rows + 1, #F.placeRows do
		local row = F.placeRows[i]
		row.name:Hide()
		row.count:Hide()
		K.HideBar(row.bar)
		row.hit:Hide()
	end
	if g.text then
		at(f.text, g.text, G.text, C.traySub, y, G.text, T.padL)
		y = y + G.textAdv
	else
		f.text:Hide()
	end
	K.SetRule(f.rule, f, T.padL, y + G.ruleY, room, G.ruleH)
	f:SetHeight(U(y + G.card))
	f:Show()
	return y + G.card
end
