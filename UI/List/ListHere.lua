-- Clean Quest Log: your zone first (round 41; the user's picks of 21 Dec 2026, decisions/zone-first.md): the player's place
-- as the game names it (never the docked map's), your zone's block held as a panel at the list's top while the rest
-- scrolls under it, and the list drawn again at once as you cross into another zone with the window open. The order
-- itself: Logic.HereOrder and Logic.Rows (ListRules.lua); the setting: ns.ZoneFirst (Settings/Settings.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.ListKit
local U = ns.U

local ARROW = "Interface\\WorldMap\\WorldMapArrow" -- the map's player arrow, turned to point at the name

----------------------------------------
-- The player's place
----------------------------------------
local ZONE = 3 -- Enum.UIMapType.Zone

local function read(name)
	local f = rawget(_G, name)
	local v = f and f()
	return type(v) == "string" and v or ""
end

-- The zone-level map's name (a town's or a cave's map climbs to its zone), as Clean Quest Tracker's TrackerZones.lua.
local function mapZone()
	local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	for _ = 1, 8 do
		local info = id and C_Map.GetMapInfo(id)
		if not info then
			return ""
		end
		if info.mapType == ZONE then
			return info.name or ""
		end
		id = info.parentMapID
	end
	return ""
end

-- Where the player stands, town first: the sub-zone (Booty Bay), the zone (Stranglethorn Vale; a dungeon's own name
-- inside one), the zone-level map's name and the zone text. Logic.HereOrder keeps the ones that are headings. Read
-- once, then again only after the game says the place changed (the zone events below; entering the world, after a
-- loading screen, too).
local place
function ns.HereNames()
	place = place or { read("GetSubZoneText"), read("GetRealZoneText"), mapZone(), read("GetZoneText") }
	return place
end

-- Logic.Rows' `here` while the setting is on (nil: the log's own order). With no heading there, the zone is named.
function ns.Here()
	if not ns.ZoneFirst() then
		return nil
	end
	local names = ns.HereNames()
	local empty = names[2] ~= "" and names[2] or names[3]
	return { names = names, empty = empty }
end

-- The pinned headings and the named zone as one string: the list moves only when that changes.
local function placeKey()
	local here = ns.Here()
	if not (here and ns.M) then
		return ""
	end
	local order, pins = Logic.HereOrder(ns.M.zones, here.names)
	local key = {}
	for _, z in ipairs(order) do
		if not pins[z] then
			break
		end
		key[#key + 1] = z
	end
	return table.concat(key, "/") .. "|" .. (here.empty or "")
end

-- Crossing into another zone or sub-zone with the window open: drawn again at once, no motion, the quest you picked
-- kept in view. Shut, the next opening reads the place afresh.
local lastKey
local function moved()
	place = nil
	if not (ns.frame and ns.frame:IsShown() and ns.M) then
		lastKey = nil
		return
	end
	local key = placeKey()
	if key ~= lastKey then
		lastKey = key
		ns.RenderList(true)
	end
end
for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD" }) do
	ns.On(ev, moved)
end

----------------------------------------
-- The panel's look: a gold wash over your zone's block, a gold line under it
----------------------------------------
-- Flush with the list pane's top and right (the user, 21 Dec 2026: "It should be flush"), past the scroll area's inset
-- (`inset`, L.ls under L.list); padded above and below the line (L.here.padB, padA).
local function inset()
	return L.ls.y - L.list.y
end

local function gapH()
	local H = L.here
	return H.padB + H.line + H.padA
end

-- The line: gold, strongest in the middle, fading to nothing at both ends (two halves, each a horizontal gradient).
local function fadeLine(parent, layer)
	local g = C.hereName
	local halves = {}
	for i = 1, 2 do
		local t = parent:CreateTexture(nil, layer)
		t:SetColorTexture(1, 1, 1, 1)
		ns.Paint(function()
			ns.Gradient(t, "HORIZONTAL", g[1], g[2], g[3], i == 1 and 0 or 1, g[1], g[2], g[3], i == 1 and 1 or 0)
		end)
		halves[i] = t
	end
	return halves
end

-- The wash (the block's rows and the room above its line) and the line `padA` above `foot`, both list-wide, on `on`.
local function look(on)
	local W, g = C.hereWash, C.hereName
	local wash = on:CreateTexture(nil, "BACKGROUND", nil, -5) -- over the list's surface (-8 to -6), under the rows
	wash:SetColorTexture(1, 1, 1, 1)
	ns.Paint(function()
		ns.Gradient(wash, "VERTICAL", g[1], g[2], g[3], W[1] * W[2], g[1], g[2], g[3], W[1])
	end)
	return { wash = wash, line = fadeLine(on, "BACKGROUND") }
end

-- Places a look's wash from `top` (units under `rel`'s top) down over n rows and padB, and its line under that.
local function placeLook(lk, rel, top, n)
	local H, w = L.here, L.list.w
	local washH = inset() + n * L.row.h + H.padB
	lk.wash:ClearAllPoints()
	lk.wash:SetPoint("TOPLEFT", rel, "TOPLEFT", 0, -U(top))
	lk.wash:SetSize(U(w), U(washH))
	for i, t in ipairs(lk.line) do
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", rel, "TOPLEFT", U((i - 1) * w / 2), -U(top + washH))
		t:SetSize(U(w / 2), U(H.line))
	end
end

local function lookShown(lk, on)
	lk.wash:SetShown(on)
	for _, t in ipairs(lk.line) do
		t:SetShown(on)
	end
end

----------------------------------------
-- The held panel
----------------------------------------
-- On the list's clip (F.listHolder), not the scroll area, so it reaches the pane's top and right; over the rows.
local function build()
	local holder = F.listHolder
	local p = CreateFrame("Frame", nil, holder)
	p.raise = 5 -- over the area's rows (the holder's + 1, + 2) scrolled under it (ns.SetTreeLevel keeps it)
	p:SetFrameLevel(holder:GetFrameLevel() + p.raise)
	p:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	p:EnableMouse(true) -- the rows under it take no hover or click
	p.bg = ns.Surface(p, "BACKGROUND", -8, true) -- the list's own surface at this place
	p.look = look(p)
	p.shadow = p:CreateTexture(nil, "ARTWORK")
	p.shadow:SetColorTexture(1, 1, 1, 1)
	ns.Gradient(p.shadow, "VERTICAL", 0, 0, 0, 0, 0, 0, 0, C.hereShadow)
	p.shadow:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, 0)
	p.shadow:SetPoint("TOPRIGHT", p, "BOTTOMRIGHT", 0, 0)
	p.rows = {}
	ns.Paint(function()
		for _, row in ipairs(p.rows) do
			row.memo = nil
		end
	end)
	p:Hide()
	F.listHeld = p
	return p
end

-- Your zone's block (`held`: its rows at the list's top): held when the setting says so (ns.ZoneHold) and it takes at
-- most L.here.share of the list's height; else it is the list's first block and scrolls away with it. Sets K.hereN
-- (the block's rows), K.held / K.heldH (rows and area units the panel takes), K.flowGap (the line's room after a
-- scrolling block: the rows after it sit that much lower) and K.scroll (the rows the pane scrolls).
function K.Hold(rows, held)
	K.hereN = held
	local h = held * L.row.h + gapH()
	local hold = held > 0 and ns.ZoneHold() and h <= L.ls.h * L.here.share
	K.flowGap = (held > 0 and not hold) and gapH() or 0
	if not hold then
		held, h = 0, 0
	end
	local scroll = rows
	if held > 0 then
		scroll = {}
		for i = held + 1, #rows do
			scroll[#scroll + 1] = rows[i]
		end
	end
	K.held, K.heldH, K.scroll = held, h, scroll
end

-- A scrolling block's look, on the list's clip under the rows, `pos` units scrolled (ListPane's placeRows).
function K.PlaceFlow(pos)
	local lk = F.hereFlow
	if K.flowGap == 0 then
		if lk and lk.on then
			lk.on = false
			lookShown(lk, false)
		end
		return
	end
	if not lk then
		lk = look(F.listHolder)
		F.hereFlow = lk
	end
	local key = pos .. "/" .. K.hereN
	if lk.key ~= key then
		lk.key = key
		placeLook(lk, F.listHolder, -pos, K.hereN)
	end
	if not lk.on then
		lk.on = true
		lookShown(lk, true)
	end
end

-- The panel's rows, drawn with the pool's (ns.DrawRows calls it first).
function K.DrawHeld()
	local n = K.held or 0
	local p = F.listHeld or (n > 0 and build())
	if not p then
		return
	end
	if n == 0 then
		p:Hide()
		for _, row in ipairs(p.rows) do
			row.on, row.data = false, nil
			row:Hide()
		end
		return
	end
	local H, top = L.here, inset()
	local key = table.concat({ K.heldH, L.list.w, L.list.h, top, L.row.h }, "/")
	if p.key ~= key then
		p.key = key
		p:SetSize(U(L.list.w), U(top + K.heldH))
		K.CutArt(p.bg, 0, top + K.heldH, L.list.w, 0)
		placeLook(p.look, p, 0, n)
		p.shadow:SetHeight(U(H.shadow))
	end
	local rows, rowW = ns.rows or {}, L.row.wScroll
	for i = 1, math.max(n, #p.rows) do
		local row = p.rows[i]
		if i <= n then
			if not row then
				row = K.MakeRow(p)
				p.rows[i] = row
			end
			row.idx, row.data = i, rows[i]
			row:SetPoint("TOPLEFT", p, "TOPLEFT", U(L.ls.x - L.list.x), -U(top + (i - 1) * L.row.h))
			K.FillRow(row, rows[i], rowW)
		elseif row.on ~= false then
			row.on, row.data = false, nil
			row:Hide()
		end
	end
	p:Show()
end

-- A row's marks of your zone (its name's colour and count: K.FillZone): "You are here" with the map's arrow at its
-- heading's end; "No quests here" under it at the quests' titles. Every row, every fill (a row reused, or the setting
-- turned off, drops them); a change only when the row's state changed.
local function parts(row)
	if row.hereNote then
		return
	end
	local H = L.here
	row.hereNote = ns.Text(row, L.zone.countFont, C.hereNote)
	row.hereNote:SetPoint("RIGHT", row, "RIGHT", -U(H.padR), 0)
	row.hereNote:SetText("You are here")
	row.hereArrow = row:CreateTexture(nil, "ARTWORK")
	row.hereArrow:SetTexture(ARROW)
	row.hereArrow:SetRotation(-math.pi / 2)
	row.hereArrow:SetSize(U(H.arrow.w), U(H.arrow.h))
	row.hereArrow:SetPoint("RIGHT", row.hereNote, "LEFT", -U(H.gap), 0)
end

function K.FillHere(row, r)
	local zone, mine = r.kind == "zone", r.here and true or false
	if zone and mine then
		parts(row)
	end
	if row.hereNote and row.hereOn ~= (mine and zone) then
		row.hereOn = mine and zone
		row.hereNote:SetShown(row.hereOn)
		row.hereArrow:SetShown(row.hereOn)
	end
	if r.kind == "none" and row.hereNone ~= mine then
		row.hereNone = mine
		local Q = L.quest
		row.none:ClearAllPoints()
		row.none:SetPoint("LEFT", row, "LEFT", U(mine and Q.padL + Q.ready.w + Q.ready.gap or L.zone.padL), 0)
	end
end

----------------------------------------
-- The list header's switch: the map's player arrow, lit gold while your zone goes first
----------------------------------------
-- Lit (on): a gold wash and a bronze edge, the arrow in its own colours. Off: the arrow grey and dim. The hover's light
-- is the search glass's.
local function paintSwitch(b)
	local on = ns.ZoneFirst()
	if b.on == on then
		return
	end
	b.on = on
	b.fill:SetShown(on)
	for _, e in ipairs(b.edge) do
		e:SetShown(on)
	end
	b.arrow:SetDesaturated(not on)
	local a = on and 1 or C.hereOff
	b.arrow:SetVertexColor(a, a, a)
end

local function switchTip(b)
	ns.Tip(b, "Show my current zone first", { { key = "Now", value = ns.ZoneFirst() and "On" or "Off" },
		{ key = "Also", value = "Settings, Quest list" } })
end

-- A child of the All tab, hung L.here.switchGap right of the Ready tab on the header's middle, before the fold button
-- (the user, 21 Dec 2026; ns.RenderToolbar leaves its room): it moves, fades and hides with the tabs (the search's well
-- slips and fades them: UI/Header/Search.lua) and is placed once.
function ns.BuildHereSwitch()
	local H, g, E = L.head, C.hereName, C.hereEdge
	local b = CreateFrame("Button", nil, F.all)
	F.hereSwitch = b
	b:SetSize(U(H.ctl), U(H.ctl))
	b:SetPoint("TOPLEFT", F.ready, "TOPRIGHT", U(L.here.switchGap), -U(H.mid - H.ctl / 2))
	b.fill = b:CreateTexture(nil, "BACKGROUND")
	b.fill:SetAllPoints(b)
	b.fill:SetColorTexture(1, 1, 1, 1)
	ns.Paint(function()
		ns.Gradient(b.fill, "VERTICAL", g[1], g[2], g[3], C.hereSwitch[1], g[1], g[2], g[3], C.hereSwitch[2])
	end)
	b.lit = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.lit:SetAllPoints(b)
	ns.PaintSolid(b.lit, C.searchHover, L.pageHead.map.hover[2])
	b.lit:Hide()
	b.edge = ns.InnerLine(b, E[1], E[2], E[3], C.hereEdgeA, "BORDER")
	for _, e in ipairs(b.edge) do
		ns.PaintSolid(e, E, C.hereEdgeA)
	end
	b.arrow = b:CreateTexture(nil, "ARTWORK")
	b.arrow:SetTexture(ARROW)
	b.arrow:SetRotation(-math.pi / 2)
	b.arrow:SetSize(U(L.here.arrow.w), U(L.here.arrow.h))
	b.arrow:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		self.lit:Show()
		switchTip(self)
	end)
	b:SetScript("OnLeave", function(self)
		self.lit:Hide()
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", function(self)
		ns.SetZoneFirst(not ns.ZoneFirst())
		paintSwitch(self)
		if GameTooltip:IsOwned(self) then
			switchTip(self)
		end
		if ns.RefreshOptions then
			ns.RefreshOptions()
		end
	end)
	paintSwitch(b)
end

-- Lit or dim as the setting is now (ns.RenderToolbar, after every list draw).
function ns.PaintHereSwitch()
	if F.hereSwitch then
		paintSwitch(F.hereSwitch)
	end
end
