-- Clean Quest Log: what the dock changes of the game's map (UI/Map/MapDock.lua), a part at a time: what it had, its way into the slot and
-- its way back. Each part is guarded: a game patch that breaks one leaves the others to come and go, and the map whole.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local D = ns.MapDock

-- Blizzard_WorldMap: the title band over the canvas (TITLE_CANVAS_SPACER_FRAME_HEIGHT) and the scroll container's
-- insets in the frame (left, right, bottom).
D.SPACER, D.IN_L, D.IN_R, D.IN_B = 67, 2, 3, 2

----------------------------------------
-- Anchors
----------------------------------------
-- A frame's anchors as it has them, each { point, relativeTo, relativePoint, x, y } (also for the parked frames,
-- MapDockPanel.lua).
function D.Points(f)
	local t = {}
	for i = 1, f:GetNumPoints() do
		t[i] = { f:GetPoint(i) }
	end
	return t
end

function D.SetPoints(f, t)
	f:ClearAllPoints()
	for _, p in ipairs(t) do
		f:SetPoint(unpack(p))
	end
end

-- Whether an add-on has taken the filter button from our band (MapGuests.lua says which do).
function D.FilterGone(w)
	local b = w.WorldMapTrackingOptionsButton
	return b ~= nil and F.mmFilterSlot ~= nil and select(2, b:GetPoint(1)) ~= F.mmFilterSlot
end

-- Out of sight: units left of the screen's left edge, never on it, never under the mouse.
local OFF = 4000

function D.PutOff(f)
	D.PinTo(f, "TOPRIGHT", UIParent, "TOPLEFT", -OFF, 0)
end

-- Put there by us (the game hands the offset back as a float, -4000.0002: never ==).
function D.IsOff(f)
	local _, rel, _, x = f:GetPoint(1)
	return rel == UIParent and type(x) == "number" and math.abs(x + OFF) < 1
end

-- Whether the map's corner is where our slot has it, whatever it hangs on: MapUtils hangs a map it is not to move on the screen, as it lies.
local function atSlot(w)
	local host = F.mmMap
	local left, top, x, y = w:GetLeft(), w:GetTop(), host:GetLeft(), host:GetTop()
	if not (left and top and x and y) then
		return false
	end
	local k, to = w:GetEffectiveScale(), host:GetEffectiveScale()
	return math.abs((left + D.IN_L) * k - x * to) < 1 and math.abs((top - D.SPACER) * k - y * to) < 1
end

-- The map where we put it: in the slot, or out of sight.
local function putByUs(w)
	return D.OnSlot(w, F.mmMap) or D.IsOff(w) or atSlot(w)
end

-- Before we move the map (was: its own part of what it had): the place the game has given it (since it docked, too), where it goes back to.
-- The game gives a place for the scale the map has then (UpdateUIPanelPositions), docked the window's: noted for its own.
local function notePlace(w, was)
	if not putByUs(w) then
		was.points = D.Points(w)
		for _, p in ipairs(was.points) do
			p[4], p[5] = p[4] * w:GetScale() / was.scale, p[5] * w:GetScale() / was.scale
		end
	end
end

function D.NotePlace(w)
	if D.at.had.frame then
		notePlace(w, D.at.had.frame)
	end
end

----------------------------------------
-- In the slot
----------------------------------------
-- The map's scale while docked: the window's (its Scale setting), so the slot is the game's own canvas in the map's
-- units at any Scale, and the nav bar and filter button follow the window's size too.
local function scaleFor(w, host)
	local p = w:GetParent()
	return host:GetEffectiveScale() / (p and p:GetEffectiveScale() or 1)
end

-- The map's size and place for the slot: the canvas exactly over F.mmMap (in the map's own units); the right gap is
-- the container's inset, or more while the game has its quest panel open (D.RightGap, MapDockPanel.lua).
local function geometry(w, host, gap)
	local k = host:GetEffectiveScale() / w:GetEffectiveScale()
	return host:GetWidth() * k + D.IN_L + gap, host:GetHeight() * k + D.SPACER + D.IN_B
end

