-- Clean Quest Log: the chain pane's frame (build 2, the mock P's drawer(), M1 without the map): a pane inside the
-- widened window (UI/Frame/Window.lua's ns.SetWide), right of the C2 seam, with build 1's header ("Zone" left,
-- "World map" right), the map slot build 3 fills, the "Quest chain · Step N of M" sub-header and the rows' scroll
-- area, all on the frame plate. Creates ns.DrawerKit, the helpers the UI/Drawer files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MAP_ICON = "Interface\\AddOns\\Questie\\Icons\\map_scroll.png"

local U = ns.U

local K = {}
ns.DrawerKit = K

------------------------------------------------------------------------------------------------------------------------
-- Helpers the UI/Drawer files share
------------------------------------------------------------------------------------------------------------------------
local function gradient(t, orient, a, b)
	local ok = CreateColor and pcall(t.SetGradient, t, orient, CreateColor(a[1], a[2], a[3], a[4]),
		CreateColor(b[1], b[2], b[3], b[4]))
	if not ok then
		pcall(t.SetGradientAlpha, t, orient, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
	end
end
K.Gradient = gradient

-- A font string's natural width in units.
function K.Width(fs)
	return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()) / L.k
end

-- Sets a font string's text and cuts it short (the client's ellipsis) to at most `room` units; returns the width.
function K.Fit(fs, text, room)
	fs:SetWidth(0)
	fs:SetText(text)
	local w = math.max(0, math.min(K.Width(fs), room))
	fs:SetWidth(U(w))
	return w
end

-- The quest's place for the header's World map: its zone (the record's zoneOrSort when it is a zone), else the
-- turn-in's.
function K.QuestPlace(q)
	local Q = ns.Questie
	local rec = Q.Quest(q.id)
	local zid = rec and type(rec.zoneOrSort) == "number" and rec.zoneOrSort > 0 and rec.zoneOrSort or nil
	if zid then
		return { name = q.zone, zoneID = zid }
	end
	local t = Q.Turnin(q.id)
	return { name = q.zone, zoneID = t and t.zoneID }
end

------------------------------------------------------------------------------------------------------------------------
-- Building: the pane, its header, the map slot, the sub-header and the scroll area (the tray: UI/Drawer/Tray.lua)
------------------------------------------------------------------------------------------------------------------------
local function buildHead(pane)
	local W, H = L.wing, L.head
	local h = ns.Header(W.x, W.w, pane)
	F.wingHead = h
	local icon = h:CreateTexture(nil, "ARTWORK")
	h.icon = icon
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie") then
		icon:SetTexture(MAP_ICON)
	else
		ns.Media(icon, "ChainLink")
	end
	icon:SetSize(U(W.icon), U(W.icon))
	icon:SetPoint("LEFT", h, "TOPLEFT", U(W.zoneL), -U(H.cap / 2))
	h.zone = ns.Text(h, W.font, C.paneLabel)
	h.zone:SetPoint("LEFT", h, "TOPLEFT", U(W.zoneL + W.icon + W.iconGap), -U(H.cap / 2))
	local world = CreateFrame("Button", nil, h)
	h.world = world
	world:SetHeight(U(H.cap))
	world:SetPoint("RIGHT", h, "TOPRIGHT", -U(W.worldR), -U(H.cap / 2))
	world.label = ns.Text(world, W.world, C.paneSec)
	world.label:SetText("World map")
	world.label:SetPoint("RIGHT", world, "RIGHT", 0, 0) -- both moved onto the centre line by renderHead
	world:SetWidth(U(K.Width(world.label)))
	world:SetScript("OnEnter", function(self)
		self.label:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
	end)
	world:SetScript("OnLeave", function(self)
		self.label:SetTextColor(C.paneSec[1], C.paneSec[2], C.paneSec[3])
	end)
	world:SetScript("OnClick", function()
		local M, S = ns.M, ns.S
		local q = M and S.sel and M.byId[S.sel]
		if q then
			ns.ShowOnMap(K.QuestPlace(q))
		end
	end)
end

-- The map slot: across the pane under the header, the zone map's height and the mock's 2.22 gold rule at its foot
-- (build 3's ns.RenderMap sets both; L.wing.map.h, 0, until the pane first draws). Everything below anchors to its
-- bottom.
local function buildMapSlot(body)
	local slot = CreateFrame("Frame", nil, body)
	F.mapSlot = slot
	slot:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
	slot:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, 0)
	slot:SetHeight(U(0))
	local rule = slot:CreateTexture(nil, "ARTWORK")
	slot.rule = rule
	ns.Media(rule, "CapLine")
	rule:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 0, 0)
	rule:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 0, 0)
	rule:SetHeight(U(L.wing.map.rule))
	rule:Hide()
	F.mapH = L.wing.map.h
