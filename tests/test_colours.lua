-- colours (round 44, docs/decisions/colours.md): the looks' rules (Core/LookRules.lua, Core/LookColors.lua), what is
-- saved (Settings/Looks.lua), the painters (Core/Paint.lua) and Settings > Colours (UI/Options/OptionsColours.lua).
-- The heart of it: a look put on while the window is open leaves every object as a fresh session in that look has it,
-- in each of the golden suite's states (tests/test_golden.lua): a colour some part keeps to itself is found here.
local TOL = 1e-6

-- The golden suite's states and its dump, its own tests left out.
do
	local test = T.test
	T.test = function() end
	dofile(CQL_ROOT .. "/tests/test_golden.lua")
	T.test = test
end

-- A state built in a new stand-in game, with these saved variables.
local function fresh(state, db)
	dofile(CQL_ROOT .. "/tests/wow.lua")
	local load = T.Load
	T.Load = function(opts)
		opts.db = opts.db or {}
		for k, v in pairs(db) do
			opts.db[k] = v
		end
		return load(opts)
	end
	local ns = GOLDEN.build[state]()
	T.Load = load
	return ns
end

local OWN = { from = "slate", panel = "own", gold = "own", line = "own", btn = "own", names = "gold", green = "own",
	ink = "own", strong = 120, light = 140, rim = 80, own = { panel = "1b2420", gold = "88ccff", line = "a88a5c",
	btn = "5a2a1c", green = "8fd07a", ink = "5a2a10" } }

----------------------------------------
-- Put on live = a fresh session in it
----------------------------------------
-- Every object as the dump writes it, but by where it is on screen, not by its number and its parent's (a button's own
-- art is made as a look first needs it, so the numbers differ); a colour's missing alpha written out. Returns
-- { line = how many }.
local function objects(ns, title)
	local out, i = {}, 0
	local off = {} -- a list row not drawn is filled afresh as it next is: its words are of the last one it drew
	for _, row in ipairs(ns.F.rows) do
		off[row] = not row:IsShown() or nil
	end
	for l in GOLDEN.Dump(title):gmatch("[^\n]+") do
		local f = WOW.frames[i]
		i = i + 1
		if f and f._text ~= "" and (f._kind ~= "FontString" or f._shown and not off[f:GetParent()]) then -- words not shown are written as they next are
			l = (l .. " "):gsub("^%d+ ", ""):gsub(" parent=%S+", ""):gsub(" points=%S+", ""):gsub("#%d+", "#")
			for _, key in ipairs({ "color", "vertex", "colortex" }) do
				l = l:gsub("( " .. key .. "=[^, ]+,[^, ]+,[^, ]+) ", "%1,1 ")
			end
			local ok, x, y, r, b = pcall(WOW.AbsRect, f)
			if ok and x then
				l = ("%s at %.1f %.1f %.1f %.1f"):format(l, x, y, r, b)
			end
			out[l] = (out[l] or 0) + 1
		end
	end
	return out
end

