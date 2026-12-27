-- Clean Quest Log: keeping the model current (Data/Snapshot.lua reads the log): what is another now is taken in and told, whatever is the
-- same stays; the frame's one pass over all that changed; the events that ask for it.
local _, ns = ...
local S = ns.Snapshot
local player = S.Player

S.dirty = true -- the log may be another than ns.M: read at the next pass, shut at the next show
S.missed = false -- something else changed while the window was shut (ns.DataChanged)

function S.Shown()
	return ns.frame and ns.frame:IsShown()
end
local shown = S.Shown

----------------------------------------
-- The log read again
----------------------------------------
-- The quests of new that old hasn't, or not as they are ({ [id] = true, or "tracked": only whether it is }; nil: none), and whether any
-- part can show it: one came, went or moved, or your level is another.
local function changes(old, new)
	local ids = {}
	local all = not old or #old.quests ~= #new.quests or old.max ~= new.max or old.player.level ~= new.player.level
	for i, q in ipairs(new.quests) do
		local was = old and old.quests[i]
		if was ~= q then
			ids[q.id] = was and S.Same(was, q, "tracked") and "tracked" or true
			all = all or was.id ~= q.id or was.zone ~= q.zone
		end
	end
	return (all or next(ids)) and ids or nil, all
end

-- Your XP as pl has it taken into the model; true when it is another.
local function takeXP(pl)
	local P = ns.M.player
	if pl.xp == P.xp and pl.max == P.max and pl.atMax == P.atMax then
		return false
	end
	P.xp, P.max, P.atMax = pl.xp, pl.max, pl.atMax
	return true
end

-- The log read, and what is another now taken in and drawn if the window shows (App/Lifecycle.lua); the same log keeps ns.M. fresh:
-- levels read anew too (S.Build). The chains go when any of one's steps may be another, or its XP.
function S.Refresh(fresh)
	local old, new = ns.M, S.Build(fresh)
	local ids, all = changes(old, new)
	local moved = old and takeXP(new.player)
	S.dirty = false
	if ids then
		ns.M = new
		for id in pairs(old and old.byId or {}) do
			if not new.byId[id] then
				S.Drop(id)
			end
		end
		if all then
			ns.Questie.Reset()
		else
			all = ns.Questie.Recheck(ns.S.sel)
		end
		ns.OnModel(ids, all)
	end
	if moved then
		ns.OnChanged({ xp = {} })
	end
end

-- A change no event told of: a little of the log looked at each time, all of it in `times` times, and read again where it is another than
-- ns.M (all of it at once was the longest frame of a window at rest).
local at = 0
function S.Watch(times)
	local M = ns.M
	if not M then
		return
	end
	local all = #M.log + 1
	for i = math.floor(at * all / times), math.floor((at + 1) * all / times) - 1 do
		if not S.Holds(M, i) then
			S.Refresh()
			break
		end
	end
	at = (at + 1) % times
end

----------------------------------------
-- Once a frame: whatever changed in it
----------------------------------------
-- What changed since the last pass: { [what] = { [id] = true } }.
local changed, queued = {}, false

-- The frame's one pass: the log read again when it may be another (your XP with it), else your XP when it moved (a new level reads the
-- log), then whatever else changed; all of it drawn once.
local function pass()
	local all = changed
	changed, queued = {}, false
	if not shown() then
		S.missed = true
		return
	end
	ns.AsOne("quest log", function()
		local pl = all.xp and not S.dirty and player()
		if S.dirty or pl and pl.level ~= ns.M.player.level then
			S.Refresh()
			all.xp = nil
		elseif pl and not takeXP(pl) then
			all.xp = nil
		end
		ns.OnChanged(all)
	end)
end

local function queue()
	if not queued then
		queued = true
		ns.After(0, "quest log", pass)
	end
end

-- Something the open window may show is another now (App/Lifecycle.lua lists what there is to say): told, and drawn, once in the
-- next frame, however often it is said. id: of which quest or item. Shut: noted for the next show alone (S.missed).
function ns.DataChanged(what, id)
	if not shown() then
		S.missed = true
		return
	end
	local ids = changed[what] or {}
	changed[what] = ids
	if id ~= nil then
		ids[id] = true
	end
	queue()
end

-- As the window opens: what changed while it was shut.
function S.CatchUp()
	if S.dirty or not ns.M then
		S.Refresh(true)
	elseif S.missed then
		takeXP(player())
	end
	ns.Questie.Recheck(ns.S.sel)
end

----------------------------------------
-- The events
----------------------------------------
local AGAIN = 0.5 -- seconds: when a second look is due
local again = false

-- The log may be another: read in the next frame. second: and once more, for those events that come before it has settled.
function S.Request(second)
	S.dirty = true
	if not shown() then
		return
	end
	queue()
	if second and not again then
		again = true
		ns.After(AGAIN, "quest log", function()
			again, S.dirty = false, true
			if shown() then
				S.Refresh()
			end
		end)
	end
end

for _, e in ipairs({ { "QUEST_LOG_UPDATE", true }, { "QUEST_WATCH_UPDATE", true }, { "QUEST_WATCH_LIST_CHANGED" }, { "QUEST_ACCEPTED" },
	{ "QUEST_REMOVED" }, { "PLAYER_LEVEL_UP" } }) do
	ns.On(e[1], function()
		S.Request(e[2])
	end)
end
ns.On("QUEST_TURNED_IN", function()
	ns.Questie.Reset() -- one that never was in the log too, which nothing in the log says
	S.Request()
end)
ns.On("UNIT_QUEST_LOG_CHANGED", function(_, unit)
	if unit == "player" then
		S.Request(true)
	end
end)

-- The rest: "standing", yours with a faction; "screen", its size or scale (lines snap to whole pixels, names are cut to fit).
for event, what in pairs({ PLAYER_XP_UPDATE = "xp", UPDATE_FACTION = "standing", UI_SCALE_CHANGED = "screen", DISPLAY_SIZE_CHANGED = "screen" }) do
	ns.On(event, function()
		ns.DataChanged(what)
	end)
end

-- "needs": what quests ask of you, a skill or a standing being another: once Questie has it, which looks 2 seconds after.
local SETTLED, soon = 3, false
for _, event in ipairs({ "SKILL_LINES_CHANGED", "UPDATE_FACTION" }) do
	ns.On(event, function()
		if not soon and shown() then
			soon = true
			ns.After(SETTLED, "needs", function()
				soon = false
				ns.DataChanged("needs")
			end)
		end
	end)
end
