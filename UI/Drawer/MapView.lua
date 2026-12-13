-- Clean Quest Log: the zone map in the chain pane's map slot (build 3, the mock P's M1 with M4's fold; app.js mapBox,
-- map.js view): the zone's own map art (C_Map's art-layer tiles and the player's explored overlays, as the world map
-- draws them), objective areas and Questie's pins, the turn-in and a picked step, close pins under a "+N" bead, pins
-- held on the edge with a pointer, zone chips, a dungeon's label, "No places known for X", the player's arrow and the
-- - / + fold to a 44-unit strip. The places come from Logic.MapPlaces (UI/Drawer/MapRules.lua); the view state is
-- S.obj (the picked place), S.mapZ (the zone chosen) and S.mapShut (folded), all owned here and in DrawerSlide.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local WHITE = "Interface\\Buttons\\WHITE8X8"
local PINS = "Interface\\AddOns\\Questie\\Icons\\"
-- Questie's own pin icons by kind (Questie.lua's ICON_TYPE_*), read from Questie's folder: the map needs Questie.
K.PIN = { slay = PINS .. "slay.blp", loot = PINS .. "loot.blp", object = PINS .. "object.blp",
	interact = PINS .. "interact.blp", ["end"] = PINS .. "complete.blp", step = PINS .. "available.blp" }
local ARROW = "Interface\\Minimap\\MinimapArrow"

local U = ns.U
local ceil, cos, sin = math.ceil, math.cos, math.sin

