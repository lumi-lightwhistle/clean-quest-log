-- Clean Quest Log: the saved theme (Settings > Theme, Theme colours; the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md) and the quests' colours (Settings > Quest names; round 82, 25 Dec 2026, docs/decisions/settings.md).
-- Account-wide (CleanQuestLogDB): `look`, the look worn (unset: Game classic, everyone's first); `lookTweaks`, what the player changed in
-- each: { [look] = { btn = choice, own = { kind = "rrggbb" } } } (own: single colours, Core/OwnColors.lua), kept with it at once and
-- while another is worn; `questNames` (a set of Logic.QUEST_NAMES; unset: full colour) and `questOwn` ({ hardNo = "rrggbb" ... }), the
-- same whichever look is worn. Pointing at one in the settings shows it on the log (ns.TryLook), never saved.
local _, ns = ...
local Logic = ns.Logic

-- What is tried now: { look, its changes, the quest colours } or nil.
local tried

----------------------------------------
-- What is worn
----------------------------------------
local function tweaks(key)
	local all = ns.db and ns.db.lookTweaks
	return all and all[key] or nil
end

local function quests()
	return { names = ns.db and ns.db.questNames, own = ns.db and ns.db.questOwn }
end

-- A colour, or the set, of the quests': the same in every look.
local function ofQuests(part)
	local p = part and Logic.OwnColor(part)
	return part == "names" or p ~= nil and p.kind ~= nil
end

-- The saved look's key.
function ns.Look()
	return ns.db and ns.db.look or Logic.LOOK_DEFAULT
end

-- A look's picks with the player's changes and their quest colours (nil: the saved look's).
function ns.LookWorn(key)
	key = key or ns.Look()
	return Logic.LookPicks(key, tweaks(key), quests())
end

-- What the player changed in the saved look (nil: nothing).
function ns.LookChanges()
	return tweaks(ns.Look())
end

local worn -- the picks on the log, or on their way there

----------------------------------------
-- Loading (ns.LoadSettings, before anything is built)
----------------------------------------
function ns.LoadLook(db)
	db.look = Logic.LookPicks(db.look) and db.look ~= Logic.LOOK_DEFAULT and db.look or nil
	local kept = {}
	for key, o in pairs(type(db.lookTweaks) == "table" and db.lookTweaks or {}) do
		kept[key] = Logic.LookTweaks(key, o)
	end
	db.lookTweaks = next(kept) and kept or nil
	local set = Logic.QuestSet(db.questNames)
	db.questNames = set ~= Logic.QuestSet() and set or nil
	db.questOwn = Logic.QuestOwn(db.questOwn)
	-- an error in a colour never stops the login: the window in its own colours, the picks still saved
	worn = ns.LookWorn()
	if not ns.Try("look", ns.WearLook, worn) then
		worn = Logic.LookPicks(Logic.LOOK_DEFAULT)
		ns.WearLook(worn)
	end
end

-- A save from before round 66 with "My mix" on: the look it began as, with what of the mix can still be changed.
function ns.SimplifyLook(db)
	local mix = db.lookMix
	if db.look ~= "mix" then
		return
	end
	local from = type(mix) == "table" and Logic.LookPicks(mix.from) and mix.from or Logic.LOOK_DEFAULT
	db.look = from
	db.lookTweaks = { [from] = type(mix) == "table" and { names = mix.names, btn = mix.btn } or nil }
end

-- A save from before round 82: what waited to be saved is kept with its theme; the quests' colours, each theme's own until then, are those
-- of the one worn. (Its other changes are held to what there is as it loads.)
function ns.GatherLook(db)
	local all, key = type(db.lookTweaks) == "table" and db.lookTweaks or {}, Logic.LookPicks(db.look) and db.look or Logic.LOOK_DEFAULT
	if type(db.lookDraft) == "table" then
		all[key] = db.lookDraft
	end
	local o = type(all[key]) == "table" and all[key] or {}
	db.lookTweaks, db.questNames, db.questOwn = all, o.names, o.own
end

----------------------------------------
-- Trying and picking
----------------------------------------
-- One look goes over into the next while the settings are open (UI/Frame/Blend.lua); the one on the log already, or on its way there (a
-- theme pointed at, then clicked), is left alone.
local function wear()
	local new = tried and Logic.LookPicks(tried[1], tried[2], tried[3]) or ns.LookWorn()
	if not (worn and Logic.SameLook(worn, new)) then
		worn = new
		ns.SoftenLook(new)
	end
end

-- The log in look `key` (nil: the saved one), with `v` for one of its parts, or of the player's own colours (nil: the look's), or for the
-- quests' colours, if named; no key and no part: as saved again.
function ns.TryLook(key, part, v)
	if not ns.db or not (key or part or tried) then
		return
	end
	tried = nil
	if key or part then
		key = key or ns.Look()
		local q = ofQuests(part)
		tried = { key, q and tweaks(key) or Logic.LookWith(tweaks(key), part, v), q and Logic.QuestsWith(quests(), part, v) or quests() }
	end
	wear()
end

-- Another look, with what was changed in it.
function ns.SetLook(key)
	if not ns.db or not Logic.LookPicks(key) then
		return
	end
	ns.db.look, tried = key ~= Logic.LOOK_DEFAULT and key or nil, nil
	wear()
end

-- One of the saved look's parts or single colours: its own again (or nil) clears the change. Or of the quests' colours.
function ns.SetColor(part, v)
	local db = ns.db
	if not db then
		return
	elseif ofQuests(part) then
		local q = Logic.QuestsWith(quests(), part, v)
		db.questNames, db.questOwn = q.names ~= Logic.QuestSet() and q.names or nil, Logic.QuestOwn(q.own)
	else
		local key, all = ns.Look(), {}
		for k, o in pairs(db.lookTweaks or {}) do -- (a new table: Undo keeps the old one)
			all[k] = o
		end
		all[key] = Logic.LookTweaks(key, Logic.LookWith(tweaks(key), part, v))
		db.lookTweaks = next(all) and all or nil
	end
	tried = nil
	wear()
end

----------------------------------------
-- Undo (ns.SettingsNow, Settings/Picks.lua), Reset
----------------------------------------
-- What is saved of the colours. Each change makes new tables, so the ones in here stay as they are; alike is what they hold (the colour
-- wheel's Cancel makes the same ones anew).
function ns.LookSaved()
	local db, all = ns.db, {}
	for key, o in pairs(db.lookTweaks or {}) do
		all[key] = o
	end
	return { look = db.look, tweaks = all, names = db.questNames, own = db.questOwn }
end

function ns.SameSavedLook(was)
	local now = ns.LookSaved()
	for _, l in ipairs(Logic.LOOKS) do
		local a, b = now.tweaks[l[1]], was.tweaks[l[1]]
		if a ~= b and not Logic.SameLook(Logic.LookPicks(l[1], a, now), Logic.LookPicks(l[1], b, now)) then
			return false
		end
	end
	local key = Logic.LOOK_DEFAULT
	return now.look == was.look and Logic.SameLook(Logic.LookPicks(key, nil, now), Logic.LookPicks(key, nil, was))
end

function ns.PutLook(was)
	local db = ns.db
	db.look, db.lookTweaks, db.questNames, db.questOwn = was.look, next(was.tweaks) and was.tweaks or nil, was.names, was.own
	tried = nil
	wear()
end

-- Whether that would change anything.
function ns.LookDiffers(which)
	local db = ns.db
	if which == "look" then
		return db.look ~= nil
	elseif which == "colours" then
		return tweaks(ns.Look()) ~= nil
	elseif which == "quests" then
		return db.questNames ~= nil or db.questOwn ~= nil
	end
	return db.look ~= nil or db.lookTweaks ~= nil or ns.LookDiffers("quests")
end

-- As they come: which ("look" the theme, "colours" what was changed in the one worn, "quests" the quests'), nil: all, every theme's changes.
function ns.ResetLook(which)
	local db, all = ns.db, {}
	if not which or which == "quests" then
		db.questNames, db.questOwn = nil, nil
	end
	if which == "colours" then
		for key, o in pairs(db.lookTweaks or {}) do
			all[key] = key ~= ns.Look() and o or nil
		end
	end
	if not which or which == "colours" then
		db.lookTweaks = next(all) and all or nil
	end
	if not which or which == "look" then
		db.look = nil
	end
	tried = nil
	wear()
end
