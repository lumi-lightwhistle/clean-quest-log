-- Clean Quest Log: Map mode's marks (MM4), on Blizzard's docked map: the selected quest's and a hovered list row's
-- quest areas, both the same way, by one choice (db.mapAreas, ns.MapAreas; the user, 14 Dec: the simplest to
-- understand): "questie", a soft glow on each spawn point of the quest's open objectives in the shown zone (Questie's
-- data; the game's UI-QuestPoi-OuterGlow added in a warm tint; the pick's faint, full while a tracker click's pulse
-- plays: M.Lift, UI/Frame/MapPing.lua; the user's picks, 16 Dec 2026); "bz", the game's own area (its QuestPOIFrame
-- DrawBlob, in frames of ours with Blizzard's textures and alphas, QuestBlobPinMixin's), only for a quest the game has a
-- POI for on this map (classic quests have none); "both". Never doubled: no glow of ours while Questie glows quests' icons itself
-- (ns.Questie.GlowsQuest), no area of ours for the game's super-tracked quest (it draws that one itself). One frame of
-- ours on the map's canvas (WorldMapFrame.ScrollContainer.Child, so the marks pan and zoom with the art), made on the
-- first docked draw, taking no mouse, at the game's own blob level (over the art and fog, under every pin).
-- db.mapHover "off": nothing for the hover. Blizzard's POI buttons, its super-tracked blob and Questie's pins and
-- settings are the game's and Questie's: never touched here (the one exception, other quests' Questie icons dimmed
-- while a quest is open, is UI/Frame/MapDim.lua's, synced from here). Of WorldMapFrame only read-only getters are
-- called (GetMapID, the canvas and its size).
-- Drawn only while the map is docked (ns.MapDock.saved) and shows the quest's zone (GetMapID() == ctx.ui); checked by
-- D.Render and each frame by D.Tick (UI/Frame/MapDockWatch.lua), redrawn only when something it draws from changed.
local _, ns = ...
local L = ns.Layout
local C = ns.C

local M = { hover = nil, lift = 0, picked = 0 } -- hover: the list's hovered quest (ns.MarkHover); lift: the pick's glow
-- from its rest (0) to full (1); picked: how many of the shown glows are the pick's (drawn first)
ns.MapMarks = M

local BLOB_IN, BLOB_OUT = "Interface\\WorldMap\\UI-QuestBlob-Inside", "Interface\\WorldMap\\UI-QuestBlob-Outside"
local GLOW = "UI-QuestPoi-OuterGlow"
-- Our level: the game's own quest blob's (QuestBlobPinTemplate; probed in game 14 Dec: art and exploration 2002, fog
-- 2006, blob 2007, pins 2023 and up, on a canvas at 3), else L.mm.marks.level: over the art and fog, under every pin.
local BLOB_PIN = "QuestBlobPinTemplate"
local SUB = { hover = 0, pick = 1, glow = 2 } -- frame sublevels: the pick over the hover, the glow over both

local host -- our frame on the canvas
local blobs = {} -- the QuestPOIFrames by kind ("pick", "hover"); false when the client has none
local glowF -- the glows' frame, over the blobs
local glows = {} -- pooled glow textures
local last = {} -- what the shown marks were drawn from (id nil: nothing shown)

----------------------------------------
-- Making: our frame and the blob frames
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

local function blob(kind)
	local b = blobs[kind]
	if b == nil then
		local ok, f = pcall(CreateFrame, "QuestPOIFrame", nil, host)
		b = ok and type(f) == "table" and f.DrawBlob and f or false
		if b then
			b:SetAllPoints(host)
			b:EnableMouse(false)
			b:SetFillTexture(BLOB_IN)
			b:SetBorderTexture(BLOB_OUT)
			b:SetFillAlpha(C.markBlob[kind][1])
			b:SetBorderAlpha(C.markBlob[kind][2])
			b:SetBorderScalar(1.0)
			b:Hide()
		end
		blobs[kind] = b
		M.blobs = blobs
	end
	if b then
		b:SetFrameLevel(host:GetFrameLevel() + SUB[kind] + 1)
	end
	return b or nil
end

-- A kind's glow alpha: the pick's lifted toward full while a pulse plays.
local function alpha(kind)
	local A = C.markGlowAlpha
	return kind == "pick" and A.pick + (A.pulse - A.pick) * M.lift or A[kind]
end

-- Glow n: the game's POI glow, added light in the warm tint at the kind's alpha ("pick", "hover"), on our glow frame.
local function glowTex(n, kind)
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
	t:SetAlpha(alpha(kind))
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
	local get = C_QuestLog and C_QuestLog.GetQuestsOnMap
	local ok, list = false, nil
	if get then
		ok, list = pcall(get, ui)
	end
	for _, e in ipairs(ok and type(list) == "table" and list or {}) do
		if type(e) == "table" and e.questID then
			set[e.questID] = true
		end
	end
	return set
end

-- The game's own quest pin for id shown on map w (QuestPinTemplate's, what its PingQuestID pings), else false: read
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

-- A quest's area: the game's, when it has a POI for the quest on this map.
local function drawQuest(on, ui, id, kind)
	if not (id and on[id]) then
		return
	end
	local b = blob(kind)
	if b then
		b:SetMapID(ui)
		b:Show()
		b:DrawBlob(id, true)
	end
