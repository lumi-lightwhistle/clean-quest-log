-- Clean Quest Log: how a setting (Rows.lua: one row each) is read, tried and kept (round 66, docs/decisions/settings.md). Reading one,
-- ns.Setting("name"), gives what the pointer is trying, else what is saved, else as it comes; pointing at a choice in the settings
-- window shows it on the log (ns.TrySettings) and only a click saves it (ns.KeepSettings).
local _, ns = ...
local ROWS = ns.SETTINGS

local trial = {} -- what is tried now, by field: never saved

-- fn(field, its row) for each that is ours to save.
local function each(fn)
	for field, p in pairs(ROWS) do
		if not p.outside then
			fn(field, p)
		end
	end
end

-- A slider's value on its steps and in its range (nil: not a number).
function ns.SnapNumber(field, v)
	local p = ROWS[field]
	v = tonumber(v)
	if not v or v ~= v then
		return nil
	end
	return math.max(p.min, math.min(p.max, math.floor((v - p.min) / p.step + 0.5) * p.step + p.min))
end

----------------------------------------
-- Reading
----------------------------------------
-- What `v` in this field means: one of the choices, a switch, a number, a list; anything else is the default.
local function meant(field, v)
	local p = ROWS[field]
	if p.min then
		return type(v) == "number" and v or p.default
	elseif p.choices then
		return p.choices[v] and v or p.default
	elseif p.list then
		return p.list(v)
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

-- Whether two values say the same: lists by what is in them.
local function same(a, b)
	return a == b or type(a) == "table" and type(b) == "table" and table.concat(a, "\n") == table.concat(b, "\n")
end

-- Whether saving `v` changes what is in use: true, or nil.
local function another(field, v)
	return not same(meant(field, v), used(field)) or nil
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
	each(function(field, p)
		local v = db[field]
		if p.min then
			v = ns.SnapNumber(field, v)
			db[field] = v ~= p.default and v or nil
		elseif p.choices and (not p.choices[v] or v == p.default) or p.bool ~= nil and v ~= not p.bool or p.list and type(v) ~= "table" then
			db[field] = nil
		end
	end)
end

----------------------------------------
-- Drawing what changed
----------------------------------------
-- What a row's `redraw` may name besides parts of the window, in the order they are done: those that lay the window out first. Each looks
-- itself after a window that is hidden, or not made yet.
local DRAWS = { "ApplyScale", "ApplyHeads", "ApplyListSize", "ApplyMode", "ApplyScrollLook", "AutoChainChanged", "MapFramesChanged", "PadChanged",
	"RenderChooseBox", "RenderHeadMaps", "RenderListArt", "RenderMarks", "RenderOpenZones", "StopSwapMotion" }

-- Each draw the fields in `changed` need, once.
local function redraw(changed)
	local want = {}
	for field in pairs(changed) do
		want[ROWS[field].redraw or ""] = true
	end
	ns.AsOne("settings", function()
		for _, name in ipairs(DRAWS) do
			if want[name] then
				want[name] = nil
				ns.Try("settings", ns[name])
			end
		end
		for name in pairs(want) do
			for part in name:gmatch("%a+") do
				ns.Redraw({ [part] = true })
			end
		end
	end)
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

-- write() changes the fields in `changed`, then the log is drawn with them, one look going over into the next while the settings are open
-- (UI/Frame/Blend.lua). None changed: nothing to draw.
local function change(changed, write)
	if not next(changed) then
		write()
		return
	end
	ns.Soften(changed, write, function()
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
			changed[field] = another(field, v)
		end
	end
	change(changed, function()
		wipe(trial)
		for field, v in pairs(new) do
			trial[field] = v
		end
	end)
end

-- One value as it is saved: a choice (else the default), a switch, a number on its step or a list (the default unsaved).
local function toSave(field, v)
	local p = ROWS[field]
	if p.min then
		v = ns.SnapNumber(field, v)
		return v ~= p.default and v or nil
	elseif p.choices then
		return p.choices[v] and v or p.default
	elseif p.list then
		v = p.list(v)
		return not same(v, p.list()) and v or nil
	end
	return v and true or false
end

-- Saves { field = value } and draws those that show another way for it (one being tried shows already); nothing before the settings load.
function ns.KeepSettings(values)
	if not ns.db then
		return
	end
	local new, changed = {}, {}
	for field, v in pairs(values) do
		new[field] = toSave(field, v)
		changed[field] = another(field, new[field])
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

----------------------------------------
-- Undo (UI/Options/OptionsHand.lua): what is saved now, what of it was changed since, and that put back
----------------------------------------
-- spec: the control about to be used; one that saves more than our own (spec.outside) keeps what it said.
function ns.SettingsNow(spec)
	local was = { fields = {}, look = ns.LookSaved(), out = spec and spec.outside and spec or nil }
	was.held = was.out and spec.get()
	each(function(field)
		was.fields[field] = ns.db[field]
	end)
	return was
end

-- { fields = { [field] = { its value then } }, look = the theme's part then, held = what the control said } of what doesn't say the
-- same as it did, or nil.
function ns.SettingsSince(was)
	local since = { fields = {}, look = not ns.SameSavedLook(was.look) and was.look or nil }
	if was.out and was.out.get() ~= was.held then
		since.held = was.held
	end
	each(function(field)
		if not same(meant(field, ns.db[field]), meant(field, was.fields[field])) then
			since.fields[field] = { was.fields[field] }
		end
	end)
	return (since.look or since.held ~= nil or next(since.fields)) and since or nil
end

function ns.PutSettings(since)
	local changed = {}
	for field, v in pairs(since.fields) do
		changed[field] = another(field, v[1])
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
-- Reset (the settings' foot): back to how it comes, as one change. page: only what is on it, { fields = { name ... }, look = its part
-- of the colours (ns.ResetLook) }; nil: every row. The window's place, the selection and the closed zones are kept.
----------------------------------------
local function eachOf(page, fn)
	local only
	for _, field in ipairs(page and page.fields or {}) do
		only = only or {}
		only[field] = true
	end
	each(function(field)
		if not page or only and only[field] then
			fn(field)
		end
	end)
end

-- Whether that would change anything.
function ns.Differs(page)
	local other = (not page or page.look) and ns.LookDiffers(page and page.look) or false
	eachOf(page, function(field)
		other = other or not same(meant(field, ns.db[field]), meant(field, nil))
	end)
	return other
end

function ns.ResetSettings(page)
	if not ns.db then
		return
	end
	local changed = {}
	eachOf(page, function(field)
		changed[field] = another(field, nil)
	end)
	change(changed, function()
		eachOf(page, function(field)
			ns.db[field], trial[field] = nil, nil
		end)
		if not page or page.look then
			ns.ResetLook(page and page.look)
		end
	end)
end
