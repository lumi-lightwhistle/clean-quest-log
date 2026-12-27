-- Clean Quest Log: the map highlight (round 44 part 5, the user's picks, 22 Dec 2026; one look for every ping, 23 Dec 2026:
-- docs/decisions/map-light.md). A person or a goal on the page under the pointer lights up on the docked map: the rest of
-- the map darker (a soft clear round it, UI/Map/MapShade.lua), a person's icon large in its ring, a ring closing in round
-- each of a goal's places or one line round its crowd (MapRings.lua), a label in the game's own tooltip box (drawn by
-- MapLamp.lua). It waits till the pointer rests on a line, holds while it slips off, and turns from one place to the next
-- (Logic.CalmLight). A click on a line, a step of the chain picked, a quest opened: the same light, then it fades by itself
-- (MapGo.lua). A row of the list lights nothing (the user, 23 Dec 2026). A place the docked map can't show (another
-- zone's, under the open chain panel, outside a zoomed view: MapSight.lua) shows on the small map (MapSmall.lua).
-- One lit place at a time: the pointer's, else the clicked one. Your turn-in's own mark stays after its light, till the
-- quest page closes (S.panel.obj, UI/Drawer/Pane/ChainState.lua); pointed at, it lights as its name does. Of WorldMapFrame only
-- getters are read. Synced by MapMarks' M.Sync: each docked frame, drawn when something changed.
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local Li = ns.MapLight

local A = L.mm.light

