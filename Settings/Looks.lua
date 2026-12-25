-- Clean Quest Log: the saved theme (Settings > Theme; the "Quest log polish" round, 22 Dec 2026, docs/decisions/colours.md; round 66,
-- docs/decisions/settings.md). Account-wide (CleanQuestLogDB): `look`, the look worn (unset: Game classic, everyone's first), and
-- `lookTweaks`, what the player changed in each: { [look] = { names or btn = choice, own = { kind = "rrggbb" } } } (own: single colours,
-- Core/OwnColors.lua), kept with it while another is worn; `lookDraft`, the same for the look worn while it isn't saved with it yet
-- (Save colours; {}: its own colours again): worn, and there after a /reload, until it is saved or another theme is picked, which asks
-- first (UI/Options/ThemeKeep.lua). Pointing at one in the settings shows it on the log (ns.TryLook), never saved.
local _, ns = ...
local Logic = ns.Logic

-- What is tried now: { look, tweaks } or nil.
local tried

----------------------------------------
-- What is worn
----------------------------------------
local function saved(key)
	local all = ns.db and ns.db.lookTweaks
	return all and all[key] or nil
end

local function tweaks(key)
	local draft = ns.db and ns.db.lookDraft
	if draft and key == ns.Look() then
		return next(draft) and draft or nil
	end
	return saved(key)
end

-- The saved look's key.
function ns.Look()
	return ns.db and ns.db.look or Logic.LOOK_DEFAULT
end

-- A look's picks with the player's changes (nil: the saved look's).
function ns.LookWorn(key)
	key = key or ns.Look()
	return Logic.LookPicks(key, tweaks(key))
end

-- What the player changed in the saved look (nil: nothing).
function ns.LookChanges()
	return tweaks(ns.Look())
end

-- Whether the player changed something in look `key`, and whether what they changed in the one worn isn't saved with it yet.
function ns.LookChanged(key)
	return tweaks(key) ~= nil
end

function ns.LookUnsaved()
	return ns.db ~= nil and ns.db.lookDraft ~= nil
end

-- Changes `o` of the look worn, waiting to be saved; nothing waits when they are what is saved.
local function wait(o)
	local key = ns.Look()
	local same = Logic.SameLook(Logic.LookPicks(key, o), Logic.LookPicks(key, saved(key)))
	ns.db.lookDraft = not same and (o or {}) or nil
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
	if type(db.lookDraft) == "table" then
		wait(Logic.LookTweaks(ns.Look(), db.lookDraft))
	else
		db.lookDraft = nil
	end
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
	local kept = type(mix) == "table" and { names = mix.names, green = mix.green, btn = mix.btn } or nil
	db.lookTweaks = { [from] = Logic.LookTweaks(from, kept) }
end

----------------------------------------
-- Trying and picking
----------------------------------------
-- One look goes over into the next while the settings are open (UI/Frame/Blend.lua); the one on the log already, or on its way there (a
-- theme pointed at, then clicked), is left alone, but for `anew`.
local function wear(anew)
	local new = tried and Logic.LookPicks(tried[1], tried[2]) or ns.LookWorn()
	if anew or not (worn and Logic.SameLook(worn, new)) then
		worn = new
		ns.SoftenLook(new)
	end
end

-- The log in look `key` (nil: the saved one), with `v` for one of its parts, or of the player's own colours (nil: the look's), if
-- named; no key and no part: as saved again.
function ns.TryLook(key, part, v)
	if not ns.db or not (key or part or tried) then
		return
	end
	tried = nil
	if key or part then
		key = key or ns.Look()
		tried = { key, Logic.LookWith(tweaks(key), part, v) }
	end
	wear()
end

-- Another look, with what was saved in it; what isn't saved in the one worn goes (its caller has asked).
function ns.SetLook(key)
	if not ns.db or not Logic.LookPicks(key) then
		return
	end
	if key ~= ns.Look() then
		ns.db.lookDraft = nil
	end
	ns.db.look, tried = key ~= Logic.LOOK_DEFAULT and key or nil, nil
	wear()
end

-- Save colours: what was changed in the look worn stays with it.
function ns.SaveLook()
	local draft = ns.db and ns.db.lookDraft
	if draft then
		local all = ns.db.lookTweaks or {}
		all[ns.Look()] = next(draft) and draft or nil
		ns.db.lookTweaks, ns.db.lookDraft = next(all) and all or nil, nil
	end
end

-- The look worn with these changes, not saved yet ({ part = choice, own = { ... } }; nil: none).
function ns.SetLookChanges(o)
	if not ns.db then
		return
	end
	local key = ns.Look()
	local new = Logic.LookTweaks(key, o)
	if not tried and Logic.SameLook(ns.LookWorn(), Logic.LookPicks(key, new)) then
		return -- as it is
	end
	wait(new)
	tried = nil
	wear()
end

-- One of the saved look's parts (Logic.LOOK_TWEAKS): its own choice again clears the change.
function ns.SetLookPick(part, v)
	if Logic.LookChoice(part, v) then
		ns.SetLookChanges(Logic.LookWith(tweaks(ns.Look()), part, v))
	end
end

-- One of the player's own colours in the saved look ("rrggbb"; nil: the look's again).
function ns.SetOwnColor(kind, v)
	ns.SetLookChanges(Logic.LookWith(tweaks(ns.Look()), kind, v))
end

-- Back to defaults: the look worn as it comes, saved so.
function ns.ClearLook()
	if ns.db and (ns.LookUnsaved() or saved(ns.Look())) then
		ns.db.lookDraft = {}
		ns.SaveLook()
		tried = nil
		wear()
	end
end

----------------------------------------
-- Undo (ns.SettingsNow, Settings/Picks.lua)
----------------------------------------
-- What is saved of the theme: which, what was changed in each, what waits to be saved. Each change makes new tables of the
-- changes, so the ones in here stay as they are; alike is what they hold (the colour wheel's Cancel makes the same ones anew).
function ns.LookSaved()
	local all = {}
	for key, o in pairs(ns.db.lookTweaks or {}) do
		all[key] = o
	end
	return { look = ns.db.look, draft = ns.db.lookDraft, tweaks = all }
end

local function alike(a, b)
	return a == b or a ~= nil and b ~= nil and Logic.SameLook(a, b)
end

function ns.SameSavedLook(was)
	local now = ns.LookSaved()
	for _, l in ipairs(Logic.LOOKS) do
		if not alike(now.tweaks[l[1]], was.tweaks[l[1]]) then
			return false
		end
	end
	return now.look == was.look and alike(now.draft, was.draft)
end

function ns.PutLook(was)
	local db = ns.db
	db.look, db.lookDraft, db.lookTweaks = was.look, was.draft, next(was.tweaks) and was.tweaks or nil
	tried = nil
	wear()
end

-- Reset to defaults (ns.ResetSettings).
function ns.ResetLook()
	local db = ns.db
	if db.look or db.lookTweaks or db.lookDraft or tried then
		db.look, db.lookTweaks, db.lookDraft, tried = nil, nil, nil, nil
		wear(true)
	end
end
