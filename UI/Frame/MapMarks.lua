-- Clean Quest Log: Map mode's marks (MM4), ours on Blizzard's docked map: the selected quest's place, a hovered list
-- row's quest, and (an option) the other log quests' places, faint. One frame of ours on the map's canvas
-- (WorldMapFrame.ScrollContainer.Child, so the marks pan and zoom with the art), made on the first docked draw, taking
-- no mouse, a level or two over the canvas (its art layers take the canvas's + 1; Blizzard's pins sit higher). The
-- styles (db.mapShows): "blob", the game's own quest area in QuestPOIFrames of ours (Blizzard's own textures and
-- alphas, QuestBlobPinMixin's; a quest the game has no POI for on this map gets our areas instead), "areas" (a
-- MapArea ring per cluster of an objective's spawns), "glow" (a soft glow per spawn) or "pins" (nothing of ours).
-- Blizzard's POI buttons, its super-tracked blob and Questie's pins are the game's and Questie's: never touched. Of
-- WorldMapFrame only read-only getters are called (GetMapID, the canvas and its size): no zoom, no pan.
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
local SUB = { other = 0, hover = 1, pick = 2 } -- draw sublevels: the pick on top

local host -- our frame on the canvas
local blobs = {} -- the QuestPOIFrames by kind ("pick", "hover", "other"); false when the client has none
local marks = {} -- pooled textures: rings and glows
local last = {} -- what the shown marks were drawn from (id nil: nothing shown)

----------------------------------------
-- Making: our frame, the blob frames, the pooled marks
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

-- Mark n: a ring (MapArea) or a glow (the game's POI glow, added light), at the kind's alpha and sublevel.
local function mark(n, glow, kind)
	local t = marks[n]
	if not t then
		t = host:CreateTexture(nil, "ARTWORK")
		marks[n] = t
		M.marks = marks
	end
	if t.glow ~= glow then
		t.glow = glow
		if glow and ns.Atlas(t, GLOW) then
			t:SetBlendMode("ADD")
			t:SetVertexColor(C.markGlow[1], C.markGlow[2], C.markGlow[3])
		else
			ns.Media(t, "MapArea")
			t:SetBlendMode("BLEND")
			t:SetVertexColor(1, 1, 1)
		end
	end
	t:SetDrawLayer("ARTWORK", SUB[kind])
	t:SetAlpha(C.markAlpha[kind])
	t:ClearAllPoints()
	t:Show()
	return t
end

----------------------------------------
-- Drawing
----------------------------------------
-- A log quest's places (the selected quest's come with ctx).
local function placesOf(q)
	local Q = ns.Questie
	local rec = Q.Quest(q.id)
	local z = rec and rec.zoneOrSort
	return Logic.MapPlaces(q, Q.Objectives(q.id), { questZone = type(z) == "number" and z > 0 and z or nil,
		isDungeon = Q.IsDungeon })
end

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

-- One draw: d = { ui, w, h, style, n (marks used), on (the game's quests on this map), maps (zone -> uiMap memo),
-- used (blob frames drawn into) }.
local function inZone(d, z)
	local ui = d.maps[z]
	if ui == nil then
		ui = z and ns.Questie.UiMap(z) or false
		d.maps[z] = ui
	end
	return ui == d.ui
end

-- The objectives of pl still to do, with spawns on the map shown.
local function open(d, pl)
	local out = {}
	for _, o in ipairs(pl and pl.objs or {}) do
		if o.pts and not o.done and inZone(d, o.z) then
			out[#out + 1] = o
		end
	end
	return out
end

-- A quest's marks: its blob when the game has a POI for it here (the others and a hover only with places of their own in
-- this zone), else ours.
local function drawQuest(d, q, pl, kind)
	if not q or q.ready then
		return
	end
	local objs = open(d, pl)
	if kind ~= "pick" and #objs == 0 then
		return
	end
	if d.style == "blob" and d.on[q.id] then
		local b = blob(kind)
		if b then
			if not d.used[kind] then
				d.used[kind] = true
				b:SetMapID(d.ui)
				b:Show()
			end
			b:DrawBlob(q.id, true)
			return
		end
	end
	local A = L.mm.marks
	for _, o in ipairs(objs) do
		if d.style == "glow" then
			for _, p in ipairs(o.pts) do
				if d.n >= A.max then
					return
				end
				d.n = d.n + 1
				local t = mark(d.n, true, kind)
				t:SetPoint("CENTER", host, "TOPLEFT", p[1] / 100 * d.w, -p[2] / 100 * d.h)
				t:SetSize(A.glow, A.glow)
			end
		else
			for _, a in ipairs(Logic.MarkAreas(o.pts, d.w, d.h)) do
				d.n = d.n + 1
				local t = mark(d.n, false, kind)
				t:SetPoint("CENTER", host, "TOPLEFT", a.x, -a.y)
				t:SetSize(a.w, a.h)
			end
		end
	end
end

local function hideFrom(n)
	for i = n, #marks do
		marks[i]:Hide()
	end
end

-- Everything ours on the map for ctx: the others (faint), the hovered quest, then the pick on top.
local function draw(ctx, w, h, hov)
	for _, b in pairs(blobs) do
		if b then
			b:DrawNone()
			b:Hide()
		end
	end
	local style = ns.MapShows()
	local d = { ui = ctx.ui, w = w, h = h, style = style, n = 0, maps = {}, used = {} }
	if style ~= "pins" then
		d.on = style == "blob" and onMap(ctx.ui) or {}
		local Mo = ns.M
		if ns.MapOthers() == "dim" and Mo then
			for _, q in ipairs(Mo.quests) do
				if q.id ~= ctx.sel and q.id ~= hov then
					drawQuest(d, q, placesOf(q), "other")
				end
			end
		end
		local hq = hov and hov ~= ctx.sel and Mo and Mo.byId[hov]
		if hq then
			drawQuest(d, hq, placesOf(hq), "hover")
		end
		drawQuest(d, ctx.q, ctx.pl, "pick")
	end
	hideFrom(d.n + 1)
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