end

-- Quest id's open objectives' spawn points on map ui (w x h), one glow each after the n already drawn, at most
-- L.mm.marks.max in all; returns the glows used. Nothing without Questie (no objectives) or for a ready quest.
local function drawGlow(ui, id, w, h, n, kind)
	local Q, Mo = ns.Questie, ns.M
	local q = Mo and Mo.byId and Mo.byId[id]
	if not q or q.ready then
		return n
	end
	local A, maps = L.mm.marks, {}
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
				local t = glowTex(n, kind)
				t:SetPoint("CENTER", host, "TOPLEFT", p[1] / 100 * w, -p[2] / 100 * h)
				t:SetSize(A.glow, A.glow)
			end
		end
	end
	return n
end

-- Everything ours on the map for ctx: the pick's (sel) marks, then the hovered quest's (none when it is the pick), each
-- by db.mapAreas; st: the game's super-tracked quest.
local function draw(ctx, w, h, hov, st, sel)
	for _, b in pairs(blobs) do
		if b then
			b:DrawNone()
			b:Hide()
		end
	end
	local mode = ns.MapAreas()
	local area, glow = mode ~= "questie", mode ~= "bz"
	local on = area and onMap(ctx.ui)
	local n = 0
	local function marks(id, kind)
		if area and id ~= st then
			drawQuest(on, ctx.ui, id, kind)
		end
		if glow and id and not ns.Questie.GlowsQuest(id) then
			n = drawGlow(ctx.ui, id, w, h, n, kind)
		end
	end
	marks(sel, "pick")
	M.picked = n
	if hov and hov ~= sel then
		marks(hov, "hover")
	end
	hideGlows(n + 1)
end

----------------------------------------
-- When: D.Render, D.Tick, the settings, a hovered row, the dock's release
----------------------------------------
-- Hides ours (the map shut, released, or on another zone); drop: forget the hovered row too (the window shut).
function M.Clear(drop)
	if drop then
		ns.MapDim.Restore() -- the map released or the window shut: Questie's icons as it left them (MapDim.lua)
		ns.MapLight.Clear() -- and what is lit (MapLight.lua)
		M.hover = nil
		if ns.MapPing.mode == "pulse" then
			ns.MapPing.Stop() -- a pulse still waiting: none when the window opens again
		end
	end
	if last.id == nil then
		return
	end
	last.id = nil
	if host then
		host:Hide()
	end
end

-- Draws ours for ctx when the docked map shows its zone and something it draws from changed (force: always).
function M.Sync(ctx, force)
	local D = ns.MapDock
	local w = D.saved and D.Map()
	local sc = w and w.ScrollContainer
	local child = sc and sc.Child
	-- a tracker click's pulse, ticked while docked (UI/Frame/MapPing.lua); an error lets it go (ST1)
	if child and ns.MapPing.mode == "pulse" and not ns.Try("map ping", ns.MapPing.Pulse) then
		ns.Try("map ping", ns.MapPing.Stop)
	end
	-- what is lit, on whatever map shows (UI/Frame/MapLight.lua); an error puts it out (ST1)
	if not ns.Try("map light", ns.MapLight.Sync, child, w, child and w:GetMapID()) then
		ns.Try("map light", ns.MapLight.Clear)
	end
	local sel = ns.SwapView() ~= "list" and ctx and ctx.sel or nil -- Swap's Back: no pick marks (the user, 16 Dec 2026)
	local map = child and (sel or ctx and ctx.ui) and w:GetMapID() or nil
	ns.MapDim.Sync(child and sel or nil, map) -- other quests' Questie icons dimmed, on whatever map shows (MapDim.lua)
	local id = child and ctx and ctx.ui and map
	if not (id and id == ctx.ui) then
		M.Clear()
		return
	end
	local cw, ch = child:GetWidth(), child:GetHeight()
	local hov = ns.MapHover() == "on" and M.hover or nil
	local st = ns.SuperTracked() -- read each tick (the game draws that one's area itself): a change redraws
	if not force and last.id == id and last.sel == sel and last.model == ns.M and last.hover == hov
		and last.w == cw and last.h == ch and last.st == st then
		return
	end
	last.id, last.sel, last.model, last.hover, last.w, last.h, last.st = id, sel, ns.M, hov, cw, ch, st
	build(child)
	host:Show()
	draw(ctx, cw, ch, hov, st, sel)
end

-- The pick's glow lifted to v (0 its rest, 1 full): UI/Frame/MapPing.lua's pulse, each frame while it eases.
function M.Lift(v)
	M.lift = v
	for i = 1, last.id and M.picked or 0 do
		glows[i]:SetAlpha(alpha("pick"))
	end
end

-- A setting changed (Settings/Settings.lua's PICKS): redraw at once.
function ns.RenderMarks()
	M.Sync(ns.F.mapCtx, true)
end

-- The list's pointer entered a quest's row (its id) or left (nil): UI/List/RowInput.lua. The docked map's next tick
-- draws it (UI/Frame/MapDockWatch.lua): one draw a frame however many rows the pointer crossed (the user, 15 Dec 2026).
function ns.MarkHover(id)
	M.hover = id
end
