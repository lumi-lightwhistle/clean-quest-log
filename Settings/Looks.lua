-- Clean Quest Log: the saved look (Settings > Colours; the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md). Account-wide (CleanQuestLogDB): `look`, the look worn (unset: Game classic, everyone's
-- first), and `lookMix`, the player's own mix: the picks Core/LookRules.lua describes and `from`, the look it began as.
-- The mix is kept while a look is worn, until its picks are that look's again or Reset to defaults. Each setter wears
-- and draws the change at once (Core/Paint.lua).
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- Loading (ns.LoadSettings, before anything is built)
----------------------------------------
local function valid(db)
	local mix = db.lookMix
	if type(mix) == "table" then
		local from = Logic.LookPicks(mix.from) and mix.from or Logic.LOOK_DEFAULT
		mix = Logic.ValidPicks(mix, from)
		mix.from = from
		db.lookMix = not Logic.SameLook(mix, Logic.LookPicks(from)) and mix or nil
		if db.look == "mix" and not db.lookMix then
			db.look = from -- nothing left of its own (a choice from another version): the look it began as
		end
	else
		db.lookMix = nil
	end
	local known = db.look == "mix" and db.lookMix or Logic.LookPicks(db.look)
	db.look = known and db.look ~= Logic.LOOK_DEFAULT and db.look or nil
end

function ns.LoadLook(db)
	valid(db)
	-- an error in a colour never stops the login: the window in its own colours, the picks still saved
	if not ns.Try("look", ns.WearLook, db.look == "mix" and db.lookMix or Logic.LookPicks(db.look or Logic.LOOK_DEFAULT)) then
		ns.WearLook(Logic.LookPicks(Logic.LOOK_DEFAULT))
	end
end

----------------------------------------
-- What is worn
----------------------------------------
-- The look's key ("mix": the player's own).
function ns.Look()
	return ns.db and ns.db.look or Logic.LOOK_DEFAULT
end

-- The player's mix (its picks and `from`), or nil: read only.
function ns.LookMix()
	return ns.db and ns.db.lookMix
end

-- The picks worn: read only.
function ns.LookWorn()
	local look = ns.Look()
	return look == "mix" and ns.db.lookMix or Logic.LookPicks(look)
end

----------------------------------------
-- Picking
----------------------------------------
local function wear()
	ns.WearLook(ns.LookWorn())
	ns.Repaint()
end

-- A look, or the mix when there is one.
function ns.SetLook(key)
	if not ns.db or not (key == "mix" and ns.db.lookMix or Logic.LookPicks(key)) then
		return
	end
	ns.db.look = key ~= Logic.LOOK_DEFAULT and key or nil
	wear()
end

-- One part's choice ("own" with its "rrggbb") or one slider's number: the look becomes the player's mix, which goes
-- once every pick is the look's it began as.
function ns.SetLookPick(key, v, code)
	v = ns.db and Logic.LookPick(key, v)
	if not v or (v == "own" and not Logic.HexRGB(code)) then
		return
	end
	local look, worn = ns.Look(), ns.LookWorn()
	if worn[key] == v and (v ~= "own" or worn.own[key] == code:lower()) then
		return -- as it is: a slider held still, the swatch already picked
	end
	local mix = Logic.ValidPicks(worn, Logic.LOOK_DEFAULT)
	mix.from = look == "mix" and ns.db.lookMix.from or look
	mix[key] = v
	mix.own[key] = v == "own" and code:lower() or nil
	if Logic.SameLook(mix, Logic.LookPicks(mix.from)) then
		ns.db.look, ns.db.lookMix = mix.from ~= Logic.LOOK_DEFAULT and mix.from or nil, nil
	else
		ns.db.look, ns.db.lookMix = "mix", mix
	end
	wear()
end

-- The look and the mix as they are now, and back to them (the colour picker's Cancel, UI/Options/OptionsColours.lua).
-- A mix's table is never changed once saved, so keeping it is enough.
function ns.LookState()
	return { look = ns.db.look, mix = ns.db.lookMix }
end

function ns.RestoreLook(state)
	ns.db.look, ns.db.lookMix = state.look, state.mix
	wear()
end

-- Reset to defaults (ns.ResetSettings, which then draws the window).
function ns.ResetLook()
	ns.db.look, ns.db.lookMix = nil, nil
	ns.WearLook(ns.LookWorn())
	ns.PaintAll()
end
