-- Clean Quest Log: drawing the zone map (build 3, the mock P's map.js view and app.js mapBox): the view (the whole zone,
-- or the folded strip zoomed on where to go), the objective areas, the pins (a picked step, the turn-in, each
-- objective), "+N" beads, pointers for pins held on the edge, the zone chips, a dungeon's label, the notes, the
-- strip's label and the fold button. The frames are UI/Drawer/MapView.lua's; the art and the player's arrow
-- UI/Drawer/MapArt.lua's.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U
local cos, sin = math.cos, math.sin

------------------------------------------------------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------------------------------------------------------
-- True when zone z's places belong on the map shown: its zone, or the zone whose art stands in for a dungeon's.
-- On a dungeon drawn on its entrance zone, only that zone's places: the dungeon's own coordinates are on its own
-- map, so the door, the label and the chips stand for them.
local function shown(ctx, z)
	return z ~= nil and z == (ctx.artZ or ctx.z)
end

local function area(n)
	return K.Pooled(F.mapAreas, n, function()
		local t = F.mapCanvas:CreateTexture(nil, "BORDER")
		ns.Media(t, "MapArea")
		return t
	end)
end

-- The objective areas in zone z (on the canvas, so they move with the art).
local function drawAreas(ctx, v)
	local P = L.map
	local n = 0
	for _, o in ipairs(ctx.pl.objs) do
		if shown(ctx, o.z) and o.pts and not o.done then
			o.clusters = Logic.MapClusters(o.pts)
			for _, c in ipairs(o.clusters) do
				n = n + 1
				local t = area(n)
				local pad = P.areaPad * v.k
				local w = math.max(P.area.w, (c.x1 - c.x0) * v.k + 2 * pad)
				local h = math.max(P.area.h, (c.y1 - c.y0) * v.k + 2 * pad)
				local cx, cy = (c.x0 + c.x1) / 2 * v.k, (c.y0 + c.y1) / 2 * v.k
				t:ClearAllPoints()
				t:SetPoint("CENTER", F.mapCanvas, "TOPLEFT", U(cx), -U(cy))
				t:SetSize(U(w), U(h))
				t:SetAlpha(ctx.obj == o and 1 or 0.72) -- alpha: the mock's .area against .area.hot (.3 / .42)
				t:Show()
			end
		end
	end
	K.HideFrom(F.mapAreas, n + 1)
end

local function pointer(n)
	return K.Pooled(F.mapPointers, n, function()
		local t = F.mapTop:CreateTexture(nil, "ARTWORK")
		ns.Media(t, "MapPointer")
		t:SetSize(U(L.map.edge.size), U(L.map.edge.size))
		return t
	end)
end

