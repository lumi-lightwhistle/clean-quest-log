-- Clean Quest Log: the map-icons choice (the user's plan, 17 Dec 2026; docs/decisions/app.md "Map icons: the
-- first-open question"): which quest icons the docked map shows, Questie's, the game's or both. Asked once, at the
-- first log open with Questie loaded (UI/Map/MapAsk.lua); changed in Settings > Map. A pick sets three things:
-- CQL's own quest areas (mapAreas), Questie's map icons (one switch in its shared profile: every character) and this
-- character's Quest Objectives (the game's questPOI CVar, saved per character). Every other character applies the
-- account's newest pick to its own Quest Objectives once, at its next login; a character whose player changed Quest
-- Objectives themselves is never written again (unless they pick on it). Saved state: Settings/MapChoice.lua.
--
-- Writing questPOI (docs/agents/quirks/map.md): an add-on's SetCVar fires CVAR_UPDATE inside our call, so every listener
-- runs tainted. While the world map shows, its quest data providers listen and would re-acquire their pins tainted;
-- pins shown later in combat then call the protected SetPassThroughButtons tainted (the docked map's trap). So the
-- write happens only while the world map is shut and combat is over, once per pick per character: a pick made with the
-- map docked puts it away for the write and docks it straight back (now, below); otherwise it waits. With the map
-- shut, the listeners left are QuestMapFrame's (C calls only: QuestMapUpdateAllQuests, QuestPOIUpdateIcons) and the
-- objective tracker's questPOIEnabled (written from our call).
local _, ns = ...

local MC = {}
ns.MapIcons = MC

-- What each pick sets: Quest Objectives ("0" off, "1" on), Questie's map icons, CQL's quest areas.
MC.POI = { questie = "0", bz = "1", both = "1" }
MC.QUESTIE = { questie = true, bz = false, both = true }

----------------------------------------
-- Questie's map icons (Questie.db.profile.enableMapIcons; its own setter also calls QuestieQuest:ToggleNotes)
----------------------------------------
local function questieProfile()
	local qt = rawget(_G, "Questie")
	local db = type(qt) == "table" and rawget(qt, "db")
	local prof = type(db) == "table" and rawget(db, "profile")
	return type(prof) == "table" and prof or nil
end

-- True / false: Questie's map icons switch; nil without Questie.
function MC.QuestieIcons()
	local prof = questieProfile()
	if not prof then
		return nil
	end
	return prof.enableMapIcons ~= false
end

-- Questie's map icons on or off, as its own options do (a no-op when they already are).
local function setQuestieIcons(on)
	local prof = questieProfile()
	if not prof or (prof.enableMapIcons ~= false) == on then
		return
	end
	prof.enableMapIcons = on
	local qq = ns.Questie.Module("QuestieQuest")
	if qq and type(qq.ToggleNotes) == "function" then
		ns.CallOut("Questie", qq.ToggleNotes, qq, on)
	end
end

----------------------------------------
-- This character's Quest Objectives
----------------------------------------
local function mapShown()
	local map = rawget(_G, "WorldMapFrame")
	return map ~= nil and map:IsShown()
end

-- The write waiting (MC.pending = "0" or "1"), checked every MC.EVERY s until combat is over and the map is shut.
MC.EVERY = 0.5

local function write(want)
	MC.pending = nil
	if GetCVar("questPOI") ~= want then
		SetCVar("questPOI", want)
	end
	-- as it is now (a refused write: not again); without Questie not counted, so the pick is applied again once it is back
	ns.SaveCharPOI(ns.Questie.Loaded() and ns.MapChoiceN() or nil, GetCVar("questPOI") or want, false)
	if ns.RefreshOptions then
		ns.RefreshOptions()
	end
end

-- The write, once combat is over and the map is shut (or Quest Objectives already are the pick: no SetCVar, nothing
-- for the map to hear).
local function flush()
	local want = MC.pending
	if not want then
		return true
	end
	if ns.InCombat() or (mapShown() and GetCVar("questPOI") ~= want) then
		return false
	end
	write(want)
	return true
end

-- A pick's write at once, its effect seen now: the docked map put away for it and docked straight back (D.Cycle,
-- UI/Map/MapDock.lua), out of combat only. Not a map shown on its own (not ours to shut): it waits, as in combat.
local function now()
	local want = MC.pending
	if want and GetCVar("questPOI") ~= want then
		ns.MapDock.Cycle(function()
			write(want)
		end)
	end
