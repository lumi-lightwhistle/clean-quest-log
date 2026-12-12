-- Clean Quest Log: "Where to go" in the chain pane (build 3, the mock P's placesHTML and its .shi bar): after the
-- chain's rows, a bar "Where to go" with the zone (or "N zones"), then each objective with its count and the turn-in
-- with its x, y, grouped under zone lines when the quest spans zones. A quest with no chain has only these rows (the
-- sub-header reads "Where to go"). A row's click picks the place (S.obj, UI/Drawer/DrawerSlide.lua's ns.PickPlace):
-- the map shows its zone and the tray says what it is.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local WHITE = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Building: the bar, the zone lines, the rows, the empty note
------------------------------------------------------------------------------------------------------------------------
local function makeRow()
	local R = L.places.row
	local row = CreateFrame("Button", nil, F.drawerContent)
	row:SetHeight(U(R.h))
	row:RegisterForClicks("LeftButtonUp")
	row.pickA = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.pickA:SetTexture(WHITE)
	row.pickA:SetPoint("TOPLEFT")
	row.pickA:SetPoint("BOTTOMLEFT")
	K.Gradient(row.pickA, "HORIZONTAL", { 1, 209 / 255, 0, 0.18 }, { 1, 209 / 255, 0, 0.05 })
	row.pickB = row:CreateTexture(nil, "BACKGROUND", nil, 2)
	row.pickB:SetTexture(WHITE)
	row.pickB:SetPoint("TOPLEFT", row.pickA, "TOPRIGHT")
	row.pickB:SetPoint("BOTTOMRIGHT")
	K.Gradient(row.pickB, "HORIZONTAL", { 1, 209 / 255, 0, 0.05 }, { 1, 209 / 255, 0, 0 })
	row.pickEdge = row:CreateTexture(nil, "BACKGROUND", nil, 3)
	row.pickEdge:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.8) -- alpha: the picked row's edge (.pr.on)
	row.pickEdge:SetPoint("TOPLEFT")
	row.pickEdge:SetPoint("BOTTOMLEFT")
	row.pickEdge:SetWidth(U(R.pick))
	local hover = row:CreateTexture(nil, "BACKGROUND", nil, 4) -- over the pick's light
	row.hover = hover
	hover:SetAllPoints(row)
	row.hover:SetColorTexture(1, 1, 1, 0.05) -- alpha: the row's hover light (.pr:hover)
	row.hover:Hide()
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(U(R.icon), U(R.icon))
	row.icon:SetPoint("LEFT", row, "LEFT", U(R.padL), 0)
	row.name = ns.Text(row, R.font, C.trayText)
	row.name:SetPoint("LEFT", row, "LEFT", U(R.padL + R.icon + R.gap), 0)
	row.right = ns.Text(row, R.right, C.traySub)
	row.right:SetJustifyH("RIGHT")
	row.right:SetPoint("RIGHT", row, "RIGHT", -U(R.padR), 0)
	row:SetScript("OnEnter", function(self)
		self.hover:Show()
	end)
	row:SetScript("OnLeave", function(self)
		self.hover:Hide()
	end)
	row:SetScript("OnClick", function(self)
		ns.PickPlace(self.key, self.z or nil)
	end)
	ns.LevelNew(row)
	return row
end

local function makeZone()
	local Z = L.places.zone
	local b = CreateFrame("Button", nil, F.drawerContent)
	b:SetHeight(U(Z.h))
	b.text = ns.Text(b, Z.font, C.traySub)
	b.text:SetPoint("LEFT", b, "LEFT", U(Z.x), 0)
	b:SetScript("OnClick", function(self)
		if self.z then
			ns.ChooseMapZone(self.z)
		end
	end)
	ns.LevelNew(b)
	return b
end

-- The bar (.shi), the pools and the empty note, in the pane's scroll content (DrawerFrame.lua's ns.BuildDrawer).
function ns.BuildPlaces()
	local P = L.places
	local content = F.drawerContent
	local head = CreateFrame("Frame", nil, content)
	F.placesHead = head
	head:SetHeight(U(P.line + P.head))
	local bg = head:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(WHITE)
	bg:SetVertexColor(0, 0, 0, L.wing.sub.shade)
	bg:SetAllPoints(head)
	local line = head:CreateTexture(nil, "BORDER")
	line:SetColorTexture(C.mapLine[1], C.mapLine[2], C.mapLine[3], 0.35) -- alpha: the bar's top line (.shi)
	line:SetPoint("TOPLEFT")
	line:SetPoint("TOPRIGHT")
	line:SetHeight(U(P.line))
	head.label = ns.Text(head, P.font, C.paneLabel)
	head.label:SetText("Where to go")
	head.label:SetPoint("LEFT", head, "LEFT", U(P.padL), -U(P.line / 2))
	head.sec = ns.Text(head, P.sec, C.paneSec)
	head.sec:SetJustifyH("RIGHT")
	head.sec:SetPoint("RIGHT", head, "RIGHT", -U(P.padR), -U(P.line / 2))
	head:Hide()
	local E = P.empty
	F.placesEmpty = ns.Text(content, E.font, C.trayRep)
	F.placesEmpty:SetText("Nothing to list")
	F.placesEmptySub = ns.Text(content, E.sub, C.trayLabel)
	F.placesEmptySub:SetText("The quest text is all there is to go on.")
	F.placesEmpty:Hide()
	F.placesEmptySub:Hide()
	F.placeRows = {}
	F.placeZones = {}
