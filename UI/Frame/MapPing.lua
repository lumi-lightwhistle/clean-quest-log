-- Clean Quest Log: the turn-in on Map mode's docked map (the turn-in click round, 14 Dec 2026). The page's turn-in
-- line (ns.PickTurnin, UI/Drawer/Pane/DrawerSlide.lua) turns the map to the NPC's zone and marks the NPC there:
--   the ping   Blizzard's map ping (MapPinPingTemplate rebuilt: L.mm.ping), on every click;
--   the glow   the game's POI glow under the NPC (added, warm), held while the turn-in stays picked, once it's ready.
-- Where: Questie's finisher pins for the quest on that map (read only: QuestieMap.questIdFrames), else the NPC's place
-- with the game's turn-in POI (solid grey, unglowed, till ready: the user, 16 Dec 2026). The game's PingQuestID /
-- PingPin would taint the map (docs/decisions.md): never called; of WorldMapFrame only getters are read.
-- A tracker click (ns.OpenQuest, or Swap's list opening a page; 16 Dec 2026): a pulse on each of Questie's icons for
-- the quest (L.mm.ping.soft), or the full ping on its finishers once ready; where the game shows its own pin for it
-- (Quest Objectives ticked), on that pin alone: one set of rings whatever Blizzard's setting, never both (Fix 1, 17
-- Dec 2026). Icons on or near one spot ring once (Fix 2); a lone one's ring bold, a crowd's soft. The game's ping is
-- never called. The pick's glow (MapMarks.lua): full while it plays, then eased to its rest. Ticked by MapMarks'
-- M.Sync; a driver's OnUpdate runs while a turn-in is marked.
local _, ns = ...
local L = ns.Layout
local C = ns.C

local P = { spots = {} } -- mode ("end" turn-in | "pulse"), sel, ui, x, y, ready, at, play (waits), shown, til
ns.MapPing = P

local EXPAND = "Interface\\Minimap\\UI-Minimap-Ping-Expand"
local GLOW, DISC, MARK = "UI-QuestPoi-OuterGlow", "UI-QuestPoi-QuestNumber", "UI-QuestIcon-TurnIn-Normal"

