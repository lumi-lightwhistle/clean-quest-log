-- Clean Quest Log: the map highlight (round 44 part 5, the user's picks, 22 Dec 2026, docs/decisions/map-light.md). A person
-- or a goal on the page under the pointer lights up on the docked map: the rest of the map darker (a soft clear round
-- it, UI/Frame/MapShade.lua), a person's icon large with a ring round it, a label in the game's own tooltip box. A click on one
-- goes there: the same light, the quest's ping, then the light fades by itself (MapGo.lua). A row of the list lights its
-- quest's place the same way, where the shown map has it. A place the docked map can't show (another zone's, under the
-- open chain panel, outside a zoomed view: MapSight.lua) shows on the small map (MapSmall.lua).
-- One lit place at a time: the pointer's, else the row's, else the clicked one. Your turn-in's own mark stays after its
-- light, till the quest page closes (S.obj, UI/Drawer/Pane/DrawerSlide.lua). Our frames on the map's canvas, no mouse: the
-- darkness over the art, the fog, the areas and our glows but under every pin (icons stay as bright as they are; other
-- quests' Questie icons are MapDim.lua's), the mark and its label over all pins, in the window's units at any zoom. Of
-- WorldMapFrame only getters are read. Synced by MapMarks' M.Sync: each docked frame, drawn when something changed.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local Li = ns.MapLight
local V = Li.view -- where the canvas stands in the slot (MapSight.lua)

local A = L.mm.light

----------------------------------------
-- A place: { key, who ("end", "from", "to", "goal"; nil: a row's), id (its quest), ui (its map), z, pts ({ x, y }, 0..100;
-- none: not known), look (a person's mark: MapLightParts.lua; nil: a goal), title, line (where; a goal's count before
-- it: `count`, `where`), note, kind (C.note's); a goal's place in the page's list `i` and in the game's `gi` }
----------------------------------------
local function join(a, b)
	return a and a ~= "" and (b and a .. " \194\183 " .. b or a) or b
end

-- Person t ({ name, x, y, zone, zoneID }): at their place, a dungeon's with no map of its own at its door.
local function person(key, who, t, look, note, kind)
	local ui, artZ, door = ns.ZoneMap(t.zoneID)
	local at = artZ and door or not artZ and t.x and t.y and t or nil
	local where = join(t.zone, t.x and t.y and (t.x .. ", " .. t.y) or nil)
	return { key = key, who = who, id = ns.S.sel, ui = ui, z = t.zoneID, pts = at and { { at.x, at.y } } or {}, look = look,
		title = t.name or "?", line = where, where = where, note = note, kind = kind }
end

-- Whom the page names: "end" the turn-in of your quest, "from" / "to" who gives and takes the step on the page.
local function whom(kind)
	local S = ns.S
	local q = ns.M and ns.M.byId[S.sel]
	if kind == "end" then
		local t = q and ns.Questie.Turnin(S.sel)
		if not t then
			return nil
		end
		local note, how = ns.TurninNote(q)
		return person("end:" .. S.sel, kind, t, q.ready and "ready" or "not", note, how)
	end
	local r = ns.StepOnPage()
	local t = r and (kind == "from" and r.start or kind == "to" and r["end"])
	if not t then
		return nil
	end
	local note, how = Logic.StepNote(r.state, r.step, ns.SelectedChain().total)
	return person(kind .. ":" .. S.sel .. ":" .. S.pick, kind, t, kind == "from" and "giver" or "not", note, how)
end

-- Goal o (ns.QuestPlaces' objs) of quest q: its open spawn points, a dungeon's with no map of its own at its door; title,
-- else its own name.
local function goal(q, o, title)
	local g = o.goal or {}
	local n = (g.need or 0) > 0 and (g.have or 0) .. "/" .. g.need or nil
	local where = Logic.GoalWhere(o, o.z and ns.Questie.ZoneName(o.z))
	local ui, artZ, door = ns.ZoneMap(o.z)
	return { key = "goal:" .. q.id .. ":" .. o.i, who = "goal", id = q.id, ui = ui, z = o.z, i = o.i, gi = o.gi,
		pts = not artZ and o.pts or door and { { door.x, door.y } } or {}, title = title or o.name, count = n, where = where,
		line = join(n, where) }
end

-- The page's person `kind`, kept while the quest, the step and the model are the same (asked for each frame).
local kept = {}
local function asked(kind)
	local S, k = ns.S, kept[kind]
	if not (k and k.sel == S.sel and k.pick == S.pick and k.model == ns.M) then
		local p = whom(kind)
		k = p and { sel = S.sel, pick = S.pick, model = ns.M, p = p } or nil
		kept[kind] = k
	end
	return k and k.p
end

-- The place the page names: kind "end", "from", "to", or "goal" with its o (ns.QuestPlaces); nil when it isn't known.
function Li.Place(kind, o)
	if kind ~= "goal" then
		return asked(kind)
	end
	local q = ns.M and ns.M.byId[ns.S.sel]
	return q and o and goal(q, o) or nil
end

-- What a row of the list lights on map ui: its quest's first open goal there, titled with the quest; else its turn-in
-- there. Kept while the row, the map and the model are the same.
local row = {}
local function rowPlace(id, ui)
	if row.id == id and row.ui == ui and row.model == ns.M then
		return row.p
	end
	row.id, row.ui, row.model, row.p = id, ui, ns.M, nil
	local q = ns.M and ns.M.byId[id]
	if not q then
		return nil
	end
	for _, o in ipairs((q.ready or q.failed) and {} or ns.QuestPlaces(q).objs) do
		if o.pts and #o.pts > 0 and not o.done and ns.Questie.UiMap(o.z) == ui then
			row.p = goal(q, o, q.title)
			return row.p
		end
	end
	local t = ns.Questie.Turnin(id)
	if t and ns.ZoneMap(t.zoneID) == ui then
		row.p = person("row:" .. id, nil, t, q.ready and "ready" or "not", ns.TurninNote(q))
	end
	if not row.p and not ns.Questie.QuestieReady() then
		row.id = nil -- it still loads: asked again
	end
	return row.p
end

----------------------------------------
-- Drawing on the canvas
----------------------------------------
local dark, sheet -- the darkness: our frame on the canvas, its pieces (MapShade.lua)
local lit, mark, label -- what stands over the pins: our frame, a person's mark, the label
local stay, kept1 -- your turn-in's mark after its light: its frame and mark, the place it was put at

-- The highest pins' level (the level manager's last kind), else over any it gives.
local TOP, TOP_ELSE = "PIN_FRAME_LEVEL_AREA_POI_BANNER", 6000

local function build(child, w, fresh)
	local moved = not dark or dark:GetParent() ~= child
	if not dark then
		dark = CreateFrame("Frame", nil, child)
		lit = CreateFrame("Frame", nil, child)
		dark:EnableMouse(false)
		lit:EnableMouse(false)
		dark:Hide()
		lit:Hide()
		sheet = ns.Shade(dark, C.mapShade)
		mark = Li.MakeMark(lit, { mark = A.mark, glow = A.glow, ring = A.ring.size })
		label = Li.Box(lit)
		stay = CreateFrame("Frame", nil, child)
		stay:EnableMouse(false)
		stay:Hide()
		stay.mark = Li.MakeMark(stay, { mark = A.mark, glow = A.glow, ring = A.ring.size })
		Li.dark, Li.top, Li.mark, Li.label, Li.sheet, Li.stay = dark, lit, mark, label, sheet, stay
	elseif moved then
		dark:SetParent(child)
		lit:SetParent(child)
		stay:SetParent(child)
	end
	if not (moved or fresh) then
		return
	end
	dark:SetAllPoints(child)
	dark:SetFrameLevel(ns.MapMarks.Level(child) + 4) -- over our glows (its + 3)
	lit:SetSize(1, 1)
	lit:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
	stay:SetSize(1, 1)
	stay:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
	stay:SetFrameLevel(ns.MapPing.Level(w, TOP, TOP_ELSE) + 1)
	lit:SetFrameLevel(stay:GetFrameLevel() + 1)
	ns.SetTreeLevel(label, lit:GetFrameLevel() + 1)
end

-- The label by what is in sight: under a person's mark or a goal's points, else over them; hidden when none is.
local function placeLabel(p)
	local x0, x1, y0, y1
	for _, pt in ipairs(p.pts) do
		local on, X, Y = Li.Sees(pt)
		if on then
			x0, x1 = math.min(x0 or X, X), math.max(x1 or X, X)
			y0, y1 = math.min(y0 or Y, Y), math.max(y1 or Y, Y)
		end
	end
	label:SetShown(x0 ~= nil)
	if not x0 then
		return
	end
	local w, h = Li.FillLabel(label, p)
	local m, off = L.mmBox.map, p.look and A.label.off or A.label.area
	local l, r = Li.ChainBox()
	local box = { x0 = l and l <= 0 and r or 0, x1 = l and l > 0 and l or m.w, h = m.h }
	local x, y = Logic.LabelAt((x0 + x1) / 2, y0 - off, y1 + off, w, h, box, A.label.gap, A.label.side)
	label:SetPoint("TOPLEFT", lit, "TOPLEFT", x - V.x, V.y - y)
end

local last = {} -- what is drawn: p, how, the darkness's place and its map's size, the chain panel's box

-- Place p on the canvas (child of map w), `how`: "peek" (the pointer on its line, or a row's: a person's ring closes on them
-- once), "go" (clicked: the ping rings instead), "word" (the pointer on the turn-in's own mark: the label alone). fresh:
-- another place than the last. Returns whether the map darkens round it.
local function draw(child, w, p, how, fresh)
	build(child, w, fresh)
	local cw, ch = child:GetWidth(), child:GetHeight()
	local shade = how ~= "word" and #p.pts > 0
	if shade and (last.dark ~= p or last.cw ~= cw or last.ch ~= ch) then
		sheet:Draw(p.pts, A.wide, A.wide * ch / cw, cw / A.wide, p.look and A.person or A.goal)
		last.dark, last.cw, last.ch = p, cw, ch
	end
	lit:SetScale(1 / V.k)
	mark:Set(shade and p.look or nil, how == "peek", true)
	if p.look and #p.pts > 0 then
		mark:Place(p.pts[1][1] / 100 * V.w, p.pts[1][2] / 100 * V.h)
	end
	placeLabel(p)
	if fresh then
		Li.Show(lit, false)
		if how == "peek" and p.look then
			mark:Play()
		end
	end
	return shade
end

-- Nothing lit: the mark goes, the darkness fades (at: at once, the map going too).
local function clear(at)
	last.p = nil
	Li.lit = nil
	if not dark then
		return
	end
	mark:Stop()
	Li.Show(lit, false)
	if at then
		Li.Show(dark, false)
	else
		Li.Fade(dark, 0, A.fade)
	end
end

-- Your turn-in's own mark, on its map from the click on (S.obj) till the page closes: grey till the quest can be handed
-- in; away while a chain's step is on the page (it could pass for the step's); fainter while another place (p) is lit.
-- Returns the place when nothing is lit and the pointer is on the mark, with no icon of Questie's under it saying the same.
local function syncStay(child, w, map, view, p)
	local at = ns.S.obj == "end" and not ns.S.pick and child and asked("end") or nil
	if not (at and at.ui == map and at.pts[1]) then
		if kept1 then
			kept1 = nil
			Li.Show(stay, false)
		end
		return nil
	end
	if view or kept1 ~= at then
		build(child, w, not kept1)
		kept1 = at
		stay:SetScale(1 / V.k)
		stay.mark:Set(at.look, false, false)
		stay.mark:Place(at.pts[1][1] / 100 * V.w, at.pts[1][2] / 100 * V.h)
	end
	Li.Fade(stay, p and p.key ~= at.key and A.low or 1, A.fade)
	return not p and Li.Sees(at.pts[1]) and stay.mark.icon:IsMouseOver() and not GameTooltip:IsShown() and at or nil
end

----------------------------------------
-- What shows: the pointer's place, a row's, the clicked one
----------------------------------------
-- Whether p is to be drawn anew.
local function changed(p, how, view)
	local l, r, foot = Li.ChainBox()
	local new = view or last.p ~= p or last.how ~= how or last.l ~= l or last.r ~= r or last.foot ~= foot
	last.how, last.l, last.r, last.foot = how, l, r, foot
	return new
end

-- Draws what is asked for on the docked map (its canvas child, w, showing map; none: not docked), the small map, the button
-- back.
function Li.Sync(child, w, map)
	local page = ns.SwapView() == "page" -- (the one sliding away still has the pointer: it lights nothing)
	local peek = page and Li.peek and Li.peek.p or nil
	local id = child and not page and ns.MapHover() == "on" and ns.MapMarks.hover
	id = id and F.list:IsVisible() and id
	if ns.S.home or Li.back then
		Li.SyncBack(child and map) -- MapBack.lua
	end
	if not (peek or id or Li.go or last.p or Li.small or kept1 or ns.S.obj) then
		return -- nothing lit, nothing to put out: the most frames
	end
	local view = child and Li.Look(child)
	local gone, left = Li.Going(child, w, map) -- MapGo.lua
	local p, how, v = child and peek and peek.ui == map and Li.InSight(peek, true) and peek or nil, "peek", 1
	Li.SyncSmall(peek and not p and peek or nil, map)
	if id then
		p = rowPlace(id, map)
		p = p and Li.InSight(p, true) and p or nil
	end
	if not p and gone then
		p, how, v = gone, "go", left
	end
	local on = syncStay(child, w, map, view, p)
	if on then
		p, how = on, "word"
	elseif not p then
		if last.p then
			clear(not child)
		end
		return
	end
	local fresh = not last.p or last.p.key ~= p.key
	if changed(p, how, view) or fresh then
		last.p, Li.lit = p, p
		last.shade = draw(child, w, p, how, fresh)
	end
	Li.Fade(dark, last.shade and v or 0, A.fade)
	Li.Fade(lit, v, A.show)
end

-- The same now, not at the next frame.
function Li.Refresh()
	local D = ns.MapDock
	local w = D.saved and D.Map()
	local child = w and w:IsShown() and w.ScrollContainer and w.ScrollContainer.Child
	if not ns.Try("map light", Li.Sync, child, w, child and w:GetMapID()) then
		ns.Try("map light", Li.Clear)
	end
end

-- The map released or the window shut: all of it at once.
function Li.Clear()
	Li.peek = nil
	Li.EndGo()
	clear(true)
	if kept1 then
		kept1 = nil
		Li.Show(stay, false)
	end
	Li.SyncSmall(nil)
	Li.SyncBack(nil)
end

----------------------------------------
-- The pointer
----------------------------------------
-- The pointer on a name or goal of the page (`owner`, its frame): Li.Place's kind and o. True when a map shows it (no
-- tooltip then), or just did: the line it rests on after its click lights nothing till it left it (Li.hush, MapGo.lua).
function Li.Peek(owner, kind, o)
	local p, h = Li.Place(kind, o), Li.hush
	if p and h and h.owner == owner and h.key == p.key then
		return true
	end
	Li.peek = p and p.ui and #p.pts > 0 and { owner = owner, p = p } or nil
	Li.Refresh()
	return Li.peek ~= nil and (Li.lit ~= nil and Li.lit.key == p.key or Li.small ~= nil and Li.small.key == p.key)
end

-- The pointer left it, or it went.
function Li.Unpeek(owner)
	if Li.hush and Li.hush.owner == owner and not owner:IsMouseOver() then
		Li.hush = nil
	end
	if Li.peek and Li.peek.owner == owner then
		Li.peek = nil
		Li.Refresh()
	end
end
