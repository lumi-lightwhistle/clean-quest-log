-- Clean Quest Log: Map mode's marks (MM4), on Blizzard's docked map: the game's own quest area for the selected quest
-- and a hovered list row's quest, nothing drawn of ours (the user, 14 Dec: "stay with what Blizzard does"; Questie's
-- spawns have gaps, so rings of ours could be wrong). The area is the game's QuestPOIFrame DrawBlob, in frames of ours
-- with Blizzard's own textures and alphas (QuestBlobPinMixin's), shown only for a quest the game has a POI for on this
-- map; classic quests have no shape and show none. One frame of ours on the map's canvas
-- (WorldMapFrame.ScrollContainer.Child, so the areas pan and zoom with the art), made on the first docked draw, taking
-- no mouse, at the game's own blob level (over the art and fog, under every pin). db.mapShows "blob" (the default) or
-- "pins" (nothing of ours). Blizzard's POI buttons, its super-tracked blob and Questie's pins are the game's and
-- Questie's: never touched. Of WorldMapFrame only read-only getters are called (GetMapID, the canvas and its size).
-- Drawn only while the map is docked (ns.MapDock.saved) and shows the quest's zone (GetMapID() == ctx.ui); checked by
-- D.Render and each frame by D.Tick (UI/Frame/MapDockWatch.lua), redrawn only when something it draws from changed.
local _, ns = ...
local L = ns.Layout
local C = ns.C

local M = { hover = nil } -- hover: the quest under the pointer in the list (ns.MarkHover)
ns.MapMarks = M

local BLOB_IN, BLOB_OUT = "Interface\\WorldMap\\UI-QuestBlob-Inside", "Interface\\WorldMap\\UI-QuestBlob-Outside"
-- Our level: the game's own quest blob's (QuestBlobPinTemplate; probed in game 14 Dec: art and exploration 2002, fog
-- 2006, blob 2007, pins 2023 and up, on a canvas at 3), else L.mm.marks.level: over the art and fog, under every pin.
local BLOB_PIN = "QuestBlobPinTemplate"
local SUB = { hover = 0, pick = 1 } -- draw sublevels: the pick on top

local host -- our frame on the canvas
local blobs = {} -- the QuestPOIFrames by kind ("pick", "hover"); false when the client has none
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

-- Everything ours on the map for ctx: the hovered quest's area, then the pick's on top.
local function draw(ctx, hov)
	for _, b in pairs(blobs) do
		if b then
			b:DrawNone()
			b:Hide()
		end
	end
	if ns.MapShows() == "pins" then
		return
	end
	local on = onMap(ctx.ui)
	if hov and hov ~= ctx.sel then
		drawQuest(on, ctx.ui, hov, "hover")
	end
	drawQuest(on, ctx.ui, ctx.sel, "pick")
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
	draw(ctx, hov)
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