end

------------------------------------------------------------------------------------------------------------------------
-- Laying out
------------------------------------------------------------------------------------------------------------------------
local function hideAll()
	F.placesHead:Hide()
	F.placesEmpty:Hide()
	F.placesEmptySub:Hide()
	for _, r in ipairs(F.placeRows) do
		r:Hide()
	end
	for _, z in ipairs(F.placeZones) do
		z:Hide()
	end
end

-- Lays "Where to go" out in the scroll content from y (units) at width w; withHead: the bar first (under a chain).
-- Returns the height used. ctx: ns.MapContext's (nil hides it all).
function K.LayoutPlaces(ctx, y, w, withHead)
	hideAll()
	if not ctx then
		return 0
	end
	local P = L.places
	local R = P.row
	local content = F.drawerContent
	local rows = ctx.rows
	if withHead and #rows == 0 then
		return 0
	end
	local y0 = y
	local zones = ns.Logic.PlaceZones(rows)
	if withHead then
		y = y + P.gap
		local head = F.placesHead
		head:ClearAllPoints()
		head:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -U(y))
		head:SetWidth(U(w))
		local real = 0 -- rows with no zone don't count as one
		for _, z in ipairs(zones) do
			real = real + (z and 1 or 0)
		end
		head.sec:SetText(real > 1 and (real .. " zones") or (ctx.zName or ""))
		head:Show()
		y = y + P.line + P.head
	end
	if #rows == 0 then
		local E = P.empty
		F.placesEmpty:ClearAllPoints()
		F.placesEmpty:SetPoint("TOP", content, "TOPLEFT", U(w / 2), -U(y + E.y))
		F.placesEmpty:Show()
		F.placesEmptySub:ClearAllPoints()
		F.placesEmptySub:SetPoint("TOP", F.placesEmpty, "BOTTOM", 0, -U(E.gap))
		F.placesEmptySub:Show()
		return E.y + E.font + E.gap + E.sub * 2
	end
	y = y + P.padT
	local nr, nz = 0, 0
	local picked = ns.S.obj
	for _, z in ipairs(zones) do
		if #zones > 1 then
			nz = nz + 1
			local zl = F.placeZones[nz] or makeZone()
			F.placeZones[nz] = zl
			zl.z = z
			zl.text:SetText(z and ns.Questie.ZoneName(z) or "Somewhere else")
			local c = z == ctx.z and C.gold or C.traySub
			zl.text:SetTextColor(c[1], c[2], c[3])
			zl:ClearAllPoints()
			zl:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -U(y))
			zl:SetWidth(U(w))
			zl:Show()
			y = y + P.zone.h
		end
		for _, r in ipairs(rows) do
			if (r.z or false) == z then
				nr = nr + 1
				local row = F.placeRows[nr] or makeRow()
				F.placeRows[nr] = row
				row.key, row.z = r.key, r.z
				local rw = w - 2 * R.inset
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", content, "TOPLEFT", U(R.inset), -U(y))
				row:SetWidth(U(rw))
				row.icon:SetTexture(K.PIN[r.kind] or K.PIN.interact)
				row.icon:SetDesaturated(r.grey and true or false)
				local on = picked == r.key
				row.pickA:SetWidth(U(rw * 0.7))
				row.pickA:SetShown(on)
				row.pickB:SetShown(on)
				row.pickEdge:SetShown(on)
				local nc = r.dim and C.placeDim or C.trayText
				local rc = r.dim and C.placeDim or C.traySub
				row.name:SetTextColor(nc[1], nc[2], nc[3])
				row.right:SetTextColor(rc[1], rc[2], rc[3])
				row.right:SetText(r.right)
				local rwid = K.Width(row.right)
				K.Fit(row.name, r.name, rw - R.padL - R.icon - R.gap - R.padR - rwid - R.gap)
				row:Show()
				y = y + R.h
			end
		end
	end
	return y + P.padB - y0
end
