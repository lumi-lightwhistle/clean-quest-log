-- Clean Quest Log: the chain pane's frame (build 2, the mock P's drawer(), M1 without the map): a pane inside the
-- widened window (UI/Frame/Window.lua's ns.SetWide), right of the C2 seam, with build 1's header ("Zone" left,
-- "World map" right), the map slot build 3 fills, the "Quest chain · Step N of M" sub-header and the rows' scroll
-- area, all on the frame plate. Creates ns.DrawerKit, the helpers the UI/Drawer files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICON_FRAME = "Interface\\Common\\WhiteIconFrame"
local HILIGHT = "Interface\\Buttons\\ButtonHilight-Square"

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

-- A bar (the selection panel's, dr.css .drbar): a black edge and a rim outside the track, the fill UI-StatusBar
-- tinted. K.SetBar places it (units, in parent) and fills it to frac.
function K.MakeBar(parent)
	local b = {}
	b.edge = ns.Solid(parent, "BORDER", 0, 0, 0, 1, 1)
	b.rim = ns.Solid(parent, "BORDER", C.barRim[1], C.barRim[2], C.barRim[3], 1, 2)
	b.track = ns.Solid(parent, "BORDER", C.barTrack[1], C.barTrack[2], C.barTrack[3], 1, 3)
	b.fill = parent:CreateTexture(nil, "ARTWORK")
	b.fill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	b.fill:SetVertexColor(C.barFill[1], C.barFill[2], C.barFill[3], 1)
	return b
end

function K.SetBar(b, parent, x, y, w, h, frac)
	local B = L.tray.bar
	local e, r = B.rim + B.edge, B.rim
	ns.Place(b.edge, parent, x - e, y - e, w + 2 * e, h + 2 * e)
	ns.Place(b.rim, parent, x - r, y - r, w + 2 * r, h + 2 * r)
	ns.Place(b.track, parent, x, y, w, h)
	frac = math.max(0, math.min(1, frac or 0))
	ns.Place(b.fill, parent, x, y, math.max(w * frac, 0.01), h)
	b.fill:SetTexCoord(0, frac > 0 and frac or 0.01, 0, 1)
	b.fill:SetShown(frac > 0)
	for _, t in pairs(b) do
		if t ~= b.fill then
			t:Show()
		end
	end
end

function K.HideBar(b)
	for _, t in pairs(b) do
		t:Hide()
	end
end

-- A rule (dr.css .drrule): mapLine 75 %, faded to nothing over its ends, a black line (80 %) just under it. K.SetRule
-- places it (units, in parent).
function K.MakeRule(parent)
	local r = {}
	local c = C.mapLine
	for _, key in ipairs({ "l", "m", "r" }) do
		r[key] = parent:CreateTexture(nil, "ARTWORK")
		r[key]:SetTexture(WHITE)
	end
	gradient(r.l, "HORIZONTAL", { c[1], c[2], c[3], 0 }, { c[1], c[2], c[3], 0.75 })
	r.m:SetVertexColor(c[1], c[2], c[3], 0.75) -- alpha: the rule (.drrule)
	gradient(r.r, "HORIZONTAL", { c[1], c[2], c[3], 0.75 }, { c[1], c[2], c[3], 0 })
	r.under = ns.Solid(parent, "ARTWORK", 0, 0, 0, 0.8, -1)
	return r
end

function K.SetRule(r, parent, x, y, w, h)
	local R = L.tray.rule
	local f = w * R.fade
	ns.Place(r.l, parent, x, y, f, h)
	ns.Place(r.m, parent, x + f, y, w - 2 * f, h)
	ns.Place(r.r, parent, x + w - f, y, f, h)
	ns.Place(r.under, parent, x, y + R.under, w, h)
	for _, t in pairs(r) do
		t:Show()
	end
end

-- An item's tooltip: the game's own, from the quest log when the item is a logged quest's reward, else by its ID.
local function iconEnter(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = false
	if it.kind and it.index and it.questID and GameTooltip.SetQuestLogItem then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, it.questID)
	end
	if not ok and it.itemID and GameTooltip.SetItemByID then
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID)
	end
	if ok then
		GameTooltip:Show()
	else
		ns.Tip(self, it.name or "Item")
	end
end

-- The selection panel's item button (dr.css .dri): a black ring, the icon, the quality border (WhiteIconFrame
-- tinted), the count and the hover light (ButtonHilight-Square).
function K.MakeItemButton(card)
	local I = L.tray.item
	local b = CreateFrame("Button", nil, card)
	b:SetSize(U(I.size), U(I.size))
	b.ring = b:CreateTexture(nil, "BACKGROUND")
	b.ring:SetColorTexture(0, 0, 0, 1)
	b.ring:SetPoint("TOPLEFT", b, "TOPLEFT", -U(I.ring), U(I.ring))
	b.ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", U(I.ring), -U(I.ring))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture(ICON_FRAME)
	b.border:SetAllPoints(b)
	b.count = ns.Text(b, I.count, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -U(I.countIn), U(I.countIn))
	b:SetHighlightTexture(HILIGHT, "ADD")
	b:SetScript("OnEnter", iconEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(b)
	return b
end

-- The selection panel's chip (dr.css .chip): black 42 %, a mapLine rim, the icon and the word.
function K.MakePanelChip(card)
	local H = L.tray.chip
	local c = CreateFrame("Frame", nil, card)
	c.fill = ns.Solid(c, "BACKGROUND", 0, 0, 0, 0.42)
	c.fill:SetAllPoints(c)
	c.edges = {}
	for i = 1, 4 do
		c.edges[i] = ns.Solid(c, "BORDER", C.mapLine[1], C.mapLine[2], C.mapLine[3], 0.55) -- alpha: the chip's rim
	end
	local e, line = c.edges, U(H.line)
	e[1]:SetPoint("TOPLEFT")
	e[1]:SetPoint("TOPRIGHT")
	e[1]:SetHeight(line)
	e[2]:SetPoint("BOTTOMLEFT")
	e[2]:SetPoint("BOTTOMRIGHT")
	e[2]:SetHeight(line)
	e[3]:SetPoint("TOPLEFT", 0, -line)
	e[3]:SetPoint("BOTTOMLEFT", 0, line)
	e[3]:SetWidth(line)
	e[4]:SetPoint("TOPRIGHT", 0, -line)
	e[4]:SetPoint("BOTTOMRIGHT", 0, line)
	e[4]:SetWidth(line)
	c.icon = c:CreateTexture(nil, "ARTWORK")
	c.icon:SetSize(U(H.icon), U(H.icon))
	c.icon:SetPoint("LEFT", c, "LEFT", U(H.padX), 0)
	c.text = ns.Text(c, H.font, C.chipWord)
	c.text:SetPoint("LEFT", c, "LEFT", U(H.padX + H.icon + H.gap), 0)
	ns.LevelNew(c)
	return c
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
-- Building: the pane, its header, the map slot, the sub-header and the scroll area (the selection panel at its foot:
-- UI/Drawer/Tray.lua)
------------------------------------------------------------------------------------------------------------------------
local function buildHead(pane)
	local W, H = L.wing, L.head
	local h = ns.Header(W.x, W.w, pane)
	F.wingHead = h
	-- No icon before the zone (design round build C): the page header's lit Map tab already says what this pane is.
	h.zone = ns.Text(h, W.font, C.paneLabel)
	h.zone:SetPoint("LEFT", h, "TOPLEFT", U(W.zoneL), -U(H.cap / 2))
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
	F.drawerGrip = ns.ThumbDrag(area, thumb, "chain", function()
		return K.ChainOff()
	end, function(v)
		return K.SetChainOff(v)
	end, function()
		return F.drawerTotal or 0, K.ChainAreaH()
	end)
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
	ns.BuildTray() -- UI/Drawer/Tray.lua: the selection panel (and its objectives, UI/Drawer/Places.lua)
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