end

local function wait()
	if MC.ticker or flush() then
		return
	end
	MC.ticker = ns.Every(MC.EVERY, "map icons", function()
		if flush() and MC.ticker then
			MC.ticker:Cancel()
			MC.ticker = nil
		end
	end)
end

-- Applies the account's pick to this character's Quest Objectives: once per pick, never over the player's own change,
-- and not on a character without Questie (Questie only would leave its map with no quest icons at all: one we did that to,
-- Questie since turned off, gets the game's back). `explicit`, a
-- pick made here: always; its value now becomes the one we hold, so a /reload before the write keeps the pick.
function MC.ApplyChar(explicit)
	local c = ns.MapChoice()
	local cdb = ns.cdb
	if not (c and cdb) then
		return
	end
	local gone = not ns.Questie.Loaded()
	if explicit then
		ns.SaveCharPOI(cdb.poiN, GetCVar("questPOI"), false)
	elseif cdb.poiOwn or cdb.poiN == (not gone and ns.MapChoiceN() or nil) then
		return
	end
	MC.pending = gone and "1" or MC.POI[c] -- gone: the game's own icons, which we had turned off, back on
	if explicit then
		now()
	end
	wait()
end

-- The player changed Quest Objectives (the map's filter, the game's settings, Questie's themes) away from what we
-- wrote: this character is theirs from now on. Looked at on login, before any write (no CVAR_UPDATE listener: a
-- change made later in the session is found at the next login, still before the next write).
local function own(value)
	local cdb = ns.cdb
	if cdb and cdb.poiSet and not cdb.poiOwn and value ~= nil and tostring(value) ~= cdb.poiSet then
		ns.SaveCharPOI(cdb.poiN, cdb.poiSet, true)
		MC.pending = nil
		if ns.RefreshOptions then
			ns.RefreshOptions()
		end
	end
end

-- Each window open: the question, while it is due (a moment later, once the map has docked and shows its zone).
MC.DELAY = 0.2
function MC.OnShow()
	if not MC.ShouldAsk() then
		return
	end
	ns.After(MC.DELAY, "map icons", function()
		if MC.ShouldAsk() and not ns.MapAskShown() then
			ns.ShowMapAsk()
		end
	end)
end

-- At login, once the character's CVars are in (VARIABLES_LOADED, which may come before or after PLAYER_LOGIN): a
-- change made while we weren't looking, then the account's pick. The window (built at PLAYER_LOGIN, App/Boot.lua) asks
-- at each open and drops the question when it shuts.
local login, vars
local function start()
	if not (login and vars) or MC.started then
		return
	end
	MC.started = true
	own(GetCVar("questPOI"))
	MC.ApplyChar(false)
end

ns.On("VARIABLES_LOADED", function()
	vars = true
	start()
end)

ns.On("PLAYER_LOGIN", function()
	login = true
	if ns.frame and not MC.hooked then
		MC.hooked = true
		ns.frame:HookScript("OnShow", MC.OnShow)
		ns.frame:HookScript("OnHide", ns.HideMapAsk)
	end
	start()
end)

-- What this character's map really shows (Settings > Map lights it): "questie", "bz" or "both", nil for neither; the pick
-- while its write waits.
function MC.Shown()
	if MC.pending then
		return ns.MapChoice()
	end
	local ours, game = MC.QuestieIcons(), GetCVar("questPOI") == "1"
	if ours then
		return game and "both" or "questie"
	end
	return game and "bz" or nil
end

----------------------------------------
-- The question and a pick
----------------------------------------
-- Whether the first-open question shows: Questie loaded, and this account never asked (or picked).
function MC.ShouldAsk()
	return ns.Questie.Loaded() and not ns.MapAsked()
end

-- A pick (the question's cards): saved for the account, then CQL's areas, Questie's icons and this character.
function MC.Pick(choice)
	if not MC.POI[choice] then
		return
	end
	ns.SaveMapChoice(choice)
	ns.RenderMarks()
	setQuestieIcons(MC.QUESTIE[choice])
	MC.ApplyChar(true)
	if ns.RefreshOptions then
		ns.RefreshOptions()
	end
end
