-- Clean Quest Log: a tracker click's ping on Map mode's docked map (ns.OpenQuest, or Swap's list opening a page; 16 Dec
-- 2026): a pulse on each of Questie's icons for the quest (L.mm.ping.soft), or the full ping on its finishers once ready
-- (read only: QuestieMap.questIdFrames); where the game shows its own pin for it (Quest Objectives ticked), on that pin
-- alone: one set of rings whatever Blizzard's setting, never both (Fix 1, 17 Dec 2026). Icons on or near one spot ring
-- once (Fix 2); a lone one's ring bold, a crowd's soft. The rings are Blizzard's map ping's (MapPinPingTemplate rebuilt:
-- L.mm.ping; MapPingParts.lua). The game's PingQuestID / PingPin would taint the map (docs/decisions.md): never called;
-- of WorldMapFrame only getters are read. The pick's glow (MapMarks.lua): full while it plays, then eased to its rest.
-- Ticked by MapMarks' M.Sync. A place clicked on the page rings the same way, on its own icons (P.Ring; the user, 22 Dec
-- 2026: "just use the one that we already built"; its light: MapGo.lua).
local _, ns = ...
local L = ns.Layout

local P = {} -- mode ("pulse"; nil: none), sel, ui, ready, game (the game's pin), at, play (it waits), til
ns.MapPing = P

local root -- our frame on the canvas
local pool = {} -- the spots' frames: { f, rings }

----------------------------------------
-- The map's numbers (read only)
----------------------------------------
-- The docked map's canvas when it shows ui, else nil.
local function canvas(ui)
	local D = ns.MapDock
	local w = D.saved and D.Map()
	local child = w and w.ScrollContainer and w.ScrollContainer.Child
	if child and w:IsShown() and w:GetMapID() == ui then
		return child, w
	end
	return nil
end

-- A pin level the game's level manager gives a kind, else our fallback (also MapLight.lua's).
function P.Level(w, kind, fallback)
	local get = w.GetPinFrameLevelsManager
	local ok, mgr = false, nil
	if type(get) == "function" then
		ok, mgr = pcall(get, w)
	end
	if ok and type(mgr) == "table" and type(mgr.GetFrameLevelStart) == "function" then
		local ok2, lv = pcall(mgr.GetFrameLevelStart, mgr, kind)
		if ok2 and type(lv) == "number" then
			return lv
		end
	end
	return fallback
end

-- Our frames' scale on the canvas: Blizzard's ping pin's (L.mm.ping.pin / the canvas's scale x the global pin scale).
local function pinScale(child, w)
	local g = 1
	if type(w.GetGlobalPinScale) == "function" then
		local ok, v = pcall(w.GetGlobalPinScale, w)
		g = ok and type(v) == "number" and v > 0 and v or 1
	end
	local s = child:GetScale()
	return L.mm.ping.pin / (s > 0 and s or 1) * g
end

