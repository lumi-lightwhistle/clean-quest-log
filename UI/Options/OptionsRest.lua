-- Clean Quest Log: what pointing at the settings does, and how long it waits first (round 75, 24 Dec 2026,
-- docs/decisions/settings-feel.md): a choice rested on shows on the log and goes again once the pointer has left; on the log
-- all that a setting doesn't change goes dark (OptionsDark.lua), and it turns to what shows it (OptionsShow.lua). Each after a rest, so a
-- pointer passing by changes nothing. The rests: L.opt.rest.
local _, ns = ...
local K = ns.Opt
local R = ns.Layout.opt.rest

----------------------------------------
-- Pointing at a choice shows it on the log after a rest, so a pointer passing by changes nothing; leaving puts the log back
-- after a longer one, so going from one to the next never passes through the saved look
----------------------------------------
-- What is pointed at: a tile's or button's `try` ({ values = { field = value } } or { look (false: the worn one), part, v }), a row's `light`,
-- what of the log it changes, and its `view`, what the log has to show for that.
local want, on, waits = {}, {}, {}
local triedAt = -1

local show = {}

function show.try()
	local was, t = on.try, want.try
	on.try, triedAt = t, GetTime()
	if (was and was.look ~= nil) or (t and t.look ~= nil) then
		ns.TryLook(t and t.look, t and t.part, t and t.v)
	end
	ns.TrySettings(t and t.values)
end

function show.light()
	on.light = want.light
	K.Dark(on.light)
end

-- (Once turned, the log stays so until another setting needs something else, or the page goes.)
function show.view()
	if want.view then
		on.view = want.view
		K.ShowLog()
	end
end

-- What is pointed at needs the log to show (nil: nothing in particular).
function K.ViewAsked()
	return on.view
end

local function rest(what)
	if what == "light" then
		return want.light and R.light or R.unlight
	elseif what == "view" then
		return R.view
	elseif not want.try then
		return R.back
	end
	return (on.try or GetTime() - triedAt < R.warm) and R.next or R.try
end

local function aim(what)
	waits[what] = ns.Drop(waits[what])
	if want[what] ~= on[what] and not K.held then
		waits[what] = ns.Wait(rest(what), "settings pointed at", function()
			waits[what] = nil
			show[what]()
		end)
	end
end

function K.Point(what, v)
	if want[what] ~= v then
		want[what] = v
		aim(what)
	end
end

-- The button is let go (OptionsHand.lua): what the pointer is on by now.
function K.Aim()
	for what in pairs(show) do
		aim(what)
	end
end

-- Pointed at no more (the settings or their page go): the log as saved.
function K.Rest()
	for what in pairs(show) do
		want[what], waits[what] = nil, ns.Drop(waits[what])
		if on[what] and what ~= "view" then
			show[what]()
		end
	end
	on.view = nil
	K.Under(nil)
end

-- A click keeps what `try` showed: nothing is left to take back.
function K.Kept()
	want.try, on.try, waits.try = nil, nil, ns.Drop(waits.try)
end