function D.Place(w)
	local host, had = F.mmMap, D.at.had
	D.NotePlace(w)
	local gap = D.RightGap(w)
	w:SetScale(scaleFor(w, host))
	local width, height = geometry(w, host, gap)
	w:SetHitRectInsets(0, gap - D.IN_R, D.SPACER, 0) -- no clicks from the title band, nor from the parked panel's gap
	D.Put(w, width, height)
	had.size, had.stale = { width, height }, nil
	had.canvas = { host:GetWidth(), host:GetHeight() }
	-- its nav bar and filter button at the band's scale (L.mm.crumb.scale; their own sizes otherwise), on our slots
	local s = L.mm.crumb.scale
	local nav, slot = w.NavBar, F.mmCrumbSlot
	if nav and slot then
		nav:SetScale(s)
		nav:ClearAllPoints()
		nav:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, 0)
		nav:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", 0, 0)
	end
	-- its filter button (Forever hangs it off the nav bar's end), whole at the band's end: centre on our slot's centre
	local filter, fslot = w.WorldMapTrackingOptionsButton, F.mmFilterSlot
	if filter and fslot then
		filter:SetScale(s)
		filter:ClearAllPoints()
		filter:SetPoint("CENTER", fslot, "CENTER", 0, 0)
	end
end

----------------------------------------
-- Its way back: what still is where we put it. The game makes its map large or small, moves it, and opens its quest panel, whenever it likes:
-- what it has placed or sized itself since is right as it is.
----------------------------------------
-- The size the game gives the map in the state it is in now: windowed, its own minimised size plus the quest panel's width while that is
-- open (the panel may have opened or shut while docked); maximised, what it had when docked (was); made so since: nil, the game sized it.
local function gameSize(w, was)
	local mw, mh, max = w.minimizedWidth, w.minimizedHeight, D.Maxed(w)
	if max or not (mw and mh) then
		if max == was.max then
			return was.w, was.h
		end
		return nil
	end
	local p = D.QuestPanel()
	return mw + (p and p:IsShown() and (w.questLogWidth or 0) or 0), mh
end

local function backInPlace(w, was)
	D.PutDone()
	notePlace(w, was)
	w:SetScale(was.scale) -- the game sizes its maximised map for its own scale, never ours
	D.SetPoints(w, was.points)
	local width, height = gameSize(w, was)
	if width then
		w:SetSize(width, height)
	end
end

local function filterBack(w, was)
	local b = w.WorldMapTrackingOptionsButton
	if D.OnSlot(b, F.mmFilterSlot) then
		D.SetPoints(b, was.points)
	end
end

local function navBack(w, was)
	local nav, spacer, max = w.NavBar, w.TitleCanvasSpacerFrame, D.Maxed(w)
	if D.OnSlot(nav, F.mmCrumbSlot) then
		D.SetPoints(nav, was.points)
		if max ~= was.max and spacer then -- Maximize and Minimize move only its TOPLEFT (Blizzard_WorldMap.lua)
			nav:SetPoint("TOPLEFT", spacer, "TOPLEFT", max and 8 or 64, -25)
		end
	end
end

-- Its nav bar and filter button on the map again, from our band (D.Place): for a map put off the screen, to go with it.
function D.Unhang(w)
	local had = D.at.had
	if had.nav then
		navBack(w, had.nav)
	end
	if had.filter then
		filterBack(w, had.filter)
	end
end

----------------------------------------
-- The parts
----------------------------------------
-- had(w): what the part is like, nil when this client's map hasn't it (no part then; without `had`: a step alone); take(w, was): into the
-- slot; back(w, was): as the game has it.
local PART = {}

-- The map's own frame: its way in is D.Place (its place and size) and ns.Stack (its strata, in the window's one stack).
PART.frame = {
	had = function(w)
		return { points = D.Points(w), w = w:GetWidth(), h = w:GetHeight(), max = D.Maxed(w), scale = w:GetScale(),
			strata = w:GetFrameStrata(), hit = { w:GetHitRectInsets() } }
	end,
	back = function(w, was)
		backInPlace(w, was)
		w:SetFrameStrata(was.strata)
		w:SetHitRectInsets(unpack(was.hit))
	end,
}

PART.filter = {
	had = function(w)
		local b = w.WorldMapTrackingOptionsButton
		return b and { points = D.Points(b), scale = b:GetScale(), strata = b:GetFrameStrata() }
	end,
	take = function(w)
		w.WorldMapTrackingOptionsButton:SetFrameStrata(ns.frame:GetFrameStrata()) -- HIGH by its template
	end,
	back = function(w, was)
		local b = w.WorldMapTrackingOptionsButton
		b:SetFrameStrata(was.strata or "HIGH")
		b:SetScale(was.scale or 1)
		filterBack(w, was)
	end,
}