----------------------------------------
-- Where: the game's pin, else Questie's
----------------------------------------
-- Questie's shown pins for quest id on map ui, as { x, y } (0..100): its finishers (at most L.mm.ping.max), else
-- (objectives) its objective icons (at most L.mm.ping.soft.max); objectives a number: that goal's alone (the game's order,
-- Questie's ObjectiveIndex).
local function pins(id, ui, objectives)
	local out, most = {}, objectives and L.mm.ping.soft.max or L.mm.ping.max
	local function kind(d)
		local t = d.Type
		if not objectives then
			return t == "complete"
		end
		return t ~= "complete" and t ~= "available" and t ~= "manual"
			and (objectives == true or d.ObjectiveIndex == objectives)
	end
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return out
	end
	local ok, qm = ns.CallOut("Questie", loader.ImportModule, loader, "QuestieMap")
	local names = ok and type(qm) == "table" and type(qm.questIdFrames) == "table" and qm.questIdFrames[id]
	if type(names) ~= "table" then
		return out
	end
	for _, name in pairs(names) do
		local f = type(name) == "string" and rawget(_G, name)
		local d = type(f) == "table" and f.data
		if type(d) == "table" and d.Id == id and kind(d) and not f.miniMapIcon and f.UiMapID == ui
			and not f.hidden and type(f.x) == "number" and type(f.y) == "number" and f.IsVisible and f:IsVisible() then
			out[#out + 1] = { f.x, f.y, pin = true }
			if #out >= most then
				break
			end
		end
	end
	return out
end

-- The spots to ring: the game's pin where it shows one (P.game), else Questie's pins (its objectives', or its
-- finishers' once ready).
local function spots(cw, ch)
	if P.game then
		return { P.game }
	end
	return ns.Logic.MergeSpots(pins(P.sel, P.ui, not P.ready), cw, ch, L.mm.ping.merge)
end

----------------------------------------
-- Making: the root on the canvas and a spot's frames
----------------------------------------
local function build(child)
	if not root then
		root = CreateFrame("Frame", nil, child)
		root:EnableMouse(false)
		P.root = root
	elseif root:GetParent() ~= child then
		root:SetParent(child)
	end
	root:ClearAllPoints()
	root:SetAllPoints(child)
end

local function spot(i)
	local s = pool[i]
	if not s then
		s = { f = CreateFrame("Frame", nil, root) }
		s.f:EnableMouse(false)
		s.rings = P.MakeRings(s.f, L.mm.ping.ring)
		pool[i] = s
		P.pool = pool
	end
	return s
end

----------------------------------------
-- Drawing
----------------------------------------
local function hideFrom(i)
	for k = i, #pool do
		local s = pool[k]
		s.rings:Stop()
		s.f:Hide()
	end
end

-- Places the rings on child (w: the map), on the spots `list`, and plays n pulses (nil: all); soft: bold alone, soft in
-- crowds (objective icons), else all full; grey: for a mark that must not look ready.
local function draw(child, w, list, soft, n, grey)
	local A = L.mm.ping
	build(child)
	root:Show()
	local cw, ch = child:GetWidth(), child:GetHeight()
	local k = pinScale(child, w)
	local lv = P.Level(w, "PIN_FRAME_LEVEL_QUEST_PING", A.level)
	local looks = ns.Logic.PulseLooks(list, cw, ch, k, soft, A) -- each ring's size and strength
	for i, p in ipairs(list) do
		local s = spot(i)
		s.f:SetScale(k)
		s.f:SetSize(A.ring, A.ring)
		s.f:ClearAllPoints()
		s.f:SetPoint("CENTER", root, "TOPLEFT", p[1] / 100 * cw / k, -p[2] / 100 * ch / k)
		s.f:SetFrameLevel(lv)
		s.f:SetAlpha(looks[i].str)
		s.rings:SetSize(looks[i].size)
		s.rings:SetGrey(grey or false)
		s.f:Show()
		s.rings:Play(n)
	end
	hideFrom(#list + 1)
end

-- Lets the pulse go: its rings, and the pick's glow back at its rest.
local function stop()
	local was = P.mode
	P.mode, P.sel, P.ui, P.play, P.til, P.game = nil, nil, nil, false, nil, nil -- first: a glow that fails can't keep it
	if was then
		ns.Try("map ping", ns.MapMarks.Lift, 0)
	end
	if root then
		root:Hide()
	end
	hideFrom(1)
end
P.Stop = stop

----------------------------------------
-- A place clicked on the page (UI/Frame/MapGo.lua)
----------------------------------------
-- Place p (MapLight.lua's) rung `clicked` times on the canvas child of map w: a goal on its own icons of Questie's, as a
-- tracker click rings them, or (now: they didn't come) on its points; a person on them, full, grey when your quest can't
-- be handed in yet. False: no icons yet.
function P.Ring(child, w, p, now)
	local A, cw, ch = L.mm.ping, child:GetWidth(), child:GetHeight()
	local list = p.look and p.pts or ns.Logic.MergeSpots(p.gi and pins(p.id, p.ui, p.gi) or {}, cw, ch, A.merge)
	if #list == 0 then
		if not now then
			return false
		end
		list = ns.Logic.MergeSpots(p.pts, cw, ch, A.apart)
	end
	draw(child, w, list, not p.look, A.clicked, p.look == "not")
	return true
end

----------------------------------------
-- A tracker click's pulse (the tracker ping round, 16 Dec 2026)
----------------------------------------
-- Each docked frame of a pulse: waits (L.mm.ping.wait s at most from the click) for the docked map to show the
-- pick's zone and the game's pin or Questie's pins there (drawn a little after a map change), looking every
-- L.mm.ping.every s; plays once; holds the pick's glow full, then eases it to rest.
function P.Pulse()
	local A, now = L.mm.ping, GetTime()
	if ns.S.sel ~= P.sel or ns.SwapView() == "list" or not (P.play or canvas(P.ui)) then
		stop() -- another pick, or the map left the zone or shut after the pulse: the glow at its rest at once
		return
	end
	if P.play then
		if now - P.at > A.wait then
			stop() -- the map, its zone or Questie's pins not in time (a lock in combat, a redock): no ping later
			return
		end
		local ctx, map = ns.F.mapCtx, ns.MapDock.Map() -- P.here: a map click's pulse, on the map shown (MapClick.lua)
		local ui = P.here and map and map:GetMapID() or ctx and ctx.sel == P.sel and ctx.ui or nil
		local child, w = canvas(ui)
		if child and now - (P.looked or 0) >= A.every then
			local pin = ns.MapMarks.GamePin(w, P.sel) -- read only: its place (MapCanvasPinMixin:SetPosition's fields)
			local x, y = pin and tonumber(pin.normalizedX), pin and tonumber(pin.normalizedY)
			P.game = x and y and { x * 100, y * 100, pin = true } or nil
			P.ui, P.looked = ui, now
			local list = spots(child:GetWidth(), child:GetHeight())
			if #list > 0 then
				draw(child, w, list, not P.ready and not P.game) -- the game's pin and a finisher: full
				P.play = false
				P.til = now + (A.pulses - 1) * (A.each + A.next) + A.each -- the last pulse's end
				return
			end
		end
		return
	end
	local k = (now - P.til) / A.soft.settle
	if k >= 1 then
		stop()
	elseif k > 0 then
		ns.MapMarks.Lift(0.5 + 0.5 * math.cos(k * math.pi)) -- eased out, then in
	end
end

-- A tracker click opened quest id (ns.OpenQuest), in Map mode: the pick's glow full and a pulse waiting for its map.
function ns.PulseQuest(id)
	local Mo = ns.M
	local q = Mo and Mo.byId and Mo.byId[id]
	if not (q and ns.InMapMode()) then
		return false
	end
	ns.MapLight.Drop() -- a clicked place's light gives way
	stop()
	P.mode, P.sel, P.ui, P.ready, P.here = "pulse", id, nil, q.ready or false, nil
	P.at, P.play, P.looked = GetTime(), true, nil -- its wait from the click: no pulse out of the blue
	ns.MapMarks.Lift(1)
	return true
end
