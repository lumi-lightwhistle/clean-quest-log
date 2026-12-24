-- Clean Quest Log: how the settings' picks are read, tried and kept (round 66, docs/decisions/settings.md). Each saved field
-- has one row: a choice, a switch or a slider's number, its default, and the draw it needs. Reading one gives what the
-- pointer is trying, else what is saved, else the default; pointing at a choice in the settings window shows it on the log
-- (ns.TrySettings) and only a click saves it (ns.KeepSettings). The rows: Settings.lua, Textures.lua, Sorting.lua,
-- ListSize.lua, Looks.lua.
local _, ns = ...

----------------------------------------
-- The rows
----------------------------------------
-- db field -> { choices (a set) + default, or bool = the default; redraw = the ns function to call while the window shows
-- (always: even when it doesn't) }.
local PICKS = {}
-- The sliders: min, max, step, default; redraw always.
ns.NUMS = {}
-- What is tried now, by field: never saved.
local trial = {}

-- A file's own rows, added.
function ns.AddSettings(picks, nums)
	for field, p in pairs(picks) do
		PICKS[field] = p
	end
	for field, n in pairs(nums or {}) do
		n.always = true
		ns.NUMS[field] = n
	end
end

-- A slider's value on its steps and in its range (nil: not a number).
function ns.SnapNumber(field, v)
	local n = ns.NUMS[field]
	v = tonumber(v)
	if not (n and v) or v ~= v then
		return nil
	end
	return math.max(n.min, math.min(n.max, math.floor((v - n.min) / n.step + 0.5) * n.step + n.min))
end

----------------------------------------
-- Reading
----------------------------------------
-- What `v` in this field means: one of the choices, a switch, a number; anything else is the default.
local function meant(field, v)
	local p, n = PICKS[field], ns.NUMS[field]
	if n then
		return type(v) == "number" and v or n.default
	elseif p.choices then
		return p.choices[v] and v or p.default
	elseif v == not p.bool then
		return v
	end
	return p.bool
end

-- The saved value (else the default), whatever the pointer tries: what the settings window lights.
function ns.KeptSetting(field)
	return meant(field, ns.db and ns.db[field])
end

-- The value in use: tried, else saved. ns.Setting: where it is on its way there.
local function used(field)
	local v = trial[field]
	if v == nil then
		v = ns.db and ns.db[field]
	end
	return meant(field, v)
end

local from, way = {}, {} -- the strengths on their way (ns.StepNumbers): where each was, where it is
local as -- what a picture in the settings is drawn with (ns.WithSettings)
function ns.Setting(field)
	if as and as[field] ~= nil then
		return as[field]
	end
	return way[field] or used(field)
end

-- fn() with { field = value } in use, whatever is picked: a settings picture of a choice (UI/List/ListPiece.lua).
function ns.WithSettings(values, fn)
	as = values
	ns.Try("settings picture", fn)
	as = nil
end

-- A save's fields held to their rows: one that isn't a choice, or is the default anyway, is dropped.
function ns.ValidSettings(db)
	for field, p in pairs(PICKS) do
		if p.choices and (not p.choices[db[field]] or db[field] == p.default) or p.bool ~= nil and db[field] ~= not p.bool then
			db[field] = nil
		end
	end
	for field, n in pairs(ns.NUMS) do
		local v = ns.SnapNumber(field, db[field])
		db[field] = v ~= n.default and v or nil
	end
end

----------------------------------------
-- Drawing what changed
----------------------------------------
-- Each draw the fields in `changed` need, once, those that lay the window out before the rest.
local FIRST = { ApplyScale = 1, ApplyListSize = 2, ApplyHeads = 2, ApplyMode = 3 }

local function draws(changed)
	local shown, names, had = ns.frame and ns.frame:IsShown(), {}, {}
	for field in pairs(changed) do
		local p = PICKS[field] or ns.NUMS[field]
		if p.redraw and not had[p.redraw] and (p.always or shown) then
			names[#names + 1], had[p.redraw] = p.redraw, true
		end
	end
	table.sort(names, function(a, b)
		local i, j = FIRST[a] or 9, FIRST[b] or 9
		if i ~= j then
			return i < j
		end
		return a < b
	end)
	return names
end

local function redraw(changed)
	for _, name in ipairs(draws(changed)) do
		ns[name]()
	end
end

-- The draw a field needs, and whether it is a strength, drawn between its steps too.
function ns.SettingDraw(field)
	local p = PICKS[field] or ns.NUMS[field]
	return p.redraw, p.fine or false
end

-- The strengths in `fields` go over into what is picked next (UI/Frame/Blend.lua): each from where it is now, those on their way too.
function ns.StartNumbers(fields)
	for field in pairs(fields) do
		way[field] = way[field] or used(field)
	end
	for field, v in pairs(way) do
		from[field] = v
	end
end

-- k of the way there, drawn; at 1 there.
function ns.StepNumbers(k)
	local moved = from
	for field, v in pairs(from) do
		way[field] = k < 1 and ns.Mix(v, used(field), k) or nil
	end
	from = k < 1 and from or {}
	redraw(moved)
end

-- write() changes the fields in `changed` ("same": saved, as it already looks), then the log is drawn with them (draw: how, else each
-- one's own), one look going over into the next while the settings are open (UI/Frame/Blend.lua). None changed: nothing to draw.
local function change(changed, write, draw)
	if not next(changed) then
		write()
		return
	end
	ns.Soften(changed, write, draw or function()
		redraw(changed)
	end)
end

----------------------------------------
-- Trying and keeping
----------------------------------------
-- Shows the values { field = value } on the log in place of the saved ones (nil: what is saved again). Never saved: a
-- /reload, or the settings window shut, finds the log as it was.
function ns.TrySettings(values)
	if not ns.db then
		return
	end
	local new, changed = values or {}, {}
	for _, set in ipairs({ trial, new }) do
		for field in pairs(set) do
			local v = new[field]
			if v == nil then
				v = ns.db[field]
			end
			changed[field] = meant(field, v) ~= used(field) or nil
		end
	end
	change(changed, function()
		wipe(trial)
		for field, v in pairs(new) do
			trial[field] = v
		end
	end)
end

-- One value as it is saved: a choice (else the default), a switch, a number on its step (the default unsaved).
local function toSave(field, v)
	local p, n = PICKS[field], ns.NUMS[field]
	if n then
		v = ns.SnapNumber(field, v)
		return v ~= n.default and v or nil
	elseif p.choices then
		return p.choices[v] and v or p.default
	end
	return v and true or false
end

-- Saves { field = value } and draws them; nothing before the settings load.
function ns.KeepSettings(values)
	if not ns.db then
		return
	end
	local new, changed = {}, {}
	for field, v in pairs(values) do
		new[field] = toSave(field, v)
		-- drawn even when it is as it was: its caller may have saved more with it (Settings/Sorting.lua)
		changed[field] = meant(field, new[field]) ~= used(field) or "same"
	end
	change(changed, function()
		for field in pairs(values) do
			ns.db[field], trial[field] = new[field], nil
		end
	end)
end

-- A slider in the hand: the log at v, which may lie between two of its steps, drawn at once; nil: as saved.
function ns.HoldSetting(field, v)
	local was = ns.Setting(field)
	trial[field], from[field], way[field] = v, nil, nil
	if ns.db and ns.Setting(field) ~= was then
		redraw({ [field] = true })
	end
end

-- Let go: v on its step saved, the log left where the hand has it (ns.HoldSetting takes it on from there).
function ns.SaveHeld(field, v)
	if ns.db then
		ns.db[field] = toSave(field, v)
	end
end

-- One field's getter and setter, by name; a number held within one step saves and redraws nothing.
function ns.Getter(field)
	return function()
		return ns.Setting(field)
	end
end

function ns.Setter(field)
	return function(v)
		if ns.NUMS[field] then
			v = ns.SnapNumber(field, v)
			if not v or v == ns.Setting(field) then
				return
			end
		end
		ns.KeepSettings({ [field] = v })
	end
end

----------------------------------------
-- Undo (UI/Options/OptionsHand.lua): what is saved now, what of it was changed since, and that put back
----------------------------------------
local function each(fn)
	for _, rows in ipairs({ PICKS, ns.NUMS }) do
		for field in pairs(rows) do
			fn(field)
		end
	end
end

-- spec: the control about to be used; one that saves more than our own (spec.outside) keeps what it said.
function ns.SettingsNow(spec)
	local was = { fields = {}, look = ns.LookSaved(), out = spec and spec.outside and spec or nil }
	was.held = was.out and spec.get()
	each(function(field)
		was.fields[field] = ns.db[field]
	end)
	return was
end

-- { fields = { [field] = { its value then } }, look = the theme's part then, held = what the control said } of what isn't as it
-- was, or nil.
function ns.SettingsSince(was)
	local since = { fields = {}, look = not ns.SameSavedLook(was.look) and was.look or nil }
	if was.out and was.out.get() ~= was.held then
		since.held = was.held
	end
	each(function(field)
		if ns.db[field] ~= was.fields[field] then
			since.fields[field] = { was.fields[field] }
		end
	end)
	return (since.look or since.held ~= nil or next(since.fields)) and since or nil
end

function ns.PutSettings(since)
	local changed = {}
	for field, v in pairs(since.fields) do
		changed[field] = meant(field, v[1]) ~= used(field) or nil
	end
	if since.look then
		ns.PutLook(since.look)
	end
	change(changed, function()
		for field, v in pairs(since.fields) do
			ns.db[field], trial[field] = v[1], nil
		end
	end)
end

----------------------------------------
-- Reset to defaults (the settings window's foot): every row back to its default, then one draw. The window's place, the
-- selection and the closed zones are kept.
----------------------------------------
function ns.ResetSettings()
	if not ns.db then
		return
	end
	local changed = {}
	each(function(field)
		changed[field] = used(field) ~= meant(field, nil) or nil
	end)
	ns.Soften(changed, function()
		each(function(field)
			ns.db[field] = nil
		end)
		wipe(trial)
		ns.ResetLook()
	end, ns.ApplyAllSettings)
end
