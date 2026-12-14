-- Clean Quest Log: Map mode's docked map (UI/Frame/MapDock.lua), its life: a pick's map (the quest's zone, whole),
-- opening through the game, the watch while docked (the game's panel layout moving or resizing it, the game shutting
-- or maximising it, a tracker opening its quest panel), and the render's entry. The why of each step: MapDock.lua's
-- header.
local _, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- Focus: the quest's map
----------------------------------------
-- The map a pick asks for (ctx: ns.MapContext's; nil or no map: the player's, nil).
function D.ViewFor(ctx)
	return { ui = ctx and ctx.ui or nil }
end

-- Turns the docked map to the view's map (the user's own zoom and drag stay while it is the same map).
function D.Focus(view)
	local w = D.Map()
	if D.saved and w and view.ui and w:GetMapID() ~= view.ui then
		D.SecureMap(view.ui)
	end
end

----------------------------------------
-- Opening and the watch (a driver frame's OnUpdate while opening or docked)
----------------------------------------
local driver

local function watching(on)
	if not driver then
		driver = CreateFrame("Frame")
		D.driver = driver
	end
	driver:SetScript("OnUpdate", on and D.Tick or nil)
end

-- The map can dock: windowed or maximised, its quest panel shut (the game's own state; never changed from here).
local function settled()
	local panel = D.QuestPanel()
	return not (panel and panel:IsShown())
end

-- The shown map into the slot, the game making its zoom levels for the slot's size, at the view's map. A map with its
-- quest panel open stays where it is with a note; it docks when the panel shuts (D.Tick).
local function take(w, view)
	if not settled() then
		D.note = "away"
		watching(true)
		ns.RenderDrawer()
		return
	end
	D.Dock(w)
	D.note = nil
	watching(true)
	D.Refresh(view and view.ui or w:GetMapID())
end

-- Opens (or takes, when it shows already) the game's map for Map mode, at view.ui.
function D.Open(view)
	local w = D.Map()
	if not w or D.saved then
		return
	end
	D.closed, D.note = nil, nil
	if w:IsShown() then
		take(w, view)
		return
	end
	if D.opening then
		D.opening.view = view
		return
	end
	D.HoldCVars()
	D.opening = { at = GetTime(), view = view }
	watching(true)
	D.SecureMap(view and view.ui)
end

-- Our window closed or left Map mode: the map put back and (out of combat) shut, unless D.keep (maximise).
function D.Close()
	local w, keep = D.Map(), D.keep
	D.keep = nil
	if D.opening then
		D.opening.cancel = true -- the game's open is already on its way: shut it when it shows (D.Tick)
		return
	end
	local docked = D.saved ~= nil
	D.Release()
	watching(false)
	D.key, D.closed, D.note = nil, nil, nil
	if docked and not keep and w and w:IsShown() and not ns.InCombat() then
		HideUIPanel(w)
	end
end

-- A tracker asked the map's quest panel for a quest while docked: the map stays where the game put it with its panel
-- (the game's state, not changed from here), the quest opens here too, and the map docks again when the panel shuts.
local function panelTaken()
	if settled() then
		return false
	end
	D.Release(true)
	D.note = "away"
	local id = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
	if id and id > 0 and not ns.InCombat() then
		ns.OpenQuest(id)
	end
	ns.RenderDrawer()
	return true
end

function D.Tick()
	local w = D.Map()
	local o = D.opening
	if o then
		if w:IsShown() then
			D.opening = nil
			D.FreeCVars()
			if o.cancel then
				watching(false)
				if not ns.InCombat() then
					HideUIPanel(w)
				end
				return
			end
			take(w, o.view)
		elseif GetTime() - o.at > D.WAIT then
			D.opening = nil
			D.FreeCVars()
			watching(false)
			D.broken = not o.cancel -- the game didn't open its map: the slot's note from now on
			ns.RenderDrawer()
		end
		return
	end
	if D.note == "away" then -- the map with its quest panel: docks once the panel shuts; shut, a note
		if not w:IsShown() then
			D.note, D.closed = nil, true
			watching(false)
			ns.RenderDrawer()
		elseif settled() then
			take(w, D.ViewFor(F.mapCtx))
		end
		return
	end
	if not D.saved then
		watching(false)
		return
	end
	if not w:IsShown() then -- the game shut it (M, Esc with the popup up, another panel)
		D.Release()
		watching(false)
		D.closed = true
		ns.RenderDrawer()
		return
	end
	if D.Maxed(w) ~= D.saved.max then -- the game changed it (M maximises a windowed map): this window steps aside
		D.keep = true
		D.Release(true)
		watching(false)
		ns.Hide()
		return
	end
	if panelTaken() then
		return
	end
	local _, rel = w:GetPoint(1)
	local width, height = w:GetSize()
	local s = D.size
	if rel ~= F.mmMap or w:GetNumPoints() ~= 1 or not s or math.abs(width - s[1]) > 0.5 or math.abs(height - s[2]) > 0.5 then
		D.Place(w) -- the game's panel layout moved it, or the window's size changed
		if not s or math.abs(D.size[1] - s[1]) > 0.5 or math.abs(D.size[2] - s[2]) > 0.5 then
			D.Refresh() -- zoom levels for the new size
		end
	end
	ns.MapMarks.Sync(F.mapCtx) -- our marks: hidden while the user browses another map, back with the quest's
end

----------------------------------------
-- From the map's render (UI/Drawer/Chain/ChainRender.lua) and the window's life
----------------------------------------
-- Map mode's map for ctx: true when the game's map takes the slot (opening, docked, or shut by the game with a note),
-- false when it can't (no WorldMapFrame: the slot shows its note). A new quest, place or step sets its zone's map (the user's own pan and zoom stay otherwise).
function D.Render(ctx)
	if not (D.Can() and ns.frame and ns.frame:IsShown()) then
		return false
	end
	local S = ns.S
	local key = ctx and table.concat({ tostring(ctx.sel), tostring(ctx.ui), tostring(S.obj), tostring(S.pick) }, ":")
		or "-"
	local view
	if key ~= D.key then
		D.key = key
		view = D.ViewFor(ctx)
	end
	if D.saved then
		if view then
			D.Focus(view)
		end
	elseif D.opening then
		if view then
			D.opening.view = view
		end
	elseif not D.closed and not D.note then
		D.Open(view or D.ViewFor(ctx))
	end
	ns.MapMarks.Sync(ctx) -- our marks on the docked map (UI/Frame/MapMarks.lua)
	return true
end

-- The words on the slot while the game's map isn't in it (nil when it is).
function D.Note()
	if D.saved then
		return nil
	end
	if not D.Can() then
		return "The game's map can't open here."
	end
	if D.closed then
		return "The map is shut. Click to open it."
	end
	if D.note == "away" then
		return "The game's map shows its quest log. Hide the log to bring the map here."
	end
	return nil
end

-- A click on the slot's note: the map again.
function D.Reopen()
	if D.closed or D.note then
		D.closed, D.note, D.key = nil, nil, nil
		ns.RenderDrawer()
	end
end