----------------------------------------
-- A place: { key, who ("end", "from", "to", "goal", "open"), id (its quest), ui (its map), z, pts ({ x, y }, 0..100;
-- none: not known), look (a person's mark: MapLightParts.lua; nil: a goal), title, line (where; a goal's count before
-- it: `count`, `where`), note, kind (C.note's); a goal's place in the page's list `i`; pin: the game's own pin; owner: its
-- line on the page }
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
	return person(kind .. ":" .. S.sel .. ":" .. S.panel.pick, kind, t, kind == "from" and "giver" or "not", note, how)
end

-- Goal o (ns.QuestPlaces' objs) of quest q: its open spawn points, a dungeon's with no map of its own at its door.
local function goal(q, o)
	local g = o.goal or {}
	local n = (g.need or 0) > 0 and (g.have or 0) .. "/" .. g.need or nil
	local where = Logic.GoalWhere(o, o.z and ns.Questie.ZoneName(o.z))
	local ui, artZ, door = ns.ZoneMap(o.z)
	return { key = "goal:" .. q.id .. ":" .. o.i, who = "goal", id = q.id, ui = ui, z = o.z, i = o.i,
		pts = not artZ and o.pts or door and { { door.x, door.y } } or {}, title = o.name, count = n, where = where,
		line = join(n, where) }
end

-- The page's person `kind`, kept while the quest and the step on it are the same (asked for each frame).
local kept = {}
local function asked(kind)
	local sel, k = ns.S.sel, kept[kind]
	local q, r = ns.M and ns.M.byId[sel], ns.StepOnPage()
	if not (k and k.sel == sel and k.q == q and k.r == r) then
		local p = whom(kind)
		k = p and { sel = sel, q = q, r = r, p = p } or nil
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

-- What an opened quest, id, lights on map ui (w: the map): whom it is handed in to once it is ready, else the game's own
-- pin where it shows one (one or the other, never both: the user, 17 Dec 2026), else its open goals' places there; nil:
-- none of them.
function Li.Opened(id, ui, w)
	local q = ns.M and ns.M.byId[id]
	if not q then
		return nil
	end
	local e = q.ready and id == ns.S.sel and asked("end")
	if e and e.ui == ui and e.pts[1] then
		return e
	end
	local pin = ns.MapMarks.GamePin(w, id) -- read only: its place (MapCanvasPinMixin:SetPosition's fields)
	local x, y = pin and tonumber(pin.normalizedX), pin and tonumber(pin.normalizedY)
	local pts, z = x and y and { { x * 100, y * 100 } } or {}, nil
	pin = pts[1] ~= nil
	for _, o in ipairs(ns.QuestPlaces(q).objs) do
		if o.pts and not o.done and ns.Questie.UiMap(o.z) == ui then
			z = z or o.z
			for i = 1, pin and 0 or #o.pts do
				pts[#pts + 1] = o.pts[i]
			end
		end
	end
	if not pts[1] then
		return nil
	end
	local g = q.goals or {}
	local n = select(3, Logic.GoalRows(g, math.huge, 0))
	local count = #g > 1 and ("%d of %d done"):format(n, #g)
		or g[1] and (g[1].need or 0) > 0 and (g[1].have or 0) .. "/" .. g[1].need or nil
	return { key = "open:" .. id, who = "open", id = id, ui = ui, z = z, pts = pts, pin = pin, title = q.title,
		line = join(count, z and ns.Questie.ZoneName(z) or Li.MapName(ui)) }
end

----------------------------------------
-- What shows: the pointer's place, the clicked one
----------------------------------------
local H = {} -- the pointer's light (Logic.CalmLight), for the quest and step it is on: sel, pick
local last = {} -- what is drawn: p, bright, the chain panel's box

-- Whether p is to be drawn anew.
local function changed(p, bright, view)
	local l, r, foot = Li.ChainBox()
	local new = view or last.p ~= p or last.bright ~= bright or last.l ~= l or last.r ~= r or last.foot ~= foot
	last.bright, last.l, last.r, last.foot = bright, l, r, foot
	return new
end

-- The pointer's light let go at once (a click takes over; another quest, step or view).
function Li.Forget()
	H.p, H.want, H.off = nil, nil, nil
end

-- The place the pointer lights: what it is on on the page, or your turn-in's mark on the map. With no docked map there is
-- no frame to wait for: at once.
local function pointed(child, map)
	local S = ns.S
	local page = ns.SwapView() == "page" -- (the one sliding away still has the pointer: it lights nothing)
	if not page or H.sel ~= S.sel or H.pick ~= S.panel.pick then
		Li.Forget()
		H.sel, H.pick = S.sel, S.panel.pick
	end
	local at = page and (Li.peek and Li.peek.p or map and Li.Stays(true)) or nil
	if not child then
		H.p = at
		return at
	end
	return Logic.CalmLight(H, at, GetTime(), last.p ~= nil or Li.small ~= nil, Li.Gliding(), A)
end

-- Your turn-in's own mark: on its map from the click on (S.panel.obj) till the page closes, grey till the quest can be handed in;
-- away while a chain's step is on the page (it could pass for the step's); fainter while another place (p) is lit.
local function stay(child, w, map, view, p)
	local at = ns.S.panel.obj == "end" and not ns.S.panel.pick and child and asked("end") or nil
	at = at and at.ui == map and at.pts[1] and at or nil
	Li.Stay(child, w, at, view, at and p and p.key ~= at.key)
end

-- Draws what is asked for on the docked map (its canvas child, w, showing map; none: not docked), the small map, the button
-- back.
function Li.Sync(child, w, map)
	if ns.S.panel.home or Li.back then
		Li.SyncBack(child and map) -- MapBack.lua
	end
	if not (Li.peek or H.p or H.want or Li.go or last.p or Li.small or Li.Stays() or ns.S.panel.obj) then
		return -- nothing lit, nothing to put out: the most frames
	end
	local view = child and Li.Look(child)
	local gone, left = Li.Going(child, w, map) -- MapGo.lua
	local peek = pointed(child, map)
	local p, v, bright, G = child and peek and peek.ui == map and Li.InSight(peek, true) and peek or nil, 1, false, nil
	Li.SyncSmall(peek and not p and peek or nil, map)
	if not p and gone then
		p, v, G = gone, left, Li.go
		bright = G.bright or false
	end
	stay(child, w, map, view, p)
	if not p then
		if last.p then
			last.p, Li.lit = nil, nil
			Li.Out(not child)
		end
		return
	end
	local fresh = not last.p or last.p.key ~= p.key
	local ring = fresh or G and G.ring or false -- clicked: once more
	if changed(p, bright, view) or ring then
		last.p, Li.lit = p, p
		Li.Draw(child, w, p, bright, fresh, view, ring)
	end
	if G then
		G.ring = nil
	end
	Li.Burn(v)
end

-- The same now, not at the next frame.
function Li.Refresh()
	local w = ns.MapDock.Here()
	local child = w and w:IsShown() and w.ScrollContainer and w.ScrollContainer.Child
	if not ns.Try("map light", Li.Sync, child, w, child and w:GetMapID()) then
		ns.Try("map light", Li.Clear)
	end
end

-- The map released or the window shut: all of it at once.
function Li.Clear()
	Li.peek = nil
	Li.Forget()
	Li.EndGo()
	last.p, Li.lit = nil, nil
	Li.Out(true)
	Li.Stay(nil)
	Li.SyncSmall(nil)
	Li.SyncBack(nil)
end

----------------------------------------
-- The pointer
----------------------------------------
-- The pointer on a name or goal of the page (`owner`, its frame): Li.Place's kind and o. True when a map shows it, now or
-- in a moment (no tooltip then), or just did: the line it rests on after its click, or that a page opened under it, lights
-- nothing till it left it (Li.hush, MapGo.lua).
function Li.Peek(owner, kind, o)
	local p = Li.Place(kind, o)
	if p and Li.Hushed(owner, p) then
		return true
	end
	local ok = p and p.ui and #p.pts > 0 or false
	Li.peek = ok and { owner = owner, p = p } or nil
	if ok then
		p.owner = owner
	end
	Li.Refresh()
	return ok and Li.Shows(p)
end

-- The pointer left it, or it went.
function Li.Unpeek(owner)
	if Li.hush and Li.hush.owner == owner and not (owner:IsMouseOver() or ns.PadOn(owner)) then
		Li.hush = nil
	end
	if Li.peek and Li.peek.owner == owner then
		Li.peek = nil
		Li.Refresh()
	end
end
