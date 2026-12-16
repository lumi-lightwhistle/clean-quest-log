-- Clean Quest Log: the game's quest panel (QuestMapFrame, Forever's quest log: the world map's side panel) and its quest
-- giver's portrait while the map is docked. A request to show the game's log (a tracker's click, the "!" button, M with
-- the panel's setting on) leaves the panel open on WorldMapFrame, and only the game's own secure code may shut it (QuestMapFrame_OnHide writes
-- the map's state: shut from here it would taint the map, docs/decisions.md). So the dock takes the map whatever the
-- panel's state and parks the panel out of sight: the same size, anchored off the screen; put back where the game had it
-- once the map is hidden (or it is shut by the game). The map's right gap (the panel's width while it is open) is
-- measured, not assumed, so the canvas still fills the slot. Never the panel's Show / Hide, never its scripts.
-- Closing the window in combat can't shut the map (HideUIPanel is refused then): the panel stays parked and the map
-- shuts once combat ends (D.Tick).
local _, ns = ...

local D = ns.MapDock

----------------------------------------
-- Parking: the panel and the quest giver's portrait its details page hangs off the map's right edge
-- (QuestFrame_ShowQuestPortrait: QuestModelScene, parented to the map, over our panes otherwise). What each had is kept
-- in D.parked[frame] until it goes back.
----------------------------------------
local OFF = 4000 -- units left of the screen's left edge: never on screen, never under the mouse

local function points(f)
	local t = {}
	for i = 1, f:GetNumPoints() do
		t[i] = { f:GetPoint(i) }
	end
	return t
end

-- A frame add-on code may not move now (combat, a protected frame).
function D.Locked(f)
	return f and ns.InCombat() and f.IsProtected and f:IsProtected() and true or false
end

-- The frames parked while docked: the panel, and the portrait while the map holds it.
local function parkable()
	local p, w, m = D.QuestPanel(), D.Map(), rawget(_G, "QuestModelScene")
	return p, m and w and m.GetParent and m:GetParent() == w and m or nil
end

-- Parked: anchored at our spot off the screen (the game hands the offset back as a float, -4000.0002: never ==).
local function isParked(f)
	local _, rel, _, x = f:GetPoint(1)
	return rel == UIParent and type(x) == "number" and math.abs(x + OFF) < 1
end

function D.Parked() -- test hook
	return D.parked ~= nil and D.parked[D.QuestPanel()] ~= nil
end

-- The panel open on the game's map, not parked: Blizzard's own quest log in view.
function D.PanelShown()
	local p = D.QuestPanel()
	return p and p:IsVisible() and not isParked(p) and true or false
end

local function park(f)
	if not (f and f:IsShown()) or isParked(f) or D.Locked(f) then
		return
	end
	local width, height = f:GetSize()
	D.parked = D.parked or {}
	D.parked[f] = points(f) -- the game's own anchors (again, if the game set them anew while parked)
	f:SetSize(width, height) -- the size it has now, so nothing inside it lays out again
	f:ClearAllPoints()
	f:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", -OFF, 0)
end

function D.Park()
	local p, portrait = parkable()
	park(p)
	park(portrait)
end

-- Back where the game had them. Only while the map is hidden or the frame is shut, so neither shows outside the dock;
-- else it waits (D.Tick).
function D.Unpark()
	local w = D.Map()
	for f, pts in pairs(D.parked or {}) do
		if not ((w and w:IsShown() and f:IsShown()) or D.Locked(f)) then
			D.parked[f] = nil
			if isParked(f) then
				f:ClearAllPoints()
				for _, pt in ipairs(pts) do
					f:SetPoint(unpack(pt))
				end
			end
		end
	end
	if D.parked and next(D.parked) == nil then
		D.parked = nil
	end
	return D.parked == nil
end

----------------------------------------
-- The map's own parts while docked
----------------------------------------
-- Frame units from the map's right edge to its canvas's: the scroll container's inset, plus the panel's width while
-- the game has the panel open (measured; the game's 3 and questLogWidth as the fallback).
function D.RightGap(w)
	local c = w.ScrollContainer
	local right, cRight = w:GetRight(), c and c:GetRight()
	if right and cRight then
		local gap = right - cRight
		if gap >= 0 and gap < 1000 then
			return gap
		end
	end
	local p = D.QuestPanel()
	return D.IN_R + (p and p:IsShown() and (w.questLogWidth or 0) or 0)
end

-- What the game shows again of the map's own chrome while docked (SetDisplayState shows the side-panel toggle; the
-- maximised map's sync shows its blackout): hidden again. Docked only.
function D.HideChrome(w)
	for _, part in ipairs({ w.SidePanelToggle, w.BlackoutFrame }) do
		if part and part:IsShown() then
			part:Hide()
		end
	end
end

-- The docked map as the game left it after a request of its own: the panel parked, the chrome hidden, the map placed.
function D.Sync()
	local w = D.Map()
	if not (D.saved and w and w:IsShown()) then
		return
	end
	D.Park()
	D.HideChrome(w)
	D.Place(w)
end