local function same(state, what, live, want)
	local kept, i = {}, 0
	for l, n in pairs(want) do
		if (live[l] or 0) < n then
			kept[#kept + 1] = "\n fresh: " .. l
		end
	end
	i = #kept
	for l, n in pairs(live) do -- a hidden one more is art an earlier look needed; one that kept its colour is above
		if (want[l] or 0) < n and not l:find(" hidden ", 1, true) then
			kept[#kept + 1] = "\n live:  " .. l
		end
	end
	table.sort(kept)
	if kept[1] then
		error(("%s, %s: %d objects differ:%s"):format(state, what, i, table.concat(kept, "", 1,
			math.min(#kept, tonumber(SHOW_KEPT) or 4))), 0)
	end
end

-- What a state's look leaves undrawn until it shows again, shown in both sessions before they are compared: the
-- searched list's other rows, your quest's page behind a picked step.
local AFTER = {
	["search-no-match"] = function(ns)
		ns.F.search:SetText("")
	end,
	["tray-step"] = function(ns)
		ns.F.stepBack:Click()
		ns.ShowChain() -- (the Chain tab, left for the step's page)
		WOW.Advance(1)
	end,
}

-- The state in the look `key`, put on live and as a fresh session has it, alike.
local function check(state, key, db)
	local live, want = { lookMix = key == "mix" and OWN or nil }, { look = key, lookMix = key == "mix" and OWN or nil }
	for k, v in pairs(db or {}) do
		live[k], want[k] = v, v
	end
	local function read(ns)
		T.eq(ns.Look(), key)
		if AFTER[state] then
			AFTER[state](ns)
		end
		return objects(ns, key)
	end
	local ns = fresh(state, live)
	ns.SetLook(key)
	local a = read(ns)
	same(state, key, a, read(fresh(state, want)))
end

for _, state in ipairs(GOLDEN.order) do
	T.test("a look put on while " .. state .. " shows: every object as a fresh session in it has it", function()
		for _, key in ipairs({ "copper", "midnight", "slate", "ember", "mix" }) do
			check(state, key)
		end
	end)
end

T.test("the same on both chain views, with the chain as a tab, the log on the left, your zone first and thin dividers", function()
	for _, db in ipairs({ { mapChain = "far" }, { mapChain = "tab", mapSide = "left" },
		{ zoneFirst = true, zoneHold = true, xpDividers = "lines" } }) do
		for _, state in ipairs({ "tray-rewards", "tray-step" }) do
			check(state, "pine", db)
			check(state, "mix", db)
		end
	end
	check("search-no-match", "wine", { zoneFirst = true, zoneHold = true })
end)

----------------------------------------
-- The rules
----------------------------------------
local function rgb(c)
	return ("%.4f %.4f %.4f"):format(c[1], c[2], c[3])
end

T.test("Copper changes nothing: every colour as Core/Colors.lua writes it, the game's art as it is", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local o = Logic.LookPicks("copper")
	local base = { gold = { 1, 0.82, 0 } }
	local real = ns.C
	-- the colours as the file writes them, loaded on their own
	local alone = { Layout = ns.Layout, Logic = Logic }
	assert(loadfile(CQL_ROOT .. "/Core/Colors.lua"))("CleanQuestLog", alone)
	assert(loadfile(CQL_ROOT .. "/Core/ColorsRewards.lua"))("CleanQuestLog", alone)
	base = alone.C
	local out, J = Logic.LookColors(base, o)
	local n = 0
	for name, c in pairs(out) do
		local a, b = name:match("^(%w+)%.(%w+)$")
		local was = a and base[a][b] or base[name]
		T.eq(rgb(c), rgb(was), name)
		T.eq(c[4], was[4], name .. "'s strength")
		n = n + 1
	end
	T.ok(n > 60, "fixture: the colours a look reaches (" .. n .. ")")
	T.same(Logic.LookArt(o, J), {}, "no tint on the game's art")
	ns.WearLook(o)
	for name in pairs(out) do
		local a, b = name:match("^(%w+)%.(%w+)$")
		T.eq(rgb(a and real[a][b] or real[name]), rgb(a and base[a][b] or base[name]), name .. ", worn")
	end
end)

T.test("the game's art tinted keeps the look's hue: a bright gold isn't cut off to green (in game, 22 Dec 2026)", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local n = 0
	for _, l in ipairs(Logic.LOOKS) do
		local o = Logic.LookPicks(l[1])
		local J = Logic.LookJobs(o)
		local art = Logic.LookArt(o, J)
		for key, job in pairs({ gold = J.gold, line = J.line }) do
			local t = art[key]
			if t then
				local top = math.max(t[1], t[2], t[3])
				T.ok(top <= 1, l[1] .. " " .. key)
				local k = top / math.max(job[1], job[2], job[3])
				for i = 1, 3 do
					T.near(t[i], job[i] * k, 1e-6, l[1] .. " " .. key .. ": the same hue")
				end
				n = n + 1
			end
		end
	end
	T.ok(n > 15, "fixture: " .. n)
end)

T.test("the grey lines (CapLine, GoldSeam) are tinted wherever they are drawn: none is left white", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	WOW.Advance(0.5)
	local n = 0
	for _, f in ipairs(WOW.frames) do
		local file = tostring(f._texture)
		if file:find("CapLine", 1, true) or file:find("GoldSeam", 1, true) then
			n = n + 1
			local v = f._vertex or { 1, 1, 1 }
			T.ok(v[1] + v[2] + v[3] < 2.7, file .. " " .. n .. " is white")
		end
	end
	T.ok(n >= 5, "fixture: " .. n)
end)

T.test("every look: light words stand out on its panels, its gold and greens too; the page's inks on the parchment", function()
	local ns = T.Load()
	local Logic, C = ns.Logic, ns.C
	local function lum(c)
		local function lin(v)
			return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
		end
		return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3])
	end
	local function contrast(a, b)
		local x, y = lum(a), lum(b)
		return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
	end
	local function apart(a, b) -- lightness and hue together
		local l, c, h = Logic.ToLCH(a)
		local l2, c2, h2 = Logic.ToLCH(b)
		return math.sqrt((l - l2) ^ 2 + c ^ 2 + c2 ^ 2 - 2 * c * c2 * math.cos(math.rad(h - h2)))
	end
	local sand = Logic.HexRGB("d9a55c")
	for _, l in ipairs(Logic.LOOKS) do
		ns.WearLook(Logic.LookPicks(l[1]))
		for _, name in ipairs({ "gold", "trayText", "zone", "headLabel", "done" }) do
			T.ok(contrast(C[name], C.surfTop) >= 4.5, l[2] .. ": " .. name .. " on a panel, "
				.. ("%.2f"):format(contrast(C[name], C.surfTop)))
		end
		T.ok(contrast(C.rowTitle.done, C.surfTop) >= 4, l[2] .. ": a done step")
		local d, y = C.chainDone, C.chainYou -- the chain header's bar: finished green, yours gold
		local _, _, h = Logic.ToLCH(d)
		local _, _, listH = Logic.ToLCH(C.rowTitle.done)
		T.near(h, listH, 12, l[2] .. ": a finished step on the bar in the list's own green")
		T.ok(contrast(y, d) >= 1.8, l[2] .. ": yours stands out from it, " .. ("%.2f"):format(contrast(y, d)))
		T.ok(contrast(d, C.surfTop) >= 2.5, l[2] .. ": and it from the chain's ground")
		local mine = C.rowTitle.current -- your step's name in the open chain, no light behind it (round 59)
		T.eq(rgb(mine) .. rgb(C.placeName.cur), rgb(y) .. rgb(y), l[2] .. ": your step's name, its place's and its piece of the line in one gold")
		for state, least in pairs({ done = 0.12, ahead = 0.09 }) do -- (0.02: what an eye can just tell apart)
			local far = apart(mine, C.rowTitle[state])
			T.ok(far >= least, l[2] .. ": it stands out from the ones " .. state .. ", " .. ("%.3f"):format(far))
		end
		local ink = function(c) -- the names of the places to come: softer than white, over their steps (round 59)
			return (Logic.ToLCH(c))
		end
		T.ok(ink(C.placeName.ahead) < ink(C.chainInk) - 0.08, l[2] .. ": a place to come softer than white")
		T.ok(ink(C.placeName.ahead) > ink(C.rowTitle.ahead) + 0.05, l[2] .. ": and over its steps' grey")
		T.ok(ink(C.placeName.ahead) > ink(C.placeName.done) + 0.1, l[2] .. ": and over a finished place")
		T.ok(contrast(C.turnin, sand) >= 3.5, l[2] .. ": the name you can click, " .. ("%.2f"):format(contrast(C.turnin, sand)))
		T.ok(contrast(C.head, sand) >= 4, l[2] .. ": the headings, " .. ("%.2f"):format(contrast(C.head, sand)))
	end
end)

T.test("your own colour is eased to where words read: a dark gold lighter, a bright panel darker; a good one kept", function()
	local Logic = T.Load().Logic
	local c, eased = Logic.SafeColor("gold", Logic.HexRGB("302000"))
	T.ok(eased and (Logic.ToLCH(c)) >= 0.659, "a dark gold")
	c, eased = Logic.SafeColor("panel", Logic.HexRGB("e0e0ff"))
	T.ok(eased and (Logic.ToLCH(c)) <= 0.331, "a bright panel")
	c, eased = Logic.SafeColor("gold", Logic.HexRGB("e8c47a"))
	T.eq(eased, false)
	T.eq(Logic.RGBHex(c), "e8c47a", "kept to the byte")
end)

T.test("quest names: the game's colours, or softer ones that say the same", function()
	local Logic = T.Load().Logic
	for _, t in ipairs({ { 1, 0.1, 0.1, "deadly" }, { 1, 0.5, 0.25, "hard" }, { 1, 0.82, 0, "normal" },
		{ 0.25, 0.75, 0.25, "easy" }, { 0.5, 0.5, 0.5, "grey" } }) do
		T.eq(Logic.DifficultyTone(t[1], t[2], t[3]), t[4])
		T.same({ Logic.QuestTone("game", t[1], t[2], t[3]) }, { t[1], t[2], t[3] }, "the game's own")
		T.same({ Logic.QuestTone("soft", t[1], t[2], t[3]) }, Logic.SOFT_TONES[t[4]], "softer")
	end
end)

T.test("level only and one gold: the name cream or gold, its [level] in the quest's colour, whole; ready ones green",
	function()
	local ns = fresh("6184-drawer-open", {})
	local Logic = ns.Logic
	ns.SwapBack()
	WOW.Advance(1)
	local function rowOf(want)
		for _, row in ipairs(ns.F.rows) do
			local q = row.data and row.data.q
			if row:IsShown() and q and want(q) then
				return row, q
			end
		end
	end
	local row, q = rowOf(function(q)
		return q.id ~= ns.S.sel and not q.ready
	end)
	T.ok(row, "fixture: a quest neither picked nor ready")
	ns.SetTex("open", "look", "plain") -- on an opened zone's drawing a dim name is a little brighter (openzone)
	for _, t in ipairs({ { "level", Logic.NAME_CREAM }, { "gold", ns.C.gold } }) do
		ns.SetLookPick("names", t[1])
		row = rowOf(function(p)
			return p.id == q.id
		end)
		T.eq(rgb({ row.title:GetTextColor() }), rgb(t[2]), t[1] .. ": the name")
		local r, g, b = ns.QuestLevelRGB(q)
		T.eq(rgb({ row.level:GetTextColor() }), rgb({ r, g, b }), t[1] .. ": the level's colour")
		T.eq(select(4, row.level:GetTextColor()), 1, "at full strength: it alone says the quest's colour")
		local ready = rowOf(function(p)
			return p.ready and p.id ~= ns.S.sel
		end)
		if ready then
			T.eq(rgb({ ready.title:GetTextColor() }), rgb(ns.C.done), "ready: green")
			T.eq(rgb({ ready.level:GetTextColor() }), rgb(ns.C.done), "its level too")
		end
	end
	ns.SetLook("classic")
	row = rowOf(function(p)
		return p.id == q.id
	end)
	T.eq(rgb({ row.level:GetTextColor() }), rgb({ row.title:GetTextColor() }), "the game's colours: the row is all one")
	T.eq(select(4, row.level:GetTextColor()), ns.Layout.quest.level.a, "its level a little fainter")
end)

----------------------------------------
-- What is saved
----------------------------------------
T.test("a look saved, the default unsaved; a change makes My mix, which remembers the look and goes when it is that again", function()
	local ns = T.Load()
	local db = CleanQuestLogDB
	T.eq(ns.Look(), "classic", "everyone starts on Game classic")
	T.eq(db.look, nil)
	ns.SetLook("slate")
	T.eq(db.look, "slate")
	ns.SetLook("nonsense")
	T.eq(db.look, "slate", "an unknown look changes nothing")
	ns.SetLook("mix")
	T.eq(db.look, "slate", "no mix yet")
	ns.SetLookPick("gold", "ice")
	T.eq(ns.Look(), "mix")
	T.eq(db.lookMix.from, "slate")
	T.eq(db.lookMix.gold, "ice")
	T.eq(db.lookMix.panel, "slate", "the rest is the look's")
	ns.SetLook("wine")
	T.eq(db.lookMix.gold, "ice", "kept while a look is worn")
	ns.SetLook("mix")
	ns.SetLookPick("strong", 118)
	T.eq(db.lookMix.strong, 120, "on its step")
	T.eq(db.lookMix.from, "slate", "still from Slate")
	ns.SetLookPick("strong", 100)
	ns.SetLookPick("gold", "pale")
	T.eq(ns.Look(), "slate", "all its picks are Slate's again")
	T.eq(db.lookMix, nil, "the mix went")
	ns.SetLookPick("gold", "ice")
	ns.SetLook("midnight")
	local n, wear = 0, ns.WearLook
	ns.WearLook = function(o)
		n = n + 1
		wear(o)
	end
	ns.SetLookPick("btn", ns.LookWorn().btn)
	ns.SetLookPick("strong", 101)
	T.eq(n, 0, "what is picked already: nothing drawn again (a slider held still)")
	T.eq(ns.Look(), "midnight")
	T.eq(db.lookMix and db.lookMix.gold, "ice", "and the mix kept")
	ns.WearLook = wear
	ns.SetLook("classic")
	T.eq(db.look, nil, "the default unsaved")
	ns.SetLookPick("panel", "own", "nonsense")
	T.eq(ns.Look(), "classic", "a colour that is none changes nothing")
	ns.SetLookPick("panel", "own", "1B2420")
	T.eq(db.lookMix.own.panel, "1b2420")
	ns.SetLookPick("panel", "pine")
	T.eq(db.lookMix.own.panel, nil, "your own goes with another pick")
	ns.ResetSettings()
	T.eq(db.look, nil)
	T.eq(db.lookMix, nil, "Reset to defaults: Game classic, the mix gone")
	T.eq(ns.C.names, "game")
end)

T.test("any colour of your own is worn and survives a login, however dark or bright; an error in one never stops it", function()
	for _, code in ipairs({ "000000", "ff0000", "3a2a08", "ffffff", "ffe9e0", "0000ff" }) do
		for _, part in ipairs({ "panel", "gold", "line", "btn", "green", "ink" }) do
			local ns = T.Load()
			ns.SetLookPick(part, "own", code)
			T.eq(ns.Look(), "mix", part .. " " .. code)
			ns = T.Load({ db = CleanQuestLogDB })
			T.eq(ns.LookWorn().own[part], code, part .. " " .. code .. ": still saved")
			T.ok(ns.cdb, "the login went on")
		end
	end
	T.ExpectErrors()
	local ns = T.Load()
	local wear, n = ns.WearLook, 0
	ns.WearLook = function(o)
		n = n + 1
		if n == 1 then
			error("a colour's rule failed")
		end
		wear(o)
	end
	local db = { look = "slate" }
	ns.LoadLook(db)
	T.eq(n, 2, "Game classic instead")
	T.eq(db.look, "slate", "the pick still saved")
end)

T.test("odd saved looks are held to what there is", function()
	local cases = {
		{ { look = "nope" }, "classic" }, { { look = 5 }, "classic" }, { { look = "mix" }, "classic" },
		{ { look = "mix", lookMix = "x" }, "classic" }, { { look = "mix", lookMix = { from = "pine" } }, "pine" },
		{ { look = "mix", lookMix = { from = "pine", gold = "from another version" } }, "pine" },
		{ { look = "classic" }, "classic" },
		{ { look = "mix", lookMix = { from = "nope", gold = "ice", panel = "own", own = { panel = 3 }, strong = "x", light = 999,
			names = "own" } }, "mix" },
	}
	for i, case in ipairs(cases) do
		local ns = T.Load({ db = case[1] })
		T.eq(ns.Look(), case[2], "case " .. i)
	end
	local m = CleanQuestLogDB.lookMix
	T.eq(m.from .. " " .. m.gold .. " " .. m.panel .. " " .. m.names .. " " .. m.strong .. " " .. m.light,
		"classic ice char game 100 180", "what holds is kept, the rest is the look's")
end)

----------------------------------------
-- Settings > Colours
----------------------------------------
local function coloursPage()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	ns.F.cog:Click()
	for _, b in ipairs(ns.F.options.nav) do
		if b.label:GetText() == "Colours" then
			b:Click()
		end
	end
	local grid
	for _, r in ipairs(ns.Opt.controls) do
		grid = grid or r.tiles and r
	end
	return ns, grid
end

local function tile(grid, key)
	for _, b in ipairs(grid.tiles) do
		if b.key == key then
			return b
		end
	end
end

local function chip(ns, label, choice)
	for _, s in ipairs(T.SettingRow(ns, label).chips) do
		if s.choice == choice then
			return s
		end
	end
end

local function note(ns)
	for _, f in ipairs(WOW.frames) do
		if f._text and tostring(f._text):find("^Began as") then
			return f._text
		end
	end
end

T.test("the Colours page: a tile wears its look, a swatch makes My mix with a dot on what the look had, back again", function()
	local ns, grid = coloursPage()
	T.eq(#grid.tiles, 11, "ten looks and My mix")
	T.eq(chip(ns, "Gold", "own"), nil, "a client without the game's picker: no colour of your own")
	T.near(tile(grid, "classic").edges[1]:GetHeight(), ns.U(1.5), TOL, "the worn one's edge")
	local mix = tile(grid, "mix")
	T.ok(mix.plus:IsShown() and not mix.pic:IsShown(), "the empty mix: a plus")
	mix:Click()
	T.eq(ns.Look(), "classic", "nothing to wear")
	tile(grid, "midnight"):Click()
	T.eq(ns.Look(), "midnight")
	T.near(tile(grid, "midnight").edges[1]:GetHeight(), ns.U(1.5), TOL)
	T.near(tile(grid, "classic").edges[1]:GetHeight(), ns.U(1), TOL)
	T.ok(chip(ns, "Buttons", "steel").on:IsShown(), "its button colour picked below")
	T.eq(note(ns), nil)
	chip(ns, "Gold", "ice"):Click()
	T.eq(ns.Look(), "mix")
	T.ok(mix.pic:IsShown() and not mix.plus:IsShown(), "My mix has its picture")
	T.ok(chip(ns, "Gold", "ice").on:IsShown())
	T.ok(chip(ns, "Gold", "soft").dot:IsShown(), "the dot: Midnight's gold")
	T.ok(not chip(ns, "Buttons", "steel").dot:IsShown(), "none where nothing changed")
	T.eq(note(ns), "Began as Midnight. The dot marks its colour")
	local s = T.SettingRow(ns, "Panel light")
	s.more:Click()
	T.eq(ns.db.lookMix.light, 105, "a slider's step")
	s.less:Click()
	chip(ns, "Gold", "soft"):Click()
	T.eq(ns.Look(), "midnight", "Midnight's again")
	T.ok(mix.plus:IsShown(), "no mix")
end)

T.test("your own colour: the game's picker, worn as you move; Okay keeps it, Cancel puts back what was; a look closes it",
	function()
	local P, at = CreateFrame("Frame", "ColorPickerFrame"), nil
	P:Hide()
	function P:SetupColorPickerAndShow(info)
		self.swatchFunc, self.cancelFunc, at = info.swatchFunc, info.cancelFunc, { info.r, info.g, info.b }
		self:Show()
		self.swatchFunc()
	end
	function P:GetColorRGB()
		return at[1], at[2], at[3]
	end
	local held, over = false, true
	IsMouseButtonDown = function()
		return held
	end
	function P:IsMouseOver()
		return over
	end
	local ns, grid = coloursPage()
	T.eq(chip(ns, "Quest names", "own"), nil, "quest names: no colour of your own")
	chip(ns, "Gold", "own"):Click()
	T.ok(P:IsShown(), "the picker")
	T.eq(ns.Logic.RGBHex(at), "ffd100", "from the colour worn")
	T.eq(ns.Look(), "mix", "yours at once")
	at = { 0.5, 0.75, 1 }
	P.swatchFunc()
	T.eq(ns.db.lookMix.own.gold, "80bfff")
	T.eq(rgb(ns.C.gold), rgb(ns.Logic.HexRGB("80bfff")), "worn as you move")
	P.cancelFunc()
	T.eq(ns.Look(), "classic", "Cancel: as it was")
	T.eq(ns.db.lookMix, nil)
	P:Hide()
	held, over = true, false -- a click elsewhere: the game calls cancelFunc on the press, then hides the picker
	chip(ns, "Gold", "own"):Click()
	P.cancelFunc()
	T.eq(ns.Look(), "classic", "a click elsewhere with nothing picked: as it was")
	chip(ns, "Gold", "own"):Click()
	at = { 0.5, 0.75, 1 }
	P.swatchFunc()
	P.cancelFunc()
	P:Hide()
	T.eq(ns.db.lookMix.own.gold, "80bfff", "with a colour picked: kept")
	held = false
	chip(ns, "Gold", "own"):Click()
	at = { 1, 0.75, 0.5 }
	P.swatchFunc()
	P.cancelFunc()
	T.eq(ns.db.lookMix.own.gold, "80bfff", "Esc: as it was")
	ns.SetLook("classic")
	P:Hide()
	chip(ns, "Dark panels", "own"):Click()
	at = { 0.9, 0.9, 1 }
	P.swatchFunc()
	P:Hide() -- Okay
	T.eq(ns.db.lookMix.panel, "own", "kept")
	local said
	for _, f in ipairs(WOW.frames) do
		said = said or f._text == "Your own, eased so words stay readable"
	end
	T.ok(said, "a bright panel: the row says it was eased")
	chip(ns, "Dark panels", "own"):Click()
	T.eq(ns.Logic.RGBHex(at), "e6e6ff", "opened again: your colour as you picked it")
	tile(grid, "pine"):Click()
	T.ok(not P:IsShown(), "another pick closes the picker")
	P.swatchFunc()
	P.cancelFunc()
	T.eq(ns.Look(), "pine", "and nothing of it comes back")
	IsMouseButtonDown = nil
end)
