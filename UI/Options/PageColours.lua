-- Clean Quest Log: Settings > Theme colours (round 82, 25 Dec 2026, docs/decisions/settings.md): the theme worn, one part of it at a time:
-- eight lines (Logic.OWN_COLORS), each with the colour it has, a click away from others (Swatches.lua). A change shows at once and is
-- kept with that theme. Pointing at a line turns the log to what has that colour.
local _, ns = ...
local Logic = ns.Logic
local O, OC = ns.Layout.opt, ns.C.opt
local K = ns.Opt

----------------------------------------
-- The lines
----------------------------------------
-- What each changes on the log (OptionsDark.lua), and the view it is seen in (OptionsShow.lua).
local SEEN = { btn = { "buttons", "chain" }, zones = { "zones", "quests" }, page = { "page", "chain" }, path = { "none" }, panel = { "list", "quests" } }

local function btnNow()
	return ns.LookWorn().btn
end

-- The eight buttons there are, as a row of colours.
local function buttonRow()
	local list = {}
	for i, c in ipairs(Logic.LookChoices("btn")) do
		list[i] = { c[1], OC.btn[c[1]] }
	end
	return { spec = { label = "Buttons", get = btnNow, set = function(v)
		ns.SetColor("btn", v)
	end, try = function(v)
		return { look = false, part = "btn", v = v }
	end }, list = list }
end

local function line(p)
	local seen, btn = SEEN[p.key] or {}, p.key == "btn"
	local words = btn and Logic.OwnColor("btnw") or p
	return { note = not ns.Questie.Loaded() and p.alone or p.note, -- (no chains without it)
		light = seen[1], view = seen[2], Name = function(r, x, y)
		K.Text(r, O.font.line, p.name, x, y, OC.name)
	end, Tones = function()
		return { btn and OC.btn[btnNow()] or K.ColorNow(p) }
	end, Changed = function()
		local all = ns.LookChanges()
		return K.OwnHex(words) ~= nil or btn and all ~= nil and all.btn ~= nil
	end, keys = btn and { "btn", "btnw" } or { p.key }, rows = btn and { { "Button", buttonRow() }, { "Words", words } }
		or { { p.key == "zones" and "Name" or "Colour", p } },
		lead = p.key == "zones" and { "To turn the gold one off, go to Zone bars.", "Zone bars" } or nil }
end

function K.ColoursPage(p)
	local say = "Change one part of the theme you use now: %s.\nClick one to change it. Each theme has its own colours."
	local first = K.Title(p, "Theme colours", say:format(Logic.LookName(ns.Look())))[1]
	K.Live(p, "Theme's name", function()
		first:SetText((say:match("^[^\n]+"):format(Logic.LookName(ns.Look()))))
	end)
	local lines = {}
	for _, one in ipairs(Logic.OWN_COLORS) do
		if one.name then
			lines[#lines + 1] = line(one)
		end
	end
	K.ColourLines(p, lines, { O.colour.tall, O.colour.wide })
end
