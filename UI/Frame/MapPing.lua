-- Clean Quest Log: the turn-in on Map mode's docked map (the turn-in click round, 14 Dec 2026). The page's turn-in
-- line (ns.PickTurnin, UI/Drawer/Pane/DrawerSlide.lua) turns the map to the NPC's zone and marks the NPC there:
--   the ping   Blizzard's own map ping (its MapPinPingTemplate, rebuilt: UI-Minimap-Ping-Expand grown from half size
--              while it blinks twice: what the game's PingQuestID shows, once and a fifth slower (the user: "the ping
--              twice at max"), added and a little larger (the game's read faint on a bright zone map), on every click;
--   the glow   the game's POI glow under the NPC (UI-QuestPoi-OuterGlow, added, in the marks' warm tint), held while the
--              turn-in stays picked (S.obj "end", the same quest), so the spot stays found after the ping.
-- Where: Questie's finisher pins for the quest on that map when it draws them (read only: QuestieMap.questIdFrames,
-- each frame's data, x, y and UiMapID; one per spawn), else the NPC's place from Questie's data with the game's turn-in
-- POI drawn there (its disc and "?", greyed while the quest isn't ready: Questie draws no finisher before then). The
-- same whichever "Show quest areas with" source is on. The game's own ping (PingQuestID, a data provider's PingPin)
-- acquires pins from the calling code and would taint the map (docs/decisions.md): never called. Of WorldMapFrame only
-- getters are read (GetMapID, the canvas, its pin scale and pin levels); our frames on its canvas take no mouse.
-- A driver's OnUpdate runs only while a turn-in is marked or a ping waits for its map.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local P = { spots = {} } -- the marked turn-in: sel, ui, x, y, ready, at (asked), play (a ping waits), shown
ns.MapPing = P

local EXPAND = "Interface\\Minimap\\UI-Minimap-Ping-Expand"
local GLOW, DISC, MARK = "UI-QuestPoi-OuterGlow", "UI-QuestPoi-QuestNumber", "UI-QuestIcon-TurnIn-Normal"

local root, driver -- our frame on the canvas; the OnUpdate's
local pool = {} -- the spots' frames: { f, glow, ring, disc, mark, blinkA, grow }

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