------------------------------------------------------------------------------------------------------------------------
-- Small parts: a framed box (chips, the note, the "+N" bead), pools
------------------------------------------------------------------------------------------------------------------------
-- A frame with a fill and a rim of `line` units (the mock's background + .556 border).
function K.BoxFrame(parent, kind, fill, fa, line, la)
	local b = CreateFrame(kind or "Frame", nil, parent)
	b.fill = b:CreateTexture(nil, "BACKGROUND")
	b.fill:SetAllPoints(b)
	b.fill:SetColorTexture(fill[1], fill[2], fill[3], fa)
	b.rim = {}
	for i, pts in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" },
		{ "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = b:CreateTexture(nil, "BORDER")
		t:SetColorTexture(C.mapLine[1], C.mapLine[2], C.mapLine[3], la)
		t:SetPoint(pts[1])
		t:SetPoint(pts[2])
		if i <= 2 then
			t:SetHeight(U(line))
		else
			t:SetWidth(U(line))
		end
		b.rim[i] = t
	end
	return b
end

-- The n-th item of a pool, made by make() when missing.
function K.Pooled(pool, n, make)
	local it = pool[n]
	if not it then
		it = make()
		pool[n] = it
	end
	return it
end

function K.HideFrom(pool, n)
	for i = n, #pool do
		pool[i]:Hide()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The places a render needs (shared with the selection panel): ns.MapContext
------------------------------------------------------------------------------------------------------------------------
local function questZone(q)
	local rec = ns.Questie.Quest(q.id)
	local z = rec and rec.zoneOrSort
	return type(z) == "number" and z > 0 and z or nil
end

-- The selected quest's map context: { sel, q, chain, pl, rows, z (the zone shown), zName, ui, step (the picked step's
-- place), stepN, none, dungeon, obj (the picked objective or "end"), tray (what the tray says for it), chips }. Also
-- lets a picked place or a chosen zone go when the quest no longer has it.
function ns.MapContext()
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	if not q then
		return nil
	end
	local Q = ns.Questie
	local chain = ns.SelectedChain()
	local turnin = Q.Turnin(q.id)
	local home = questZone(q)
	local pl = Logic.MapPlaces(q, Q.Objectives(q.id), { questZone = home, turnin = turnin, isDungeon = Q.IsDungeon })
	local ctx = { sel = S.sel, q = q, chain = chain, pl = pl, rows = Logic.PlaceRows(pl), none = Logic.NoPlaces(pl) }
	local r = chain and S.pick and chain.rows[S.pick]
	local step = r and (r.start or r["end"])
	if step and step.zoneID then
		ctx.step, ctx.stepN, ctx.stepRow = step, S.pick, r
	end
	ctx.z = Logic.MapZone(pl, S.mapZ, ctx.step and ctx.step.zoneID, home or (turnin and turnin.zoneID))
	ctx.zName = ctx.z and Q.ZoneName(ctx.z) or q.zone
	ctx.dungeon = ctx.z and Q.Dungeon(ctx.z)
	ctx.ui = ctx.z and Q.UiMap(ctx.z)
	-- A dungeon with no art of its own (this client has no maps for instances): its entrance zone's map, the door
	-- marked (artZ: the zone the art shows; its places are drawn too)
	local d = ctx.dungeon
	if d and d.zoneID and not K.HasArt(ctx.ui) then
		local door = Q.UiMap(d.zoneID)
		if K.HasArt(door) then
			ctx.ui, ctx.artZ = door, d.zoneID
			ctx.door = d.x and d.y and { x = d.x, y = d.y, name = d.name } or nil
		end
	end
	if S.obj == "end" and pl["end"] then
		ctx.obj, ctx.tray = "end", "end"
	elseif type(S.obj) == "number" and pl.objs[S.obj] then
		local o = pl.objs[S.obj]
		ctx.obj = o
		ctx.tray = Logic.ObjTray(o, o.z and Q.ZoneName(o.z))
	end
	-- the chips: the zones the quest touches, and a picked step's when it is elsewhere
	local chips = Logic.MapZones(pl)
	if ctx.step then
		local seen = false
		for _, c in ipairs(chips) do
			seen = seen or c.z == ctx.step.zoneID
		end
		if not seen then
			chips[#chips + 1] = { z = ctx.step.zoneID, what = { "step " .. S.pick } }
		end
	end
	ctx.chips = chips
	return ctx
end

-- True when zone z is still one the quest's map can show: a chip's, a place row's or the picked step's.
function ns.MapZoneKnown(ctx, z)
	if ctx.step and ctx.step.zoneID == z then
		return true
	end
	for _, c in ipairs(ctx.chips) do
		if c.z == z then
			return true
		end
	end
	for _, r in ipairs(ctx.rows) do
		if r.z == z then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------------------------------------------------
-- Building: the map, its canvas, the pin layer, the top layer (chips, labels, the fold button)
------------------------------------------------------------------------------------------------------------------------
local function pinEnter(self)
	local p = self.place
	if not p then
		return
	end
	ns.Tip(self, p.title, p.lines)
end

local function pinClick(self)
	local p = self.place
	if p and p.key ~= nil then
		ns.PickPlace(p.key)
	end
end

function K.MakePin()
	local P = L.map
	local b = CreateFrame("Button", nil, F.mapPins)
	b:SetSize(U(P.pin), U(P.pin))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b:SetScript("OnEnter", pinEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", pinClick)
	ns.LevelNew(b)
	return b
end

function K.MakeBead()
	local B = L.map.bead
	local b = K.BoxFrame(F.mapPins, "Button", C.beadFill, 1, B.rim, 1)
	b:SetHeight(U(B.h))
	b.text = ns.Text(b, B.font, C.beadText, nil, "OVERLAY", false)
	b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", pinEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(b)
	return b
end

function K.MakeChip()
	local H = L.map.chip
	local b = K.BoxFrame(F.mapTop, "Button", C.mapBox, 0.9, H.line, 0.9)
	b.key = ns.Text(b, H.font, C.trayLabel)
	b.name = ns.Text(b, H.font, C.chipText)
	b.far = ns.Text(b, H.font, C.trayLabel)
	b:SetScript("OnClick", function(self)
		ns.ChooseMapZone(self.z)
	end)
	b:SetScript("OnEnter", function(self)
		self.name:SetTextColor(1, 1, 1)
		ns.Tip(self, self.tip or "")
	end)
	b:SetScript("OnLeave", function(self)
		local c = self.on and C.gold or C.chipText
		self.name:SetTextColor(c[1], c[2], c[3])
		GameTooltip_Hide()
	end)
	ns.LevelNew(b)
	return b
end

local function buildTop()
	local P = L.map
	local top = F.mapTop
	-- the dungeon's label at the foot (.dgn): clear to 88 % black at 45 % of its height, then 88 %
	local D = P.dgn
	local dgn = CreateFrame("Frame", nil, top)
	F.mapDungeon = dgn
	dgn:SetPoint("BOTTOMLEFT", F.map, "BOTTOMLEFT", 0, 0)
	dgn:SetPoint("BOTTOMRIGHT", F.map, "BOTTOMRIGHT", 0, 0)
	dgn:SetHeight(U(D.padT + D.d1 + D.gap + D.d2 + D.gap + D.d3 + D.padB))
	local fadeIn = dgn:CreateTexture(nil, "BACKGROUND")
	fadeIn:SetTexture(WHITE)
	fadeIn:SetPoint("TOPLEFT")
	fadeIn:SetPoint("TOPRIGHT")
	fadeIn:SetHeight(dgn:GetHeight() * 0.45)
	local s = C.mapShade
	K.Gradient(fadeIn, "VERTICAL", { s[1], s[2], s[3], 0.88 }, { s[1], s[2], s[3], 0 })
	local base = dgn:CreateTexture(nil, "BACKGROUND")
	base:SetColorTexture(s[1], s[2], s[3], 0.88) -- alpha: the dungeon label's band (.dgn)
	base:SetPoint("TOPLEFT", fadeIn, "BOTTOMLEFT")
	base:SetPoint("BOTTOMRIGHT")
	dgn.d3 = ns.Text(dgn, D.d3, C.trayLabel)
	dgn.d3:SetPoint("BOTTOMLEFT", dgn, "BOTTOMLEFT", U(D.padX), U(D.padB))
	dgn.d2 = ns.Text(dgn, D.d2, C.gold)
	dgn.d2:SetPoint("BOTTOMLEFT", dgn.d3, "TOPLEFT", 0, U(D.gap))
	dgn.d1 = ns.Text(dgn, D.d1, C.chipText)
	dgn.d1:SetPoint("BOTTOMLEFT", dgn.d2, "TOPLEFT", 0, U(D.gap))
	dgn:Hide()
	-- Questie has no places for the quest (.mnone): the map dimmed, two lines in its middle
	local N = P.none
	local none = CreateFrame("Frame", nil, top)
	F.mapNone = none
	none:SetAllPoints(F.map)
	local dim = none:CreateTexture(nil, "BACKGROUND")
	dim:SetAllPoints(none)
	dim:SetColorTexture(C.mapBg[1], C.mapBg[2], C.mapBg[3], N.shade)
	none.n1 = ns.Text(none, N.n1, C.trayText)
	none.n1:SetText("Questie has no places for this quest")
	none.n1:SetPoint("BOTTOM", none, "CENTER", 0, U(N.gap / 2))
	none.n2 = ns.Text(none, N.n2, C.traySub)
	none.n2:SetPoint("TOP", none, "CENTER", 0, -U(N.gap / 2))
	none:Hide()
	-- "No places known for X" (.mnote), centred 7 above the foot
	local T = P.note
	local note = K.BoxFrame(top, "Frame", C.mapBox, 0.9, T.line, 0.9)
	F.mapNote = note
	note.text = ns.Text(note, T.font, C.trayText)
	note.text:SetPoint("TOPLEFT", note, "TOPLEFT", U(T.padX), -U(T.padT))
	note:SetHeight(U(T.padT + T.font + T.padB))
	note:SetPoint("BOTTOM", F.map, "BOTTOM", 0, U(T.b))
	note:Hide()
	-- the folded strip's label (.slab): a band fading out to the right, the zone over its line
	local S = P.slab
	local slab = CreateFrame("Frame", nil, top)
	F.mapStripLabel = slab
	slab:SetPoint("TOPLEFT", F.map, "TOPLEFT", 0, 0)
	slab:SetPoint("BOTTOMLEFT", F.map, "BOTTOMLEFT", 0, 0)
	local w = L.wing.w * S.w
	slab:SetWidth(U(w))
	local a = slab:CreateTexture(nil, "BACKGROUND")
	a:SetTexture(WHITE)
	a:SetPoint("TOPLEFT")
	a:SetPoint("BOTTOMLEFT")
	a:SetWidth(U(w * 0.68))
	slab.band = a -- re-sized with the pane (ns.Relayout)
	K.Gradient(a, "HORIZONTAL", { s[1], s[2], s[3], 0.9 }, { s[1], s[2], s[3], 0.62 })
	local b = slab:CreateTexture(nil, "BACKGROUND")
	b:SetTexture(WHITE)
	b:SetPoint("TOPLEFT", a, "TOPRIGHT")
	b:SetPoint("BOTTOMRIGHT")
	K.Gradient(b, "HORIZONTAL", { s[1], s[2], s[3], 0.62 }, { s[1], s[2], s[3], 0 })
	slab.s1 = ns.Text(slab, S.s1, C.trayText)
	slab.s1:SetPoint("TOPLEFT", slab, "TOPLEFT", U(S.padX), -U(S.padT))
	slab.s2 = ns.Text(slab, S.s2, C.traySub)
	slab.s2:SetPoint("TOPLEFT", slab.s1, "BOTTOMLEFT", 0, -U(S.gap))
	slab:Hide()
	-- the fold button: - folds the map to its strip, + unfolds it
	local fold = ns.RedSquare(top, P.fold, "GlyphMinus")
	F.mapFold = fold
	fold:SetScript("OnClick", function()
		ns.FoldMap(not ns.S.mapShut)
	end)
	fold:SetScript("OnEnter", function(self)
		ns.Tip(self, ns.S.mapShut and "Unfold the map" or "Fold the map away")
	end)
	fold:SetScript("OnLeave", GameTooltip_Hide)
	F.mapChips = {}
end

-- Builds the map in the slot (DrawerFrame.lua's ns.BuildDrawer): F.map (clipped, the dark under the art) holds the
-- canvas (the art, the areas) and the pin layer (pins and beads a level up); a lift frame beside the pins carries the
-- top layer a level above them (pointers, the player's arrow; chips, labels and the fold button a level up again),
-- so the arrow never ties with a pin. The slot is the pane's +2, so the top layer's children stay at +7, under the
-- seams (L+20; docs/STATUS.md's build 2 levels).
function ns.BuildMap()
	local slot = F.mapSlot
	local map = CreateFrame("Frame", nil, slot)
	F.map = map
	map:SetPoint("TOPLEFT", slot, "TOPLEFT", 0, 0)
	map:SetPoint("TOPRIGHT", slot, "TOPRIGHT", 0, 0)
	map:SetHeight(U(1))
	map:SetClipsChildren(true)
	map.bg = map:CreateTexture(nil, "BACKGROUND")
	map.bg:SetAllPoints(map)
	map.bg:SetColorTexture(C.mapBg[1], C.mapBg[2], C.mapBg[3], 1)
	local canvas = CreateFrame("Frame", nil, map)
	F.mapCanvas = canvas
	canvas:SetSize(U(1), U(1))
	local pins = CreateFrame("Frame", nil, map)
	F.mapPins = pins
	pins:SetAllPoints(map)
	local lift = CreateFrame("Frame", nil, pins)
	lift:SetAllPoints(map)
	local top = CreateFrame("Frame", nil, lift)
	F.mapTop = top
	top:SetAllPoints(map)
	F.mapTiles = {}
	F.mapAreas = {}
	F.mapPinList = {}
	F.mapBeads = {}
	F.mapPointers = {}
	F.mapMe = top:CreateTexture(nil, "OVERLAY")
	F.mapMe:SetTexture(ARROW)
	F.mapMe:SetSize(U(L.map.me), U(L.map.me))
	F.mapMe:Hide()
	buildTop()
	local since = 0
	map:SetScript("OnUpdate", function(_, dt)
		since = since + dt
		if since >= L.map.tick then
			since = 0
			ns.PlaceMe()
		end
	end)
end

