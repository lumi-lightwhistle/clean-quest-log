-- pagetheme: Settings > Theme, Theme colours and Quest names (UI/Options/PageTheme.lua, PageColours.lua, PageNames.lua, Swatches.lua,
-- ColorWheel.lua; round 82, 25 Dec 2026, docs/decisions/settings.md): ten pieces of the title bar; the worn theme's eight colours, each
-- kept with it; the quests' colours, five sets and six kinds, the same in every theme. What the colours do to the log: test_kinds.lua,
-- test_colours.lua.
local SOON = 0.6

local function open(db, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	if opts.questie ~= false then
		T.FakeQuestie()
	end
	db = db or {}
	db.schema = 4
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

local function part(ns, name)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	return T.SettingsPage(ns, name)
end

local function tile(p, v)
	for _, r in ipairs({ p:GetChildren() }) do
		for _, b in ipairs(r.tiles or {}) do
			if b.value == v then
				return b
			end
		end
	end
	T.fail("no picture " .. tostring(v))
end

local function enter(b)
	WOW.mouseOver[b] = true
	WOW.RunScript(b, "OnEnter")
	WOW.Advance(SOON)
end

local function leave(b)
	WOW.mouseOver[b] = nil
	WOW.RunScript(b, "OnLeave")
	WOW.Advance(SOON)
end

local function words(f)
	local out = {}
	local function look(on)
		for _, t in ipairs({ on:GetRegions() }) do
			if t:IsObjectType("FontString") and (t:GetText() or "") ~= "" then
				out[#out + 1] = t:GetText()
			end
		end
		for _, c in ipairs({ on:GetChildren() }) do
			look(c)
		end
	end
	look(f)
	return out
end

-- Colour v (an index, or "rrggbb") of a line's row.
local function swatch(row, v)
	for i, b in ipairs(row.list) do
		if i == v or b.value == v then
			return b
		end
	end
	T.fail("no colour " .. tostring(v))
end

-- Line i of the page, opened.
local function line(p, i)
	local r = p.lines[i]
	if r.open.to < 1 then
		r.head:Click()
		WOW.Advance(SOON)
	end
	return r
end

local function lit(row)
	local out = {}
	for _, b in ipairs(row.list) do
		out[#out + 1] = b.on and b.value or nil
	end
	return table.concat(out, " ")
end

local function changes(ns)
	return ns.LookChanges() or {}
end

----------------------------------------
-- Theme
----------------------------------------
T.test("ten pieces of the title bar, two to a line, each named and in its theme's colours; a click wears one, and leaves the quests' alone", function()
	local ns = open({ questNames = "soft" })
	local p = part(ns, "Theme")
	local first = tile(p, "classic")
	for i, l in ipairs(ns.Logic.LOOKS) do
		local b = tile(p, l[1])
		T.eq(words(b.pic)[1], l[2], "its name on it")
		T.near(b:GetLeft(), tile(p, ns.Logic.LOOKS[(i - 1) % 2 + 1][1]):GetLeft(), 0.01, l[2] .. ": in its column")
	end
	T.eq(#ns.Logic.LOOKS, 10)
	T.ok(first.on and not tile(p, "midnight").on)
	local was = ns.Logic.HexOf(ns.C.zone)
	enter(tile(p, "midnight"))
	T.eq(ns.Look(), "classic", "tried, not saved")
	T.ok(ns.Logic.HexOf(ns.C.zone) ~= was, "on the log")
	leave(tile(p, "midnight"))
	tile(p, "midnight"):Click()
	T.eq(ns.db.look, "midnight")
	T.ok(tile(p, "midnight").on and not first.on)
	T.eq(ns.LookWorn().names, "soft", "the quests' colours as they were")
	T.eq(#ns.errors, 0)
end)

T.test("a theme's picture has what is changed in it, the others' don't", function()
	local ns = open()
	local p = part(ns, "Theme")
	local function name(v)
		for _, f in ipairs({ tile(p, v).pic:GetChildren() }) do
			local function look(on)
				for _, t in ipairs({ on:GetRegions() }) do
					if t:IsObjectType("FontString") and (t:GetText() or "") ~= "" then
						return ns.Logic.HexOf({ t:GetTextColor() })
					end
				end
				for _, c in ipairs({ on:GetChildren() }) do
					local found = look(c)
					if found then
						return found
					end
				end
			end
			return look(f)
		end
	end
	local other = name("midnight")
	ns.SetColor("mark", "93d3ea")
	part(ns, "Theme colours")
	part(ns, "Theme")
	WOW.Advance(SOON)
	T.eq(name("classic"), "93d3ea")
	T.eq(name("midnight"), other)
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- Theme colours
----------------------------------------
T.test("Theme colours: eight lines, one open at a time; a colour tried and picked, kept with the theme worn; Reset lets it go", function()
	local ns = open()
	local p = part(ns, "Theme colours")
	T.eq(#p.lines, 8)
	T.ok(table.concat(words(p), "|"):find("the theme you use now: " .. ns.Logic.LookName("classic") .. ".", 1, true), "it says which theme")
	local btn = line(p, 1)
	T.eq(#btn.rows .. " " .. #btn.rows[1].list, "2 8", "the button, its words")
	local r = line(p, 3)
	T.ok(r.open.to == 1 and btn.open.to == 0 and not btn.more:IsVisible(), "the other one shut")
	T.eq(r.reset.can, false, "nothing to reset")
	local b = swatch(r.rows[1], 7)
	enter(b)
	T.eq(ns.Logic.HexOf(ns.C.chainInk), b.value, "tried on the log")
	T.eq(next(changes(ns)), nil, "not kept")
	leave(b)
	b:Click()
	WOW.Advance(SOON)
	T.same(changes(ns), { own = { words = b.value } })
	T.eq(lit(r.rows[1]), b.value)
	T.eq(r.reset.can, true)
	ns.SetLook("midnight")
	ns.RefreshOptions()
	T.eq(next(changes(ns)), nil, "another theme has its own")
	T.ok(table.concat(words(p), "|"):find("the theme you use now: " .. ns.Logic.LookName("midnight") .. ".", 1, true), "and says so")
	ns.SetLook("classic")
	ns.RefreshOptions()
	T.eq(lit(r.rows[1]), b.value, "still there with the first")
	r.reset:Click()
	WOW.Advance(SOON)
	T.eq(next(changes(ns)), nil, "Reset")
	T.eq(r.reset.can, false)
	btn = line(p, 1)
	swatch(btn.rows[1], "steel"):Click()
	swatch(btn.rows[2], 6):Click()
	T.eq(changes(ns).btn .. " " .. changes(ns).own.btnw, "steel " .. btn.rows[2].list[6].value, "a button and its words")
	btn.reset:Click()
	T.eq(next(changes(ns)), nil, "one Reset for both")
	ns.F.options.undo:Click()
	T.eq(changes(ns).btn .. " " .. #btn.rows[2].list, "steel 9", "one change for Undo too")
	T.eq(#ns.errors, 0)
end)
-- a colour picked for a grey word comes out dull
T.catches("rL, rC = max(L, 0.01), C\n", "rL, rC = max(L, 0.01), max(C, 0.02)\n")
-- a line's Reset leaves its second colour
T.catches("for _, key in ipairs(d.keys) do", "for _, key in ipairs({ d.keys[1] }) do")
-- a second line opens beside the first
T.catches("other.open:Go(other == r and 1 or 0, snap)", "if other == r then other.open:Go(1, snap) end")

----------------------------------------
-- Quest names
----------------------------------------
T.test("Quest names: five sets, Full colour the one it comes with; six kinds under them, each with its number and its name; the same in every theme", function()
	local ns = open()
	local p = part(ns, "Quest names")
	local names, kinds = {}, {}
	for i, c in ipairs(ns.Logic.QUEST_NAMES) do
		names[i] = tile(p, c[1]).says:GetText()
	end
	T.eq(table.concat(names, ", "), "Full colour, Soft colour, White, Gold, Colour-blind")
	T.ok(tile(p, "game").on)
	for i, r in ipairs(p.lines) do
		local w = words(r.head)
		kinds[i] = w[1] .. " " .. w[2]
	end
	T.eq(table.concat(kinds, ", "), "[62] Very hard, [59] Hard, [56] At your level, [52] Easy, [28] Very easy, [53] Complete", "for a player at 56")
	enter(tile(p, "blind"))
	T.eq(ns.Logic.HexOf(ns.KindsNow().easy[2]) .. " " .. tostring(ns.db.questNames), "5aa8ff nil", "tried")
	leave(tile(p, "blind"))
	tile(p, "blind"):Click()
	T.eq(ns.db.questNames, "blind")
	local r = line(p, 2)
	swatch(r.rows[2], 9):Click()
	WOW.Advance(SOON)
	T.eq(ns.db.questOwn.hardName, r.rows[2].list[9].value, "the name's alone")
	T.eq(ns.db.questOwn.hardNo, nil)
	T.eq(next(changes(ns)), nil, "no theme's")
	T.ok(not tile(p, "blind").on, "no set is lit: these are the player's own")
	ns.SetLook("ember")
	T.eq(ns.LookWorn().quests.hardName, r.rows[2].list[9].value, "in another theme too")
	r.reset:Click()
	T.eq(ns.db.questOwn, nil)
	T.ok(tile(p, "blind").on, "the set again")
	swatch(r.rows[1], 5):Click()
	tile(p, "gold"):Click()
	T.eq(ns.db.questNames .. " " .. tostring(ns.db.questOwn), "gold nil", "a set lets the player's own go")
	ns.F.options.undo:Click()
	T.eq(ns.db.questNames .. " " .. ns.db.questOwn.hardNo, "blind ffffff", "Undo: both back")
	T.eq(#ns.errors, 0)
end)
-- a set stays lit over the player's own colours
T.catches("return not worn.quests and worn.names or nil", "return worn.names")
-- a colour picked for the name is the number's
T.catches('{ "Name", name } } }', '{ "Name", no } } }')

T.test("the wheel turned and cancelled is no change: Undo takes back the one before it; turned and kept, that is the last", function()
	local ns = open()
	local k = line(part(ns, "Quest names"), 2)
	swatch(k.rows[2], 9):Click()
	swatch(k.rows[1], 8):Click()
	local no, name = k.rows[1].list[8].value, k.rows[2].list[9].value
	local rgb
	ColorPickerFrame = CreateFrame("Frame")
	function ColorPickerFrame.GetColorRGB()
		return rgb[1], rgb[2], rgb[3]
	end
	function ColorPickerFrame:SetupColorPickerAndShow(info)
		self.info, self.swatchFunc, rgb = info, info.swatchFunc, { info.r, info.g, info.b }
		self:Show()
	end
	local function turn(to)
		k.rows[1].more:Click()
		for _, c in ipairs(to) do
			rgb = c
			ColorPickerFrame.swatchFunc()
			WOW.NextFrame()
		end
	end
	turn({ { 1, 0, 1 }, { 0, 1, 1 } })
	T.eq(ns.db.questOwn.hardNo, "00ffff", "turned")
	ColorPickerFrame.info.cancelFunc()
	T.same(ns.db.questOwn, { hardNo = no, hardName = name }, "Cancel")
	T.ok(ns.Opt.CanUndo(), "the one before it still there to take back")
	ns.F.options.undo:Click()
	T.same(ns.db.questOwn, { hardName = name }, "Undo: the colour before it")
	turn({ { 1, 0, 1 }, { 0, 1, 1 } })
	ColorPickerFrame:Hide()
	ns.F.options.undo:Click()
	T.same(ns.db.questOwn, { hardName = name }, "kept: Undo takes back all of the turning")
	ns.F.options.undo:Click()
	T.eq(tostring(ns.db.questOwn and next(ns.db.questOwn)) .. tostring(ns.Opt.CanUndo()), "nilfalse", "then the first of all; no more")
	ColorPickerFrame = nil
	T.eq(#ns.errors, 0)
end)
-- the wheel's Cancel is a change of its own
T.catches("look = not ns.SameSavedLook(was.look) and was.look or nil }", "look = was.look }")
-- a run back where it began loses the change before it
T.catches("last = was -- a run back", "last = nil -- a run back")