-- The pins: the picked place first (so no bead hides it), then a picked step, the turn-in and each objective (at
-- its biggest area), most important first. A step's or the turn-in's pin outside the view is held on its edge.
local function pinPlaces(ctx, v, top)
	local P, pl, Q = L.map, ctx.pl, ns.Questie
	local out = {}
	local function add(p, x, y, hold)
		local a
		if hold then
			x, y, a = Logic.MapEdge(x, y, v.w, v.h, top, P.edge.top)
		end
		p.x, p.y, p.angle = x, y, a
		if p.picked then
			table.insert(out, 1, p)
		else
			out[#out + 1] = p
		end
	end
	if ctx.step and shown(ctx, ctx.step.zoneID) and ctx.step.x then
		local r = ctx.stepRow
		local x, y = Logic.MapPoint(v, ctx.step.x, ctx.step.y)
		add({ icon = K.PIN.step, grey = r.state == "future" or r.state == "done", name = ctx.step.name,
			title = ctx.stepN .. ". " .. (r.title or "?"),
			lines = { { key = "Starts", value = ctx.step.name }, { key = Q.ZoneName(ctx.z) or "", dim = true } } },
			x, y, true)
	end
	local e = pl["end"]
	if e and shown(ctx, e.z) and e.x then
		local x, y = Logic.MapPoint(v, e.x, e.y)
		add({ key = "end", icon = K.PIN["end"], grey = not e.ready, picked = ctx.obj == "end", name = e.name,
			title = e.name,
			lines = { { key = e.ready and "Ready to turn in" or "Turn in here when it's done", dim = not e.ready },
				{ key = Q.ZoneName(e.z) or "", value = ("%.1f, %.1f"):format(e.x, e.y), dim = true },
				{ key = "Click to show it in the tray", dim = true } } }, x, y, true)
	end
	-- a dungeon drawn on its entrance zone: its door (the game's own dungeon icon)
	local door = ctx.door
	if door then
		local x, y = Logic.MapPoint(v, door.x, door.y)
		add({ atlas = "Dungeon", name = door.name, title = door.name or "",
			lines = { { key = "Dungeon entrance" },
				{ key = Q.ZoneName(ctx.artZ) or "", value = ("%.1f, %.1f"):format(door.x, door.y), dim = true } } },
			x, y, true)
	end
	local objs = {}
	for _, o in ipairs(pl.objs) do
		if o.clusters and o.clusters[1] then
			if ctx.obj == o then
				table.insert(objs, 1, o)
			else
				objs[#objs + 1] = o
			end
		end
	end
	for _, o in ipairs(objs) do
		local c = o.clusters[1]
		local x, y = Logic.MapPoint(v, c.cx, c.cy)
		local verb = ({ slay = "Slay", loot = "Loot from", object = "Use" })[o.kind] or "Use"
		add({ key = o.i, icon = K.PIN[o.kind] or K.PIN.interact, hot = ctx.obj == o, picked = ctx.obj == o,
			name = o.name, title = o.name,
			lines = { { key = verb .. (o.goal and (" \194\183 " .. o.goal.have .. "/" .. o.goal.need) or "") },
				{ key = "The lit area is where they are", dim = true } } }, x, y, false)
	end
	return out
end

-- The gold pointers beside held pins that stay shown (a held pin under a bead has none).
local function drawPointers(places)
	local P = L.map
	local held = 0
	for _, p in ipairs(places) do
		if p.angle and not p.hidden then
			held = held + 1
			local t = pointer(held)
			local d = P.edge.off + P.edge.size / 2
			t:ClearAllPoints()
			t:SetPoint("CENTER", F.mapPins, "TOPLEFT", U(p.x + cos(p.angle) * d), -U(p.y + sin(p.angle) * d))
			t:SetRotation(-p.angle)
			t:Show()
		end
	end
	K.HideFrom(F.mapPointers, held + 1)
end

-- lift: the dungeon's label is shown, so the door's pin goes above it (a child of the label).
local function drawPins(ctx, v, top, lift)
	local P = L.map
	local places = pinPlaces(ctx, v, top)
	local beads = Logic.MapGroups(places)
	drawPointers(places)
	local n = 0
	for _, p in ipairs(places) do
		if not p.hidden then
			n = n + 1
			local b = K.Pooled(F.mapPinList, n, K.MakePin)
			local parent = (p.atlas and lift) and F.mapDungeon or F.mapPins
			if b:GetParent() ~= parent then
				b:SetParent(parent)
				ns.LevelNew(b)
			end
			b.place = p
			if p.atlas then
				b.icon:SetAtlas(p.atlas)
			else
				b.icon:SetTexture(p.icon)
				b.icon:SetTexCoord(0, 1, 0, 1) -- a pin that showed the door's atlas keeps its crop otherwise
			end
			b.icon:SetDesaturated(p.grey and true or false)
			local s = P.pin * (p.hot and P.hot or 1)
			b:SetSize(U(s), U(s))
			b:ClearAllPoints()
			b:SetPoint("CENTER", F.mapPins, "TOPLEFT", U(p.x), -U(p.y))
			b:Show()
		end
	end
	K.HideFrom(F.mapPinList, n + 1)
	for i, bd in ipairs(beads) do
		local b = K.Pooled(F.mapBeads, i, K.MakeBead)
		b.text:SetText("+" .. bd.n)
		b:SetWidth(U(math.max(P.bead.h, K.Width(b.text) + 2 * P.bead.pad)))
		b.place = { title = table.concat(bd.names, ", "), lines = { { key = "Also here", dim = true } } }
		b:ClearAllPoints()
		b:SetPoint("CENTER", F.mapPins, "TOPLEFT", U(bd.x), -U(bd.y))
		b:Show()
	end
	K.HideFrom(F.mapBeads, #beads + 1)
end

-- The continent a map lies on (its first Continent-type parent), or nil.
-- The zone chips along the top (.chips): shown when the quest touches more than one zone, or one on another
-- continent. Returns the room they take at the top (for pins held on the edge).
local function drawChips(ctx)
	local H = L.map.chip
	local Q = ns.Questie
	local chips = ctx.chips
	local mine = K.PlayerContinent()
	local far1 = false
	if #chips == 1 then
		local c = K.Continent(Q.UiMap(chips[1].z))
		far1 = c ~= nil and mine ~= nil and c.mapID ~= mine.mapID
	end
	if #chips < 2 and not far1 then
		K.HideFrom(F.mapChips, 1)
		return nil
	end
	local x, y = H.x, H.y
	local h = H.padT + H.font + H.padB + 2 * H.line
	local room = L.wing.w - 2 * H.x - L.map.fold.w - H.gap -- the fold button keeps the top right
	for i, c in ipairs(chips) do
		local b = K.Pooled(F.mapChips, i, K.MakeChip)
		local name = Q.ZoneName(c.z) or "?"
		local cont = K.Continent(Q.UiMap(c.z))
		local far = cont and mine and cont.mapID ~= mine.mapID and cont.name or nil
		local what = table.concat(c.what, ", ")
		b.z, b.on = c.z, c.z == ctx.z
		b.tip = name .. (far and (", " .. far) or "")
		b.key:SetText(what:sub(1, 1):upper() .. what:sub(2))
		b.name:SetText(name)
		local nc = b.on and C.gold or C.chipText
		b.name:SetTextColor(nc[1], nc[2], nc[3])
		local kw, nw = K.Width(b.key), K.Width(b.name)
		b.key:ClearAllPoints()
		b.key:SetPoint("LEFT", b, "LEFT", U(H.padX + H.line), 0)
		b.name:ClearAllPoints()
		b.name:SetPoint("LEFT", b, "LEFT", U(H.padX + H.line + kw + H.keyGap), 0)
		local w = H.padX * 2 + 2 * H.line + kw + H.keyGap + nw
		if far then
			b.far:SetText(far)
			b.far:ClearAllPoints()
			b.far:SetPoint("LEFT", b.name, "RIGHT", U(H.keyGap), 0)
			b.far:Show()
			w = w + H.keyGap + K.Width(b.far)
		else
			b.far:Hide()
		end
		if x > H.x and x + w > H.x + room then
			x, y = H.x, y + h + H.gap
		end
		ns.Place(b, F.map, x, y, w, h)
		b:Show()
		x = x + w + H.gap
	end
	K.HideFrom(F.mapChips, #chips + 1)
	return y + h
end

local function drawDungeon(ctx, on)
	local dgn = F.mapDungeon
	local d = ctx.dungeon
	if not (on and d) then
		dgn:Hide()
		return
	end
	local names = {}
	for _, o in ipairs(ctx.pl.objs) do
		if o.z == ctx.z and not o.done then
			names[#names + 1] = o.name
		end
	end
	dgn.d1:SetText(#names > 0 and (table.concat(names, ", ") .. (#names > 1 and " are inside" or " is inside")) or "")
	dgn.d2:SetText(d.name or ctx.zName or "")
	local at = d.zoneID and ns.Questie.ZoneName(d.zoneID)
	dgn.d3:SetText(at and ("Dungeon \194\183 entrance in " .. at) or "Dungeon")
	dgn:Show()
end

-- Draws the map for the map context (the pane's render, ChainRender.lua): sets the slot's height (the map's and its
-- rule's) and everything in the map.
function ns.RenderMap(ctx)
	if not F.map then
		return
	end
	local P, S = L.map, ns.S
	local w = L.wing.w
	local shut = S.mapShut and true or false
	local h = shut and P.strip or math.floor(w * P.aspect * 10 + 0.5) / 10
	K.SizeMapSlot(h + L.wing.map.rule)
	F.map:SetHeight(U(h))
	if not ctx then
		F.map:Hide()
		return
	end
	F.map:Show()
	local v
	if shut then
		local fx, fy = Logic.MapFocus(ctx.pl, ctx.z, ctx.step, S.obj)
		if ctx.door and not (ctx.step and ctx.step.zoneID == ctx.z) then -- a dungeon on its entrance zone: the door
			fx, fy = ctx.door.x, ctx.door.y
		end
		v = Logic.MapView(w, h, P.stripZoom, fx - P.stripShift / P.stripZoom, fy)
	else
		v = Logic.MapView(w, h, 1, 50, 50)
	end
	v.w, v.h = w, h
	F.mapView = v
	F.mapUi = ctx.ui
	F.mapCanvas:ClearAllPoints()
	F.mapCanvas:SetPoint("TOPLEFT", F.map, "TOPLEFT", -U(v.ox), U(v.oy))
	F.mapCanvas:SetSize(U(v.iw), U(v.ih))
	local key = tostring(ctx.ui) .. ":" .. v.iw .. ":" .. v.ih .. ":" .. tostring(ctx.sel)
	if F.mapArtKey ~= key then
		F.mapArtKey = key
		F.mapHasArt = K.DrawArt(ctx.ui, v.iw, v.ih)
	end
	local blank = ctx.none
	if blank then
		K.HideFrom(F.mapAreas, 1)
		K.HideFrom(F.mapPinList, 1)
		K.HideFrom(F.mapBeads, 1)
		K.HideFrom(F.mapPointers, 1)
		for _, o in ipairs(ctx.pl.objs) do
			o.clusters = nil
		end
	else
		drawAreas(ctx, v)
	end
	local chipsEnd = (not shut) and drawChips(ctx) or nil
	if shut then
		K.HideFrom(F.mapChips, 1)
	end
	if not blank then
		drawPins(ctx, v, chipsEnd and (chipsEnd + P.edge.m) or P.edge.top, ctx.dungeon ~= nil and not shut)
	end
	drawDungeon(ctx, not shut and not blank)
	-- Questie knows nothing: the map dimmed and, open, saying so
	F.mapNone:SetShown(blank)
	F.mapNone.n1:SetShown(not shut)
	F.mapNone.n2:SetShown(not shut)
	F.mapNone.n2:SetText("The map shows its zone, " .. (ctx.zName or ""))
	-- a picked objective with no places: "No places known for X"
	local o = type(ctx.obj) == "table" and ctx.obj
	if o and not o.pts and o.why ~= "inside" and not shut then
		local T = P.note
		F.mapNote.text:SetText("No places known for " .. o.name)
		F.mapNote:SetWidth(U(K.Width(F.mapNote.text) + 2 * T.padX))
		F.mapNote:Show()
	else
		F.mapNote:Hide()
	end
	-- the strip's label and the fold button
	local slab = F.mapStripLabel
	slab:SetShown(shut)
	if shut then
		slab.s1:SetText(ctx.zName or "")
		local stepHere = ctx.step and ctx.step.zoneID == ctx.z
		slab.s2:SetText(Logic.MapStripLine(ctx.pl, ctx.z, blank, ctx.dungeon ~= nil,
			stepHere and ctx.stepN or nil, stepHere and ctx.step.name or nil))
	end
	local fold = F.mapFold
	ns.Media(fold.glyph, shut and "GlyphPlus" or "GlyphMinus")
	fold:ClearAllPoints()
	fold:SetPoint("TOPRIGHT", F.map, "TOPRIGHT", -U(P.fold.r), -U(shut and P.fold.tStrip or P.fold.t))
	ns.PlaceMe()
end

