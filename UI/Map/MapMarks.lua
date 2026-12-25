-- Clean Quest Log: Map mode's marks (MM4), on Blizzard's docked map: the open quest's areas, by one choice
-- (db.mapAreas, ns.MapAreas; the user, 14 Dec: the simplest to understand; a list row under the pointer marks nothing: the
-- user, 23 Dec 2026, docs/decisions/map-light.md): "questie", a soft glow on each spawn point of the quest's open objectives in the shown zone (Questie's
-- data; the game's UI-QuestPoi-OuterGlow added in a warm tint; faint: the user's pick, 16 Dec 2026); "bz", the game's own area (its QuestPOIFrame
-- DrawBlob, in frames of ours with Blizzard's textures and alphas, QuestBlobPinMixin's), only for a quest the game has a
-- POI for on this map (classic quests have none); "both". Never doubled: no glow of ours while Questie glows quests' icons itself
-- (ns.Questie.GlowsQuest), no area of ours for the game's super-tracked quest (it draws that one itself). One frame of
-- ours on the map's canvas (WorldMapFrame.ScrollContainer.Child, so the marks pan and zoom with the art), made on the
-- first docked draw, taking no mouse, at the game's own blob level (over the art and fog, under every pin).
-- Blizzard's POI buttons, its super-tracked blob and Questie's pins and
-- settings are the game's and Questie's: never touched here (the one exception, other quests' Questie icons dimmed
-- while a quest is open, is UI/Map/MapDim.lua's, synced from here). Of WorldMapFrame only read-only getters are
-- called (GetMapID, the canvas and its size).
-- Drawn only while the map is docked (ns.MapDock.saved) and shows the quest's zone (GetMapID() == ctx.ui); checked by
-- D.Render and each frame by D.Tick (UI/Map/MapDockWatch.lua), redrawn only when something it draws from changed.
local _, ns = ...
local L = ns.Layout
local C = ns.C

local M = { n = 0 } -- how many glows show
ns.MapMarks = M

local BLOB_IN, BLOB_OUT = "Interface\\WorldMap\\UI-QuestBlob-Inside", "Interface\\WorldMap\\UI-QuestBlob-Outside"
local GLOW = "UI-QuestPoi-OuterGlow"
-- Our level: the game's own quest blob's (QuestBlobPinTemplate; probed in game 14 Dec: art and exploration 2002, fog
-- 2006, blob 2007, pins 2023 and up, on a canvas at 3), else L.mm.marks.level: over the art and fog, under every pin.
local BLOB_PIN = "QuestBlobPinTemplate"
local SUB = { area = 1, glow = 2 } -- frame sublevels: the glow over the area

local host -- our frame on the canvas
local area -- the QuestPOIFrame; false when the client has none
local glowF -- the glows' frame, over the area
local glows = {} -- pooled glow textures
local last = {} -- what the shown marks were drawn from (id nil: nothing shown)

----------------------------------------
-- Making: our frame, the area's and the glows'
----------------------------------------
-- Our level on the canvas: the game's quest blob's.
function M.Level(child)
	for _, k in ipairs({ child:GetChildren() }) do
		if k.pinTemplate == BLOB_PIN then
			return k:GetFrameLevel()
		end
	end
	return L.mm.marks.level
end

-- A pin level the game's level manager gives a kind on map w, else our fallback (MapLamp.lua's).
function M.PinLevel(w, kind, fallback)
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

local function build(child)
	if not host then
		host = CreateFrame("Frame", nil, child)
		host:EnableMouse(false)
		M.host = host
	elseif host:GetParent() ~= child then
		host:SetParent(child)
	end
	host:ClearAllPoints()
	host:SetAllPoints(child)
	host:SetFrameLevel(M.Level(child))
end

local function blob()
	if area == nil then
		local ok, f = pcall(CreateFrame, "QuestPOIFrame", nil, host)
		area = ok and type(f) == "table" and f.DrawBlob and f or false
		if area then
			area:SetAllPoints(host)
			area:EnableMouse(false)
			area:SetFillTexture(BLOB_IN)
			area:SetBorderTexture(BLOB_OUT)
			area:SetFillAlpha(C.markBlob[1])
			area:SetBorderAlpha(C.markBlob[2])
			area:SetBorderScalar(1.0)
			area:Hide()
		end
		M.area = area
	end
	if area then
		area:SetFrameLevel(host:GetFrameLevel() + SUB.area + 1)
	end
	return area or nil
end

-- Glow n: the game's POI glow, added light in the warm tint, on our glow frame.
local function glowTex(n)
	if not glowF then
		glowF = CreateFrame("Frame", nil, host)
		glowF:SetAllPoints(host)
		glowF:EnableMouse(false)
	end
	glowF:SetFrameLevel(host:GetFrameLevel() + SUB.glow + 1)
	local t = glows[n]
	if not t then
		t = glowF:CreateTexture(nil, "ARTWORK")
		ns.Atlas(t, GLOW)
		t:SetBlendMode("ADD")
		t:SetVertexColor(C.markGlow[1], C.markGlow[2], C.markGlow[3])
		glows[n] = t
		M.glows = glows
	end
	t:SetAlpha(C.markGlowAlpha)
	t:ClearAllPoints()
	t:Show()
	return t
end

local function hideGlows(from)
	for i = from, #glows do
		glows[i]:Hide()
	end
end

