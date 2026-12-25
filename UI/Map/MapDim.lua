-- Clean Quest Log: other quests dimmed on Map mode's docked map (the user's picks, 17 Dec 2026: "Dim others, other
-- quests at 35%, while a quest is open"; docs/decisions/map-dim.md, its prototype
-- https://claude.ai/artifact/AN1Ypf8wquga9FyyTT7Bac). While a quest's page is open, every other quest's Questie icon on
-- the docked map shows at C.mapDim and the open quest's at full; Questie's town icons (vendors, trainers) stay as they
-- are. The setting "Dim other quests" (dimOthers, on by default) turns it off: every icon restored at once.
-- The one exception to "Questie is read-only" (AGENTS.md): the alpha of Questie's own world-map icon frames,
-- nothing else. Never their colours (Forever Quest Tint's tint on them fades with the frame), never Questie's settings,
-- focus or data. One more touch, the user's: the open quest's icons that Questie's focus fade dimmed (its "follow
-- super tracking" fades every quest but the game's focused one) get Questie's own FadeIn, and its FadeOut back on
-- restore while Questie still wants them faded (its own rule: QuestData.FadeIcons, not a turn-in).
-- How: a walk over the icons Questie has placed on the shown map (ns.Questie.MapIcons, its HereBeDragons layer), Lua
-- reads only. An icon's alpha is read when it is new to us or its draw changed (Questie gives every draw a new data
-- table and sets the frame's alpha only then: QuestieFrame.lua's UpdateTexture), and set then or when its target
-- changed (another open quest, Questie's focus fade); else nothing is worked out or called. A walk every WALK seconds while
-- docked, and at once when the open quest or the shown map changes (its icons placed at full). Restored on Back or the list, the window's close and the map's
-- release (MapMarks.Clear); on an error: restored, then off for the session. No Questie, another major version or its
-- pieces gone (MapIcons nil): nothing is dimmed. Alpha only: no protected call, so combat changes nothing.
local _, ns = ...
local C = ns.C
local Logic = ns.Logic

local WALK = 0.1 -- seconds between walks
local EPS = 0.002 -- alphas read back within this are the same

local MD = { on = nil, map = nil, due = 0, off = nil } -- on: the open quest dimmed for (nil: none), on map (its
-- id), due: the next walk; off: an error stopped it for the session
ns.MapDim = MD

local recs = {} -- icon -> { data (its draw), base (Questie's alpha), set (ours), lit (faded in); what `set` is for: id, lvl, faded }
MD.recs = recs

local function same(a, b)
	return type(a) == "number" and type(b) == "number" and math.abs(a - b) < EPS
end

----------------------------------------
-- One icon
----------------------------------------
-- Sets icon (data d) for open quest id, at Questie's fade level lvl. fresh: new to us or a new draw (its alpha,
-- Questie's, is read).
local function setIcon(icon, d, rec, id, lvl, fresh)
	if fresh then
		rec = { data = d, base = icon:GetAlpha() }
		recs[icon] = rec
	end
	rec.id, rec.lvl, rec.faded = id, lvl, icon.faded
	local mine = d.Id == id
	if mine and icon.faded and type(icon.FadeIn) == "function" then
		ns.CallOut("Questie", icon.FadeIn, icon) -- Questie's own: its focus fade off the open quest's icon
		rec.lit = true
	end
	local a = Logic.DimAlpha(rec.base, mine, icon.faded, lvl, C.mapDim)
	if fresh or not same(a, rec.set) then
		icon:SetAlpha(a)
		rec.set = a
	end
end

-- Every icon on the shown map set for open quest id.
local function walk(id)
	local each, t, k = ns.Questie.MapIcons()
	if not each then
		return
	end
	local lvl = ns.Questie.FadeLevel()
	for icon in each, t, k do
		local rec, d = recs[icon], type(icon) == "table" and icon.data
		local as = rec and rec.data == d
		if as and rec.id == id and rec.lvl == lvl and rec.faded == icon.faded then -- as we left it: the most of some hundreds
			d = nil
		end
		if type(d) == "table" and d.Id and not icon.miniMapIcon and not icon.isManualIcon then
			setIcon(icon, d, rec, id, lvl, not as)
		end
	end
end

----------------------------------------
-- Restoring
----------------------------------------
-- Every icon we set back as Questie left it: its alpha where ours still stands (a redraw already set its own), and its
-- focus fade where we lifted it and Questie still wants it.
local function restore()
	MD.on, MD.map = nil, nil
	for icon, rec in pairs(recs) do
		recs[icon] = nil
		local d = rec.data
		if icon.data == d then
			if same(icon:GetAlpha(), rec.set) then
				icon:SetAlpha(rec.base)
			end
			local q = d.QuestData
			if rec.lit and not icon.faded and type(q) == "table" and q.FadeIcons and d.Type ~= "complete"
				and type(icon.FadeOut) == "function" then
				ns.CallOut("Questie", icon.FadeOut, icon)
			end
		end
	end
end

function MD.Restore()
	if MD.on ~= nil or next(recs) then
		ns.Try("map dim", restore)
	end
end

----------------------------------------
-- When: MapMarks.Sync, each docked tick
----------------------------------------
local function step(id, map)
	local now = GetTime()
	if id ~= MD.on or map ~= MD.map or now >= MD.due then
		MD.on, MD.map, MD.due = id, map, now + WALK
		walk(id)
	end
end

-- id: the quest whose page is open on the docked map (nil: none, the list, or no map), on map (the shown map's id):
-- others dimmed, or restored.
function MD.Sync(id, map)
	if MD.off then
		return
	end
	if not id or not ns.Setting("dimOthers") then -- the setting off: every icon back at once
		MD.Restore()
		return
	end
	if not ns.Try("map dim", step, id, map) then
		MD.off = true
		ns.Try("map dim", restore)
	end
end