-- Its own window: the border (title, portrait, buttons), its backdrop, the side-panel toggle and the maximised map's full-screen blackout,
-- hidden.
local function border(w)
	local b = w.BorderFrame
	return b, b and b.Bg, w.SidePanelToggle, w.BlackoutFrame
end

PART.border = {
	had = function(w)
		local b, bg, _, black = border(w)
		return { border = b and b:IsShown(), bg = bg and bg:IsShown(), black = not D.Maxed(w) or black and black:IsShown() }
	end,
	take = function(w)
		for i = 1, 4 do
			local part = select(i, border(w))
			if part then
				part:Hide()
			end
		end
	end,
	back = function(w, was)
		local b, bg, toggle, black = border(w)
		if black and was.black and D.Maxed(w) then
			black:Show()
		end
		if b and was.border then
			b:Show()
		end
		if bg and was.bg then
			bg:Show()
		end
		if toggle then
			toggle:SetShown(not D.Maxed(w))
		end
	end,
}

-- No fade while the player moves (UI/Map/MapDockSolid.lua).
PART.solid = { had = D.Fading, take = D.Solid, back = D.Unsolid }

-- The game's quest panel, if a request left it open: out of sight (UI/Map/MapDockPanel.lua; back once the map is shut: D.Unpark).
PART.panel = { take = function()
	D.Park()
end }

PART.place = { take = D.Place }

-- Clear over our path, its clicks kept (UI/Map/MapPath.lua).
PART.nav = {
	had = function(w)
		return w.NavBar and { points = D.Points(w.NavBar), scale = w.NavBar:GetScale(), max = D.Maxed(w) }
	end,
	take = function(w)
		ns.HoldNav(w.NavBar)
	end,
	back = function(w, was)
		ns.FreeNav()
		w.NavBar:SetScale(was.scale or 1)
		navBack(w, was)
	end,
}

-- Its maximise button in our title bar, its close button over ours (UI/Map/MapDockPanel.lua).
PART.arrow = {
	take = function(w)
		D.LendArrow(w)
	end,
	back = function(_, was)
		D.ReturnArrow(was)
	end,
}
PART.hold = { back = function() -- (MapHold.lua)
	ns.MapHold.LetGo()
end }
PART.shut = { take = function() -- (off as it leaves: D.Leave)
	D.HoldShut(true)
end }


-- Other add-ons' frames on it that would cover our window (UI/Map/MapGuests.lua).
PART.guests = { had = function()
	return { away = {}, lent = {}, tray = {} }
end, take = function(w, was)
	D.PutGuests(w, was, GetTime())
end, back = function(_, was)
	D.GuestsBack(was)
end }

function D.Guests()
	return D.at.had and D.at.had.guests
end

-- In these orders, as tried in the game: a frame shown, or given a parent that shows, runs the game's own scripts.
local TAKE = { "filter", "border", "solid", "panel", "place", "guests", "nav", "arrow", "shut" }
local BACK = { "hold", "arrow", "frame", "nav", "filter", "border", "guests", "solid" }

local function each(order, way, w, had)
	for _, name in ipairs(order) do
		local part = PART[name]
		if not part.had or had[name] then
			ns.Try("docked map: " .. name, part[way], w, had[name])
		end
	end
end

----------------------------------------
-- Docked, and put back
----------------------------------------
-- The shown map into the slot. had, beside what each part was like: max (it is maximised), locked (in a fight); size and canvas (as D.Place
-- left them), stale (a new scale of the window is still to be followed), unfit (its zoom levels are still to be made: D.Refresh).
function D.Dock(w)
	local had = { max = D.Maxed(w), locked = ns.Locked(w) }
	D.To("docked", { had = had })
	for name, part in pairs(PART) do
		if part.had then
			local ok, was = ns.Try("docked map: " .. name, part.had, w)
			had[name] = ok and was or nil
		end
	end
	each(TAKE, "take", w, had)
	ns.Stack(true)
end

-- The map as the game has it. It stays shown or shut as it is.
function D.Release()
	local had = D.at.had
	D.To("away")
	ns.MapMarks.Clear(true) -- our marks on the map go with it (UI/Map/MapMarks.lua)
	each(BACK, "back", D.Map(), had)
end