----------------------------------------
-- Drawing
----------------------------------------
-- The quests the game has a POI for on map ui (its own buttons and blobs), as a set.
local function onMap(ui)
	local set = {}
	local ok, list = pcall(C_QuestLog.GetQuestsOnMap, ui)
	for _, e in ipairs(ok and type(list) == "table" and list or {}) do
		if type(e) == "table" and e.questID then
			set[e.questID] = true
		end
	end
	return set
end

-- The game's own quest pin for id shown on map w (QuestPinTemplate's), else false: read
-- only. Not the same as a POI above: on Forever the game draws no pin for most quests it lists (in game 16 Dec 2026).
function M.GamePin(w, id)
	local ok, each, t, k = pcall(w.EnumeratePinsByTemplate, w, "QuestPinTemplate")
	if not (ok and type(each) == "function") then
		return false
	end
	for pin in each, t, k do
		if type(pin) == "table" and pin.questID == id and pin.IsShown and pin:IsShown() then
			return pin
		end
	end
	return false
end

-- Quest id's area: the game's, when it has a POI for the quest on map ui.
local function drawArea(ui, id)
	if not onMap(ui)[id] then
		return
	end
	local b = blob()
	if b then
		b:SetMapID(ui)
		b:Show()
		b:DrawBlob(id, true)
	end
end

-- Quest id's open objectives' spawn points on map ui (w x h), one glow each, at most L.mm.marks.max; returns how
-- many. Nothing without Questie (no objectives) or for a ready quest.
local function drawGlow(ui, id, w, h)
	local Q, Mo = ns.Questie, ns.M
	local q = Mo and Mo.byId and Mo.byId[id]
	if not q or q.ready then
		return 0
	end
	local A, maps, n = L.mm.marks, {}, 0
	for _, o in ipairs(ns.QuestPlaces(q).objs) do
		local zu = o.z and maps[o.z]
		if o.z and zu == nil then
			zu = Q.UiMap(o.z) or false
			maps[o.z] = zu
		end
		if o.pts and not o.done and zu == ui then
			for _, p in ipairs(o.pts) do
				if n >= A.max then
					return n
				end
				n = n + 1
				local t = glowTex(n)
				t:SetPoint("CENTER", host, "TOPLEFT", p[1] / 100 * w, -p[2] / 100 * h)
				t:SetSize(A.glow, A.glow)
			end
		end
	end
	return n
end

-- Everything ours on map ui for the open quest (sel; nil: the list, none), by db.mapAreas; st: the game's super-tracked
-- quest.
local function draw(ui, w, h, st, sel)
	if area then
		area:DrawNone()
		area:Hide()
	end
	local mode = ns.MapAreas()
	if sel and mode ~= "questie" and sel ~= st then
		drawArea(ui, sel)
	end
	M.n = sel and mode ~= "bz" and not ns.Questie.GlowsQuest(sel) and drawGlow(ui, sel, w, h) or 0
	hideGlows(M.n + 1)
end

----------------------------------------
-- When: D.Render, D.Tick, the settings, the dock's release
----------------------------------------
-- Hides ours (the map shut, released, or on another zone); drop: what else is lit too (the window shut).
function M.Clear(drop)
	if drop then
		ns.MapDim.Restore() -- the map released or the window shut: Questie's icons as it left them (MapDim.lua)
		ns.MapLight.Clear() -- and what is lit (MapLight.lua)
	end
	if last.id == nil then
		return
	end
	last.id = nil
	if host then
		host:Hide()
	end
end

-- What is lit, on whatever map w shows (UI/Map/MapLight.lua; nil: none docked); an error puts it out (ST1). Returns w's canvas.
function M.Light(w)
	local sc = w and w.ScrollContainer
	local child = sc and sc.Child
	if not ns.Try("map light", ns.MapLight.Sync, child, w, child and w:GetMapID()) then
		ns.Try("map light", ns.MapLight.Clear)
	end
	return child
end

-- Draws ours for ctx when the docked map shows its zone and something it draws from changed (force: always).
function M.Sync(ctx, force)
	local w = ns.MapDock.Here()
	local child = M.Light(w)
	local sel = ns.SwapView() ~= "list" and ctx and ctx.sel or nil -- Swap's Back: no pick marks (the user, 16 Dec 2026)
	local map = child and (sel or ctx and ctx.ui) and w:GetMapID() or nil
	ns.MapDim.Sync(child and sel or nil, map) -- other quests' Questie icons dimmed, on whatever map shows (MapDim.lua)
	local id = child and ctx and ctx.ui and map
	if not (id and id == ctx.ui) then
		M.Clear()
		return
	end
	local cw, ch = child:GetWidth(), child:GetHeight()
	local st = ns.SuperTracked() -- read each tick (the game draws that one's area itself): a change redraws
	local q = sel and ns.M and ns.M.byId[sel]
	if not force and last.id == id and last.sel == sel and last.q == q
		and last.w == cw and last.h == ch and last.st == st then
		return
	end
	last.id, last.sel, last.q, last.w, last.h, last.st = id, sel, q, cw, ch, st
	build(child)
	host:Show()
	draw(ctx.ui, cw, ch, st, sel)
end

-- Another pick of whose areas, or of the other quests dimmed: drawn at once; a hidden window's come as it shows.
function ns.RenderMarks()
	if ns.frame and ns.frame:IsShown() then
		M.Sync(ns.F.mapCtx, true)
	end
end
