-- Clean Quest Log: keeping the model current (Data/Snapshot.lua builds it): the rebuild, the gate that keeps an
-- unchanged model, the frame's one pass for events, the routes, the watchdog, and the model's own signature.
local _, ns = ...
local S = ns.Snapshot
local player = S.Player

----------------------------------------
-- The model's signature
----------------------------------------
-- The signature from a model (lean-down SP5, L1): a rebuild signs what it just read instead of walking the log again.
-- lastLog: the log's part of S.lastSig, so an XP tick re-signs without walking the model.
local lastLog
local NONE = {}
local function logPart(M)
	local parts = {}
	for i, q in ipairs(M.quests) do
		local s = q.id .. ":" .. (q.ready and 1 or 0)
		for _, g in ipairs(q.goals or NONE) do
			s = s .. ":" .. tostring(g.have)
		end
		parts[i] = s
	end
	return table.concat(parts, ",")
end

local function withPlayer(log, pl)
	local p = pl.level .. "/" .. pl.xp .. "/" .. pl.max
	return log == "" and p or log .. "," .. p
end

function S.SignatureOf(M)
	return withPlayer(logPart(M), M.player)
end

local function sign(M)
	lastLog = logPart(M)
	S.lastSig = withPlayer(lastLog, M.player)
end

----------------------------------------
-- Keeping it current: coalesced once per frame; a rebuild 0.5 s after events that precede the log settling; the
-- watchdog's signature check while shown (every 5 s, App/Lifecycle.lua). Hidden: only marked dirty.
----------------------------------------
S.dirty = true
local queued, followUp, xpWait = false, false, false

-- A full rebuild (show, OpenQuest, the warm-up); new: a model already built.
function S.Rebuild(new)
	S.dirty = false
	local old = ns.M
	ns.M = new or S.Build()
	sign(ns.M)
	if old then
		for id in pairs(old.byId) do
			if not ns.M.byId[id] then
				S.Drop(id)
			end
		end
	end
	if ns.Questie then
		ns.Questie.Reset()
	end
	if ns.OnModel then
		ns.OnModel()
	end
end

function S.Shown()
	return ns.frame and ns.frame:IsShown()
end
local shown = S.Shown

-- Model a equals b, every field (byId and byZone repeat quests and zones); player is compared by the caller.
local function same(a, b, top)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in pairs(a) do
		if not (top and (k == "byId" or k == "byZone" or k == "player")) and not same(v, b[k]) then
			return false
		end
	end
	for k in pairs(b) do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- XP alone moved: the bar, the tray (it reads UnitXP live) and the watchdog's stored signature follow.
local function xpOnly(pl)
	local P = ns.M.player
	P.xp, P.max, P.atMax = pl.xp, pl.max, pl.atMax
	S.lastSig = withPlayer(lastLog or logPart(ns.M), P)
	ns.RenderXP()
	if ns.DrawerIsOpen() then
		ns.RenderTray()
	end
end

-- Whether the model old can stay for new: every field the same, the player's level too (the rows colour by it).
local function keeps(old, new)
	return old and same(old, new, true) and old.player.level == new.player.level
end

-- The gate (B1): keep ns.M and draw nothing when the log is unchanged; XP alone takes the short path, a level never.
local function rebuildIfChanged()
	local new, old = S.Build(), ns.M
	if not keeps(old, new) then
		return S.Rebuild(new)
	end
	S.dirty = false
	local a, b = old.player, new.player
	if a.xp ~= b.xp or a.max ~= b.max or a.atMax ~= b.atMax then
		xpOnly(b)
	else
		sign(old)
	end
end

-- An XP tick that moved nothing else (lean-down SP5, I2): the player alone is read; a new level takes the gate.
local function xpCheck()
	local pl, P = player(), ns.M.player
	if pl.level ~= P.level then
		return rebuildIfChanged()
	end
	if pl.xp ~= P.xp or pl.max ~= P.max or pl.atMax ~= P.atMax then
		xpOnly(pl)
	end
end

-- A show's rebuild (lean-down SP3, L3): the same gate, so an unchanged log keeps ns.M, the list rows' memo and the
-- chain cache; the player's XP is copied in, then everything is drawn as a show does.
function S.Refresh()
	local new, old = S.Build(), ns.M
	if not keeps(old, new) then
		return S.Rebuild(new)
	end
	S.dirty = false
	local P, pl = old.player, new.player
	P.xp, P.max, P.atMax = pl.xp, pl.max, pl.atMax
	sign(old)
	ns.OnModel() -- App/Lifecycle.lua: a show's only caller
end

-- The frame's one pass: a log event's rebuild through the gate, else an XP tick's check (the rebuild reads the XP too).
-- Shut by then, a waiting XP tick marks the model dirty, as a log event does.
local function pass()
	queued = false
	local xp = xpWait
	xpWait = false
	if not shown() then
		S.dirty = S.dirty or xp
	elseif S.dirty then
		rebuildIfChanged()
	elseif xp then
		xpCheck()
	end
end

local function queue()
	if not queued then
		queued = true
		C_Timer.After(0, pass)
	end
end

function S.Request(second)
	S.dirty = true
	if not shown() then
		return
	end
	queue()
	if second and not followUp then
		followUp = true
		C_Timer.After(0.5, function()
			followUp = false
			if shown() then
				rebuildIfChanged()
			else
				S.dirty = true
			end
		end)
	end
end

-- What each event does: "rebuild" (S.Request), "rebuild+followup" (and again 0.5 s later), "xpgain" (in the same pass,
-- the player alone; shut: as "rebuild"), "tray" (standing shows in the drawer's Overview and Gains tabs), "xp" (the
-- XP posts snap to whole pixels). unit: only for that unit.
local ROUTES = {
	{ "QUEST_LOG_UPDATE", "rebuild+followup" }, { "QUEST_WATCH_UPDATE", "rebuild+followup" },
	{ "QUEST_WATCH_LIST_CHANGED", "rebuild" }, { "QUEST_ACCEPTED", "rebuild" }, { "QUEST_REMOVED", "rebuild" },
	{ "QUEST_TURNED_IN", "rebuild" }, { "UNIT_QUEST_LOG_CHANGED", "rebuild+followup", unit = "player" },
	{ "PLAYER_XP_UPDATE", "xpgain" }, { "PLAYER_LEVEL_UP", "rebuild" },
	{ "UPDATE_FACTION", "tray" },
	{ "UI_SCALE_CHANGED", "xp" }, { "DISPLAY_SIZE_CHANGED", "xp" },
}

local EFFECTS = {
	rebuild = function()
		S.Request(false)
	end,
	["rebuild+followup"] = function()
		S.Request(true)
	end,
	xpgain = function()
		if not shown() then
			S.dirty = true -- shut: as a log event
		elseif not ns.M then
			S.Request(false)
		else
			xpWait = true
			queue()
		end
	end,
	tray = function()
		if shown() and ns.DrawerIsOpen() then
			ns.RenderTray()
		end
	end,
	xp = function()
		if shown() then
			ns.RenderXP()
		end
	end,
}

for _, route in ipairs(ROUTES) do
	local effect, only = EFFECTS[route[2]], route.unit
	ns.On(route[1], function(_, unit)
		if only and unit ~= only then
			return
		end
		effect()
	end)
end

function S.Watchdog()
	if S.Signature() ~= S.lastSig then
		rebuildIfChanged()
	end
end
