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

-- The value in use.
function ns.Setting(field)
	local v = trial[field]
	if v == nil then
		v = ns.db and ns.db[field]
	end
	return meant(field, v)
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

local function redraw(changed)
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
	for _, name in ipairs(names) do
		ns[name]()
	end
end

----------------------------------------
-- Trying and keeping
----------------------------------------
-- Shows the values { field = value } on the log in place of the saved ones (nil: what is saved again). Never saved: a
-- /reload, or the settings window shut, finds the log as it was.
function ns.TrySettings(values)
	local changed = {}
	for field, v in pairs(trial) do
		if not values or values[field] ~= v then
			trial[field], changed[field] = nil, true
		end
	end
	for field, v in pairs(values or {}) do
		if trial[field] ~= v then
			trial[field], changed[field] = v, true
		end
	end
	if ns.db and next(changed) then
		redraw(changed)
	end
end

-- One value into ns.db: a choice (else the default), a switch, a number on its step (the default unsaved).
local function write(field, v)
	local p, n = PICKS[field], ns.NUMS[field]
	if n then
		v = ns.SnapNumber(field, v)
		ns.db[field] = v ~= n.default and v or nil
	elseif p.choices then
		ns.db[field] = p.choices[v] and v or p.default
	else
		ns.db[field] = v and true or false
	end
	trial[field] = nil
end

-- Saves { field = value } and draws them; nothing before the settings load.
function ns.KeepSettings(values)
	if not ns.db then
		return
	end
	for field, v in pairs(values) do
		write(field, v)
	end
	redraw(values)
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
-- Reset to defaults (the settings window's foot): every row back to its default, then one draw. The window's place, the
-- selection and the closed zones are kept.
----------------------------------------
function ns.ResetSettings()
	if not ns.db then
		return
	end
	for _, rows in ipairs({ PICKS, ns.NUMS }) do
		for field in pairs(rows) do
			ns.db[field] = nil
		end
	end
	wipe(trial)
	ns.ResetLook()
	ns.ApplyAllSettings()
end
