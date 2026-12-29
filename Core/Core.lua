-- Clean Quest Log: namespace, Public, errors kept and contained, event hub, combat flag, Print, public API, slash /cql.
-- Saved settings live in Settings/.
local ADDON, ns = ...

-- The public table: CleanQuestTracker calls CleanQuestLog.OpenQuest(questID) through pcall.
local API = rawget(_G, "CleanQuestLog") or {}
CleanQuestLog = API
API._internal = ns -- the in-game /run probes (docs/probes.md) reach the namespace here; nothing in the add-on reads it

----------------------------------------
-- Secret values: every number from the game passes this before arithmetic; a secret skips that update.
----------------------------------------
function ns.Public(v)
	if v ~= nil then
		local ok, secret = pcall(issecretvalue, v)
		if not ok or secret then
			return nil
		end
	end
	return v
end

----------------------------------------
-- Errors: kept and contained (ST1, 16 Dec 2026). A guarded step's error costs that step only: it is kept in ns.errors
-- (the last 8, the latest seen first, one entry per area and message, a repeat counted), sent on to the game's error
-- handler from inside the message handler (BugSack and the like still see the error's own frames, under ours; an area's
-- at most once in QUIET s, so a message that changes every frame can't flood) and listed by /cql check
-- (App/Check.lua). ns.lastError: the newest.
----------------------------------------
ns.errors = {}
ns.outsideFails = {} -- failed calls into another add-on, by add-on (ns.CallOut): on the check's Questie line
local KEEP, QUIET = 8, 10
local sentAt = {} -- area: when its last error went to the error handler

-- Keeps err under area. level: where its stack starts (debugstack's: 1 is this function), read only for a new one; a
-- message handler gives it. A repeat is counted and moves to the front.
function ns.Record(area, err, level)
	local list, msg, now = ns.errors, tostring(err), GetTime()
	ns.lastError = err
	for i, e in ipairs(list) do
		if e.area == area and e.msg == msg then
			e.count = e.count + 1
			if i > 1 then
				table.remove(list, i)
				table.insert(list, 1, e)
			end
			return e
		end
	end
	local e = { area = area, msg = msg, stack = level and debugstack(level) or nil, count = 1 }
	table.insert(list, 1, e)
	list[KEEP + 1] = nil
	if now - (sentAt[area] or -QUIET) >= QUIET then
		sentAt[area] = now
		pcall(geterrorhandler(), err)
	end
	return e
end

-- One message handler per area, made once: it runs where the error happened, so the stack is the error's.
local catchers = {}
local function catcher(area)
	local c = catchers[area]
	if not c then
		c = function(err)
			ns.Record(area, err, 3) -- from where it happened: past Record and this handler
			return err
		end
		catchers[area] = c
	end
	return c
end

-- The call being tried: xpcall passes no arguments in Lua 5.1, so they wait here, read before fn runs (a call it tries
-- can reuse the table).
local call = { n = 0 }
local function run()
	local fn = call.fn
	call.fn = nil
	return fn(unpack(call, 1, call.n))
end

-- Runs fn(...): an error is kept under area and the caller goes on (no table or closure a call). Returns xpcall's
-- results: true and fn's, or false and the error.
function ns.Try(area, fn, ...)
	local c = catcher(area)
	call.fn, call.n = fn, select("#", ...)
	for i = 1, call.n do
		call[i] = (select(i, ...))
	end
	return xpcall(run, c)
end

local function counted(dep, ok, ...)
	if not ok then
		ns.outsideFails[dep] = (ns.outsideFails[dep] or 0) + 1
	end
	return ok, ...
end

-- pcall(fn, ...) for a call into another add-on (dep: "Questie" or "Spoken"): the same results, a failure counted.
function ns.CallOut(dep, fn, ...)
	return counted(dep, pcall(fn, ...))
end

-- The game's timers, the one way to them (an error in one would reach the game alone, never /cql check): fn() in `seconds` (0: the
-- next frame).
function ns.After(seconds, area, fn)
	C_Timer.After(seconds, function()
		ns.Try(area, fn)
	end)
end

-- fn() every `seconds`, until what it returns is cancelled.
function ns.Every(seconds, area, fn)
	return C_Timer.NewTicker(seconds, function()
		ns.Try(area, fn)
	end)
end

----------------------------------------
-- The game's sounds and a press elsewhere: the one way to each
----------------------------------------
-- The game's sound `name` (in SOUNDKIT), under its switch in Settings > General: "Clicks and page turns", or, for the log itself,
-- "Opening and closing the log".
function ns.Sound(name, log)
	local id = SOUNDKIT[name] or ns.Refused(name)
	if id and ns.Setting(log and "soundWindow" or "soundFocus") then
		pcall(PlaySound, id)
	end
end

-- A tick box's, going on or off.
function ns.TickSound(on)
	ns.Sound(on and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
end

-- fn() at a press of the mouse anywhere but on the frames given, while it is on: returns its switch. Off, the game doesn't call.
function ns.Elsewhere(area, fn, ...)
	local watch, mine = CreateFrame("Frame"), { ... }
	watch:SetScript("OnEvent", function()
		for _, f in ipairs(mine) do
			if f:IsMouseOver() then
				return
			end
		end
		ns.Try(area, fn)
	end)
	return function(on)
		pcall(on and watch.RegisterEvent or watch.UnregisterEvent, watch, "GLOBAL_MOUSE_DOWN")
	end
end

----------------------------------------
-- Events
----------------------------------------
local handlers = {}
local hub = CreateFrame("Frame")
ns.refused = {} -- what is asked of the game by its name in a text and isn't there: events, atlases, hooks, sounds (/cql check)

function ns.Refused(name)
	for _, known in ipairs(ns.refused) do
		if known == name then
			return
		end
	end
	ns.refused[#ns.refused + 1] = name
end

function ns.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		if event ~= "ADDON_LOADED" and not pcall(hub.RegisterEvent, hub, event) then
			ns.Refused(event)
		end
	end
	local list = handlers[event]
	list[#list + 1] = fn
end

hub:RegisterEvent("ADDON_LOADED")
hub:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... ~= ADDON then
			return
		end
		ns.Try("settings", ns.LoadSettings)
	end
	local list = handlers[event]
	if list then
		for _, fn in ipairs(list) do -- one handler's error skips none of the others (kept under the event's name)
			ns.Try(event, fn, event, ...)
		end
	end
end)

-- Combat: PLAYER_REGEN_DISABLED can arrive before or after lockdown starts; either one counts.
ns.combat = false
ns.On("PLAYER_REGEN_DISABLED", function()
	ns.combat = true
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	ns.combat = false
end)

function ns.InCombat()
	return InCombatLockdown() or ns.combat
end

-- Whether the game refuses us frame f now: a protected one of its own (or one a secure frame hangs on), till the fight ends.
function ns.Locked(f)
	return f and ns.InCombat() and ns.Protected(f) or false
end

-- True when a fight would lock it: taken into a frame of ours it would lock that too.
function ns.Protected(f)
	return f.IsProtected and f:IsProtected() and true or false
end

function ns.Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage(ns.C.code.gold .. "Clean Quest Log:|r " .. tostring(msg))
end

----------------------------------------
-- Public API: ns.OpenQuest / ns.Toggle come from App/Lifecycle.lua, so a call before PLAYER_LOGIN just answers false.
----------------------------------------
function API.OpenQuest(questID)
	if ns.OpenQuest then
		return ns.OpenQuest(questID) and true or false
	end
	return false
end

function API.Toggle()
	if ns.Toggle then
		ns.Toggle()
	end
end

----------------------------------------
-- Slash: /cql toggles; /cql check [questID] prints the in-game self-check (App/Check.lua); /cql options opens the log
-- with its settings window (UI/Options/).
----------------------------------------
SLASH_CLEANQUESTLOG1 = "/cql"
SlashCmdList.CLEANQUESTLOG = function(msg)
	msg = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, arg = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "check" then
		if ns.Check then
			ns.Check(tonumber(arg))
		end
	elseif cmd == "options" or cmd == "settings" then
		ns.Show()
		if not (ns.F.options and ns.F.options:IsShown()) then
			ns.ToggleOptions()
		end
	else
		API.Toggle()
	end
end
