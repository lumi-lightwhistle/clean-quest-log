-- Clean Quest Log: a click on a quest's icon on the docked map opens that quest's page (the user, 21 Dec 2026:
-- "if I click on a questy icon on the map, that it opens up the relevant quest that I have in my log";
-- docs/decisions/map.md "Map clicks"). Which icons: Questie's objective and turn-in icons and Blizzard's quest pins,
-- for a quest in the log (Logic.MapClickQuest, UI/Drawer/Map/MapRules.lua); not the game's quest area, nor an icon
-- for a quest not taken, nor a click with a modifier or the chat box open (those stay Questie's and the game's).
-- How, with nothing of theirs touched: the game's GLOBAL_MOUSE_DOWN / UP events (our own handler, apart from the
-- click's own code) and GetMouseFoci, the frame under the mouse read only; a click is a press and release on the same
-- icon (a drag of the map that ends on one opens nothing). The icon's own click still runs as before (Blizzard's pin
-- tracks and super-tracks the quest; Questie's turns a parent map to the icon's zone). The page opens as a tracker's
-- click does (ns.OpenQuest: the window's Swap page, the pulse); the map stays where it was clicked (K.Held, read by
-- MapDockWatch's D.Render), the pulse on the map shown (MapPing's P.here; the user's picks, 21 Dec 2026). An open page
-- of that quest: the pulse alone.
local _, ns = ...
local Logic = ns.Logic

local K = {}
ns.MapClick = K
K.DEPTH = 6 -- parents walked from the frame under the mouse to the canvas (Questie's icon sits in a HereBeDragons pin)
K.HOLD = 1 -- seconds a click's hold on the map waits for its quest's render

----------------------------------------
-- What is under the mouse (read only)
----------------------------------------
-- The docked map's canvas while it and this window show, else nil.
local function canvas()
	local D = ns.MapDock
	local w = D.saved and D.Map()
	local sc = w and w:IsShown() and w.ScrollContainer
	return sc and sc.Child and ns.frame and ns.frame:IsShown() and sc.Child or nil
end

local function onCanvas(f, child)
	for _ = 1, K.DEPTH do
		f = f:GetParent()
		if not f then
			return false
		end
		if f == child then
			return true
		end
	end
	return false
end

-- The frame on top under the mouse, as a hit for Logic.MapClickQuest ({ frame, questie | pin, id, ... }), else nil.
function K.Hit()
	local child = canvas()
	local foci = child and rawget(_G, "GetMouseFoci") and GetMouseFoci()
	local f = foci and foci[1]
	if not f or (f.IsForbidden and f:IsForbidden()) or not onCanvas(f, child) then
		return nil
	end
	local d = rawget(f, "data")
	if type(d) == "table" and d.Id ~= nil then -- Questie's icon (QuestieFrame.lua: data.Id, data.Type)
		return { frame = f, questie = true, id = d.Id, type = d.Type, manual = rawget(f, "isManualIcon"),
			mini = rawget(f, "miniMapIcon") }
	end
	local id = rawget(f, "questID")
	if id ~= nil then -- Blizzard's quest pin (QuestPinMixin: self.questID)
		return { frame = f, pin = true, id = id }
	end
	return nil
end

----------------------------------------
-- The map held: the clicked quest's first render leaves the map as it shows (D.Render)
----------------------------------------
-- Quest id's next render leaves the map as it shows (also a place left: UI/Drawer/Pane/DrawerSlide.lua); nil: no more.
function K.Hold(id)
	K.hold = id and { id = id, at = GetTime() } or nil
end

-- True once, for the held quest's render (ctx.sel); a hold past K.HOLD goes.
function K.Held(ctx)
	local h = K.hold
	if not h then
		return false
	end
	if GetTime() - h.at > K.HOLD then
		K.hold = nil
		return false
	end
	if ctx and ctx.sel == h.id then
		K.hold = nil
		return true
	end
	return false
end

----------------------------------------
-- The click
----------------------------------------
local function chatOpen()
	local get = rawget(_G, "ChatEdit_GetActiveWindow")
	return type(get) == "function" and get() ~= nil
end

local function onQuest(id)
	return C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id) and true or false
end

-- Opens quest id's page from a map click: the map kept as it shows, the pulse on it.
function K.Open(id)
	local S = ns.S
	local ok
	if S.sel == id and ns.SwapView() ~= "list" and ns.frame:IsShown() then
		ok = ns.PulseQuest(id) -- its page shows already: no redraw, the pulse alone
	else
		K.Hold(id)
		ok = ns.OpenQuest(id)
	end
	local P = ns.MapPing
	if ok and P.mode == "pulse" and P.sel == id then
		P.here = true
	end
	return ok
end

local down -- the hit the left button went down on

function K.OnMouse(event, button)
	if button ~= "LeftButton" then
		return
	end
	if event == "GLOBAL_MOUSE_DOWN" then
		down = K.Hit()
		return
	end
	local was = down
	down = nil
	if not was then
		return
	end
	local hit = K.Hit()
	if not (hit and hit.frame == was.frame) then
		return
	end
	hit.mod = IsModifierKeyDown() or chatOpen()
	local id = Logic.MapClickQuest(hit, onQuest)
	if id then
		K.Open(id)
	end
end

local function onMouse(event, button)
	if canvas() or down then
		K.OnMouse(event, button)
	end
end

ns.On("GLOBAL_MOUSE_DOWN", onMouse)
ns.On("GLOBAL_MOUSE_UP", onMouse)
