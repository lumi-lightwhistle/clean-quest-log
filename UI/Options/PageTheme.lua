-- Clean Quest Log: Settings > Theme (the user's pick, 24 Dec 2026, docs/decisions/settings.md), in three parts. Theme: ten small corners of
-- the window, each in its theme (ThemeCorner.lua), and the buttons of the one in use; Quest names: PageNames.lua; Chain steps:
-- PageSteps.lua. Pointing at one shows it on the whole log. A change is kept with its theme once it is saved: Save colours and Back
-- to defaults stand in the note's place while something is changed (ThemeKeep.lua); another theme asks first.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local T = O.theme
local WHITE = C.white

local MOODS = { classic = "Red, gold and charcoal", quiet = "Walnut and soft gold", midnight = "Night blue and bronze",
	slate = "Cool grey and pewter", pine = "Deep green and gold", wine = "Dark red and rose", dusk = "Violet and rose",
	ember = "Charcoal and amber", iron = "Grey, silver words", copper = "Warm brown, red buttons" }

----------------------------------------
-- A picture in a look: built the first time, then painted again when its picks change
----------------------------------------
-- Another theme changes a dozen of them, 7 ms' work in game (24 Dec 2026): a few a frame, from the one after the click's.
local due = {}

local painting
painting = ns.EachFrame("theme pictures", function()
	for _ = 1, O.pics do
		local b = table.remove(due, 1)
		if b then
			b.due = nil
			ns.InLook(b.picks, b.kept, ns.PaintAll)
		end
	end
	return due[1] ~= nil
end, function()
	painting:Go() -- one that fails is off the list: the others go on
end)

-- b.pic in the look of `picks`; build(): makes what is in it; now: at once (a page that opens).
function K.DrawIn(b, picks, build, now)
	if b.picks and Logic.SameLook(b.picks, picks) then
		return
	end
	local first = not b.picks
	b.picks, b.kept = picks, b.kept or {}
	if first or now then
		ns.InLook(picks, b.kept, first and build or ns.PaintAll)
		if first then
			ns.LevelNew(b.pic)
		end
	elseif not b.due then
		b.due, due[#due + 1] = true, b
		painting:Go()
	end
end

----------------------------------------
-- The ten
----------------------------------------
-- After its name a dot while the player changed something in it and it isn't the one in use.
local function corner(p, spec, i, key)
	local b = K.Tile(p, spec, key, nil, (i - 1) % T.cols * (T.w + T.gap), T.y + math.floor((i - 1) / T.cols) * T.dy, T.w, T.h)
	K.Named(b, Logic.LookName(key), O.font.tile, T.says)
	b.dot = K.Solid(b, "ARTWORK", OC.accent)
	b.dot:SetSize(P(O.tile.dot), P(O.tile.dot))
	b.dot:SetPoint("LEFT", b.says, "RIGHT", P(O.tile.gap), 0)
	K.Round(b.dot, b)
	function b.Draw(now)
		K.DrawIn(b, ns.LookWorn(key), function()
			K.ThemeCorner(b.pic)
		end, now)
		b.dot:SetShown(ns.LookChanged(key) and not b.on)
	end
	b:HookScript("OnEnter", function(self)
		K.Tip(self, Logic.LookName(key), MOODS[key] .. (self.dot:IsShown() and ", with your changes" or ""))
	end)
	return b
end

local function corners(p)
	local spec = { label = "Theme", get = ns.Look, set = K.PickTheme, waits = function(key) -- it asks first (ThemeKeep.lua)
		return key ~= ns.Look() and ns.LookUnsaved()
	end, try = function(key)
		return { look = key }
	end }
	local list = {}
	for i, l in ipairs(Logic.LOOKS) do
		list[i] = corner(p, spec, i, l[1])
	end
	K.Tiles(p, spec, list, T.cols)
end

----------------------------------------
-- The buttons of the one in use
----------------------------------------
local function buttons(p)
	local B, all, list = T.btns, Logic.LookChoices("btn"), {}
	K.Across(p, T.line)
	local note = K.Head(p, 0, T.head, "Buttons", "")
	local spec = { label = "Buttons", get = function()
		return ns.LookWorn().btn
	end, set = function(v)
		ns.SetLookPick("btn", v)
	end, try = function(v)
		return { look = false, part = "btn", v = v }
	end }
	local w = (O.wide - (#all - 1) * B.gap) / #all
	for i, c in ipairs(all) do
		local b = K.Tile(p, spec, c[1], nil, (i - 1) * (w + B.gap), B.y, w, B.h)
		function b.Draw(now)
			K.DrawIn(b, Logic.LookPicks(ns.Look(), Logic.LookWith(ns.LookChanges(), "btn", c[1])), function()
				K.Fill(b.pic, K.BLACK, T.shade)
				ns.RedButton(b.pic, ns.Px(w - B.inset), ns.Px(B.btnH), c[2], L.buttons.font):SetPoint("CENTER")
				K.Quiet(b.pic)
			end, now)
		end
		list[i] = b
	end
	K.Tiles(p, spec, list)
	K.Live(p, "Buttons' theme", function()
		note:SetText("Back, Track, Abandon and the title bar, in the " .. Logic.LookName(ns.Look()) .. " theme.")
	end)
end

----------------------------------------
-- The page
----------------------------------------
-- At a part's far right: `text` while the theme in use is as it comes, else Save colours and Back to defaults. first: run before
-- Back to defaults (nil: nothing).
function K.KeepColours(p, text)
	local note = K.PartNote(p, "")
	local save = K.SaveColours(p, T.save, O.font.back)
	local back = K.Defaults(K.Button(p, K.DEFAULTS, T.reset[1], T.reset[2], T.reset[3], T.reset[4], false, O.font.back, A.back))
	K.Live(p, "Changed", function(snap)
		local changed = ns.LookChanged(ns.Look())
		note:SetText(text())
		note:SetShown(not (changed or ns.LookUnsaved()))
		save.See(ns.LookUnsaved() or changed and save.said or false, snap)
		back.See(changed, snap)
	end)
	p.save, p.back, p.note = save, back, note
end

-- The note of what is one theme's own, and what the window's foot says once it is changed.
function K.EachTheme()
	return "For the " .. Logic.LookName(ns.Look()) .. " theme. Every theme has its own."
end

function K.KeepHint(own)
	return function()
		return ns.LookUnsaved() and "Save colours keeps these for the " .. Logic.LookName(ns.Look()) .. " theme." or own
	end
end

local function theme(p)
	corners(p)
	buttons(p)
	K.KeepColours(p, function()
		return "The colours of the whole log"
	end)
	K.Hint(p, K.KeepHint(K.TRY))
end

function K.ThemePage(page)
	K.Parts(page, {
		{ name = "Theme", build = theme },
		{ name = "Quest names", build = K.NamesPart, shows = "list" },
		{ name = "Chain steps", build = K.StepsPart, high = O.steps, shows = "chain" },
	})
end