local root, driver -- our frame on the canvas; the OnUpdate's
local pool = {} -- the spots' frames: { f, glowF, glow, glow2, ringF, rings, markF, disc, mark }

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
-- Questie's shown pins for quest id on map ui, as { x, y } (0..100): its finishers (at most L.mm.ping.max), else
-- (objectives) its objective icons (at most L.mm.ping.soft.max).
local function pins(id, ui, objectives)
	local out, most = {}, objectives and L.mm.ping.soft.max or L.mm.ping.max
	local function kind(t)
		return objectives and t ~= "complete" and t ~= "available" and t ~= "manual" or not objectives and t == "complete"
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
		if type(d) == "table" and d.Id == id and kind(d.Type) and not f.miniMapIcon and f.UiMapID == ui
			and not f.hidden and type(f.x) == "number" and type(f.y) == "number" and f.IsVisible and f:IsVisible() then
			out[#out + 1] = { f.x, f.y, pin = true }
			if #out >= most then
				break
			end
		end
	end
	return out
end

-- The spots to mark: Questie's finisher pins, else the NPC's place (our turn-in POI drawn there); a pulse: the game's
-- pin where it shows one (P.game), else Questie's pins (its objectives', or its finishers' once ready).
local function spots(cw, ch)
	if P.mode == "pulse" and P.game then
		return { P.game }
	end
	local list = P.quest and pins(P.quest, P.ui, P.mode == "pulse" and not P.ready) or {}
	local out = ns.Logic.MergeSpots(list, cw or 100, ch or 100, L.mm.ping.merge)
	if #out == 0 and P.mode == "end" and P.x and P.y then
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

-- The ping's rings (Blizzard's Expand ring; the smooth-pulse round, 17 Dec 2026): L.mm.ping.pulses textures `size`
-- wide on parent (each its own: they overlap), each one pulse: grown from near the spot, eased out, faded in, then
-- out evenly; each later one waits its turn. Also the map-icons question's cards (UI/Frame/MapAskArt.lua).
function P.MakeRings(parent, size, layer)
	local A, r = L.mm.ping, { tex = {}, anims = {} }
	for i = 1, A.pulses do
		local ring = parent:CreateTexture(nil, layer or "BACKGROUND")
		ring:SetTexture(EXPAND)
		ring:SetBlendMode("ADD")
		ring:SetPoint("CENTER", parent, "CENTER", 0, 0)
		ring:SetAlpha(0) -- seen only while its fades play
		local g, at = ring:CreateAnimationGroup(), (i - 1) * (A.each + A.next)
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(A.from, A.from)
		sc:SetScaleTo(A.to, A.to)
		sc:SetSmoothing("OUT")
		sc:SetStartDelay(at)
		sc:SetDuration(A.each)
		for _, f in ipairs({ { 0, 1, 0, A.fadeIn }, { 1, 0, A.each * A.fadeAt, A.each * (1 - A.fadeAt) } }) do
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(f[1])
			a:SetToAlpha(f[2])
			a:SetStartDelay(at + f[3])
			a:SetDuration(f[4])
		end
		r.tex[i], r.anims[i] = ring, g
	end
	function r:Play() -- from the start
		for _, g in ipairs(self.anims) do
			g:Stop()
			g:Play()
		end
	end
	function r:Stop()
		for _, g in ipairs(self.anims) do
			g:Stop()
		end
	end
	function r:IsPlaying()
		return self.anims[#self.anims]:IsPlaying() -- the last pulse ends last
	end
	function r:SetSize(w)
		for _, t in ipairs(self.tex) do
			t:SetSize(w, w)
		end
	end
	r:SetSize(size)
	return r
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
	s.rings = P.MakeRings(s.ringF, A.ring)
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
		s.rings:Stop()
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
	local list = spots(cw, ch)
	local soft = P.mode == "pulse" and not P.ready and not P.game -- Questie's objective icons: bold alone, soft in crowds
	local looks = ns.Logic.PulseLooks(list, cw, ch, k, soft, A) -- each ring's size and strength
	for i, p in ipairs(list) do
		local o = looks[i]
		local s = spot(i)
		s.f:SetScale(k)
		s.f:SetSize(A.ring, A.ring)
		s.f:ClearAllPoints()
		s.f:SetPoint("CENTER", root, "TOPLEFT", p[1] / 100 * cw / k, -p[2] / 100 * ch / k)
		s.glowF:SetFrameLevel(glowLv)
		s.ringF:SetFrameLevel(pingLv)
		s.markF:SetFrameLevel(pingLv + 1)
		s.markF:SetShown(not p.pin) -- Questie's own pin marks it
		s.glowF:SetShown(P.mode == "end" and (P.ready or p.pin)) -- not ready, or a pulse: none (the pick's is MapMarks')
		s.ringF:SetAlpha(o.str)
		s.rings:SetSize(o.size)
		s.disc:SetDesaturated(not P.ready)
		s.mark:SetDesaturated(not P.ready)
		s.f:Show()
		if P.play then
			s.rings:Play()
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
	local pulse = P.mode == "pulse"
	P.mode, P.sel, P.ui, P.play, P.til, P.game = nil, nil, nil, false, nil, nil -- first: a glow that fails can't keep it
	if pulse then
		ns.Try("map ping", ns.MapMarks.Lift, 0) -- the pick's glow at its rest
	end
	hide()
	if driver then
		driver:SetScript("OnUpdate", nil)
	end
end

-- Each frame while marked: let go when the pick went; hidden while the map shows another zone; redrawn when the
-- canvas's size or zoom changed, or every L.mm.ping.every s (Questie draws its pins a little after a map change).
function P.Tick()
	local S = ns.S
	if S.sel ~= P.sel or S.obj ~= P.obj or ns.SwapView() == "list" then -- picked away, or Swap's Back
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
local guardedTick = ns.Guard("map ping", P.Tick, stop) -- an error lets the mark go (ST1)

-- Marks turn-in t ({ name, x, y, zoneID }) of the selected quest on map ui, and pings it once the map shows ui; who a
-- chain step's page names (S.obj "from" or "to", DrawerSlide.lua) the same, at their place: Questie pins no such quest.
function ns.PingTurnin(t, ui)
	local S, Mo = ns.S, ns.M
	if not (t and ui and S.sel) then
		return false
	end
	local q = Mo and Mo.byId and Mo.byId[S.sel]
	stop() -- a tracker click's pulse gives way
	P.mode, P.sel, P.ui, P.x, P.y = "end", S.sel, ui, t.x, t.y
	P.obj, P.quest = S.obj, S.obj == "end" and S.sel or nil
	P.ready = q and q.ready and S.obj == "end" or false
	P.at, P.play, P.shown = GetTime(), true, nil
	driver = driver or CreateFrame("Frame")
	P.driver = driver
	driver:SetScript("OnUpdate", guardedTick)
	guardedTick(driver, 0) -- the first look now, guarded as the rest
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
			if #spots(child:GetWidth(), child:GetHeight()) > 0 then
				draw(child, w)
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
	stop()
	P.mode, P.sel, P.quest, P.ui, P.ready, P.here = "pulse", id, id, nil, q.ready or false, nil
	P.at, P.play, P.shown, P.looked = GetTime(), true, nil, nil -- its wait from the click: no pulse out of the blue
	ns.MapMarks.Lift(1)
	return true
end

P.Stop = stop