end

-- The sub-header (the mock's .sh): black 28 %, "Quest chain" left, "Step N of M" right.
local function buildSub(body)
	local B = L.wing.sub
	local sub = CreateFrame("Frame", nil, body)
	F.chainSub = sub
	sub:SetPoint("TOPLEFT", F.mapSlot, "BOTTOMLEFT", 0, 0)
	sub:SetPoint("TOPRIGHT", F.mapSlot, "BOTTOMRIGHT", 0, 0)
	sub:SetHeight(U(B.h))
	local bg = sub:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(WHITE)
	bg:SetVertexColor(0, 0, 0, B.shade)
	bg:SetAllPoints(sub)
	sub.label = ns.Text(sub, B.font, C.paneLabel)
	sub.label:SetText("Quest chain")
	sub.label:SetPoint("LEFT", sub, "LEFT", U(B.padL), 0)
	sub.step = ns.Text(sub, B.sec, C.paneSec)
	sub.step:SetJustifyH("RIGHT")
	sub.step:SetPoint("RIGHT", sub, "RIGHT", -U(B.padR), 0)
end

-- The rows' scroll area: from the sub-header's foot to the pane's foot, a content frame clipped inside, the thumb.
local function buildArea(body)
	local W = L.wing
	local area = CreateFrame("Frame", nil, body)
	F.drawerArea = area
	area:SetPoint("TOPLEFT", F.chainSub, "BOTTOMLEFT", 0, 0)
	area:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
	area:SetClipsChildren(true)
	local content = CreateFrame("Frame", nil, area)
	F.drawerContent = content
	content:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	content:SetSize(U(W.w), U(W.h))
	local thumb = area:CreateTexture(nil, "OVERLAY")
	F.drawerThumb = thumb
	thumb:SetColorTexture(C.thumb[1], C.thumb[2], C.thumb[3], 1)
	thumb:SetWidth(U(L.thumb.w))
	thumb:Hide()
	F.chainRows = {}
	F.chainThreads = {}
	body:EnableMouseWheel(true)
	body:SetScript("OnMouseWheel", function(_, delta)
		ns.WheelDrawer(-delta * W.wheel)
	end)
end

function ns.BuildDrawer()
	local f = ns.frame
	local W, H = L.wing, L.head
	F.drawerState = { open = false }

	local pane = CreateFrame("Frame", nil, f)
	F.drawer = pane
	ns.Place(pane, f, W.x, W.y, W.w, W.h)
	pane:EnableMouse(true)
	pane:Hide()
	buildHead(pane)

	local top = H.cap + H.line
	local body = CreateFrame("Frame", nil, pane)
	F.drawerBody = body
	ns.Place(body, pane, 0, top, W.w, W.h - top)
	local plate, shade = ns.PlateSection(body, W.w, W.h - top)
	F.drawerPlate = plate
	F.drawerShade = shade
	buildMapSlot(body)
	buildSub(body)
	buildArea(body)
	ns.BuildMap() -- UI/Drawer/MapView.lua
	ns.BuildPlaces() -- UI/Drawer/Places.lua

	ns.BuildTray()
end

-- Sizes the map slot (units, its rule included) without drawing: the map's render (UI/Drawer/MapDraw.lua) uses it.
function K.SizeMapSlot(h)
	F.mapH = h or 0
	F.mapSlot:SetHeight(U(F.mapH))
	F.mapSlot.rule:SetShown(F.mapH > 0)
end

-- Gives the slot a height (units) and lays the pane out again; 0 takes it away (the pane's render sets it again).
function ns.SetMapSlot(h)
	K.SizeMapSlot(h)
	ns.RenderDrawer()
end