-- A pin level the game's level manager gives a kind, else our fallback.
local function level(w, kind, fallback)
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
-- Where: Questie's finisher pins, else the NPC's place
----------------------------------------
-- Questie's shown finisher pins for quest id on map ui, as { x, y } (0..100), at most L.mm.ping.max.
local function finishers(id, ui)
	local out = {}
	local loader = rawget(_G, "QuestieLoader")
	if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then
		return out
	end
	local ok, qm = pcall(loader.ImportModule, loader, "QuestieMap")
	local names = ok and type(qm) == "table" and type(qm.questIdFrames) == "table" and qm.questIdFrames[id]
	if type(names) ~= "table" then
		return out
	end
	for _, name in pairs(names) do
		local f = type(name) == "string" and rawget(_G, name)
		local d = type(f) == "table" and f.data
		if type(d) == "table" and d.Id == id and d.Type == "complete" and not f.miniMapIcon and f.UiMapID == ui
			and not f.hidden and type(f.x) == "number" and type(f.y) == "number" and f.IsVisible and f:IsVisible() then
			out[#out + 1] = { f.x, f.y, pin = true }
			if #out >= L.mm.ping.max then
				break
			end
		end
	end
	return out
end

-- The spots to mark: Questie's finisher pins, else the NPC's place (our turn-in POI drawn there).
local function spots()
	local out = finishers(P.sel, P.ui)
	if #out == 0 and P.x and P.y then
		out[1] = { P.x, P.y }
	end
	return out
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

local function sub(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:EnableMouse(false)
	return f
end

-- The ping (Blizzard's MapPinPingTemplate): the ring blinks twice (DriverAnimation) while it grows (ScaleAnimation,
-- repeating); at the driver's end another loop, or still.
local function makePing(s)
	local A = L.mm.ping
	local ring = s.ringF:CreateTexture(nil, "BACKGROUND")
	ring:SetTexture(EXPAND)
	ring:SetBlendMode("ADD")
	ring:SetSize(A.ring, A.ring)
	ring:SetPoint("CENTER", s.ringF, "CENTER", 0, 0)
	ring:SetAlpha(0)
	s.ring = ring
	local grow = ring:CreateAnimationGroup()
	grow:SetLooping("REPEAT")
	local sc = grow:CreateAnimation("Scale")
	sc:SetScaleFrom(A.from, A.from)
	sc:SetScaleTo(A.to, A.to)
	sc:SetDuration(A.grow * A.pace)
	sc:SetOrder(1)
	local blink = ring:CreateAnimationGroup()
	for i, at in ipairs(A.blink.at) do
		local a = blink:CreateAnimation("Alpha")
		local up = i % 2 == 1
		a:SetFromAlpha(up and 0 or 1)
		a:SetToAlpha(up and 1 or 0)
		a:SetStartDelay(at * A.pace)
		a:SetDuration(A.blink.dur * A.pace)
		a:SetOrder(1)
	end
	blink:SetScript("OnFinished", function()
		s.loops = (s.loops or 1) - 1
		grow:Stop()
		if s.loops > 0 then
			grow:Play()
			blink:Play()
		else
			ring:SetAlpha(0)
		end
	end)
	s.grow, s.blink = grow, blink
end

local function spot(i)
	local s = pool[i]
	if s then
		return s
	end
	local A = L.mm.ping
	s = { f = sub(root) }
	s.glowF, s.ringF, s.markF = sub(s.f), sub(s.f), sub(s.f)
	for _, k in ipairs({ s.glowF, s.ringF, s.markF }) do
		k:SetAllPoints(s.f)
	end
	s.glow = s.glowF:CreateTexture(nil, "BACKGROUND")
	ns.Atlas(s.glow, GLOW)
	s.glow:SetBlendMode("ADD")
	s.glow:SetVertexColor(C.markGlow[1], C.markGlow[2], C.markGlow[3])
	s.glow:SetAlpha(A.glowA)
	s.glow:SetSize(A.glow, A.glow)
	s.glow:SetPoint("CENTER", s.f, "CENTER", 0, 0)
	s.glow2 = s.glowF:CreateTexture(nil, "BACKGROUND", nil, 1) -- a second, added: one alone reads faint on the map
	ns.Atlas(s.glow2, GLOW)
	s.glow2:SetBlendMode("ADD")
	s.glow2:SetVertexColor(C.markGlow[1], C.markGlow[2], C.markGlow[3])
	s.glow2:SetAlpha(A.glowA)
	s.glow2:SetAllPoints(s.glow)
	s.disc = s.markF:CreateTexture(nil, "ARTWORK")
	ns.Atlas(s.disc, DISC)
	s.disc:SetSize(A.disc, A.disc)
	s.disc:SetPoint("CENTER", s.f, "CENTER", 0, 0)
	s.mark = s.markF:CreateTexture(nil, "OVERLAY")
	ns.Atlas(s.mark, MARK)
	s.mark:SetSize(A.mark, A.mark)
	s.mark:SetPoint("CENTER", s.f, "CENTER", 0, 0)
	makePing(s)
	pool[i] = s
	P.pool = pool
	return s
end

----------------------------------------
-- Drawing
----------------------------------------
local function hideFrom(i)
	for k = i, #pool do
		local s = pool[k]
		s.blink:Stop()
		s.grow:Stop()
		s.ring:SetAlpha(0)
		s.f:Hide()
	end
end

-- Places the spots on child (w: the map) and plays the ping when one waits.
local function draw(child, w)
	local A = L.mm.ping
	build(child)
	root:Show()
	local cw, ch = child:GetWidth(), child:GetHeight()
	local k = pinScale(child, w)
	local glowLv = level(w, "PIN_FRAME_LEVEL_QUEST_BLOB", A.levels.glow - 3) + 3
	local pingLv = level(w, "PIN_FRAME_LEVEL_QUEST_PING", A.levels.ping)
	local list = spots()
	for i, p in ipairs(list) do
		local s = spot(i)
		s.f:SetScale(k)
		s.f:SetSize(A.ring, A.ring)
		s.f:ClearAllPoints()
		s.f:SetPoint("CENTER", root, "TOPLEFT", p[1] / 100 * cw / k, -p[2] / 100 * ch / k)
		s.glowF:SetFrameLevel(glowLv)
		s.ringF:SetFrameLevel(pingLv)
		s.markF:SetFrameLevel(pingLv + 1)
		s.markF:SetShown(not p.pin) -- Questie's own pin marks it
		s.disc:SetDesaturated(not P.ready)
		s.mark:SetDesaturated(not P.ready)
		s.markF:SetAlpha(P.ready and 1 or A.notReady)
		s.f:Show()
		if P.play then
			s.loops = A.loops
			s.grow:Stop()
			s.blink:Stop()
			s.grow:Play()
			s.blink:Play()
		end
	end
	hideFrom(#list + 1)
	P.play = false
	P.shown = { cw = cw, ch = ch, k = k, n = #list, pins = #list > 0 and list[1].pin or false }
	P.looked = GetTime()
end

-- Hides ours (the mark stays asked for while the map shows another zone).
local function hide()
	if root then
		root:Hide()
	end
	hideFrom(1)
	P.shown = nil
end

----------------------------------------
-- The watch: the driver's OnUpdate while a turn-in is marked
----------------------------------------
local function stop()
	P.sel, P.ui, P.play = nil, nil, false
	hide()
	if driver then
		driver:SetScript("OnUpdate", nil)
	end
end

-- Each frame while marked: let go when the pick went; hidden while the map shows another zone; redrawn when the
-- canvas's size or zoom changed, or every L.mm.ping.every s (Questie draws its pins a little after a map change).
function P.Tick()
	local S = ns.S
	if S.sel ~= P.sel or S.obj ~= "end" then
		stop()
		return
	end
	local child, w = canvas(P.ui)
	if not child then
		if P.shown then
			hide()
		end
		if P.play and GetTime() - P.at > L.mm.ping.wait then
			P.play = false -- the map never came: no ping later, out of the blue
		end
		return
	end
	local sh = P.shown
	if P.play or not sh or sh.cw ~= child:GetWidth() or sh.ch ~= child:GetHeight() or sh.k ~= pinScale(child, w)
		or GetTime() - (P.looked or 0) > L.mm.ping.every then
		draw(child, w)
	end
end

-- Marks turn-in t ({ name, x, y, zoneID }) of the selected quest on map ui, and pings it once the map shows ui.
function ns.PingTurnin(t, ui)
	local S, Mo = ns.S, ns.M
	if not (t and ui and S.sel) then
		return false
	end
	local q = Mo and Mo.byId and Mo.byId[S.sel]
	P.sel, P.ui, P.x, P.y = S.sel, ui, t.x, t.y
	P.ready = q and q.ready or false
	P.at, P.play, P.shown = GetTime(), true, nil
	if not driver then
		driver = CreateFrame("Frame")
		P.driver = driver
	end
	driver:SetScript("OnUpdate", P.Tick)
	P.Tick()
	return true
end
