-- Clean Quest Log: your zone first (rounds 41 and 47; the user's picks of 21-22 Dec 2026, decisions/zone-first.md): the
-- player's place as the game names it (never the docked map's), your zone's block on its card, held at the list's top
-- while the rest scrolls under it or scrolling with it, and the list drawn again at once as you cross into another zone
-- with the window open. The order itself: Logic.HereOrder and Logic.Rows (ListRules.lua); the setting: ns.ZoneFirst
-- (Settings/Settings.lua); how the card, the tag and the pin look: HereArt.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.ListKit
local A = ns.HeadBox
local U = ns.U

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
-- The held panel
----------------------------------------
-- How far the scroll area starts under the pane's top: the card is placed from the pane, the rows from the area.
local function inset()
	return L.ls.y - L.list.y
end

-- On the list's clip (F.listHolder), not the scroll area, so it reaches the pane's top and sides; over the rows. The shadow
-- on the rows that go up behind it is its card's own.
local function build()
	local holder = F.listHolder
	local p = CreateFrame("Frame", nil, holder)
	p.raise = 6 -- over the area's rows, their buttons and the top fade (ns.SetTreeLevel keeps it)
	p:SetFrameLevel(holder:GetFrameLevel() + p.raise)
	p:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
	p:EnableMouse(true) -- the rows under it take no hover or click
	p.bg = ns.Surface(p, "BACKGROUND", -8, "list") -- the list's own surface at this place
	p.card = K.HereCard(p)
	-- its rows, on a frame at its own level: they move as one with the list's (Swap's motion)
	p.area = CreateFrame("Frame", nil, p)
	p.area.raise = 0
	p.area:SetFrameLevel(p:GetFrameLevel())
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

-- Where every row lies, and your zone's block (`held`: its rows at the list's top): held when the setting says so
-- (ns.ZoneHold) and its card takes at most L.here.share of the list's height; else it is the list's first block and
-- scrolls away with it, on the same card. Sets K.held / K.heldH (rows and area units the panel takes), K.heldTops (where
-- its rows start), K.mine and K.blockH (your zone's rows, held or not, and where its card ends), K.flow (it scrolls), K.scroll (the rows the pane scrolls) and their
-- K.tops and K.foot (Logic.RowTops).
function K.Hold(rows, held)
	local rowH, H, mine = L.row.h, L.here, held > 0
	local lead = mine and H.card.pad + H.padT - inset() or L.listPad.top
	local pad = mine and (rows[held].kind == "zone" and H.padT or H.padB) or 0
	local tops, foot = Logic.RowTops(rows, L.zone, rowH, lead, held, pad + H.below)
	K.mine, K.blockH = held, mine and Logic.Snap(tops[held] + K.RowH(rows[held]) + pad, L.zone.snap) or 0
	local hold = mine and ns.ZoneHold() and K.blockH <= L.ls.h * H.share
	K.flow = mine and not hold
	K.held, K.heldH, K.heldTops, K.scroll, K.tops, K.foot = 0, 0, tops, rows, tops, foot
	if K.flow and held == #rows then
		K.foot = K.blockH -- nothing after it: its card shows whole
	elseif hold then
		local scroll = {}
		for i = held + 1, #rows do
			scroll[#scroll + 1] = rows[i]
		end
		K.held, K.heldH, K.scroll = held, K.blockH, scroll
		K.tops, K.foot = Logic.RowTops(scroll, L.zone, rowH, H.below, 0, 0)
	end
end

-- How much of the list's top the held zone takes (units; 0: none is held): Edit mode's outlines keep clear of it.
function ns.HeldH()
	return K.heldH or 0
end

-- The card `pos` units scrolled (ListPane's placeRows): a scrolling block's, on a frame of its own under the scroll area.
function K.PlaceCard(pos)
	local fl = F.hereFlow
	if not K.flow then
		if fl then
			fl:Hide()
		end
		return
	end
	if not fl then
		fl = CreateFrame("Frame", nil, F.listHolder)
		fl:SetFrameLevel(F.listHolder:GetFrameLevel() + 1)
		fl.card = K.HereCard(fl)
		F.hereFlow = fl
	end
	local h = inset() + K.blockH
	ns.Place(fl, F.listHolder, 0, -pos, L.list.w, h)
	K.PlaceHereCard(fl.card, h)
	K.PlaceMaps(fl.card, ns.rows, K.mine, K.heldTops, inset(), K.blockH)
	fl:Show()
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
	local top = inset()
	local key = table.concat({ K.heldH, L.list.w, L.list.h, top }, "/")
	if p.key ~= key then
		p.key = key
		p:SetSize(U(L.list.w), U(top + K.heldH))
		ns.Place(p.area, p, 0, 0, L.list.w, top + K.heldH)
		K.CutArt(p.bg, 0, top + K.heldH)
		K.PlaceHereCard(p.card, top + K.heldH)
	end
	K.PlaceMaps(p.card, ns.rows, n, K.heldTops, top, K.heldH)
	local rows, rowW = ns.rows or {}, L.row.wScroll
	for i = 1, math.max(n, #p.rows) do
		local row = p.rows[i]
		if i <= n then
			if not row then
				row = K.MakeRow(p.area)
				K.SizeRow(row)
				p.rows[i] = row
			end
			row.idx, row.data = i, rows[i]
			row:SetPoint("TOPLEFT", p.area, "TOPLEFT", U(L.ls.x - L.list.x), -U(top + K.heldTops[i]))
			K.FillRow(row, rows[i], rowW)
		elseif row.on ~= false then
			row.on, row.data = false, nil
			row:Hide()
		end
	end
	p:Show()
end

-- Its rows x units over: Swap's motion, UI/Frame/SwapGlide.lua.
function ns.ShiftHeld(x)
	ns.Move(F.listHeld.area, x)
end

----------------------------------------
-- The list header's button: the map pin, lit gold while your zone goes first
----------------------------------------
-- Lit (on): the pin gold; off: the map's untracked pin, dimmed; bright again under the pointer. Painted when that changed, or
-- the look did (`fresh`).
local function paintSwitch(b, fresh)
	local on = ns.ZoneFirst()
	if A.PaintSquare(b, on, fresh) then
		K.PinArt(b.pin, on)
		A.PaintIcon(b, b.pin)
	end
end

local function switchTip(b)
	ns.Tip(b, "Show my current zone first", { { key = "Now", value = ns.ZoneFirst() and "On" or "Off" },
		{ key = "Also", value = "Settings, Quest list" } })
end

-- Hung on the sort button's left, once; it stays while the search is open (round 60, the user's pick "8").
function ns.BuildHereSwitch()
	local b = CreateFrame("Button", nil, F.listCtl)
	F.hereSwitch = b
	b:SetPoint("RIGHT", F.sortButton, "LEFT", -U(L.listHead.foldGap), 0)
	A.Square(b)
	b.pin = ns.HerePin(b, L.here.btn.pin)
	A.Hover(b, paintSwitch, switchTip)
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
	ns.Paint(function()
		paintSwitch(b, true)
	end)
end

-- Lit or dim as the setting is now (ns.RenderToolbar, after every list draw).
function ns.PaintHereSwitch()
	if F.hereSwitch then
		paintSwitch(F.hereSwitch)
	end
end
