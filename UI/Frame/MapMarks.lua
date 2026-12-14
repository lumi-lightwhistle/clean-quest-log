-- Clean Quest Log: Map mode's marks (MM4), on Blizzard's docked map: the game's own quest area for the selected quest
-- and a hovered list row's quest (the user, 14 Dec: "stay with what Blizzard does"; Questie's spawns have gaps, so
-- rings of ours could be wrong), and for the hovered quest only a soft glow on each spawn point of its open objectives
-- in the shown zone (Questie's data; the user, 14 Dec: "I think we do need to have the glow in there"), the game's
-- UI-QuestPoi-OuterGlow added in a warm tint, skipped where Questie already glows that quest itself
-- (ns.Questie.GlowsQuest, db.mapGlowSkip) and off with db.mapHoverGlow. The area is the game's QuestPOIFrame
-- DrawBlob, in frames of ours with Blizzard's own textures and alphas (QuestBlobPinMixin's), shown only for a quest the
-- game has a POI for on this map; classic quests have no shape and show none. One frame of ours on the map's canvas
-- (WorldMapFrame.ScrollContainer.Child, so the areas pan and zoom with the art), made on the first docked draw, taking
-- no mouse, at the game's own blob level (over the art and fog, under every pin). db.mapShows "blob" (the default) or
-- "pins" (no area for the pick); db.mapHover "on" / "off" (the hover's area and glow). Blizzard's POI buttons, its
-- super-tracked blob and Questie's pins and settings are the game's and Questie's: never touched. Of WorldMapFrame
-- only read-only getters are called (GetMapID, the canvas and its size).
-- Drawn only while the map is docked (ns.MapDock.saved) and shows the quest's zone (GetMapID() == ctx.ui); checked by
-- D.Render and each frame by D.Tick (UI/Frame/MapDockWatch.lua), redrawn only when something it draws from changed.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic

local M = { hover = nil } -- hover: the quest under the pointer in the list (ns.MarkHover)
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
	local lv = L.mm.marks.level
	for _, k in ipairs({ child:GetChildren() }) do
		if k.pinTemplate == BLOB_PIN then
			lv = k:GetFrameLevel()
			break
		end
	end
	host:SetFrameLevel(lv)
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

-- Whether the hovered quest glows: the setting on, and not a quest Questie already glows itself (when skipping those).
local function glowing(id)
	return ns.MapHoverGlow() and not (ns.MapGlowSkip() and ns.Questie.GlowsQuest(id))
end

-- The hovered quest's open objectives' spawn points on map ui (w x h), one glow each, at most L.mm.marks.max; returns
-- the glows used. Nothing without Questie (no objectives) or for a ready quest.
local function drawGlow(ui, id, w, h)
	local Q, Mo = ns.Questie, ns.M
	local q = Mo and Mo.byId and Mo.byId[id]
	if not q or q.ready then
		return 0
	end
	local rec = Q.Quest(id)
	local z = rec and rec.zoneOrSort
	local pl = Logic.MapPlaces(q, Q.Objectives(id), { questZone = type(z) == "number" and z > 0 and z or nil,
		isDungeon = Q.IsDungeon })
	local A, n, maps = L.mm.marks, 0, {}
	for _, o in ipairs(pl and pl.objs or {}) do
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

-- Everything ours on the map for ctx: the hovered quest's area and glow, the pick's area over the hover's.
local function draw(ctx, w, h, hov)
	for _, b in pairs(blobs) do
		if b then
			b:DrawNone()
			b:Hide()
		end
	end
	local n = 0
	local pick = ns.MapShows() ~= "pins"
	local hq = hov and hov ~= ctx.sel and hov or nil
	if pick or hq then
		local on = onMap(ctx.ui)
		if hq then
			drawQuest(on, ctx.ui, hq, "hover")
			if glowing(hq) then
				n = drawGlow(ctx.ui, hq, w, h)
			end
		end
		if pick then
			drawQuest(on, ctx.ui, ctx.sel, "pick")
		end
	end
	hideGlows(n + 1)
end

----------------------------------------
-- When: D.Render, D.Tick, the settings, a hovered row, the dock's release
----------------------------------------
-- Hides ours (the map shut, released, or on another zone); drop: forget the hovered row too (the window shut).
function M.Clear(drop)
	if drop then
		M.hover = nil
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
	local id = child and ctx and ctx.ui and w:GetMapID()
	if not (id and id == ctx.ui) then
		M.Clear()
		return
	end
	local cw, ch = child:GetWidth(), child:GetHeight()
	local hov = ns.MapHover() == "on" and M.hover or nil
	if not force and last.id == id and last.sel == ctx.sel and last.model == ns.M and last.hover == hov
		and last.w == cw and last.h == ch then
		return
	end
	last.id, last.sel, last.model, last.hover, last.w, last.h = id, ctx.sel, ns.M, hov, cw, ch
	build(child)
	host:Show()
	draw(ctx, cw, ch, hov)
end

-- A setting changed (Settings/Settings.lua's PICKS): redraw at once.
function ns.RenderMarks()
	M.Sync(ns.F.mapCtx, true)
end

-- The list's pointer entered a quest's row (its id) or left (nil): UI/List/ListRows.lua.
function ns.MarkHover(id)
	if M.hover == id then
		return
	end
	M.hover = id
	if ns.MapHover() == "on" then
		M.Sync(ns.F.mapCtx)
	end
end
