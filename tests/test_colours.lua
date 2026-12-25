-- colours (round 44, docs/decisions/colours.md): the looks' rules (Core/LookRules.lua, Core/LookColors.lua), what is
-- saved (Settings/Looks.lua), the painters (Core/Paint.lua) and Settings > Theme (UI/Options/PageTheme.lua).
-- The heart of it: a look put on while the window is open leaves every object as a fresh session in that look has it,
-- in each of the golden suite's states (tests/test_golden.lua): a colour some part keeps to itself is found here.
local TOL = 1e-6

T.Borrow("test_golden.lua") -- the golden suite's states and its dump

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

-- A look with everything a player can change in it changed (round 66).
local CHANGED = { wine = { btn = "steel" },
	-- every kind's own colour (round 68: Core/OwnColors.lua)
	pine = { own = { zones = "bfe0b4", words = "ffffff", page = "4b2560", mark = "93d3ea",
		path = "5e3f76", btnw = "dde1e6", line = "a9acb2", panel = "151d30" } } }
-- The quests' colours picked with it: they are no look's (round 82).
local QUESTS = { wine = { names = "gold" }, pine = { own = { deadlyNo = "ff9ad0", hardName = "ff8040", normalNo = "ffffff", normalName = "ff9ad0",
	easyNo = "6aa9ee", greyName = "b795ea", readyNo = "9ad0ff", readyName = "9ad0ff" } } }

----------------------------------------
-- Put on live = a fresh session in it
----------------------------------------
-- Every object as the dump writes it, but by where it is on screen, not by its name and its parent's (a button's own
-- art is made as a look first needs it, so its place among its parent's parts differs); a colour's missing alpha written
-- out. Returns { line = how many }.
local function objects(ns)
	ns.DrawUnseen(true) -- what is out of sight is drawn as it comes into view
	local out = {}
	local off = {} -- a list row not drawn is filled afresh as it next is: its words are of the last one it drew
	for _, row in ipairs(ns.F.rows) do
		off[row] = not row:IsShown() or nil
	end
	local art = {} -- the list's picture, hidden: painted afresh as it next shows (UI/Frame/SurfaceArt.lua)
	for _, file in pairs(ns.Logic.TEX_ART) do
		art[ns.MEDIA .. file] = true
	end
	local I = CleanQuestLog._internal.Input
	for _, f in ipairs(WOW.frames) do
		local up = f:GetParent()
		local kept = up and (up == I.holder or up == I.zone) -- the pictures kept in use, clear (App/Ahead.lua)
		if not kept and f._text ~= "" and not (f._kind == "Texture" and not f._shown and art[f:GetTexture()]) and (f._kind ~= "FontString" or f._shown and not off[f:GetParent()]) then -- words not shown are written as they next are
			local l = (GOLDEN.Bare(f) .. " "):gsub(" parent=%S+", ""):gsub(" points=%S+", "")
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
		ns.ShowChain()
		WOW.Advance(1)
	end,
}

-- The state in the look `key`, put on live and as a fresh session has it, alike.
local function check(state, key, db)
	local quests = QUESTS[key] or {}
	local live, want = { schema = 4, lookTweaks = CHANGED }, { schema = 4, look = key, lookTweaks = CHANGED, questNames = quests.names, questOwn = quests.own }
	for k, v in pairs(db or {}) do
		live[k], want[k] = v, v
	end
	local function read(ns)
		T.eq(ns.Look(), key)
		if AFTER[state] then
			AFTER[state](ns)
		end
		return objects(ns)
	end
	local ns = fresh(state, live)
	ns.SetLook(key)
	if quests.names then
		ns.SetColor("names", quests.names)
	end
	for part, v in pairs(quests.own or {}) do
		ns.SetColor(part, v)
	end
	local a = read(ns)
	same(state, key, a, read(fresh(state, want)))
end

for i, state in ipairs(GOLDEN.order) do
	T.test("a look put on while " .. state .. " shows: every object as a fresh session in it has it", function()
		check(state, "pine") -- every kind has a colour of its own in it (CHANGED): a part that keeps an old one shows
		local others = {}
		for _, l in ipairs(T.ns.Logic.LOOKS) do
			others[#others + 1] = l[1] ~= "pine" and l[1] or nil
		end
		check(state, others[i]) -- each of the other nine in its turn
	end)
end

T.test("the same on both chain views, with the chain on the far side, the log on the left, and your zone first", function()
	for _, db in ipairs({ { mapChain = "far" }, { mapSide = "left" },
		{ zoneFirst = true } }) do
		for _, state in ipairs({ "tray-rewards", "tray-step" }) do
			check(state, "pine", db)
			check(state, "wine", db)
		end
	end
	check("search-no-match", "wine", { zoneFirst = true })
end)
-- the chain's places keep the last look's lines
T.catches("ns.Paint(function()\n\tlooks = looks + 1\nend)\n", "")
-- a look turns the chain panel's kept words to the colour they were made in
T.catches("	inked[fs] = c\n", "	inked[fs] = inked[fs] or c\n")
-- the chain header's bar keeps the last look's colours
T.catches("\tns.Paint(function()\n\t\tb.key = nil -- another look: drawn again\n\tend)\n", "")

----------------------------------------
-- The rules
----------------------------------------
T.test("a colour of the player's own changes its kind and nothing else (round 68): no colour is two kinds'", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local seen = {}
	for _, p in ipairs(Logic.OWN_COLORS) do
		for name in (p.keys or ""):gmatch("%S+") do
			T.ok(not seen[name], name .. ": " .. tostring(seen[name]) .. " and " .. p.key)
			seen[name] = p.key
		end
	end
	for _, look in ipairs({ "classic", "wine" }) do
		local plain = Logic.LookColors(ns.C, Logic.LookPicks(look))
		for _, p in ipairs(Logic.OWN_COLORS) do
			if p.keys then
				local got = Logic.LookColors(ns.C, Logic.LookPicks(look))
				Logic.WearOwn(got, {}, { [p.key] = Logic.OwnHex(p.key, "3f6fb0") })
				for name, c in pairs(got) do
					local was = plain[name]
					local moved = math.abs(c[1] - was[1]) + math.abs(c[2] - was[2]) + math.abs(c[3] - was[3]) > 1e-6
					if seen[name] ~= p.key and not (p.key == "page" and name == "turninHot") then
						T.ok(not moved, look .. ": " .. p.key .. " changes " .. name)
					elseif name ~= "turninHot" then
						T.ok(moved, look .. ": " .. p.key .. " leaves " .. name)
					end
				end
			end
		end
	end
end)
-- a zone name's colour changes the chain's title too
T.catches("ahead placeName.done", "ahead placeName.done chainInk")

T.test("a colour of the player's own is held to what can be read; anything else saved is dropped", function()
	local Logic = T.Load().Logic
	T.eq(Logic.OwnHex("hardName", "93d3ea"), "93d3ea", "as it is")
	for _, key in ipairs({ "zones", "hardNo", "readyName" }) do
		T.ok(Logic.ToLCH(Logic.HexRGB(Logic.OwnHex(key, "000000"))) > 0.58, key .. ": black words are lifted")
	end
	T.ok(Logic.ToLCH(Logic.HexRGB(Logic.OwnHex("page", "ffffff"))) < 0.48, "white ink on the parchment is darkened")
	T.ok(Logic.ToLCH(Logic.HexRGB(Logic.OwnHex("panel", "ffffff"))) < 0.32, "a white ground too")
	T.ok(Logic.OwnColors({ hardNo = 5, zones = "red", none = "ffffff", quests = "ffffff" }) == nil)
	T.ok(Logic.OwnColors("x") == nil)
	T.same(Logic.OwnColors({ hardNo = "93d3ea", zones = "93d3ea" }), { zones = "93d3ea" }, "a theme has no quest's")
	T.same(Logic.QuestOwn({ hardNo = "93d3ea", zones = "93d3ea" }), { hardNo = "93d3ea" }, "nor the quests anything else")
	T.ok(Logic.OwnColors({ btn = "ffffff" }) == nil, "the buttons have the theme's choices only")
end)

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
-- the headers' top line left white
T.catches("ns.PaintVertex(t, C.capLine)\n\t", "")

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
		local dL, _, h = Logic.ToLCH(d)
		local _, _, listH = Logic.ToLCH(C.rowTitle.done)
		T.ok(listH > 115 and listH < 180 and h > 115 and h < 180, l[2] .. ": a finished step is green (round 69), "
			.. ("%.0f and %.0f"):format(listH, h))
		T.ok(Logic.ToLCH(y) - dL >= 0.199, l[2] .. ": and darker than yours, " .. ("%.3f"):format(Logic.ToLCH(y) - dL))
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
-- the places to come as white as before
T.catches(', ahead = hex("cdc7b7', ', ahead = hex("eee9de')

T.test("quest names: the game's colours, or softer ones that say the same", function()
	local Logic = T.Load().Logic
	local function apart(a, b)
		local l, c, h = Logic.ToLCH(a)
		local l2, c2, h2 = Logic.ToLCH(b)
		return math.sqrt((l - l2) ^ 2 + c ^ 2 + c2 ^ 2 - 2 * c * c2 * math.cos(math.rad(h - h2)))
	end
	for _, t in ipairs({ { 1, 0.1, 0.1, "deadly" }, { 1, 0.5, 0.25, "hard" }, { 1, 0.82, 0, "normal" },
		{ 0.25, 0.75, 0.25, "easy" }, { 0.5, 0.5, 0.5, "grey" } }) do
		T.eq(Logic.DifficultyTone(t[1], t[2], t[3]), t[4])
		for i = 1, 3 do
			T.near(Logic.QuestTone("game", t[4], 1)[i], t[i], 0.004, "the game's own")
		end
		local soft = Logic.QuestTone("soft", t[4], 2)
		T.ok(apart(soft, t) > 0.02 or t[4] == "grey", t[4] .. ": softer")
		T.near(select(3, Logic.ToLCH(soft)), select(3, Logic.ToLCH(t)), 32, t[4] .. ": and still its colour")
	end
end)

T.test("white names and gold names: the name cream or gold, its [level] in the quest's colour, whole; ready ones green",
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
		return q.id ~= ns.S.sel and not q.ready and ns.QuestKind(q) ~= "normal"
	end)
	T.ok(row, "fixture: a quest neither picked nor ready")
	ns.KeepSettings({ openMapStrong = 0, openPicStrong = 0 }) -- on an opened zone's drawing a dim name is a little brighter (openzone)
	for _, t in ipairs({ { "level", Logic.QuestTone("level", "easy", 2) }, { "gold", Logic.QuestTone("gold", "easy", 2) } }) do
		ns.SetColor("names", t[1])
		row = rowOf(function(p)
			return p.id == q.id
		end)
		T.eq(rgb({ row.title:GetTextColor() }), rgb(t[2]), t[1] .. ": the name")
		for i, v in ipairs(ns.KindsNow()[ns.QuestKind(q)][1]) do
			T.near(select(i, row.level:GetTextColor()), v, 0.004, t[1] .. ": the level's colour")
		end
		T.eq(select(4, row.level:GetTextColor()), 1, "at full strength: it alone says the quest's colour")
		local ready = rowOf(function(p)
			return p.ready and p.id ~= ns.S.sel
		end)
		if ready then
			T.eq(rgb({ ready.title:GetTextColor() }), rgb(Logic.QuestTone("game", "ready", 2)), "ready: green")
			T.eq(rgb({ ready.level:GetTextColor() }), rgb(Logic.QuestTone("game", "ready", 1)), "its level too")
		end
	end
	ns.SetColor("names", nil)
	row = rowOf(function(p)
		return p.id == q.id
	end)
	T.eq(rgb({ row.level:GetTextColor() }), rgb({ row.title:GetTextColor() }), "the game's colours: the row is all one")
	T.eq(select(4, row.level:GetTextColor()), ns.Layout.quest.level.a, "its level a little fainter")
end)
-- a set picked is never kept
T.catches('db.questNames, db.questOwn = q.names ~= Logic.QuestSet() and q.names or nil,', 'db.questNames, db.questOwn = nil,')

----------------------------------------
-- What is saved
----------------------------------------
T.test("a look saved, the default unsaved; what is changed in a look is kept with it, and goes when it is the look's again; the quests' colours no look's", function()
	local ns = T.Load()
	local db = CleanQuestLogDB
	T.eq(ns.Look(), "classic", "everyone starts on Game classic")
	T.eq(db.look, nil)
	ns.SetLook("slate")
	T.eq(db.look, "slate")
	ns.SetLook("nonsense")
	T.eq(db.look, "slate", "an unknown look changes nothing")
	ns.SetColor("btn", "forest")
	T.eq(ns.Look(), "slate", "still Slate")
	T.same(db.lookTweaks, { slate = { btn = "forest" } }, "kept at once")
	T.eq(ns.LookWorn().btn .. " " .. ns.LookWorn().names, "forest game", "the rest is the look's; quest names in full colour whatever it is")
	ns.SetColor("names", "gold")
	ns.SetColor("hardNo", "6aa9ee")
	ns.SetLook("wine")
	T.eq(ns.LookWorn().btn, "wine", "Wine's own")
	T.eq(ns.LookWorn().names, "gold", "the quests' the same in any look")
	T.same(db.questOwn, { hardNo = "6aa9ee" })
	T.same(db.lookTweaks, { slate = { btn = "forest" } }, "no look's")
	ns.SetColor("names", "soft")
	T.ok(db.questNames == "soft" and db.questOwn == nil, "another set lets the player's own go")
	ns.SetColor("names", "game")
	T.eq(db.questNames, nil, "the default unsaved")
	ns.SetLook("slate")
	T.eq(ns.LookWorn().btn, "forest", "each look keeps its own changes")
	ns.SetColor("panel", "nope")
	T.same(db.lookTweaks, { slate = { btn = "forest" } }, "no colour: no change")
	local n, soften = 0, ns.SoftenLook
	ns.SoftenLook = function(o)
		n = n + 1
		soften(o)
	end
	ns.SetColor("btn", "forest")
	T.eq(n, 0, "what is picked already: nothing drawn again")
	ns.SetColor("btn", "wine")
	T.eq(n, 1)
	ns.SoftenLook = soften
	T.eq(db.lookTweaks, nil, "Slate's own again: nothing kept")
	ns.SetColor("btn", "steel")
	ns.SetLook("classic")
	T.eq(db.look, nil, "the default unsaved")
	ns.SetColor("btn", "steel")
	ns.SetColor("names", "gold")
	ns.ResetLook("colours")
	T.same(db.lookTweaks, { slate = { btn = "steel" } }, "Theme colours reset: this look's alone")
	T.eq(db.questNames, "gold")
	ns.ResetSettings()
	T.ok(db.lookTweaks == nil and db.questNames == nil, "Reset, Everything: every look as it comes")
	T.eq(ns.C.names, "game")
end)
-- a look's change is the next one's too
T.catches("return all and all[key] or nil", "return all and select(2, next(all)) or nil")

T.test("each of the eight kinds is a colour of the player's own, tried and picked, whatever a look's part is called", function()
	local ns = T.Load()
	for _, p in ipairs(ns.Logic.OWN_COLORS) do
		if p.keys then
			local name = p.keys:match("%S+")
			local a, b = name:match("^(%w+)%.(%w+)$")
			local c = a and ns.C[a][b] or ns.C[name]
			local was = rgb(c)
			ns.TryLook(nil, p.key, "93d3ea")
			T.ok(rgb(c) ~= was, p.key .. ": pointed at")
			ns.TryLook()
			T.eq(rgb(c), was, p.key .. ": and left")
			ns.SetColor(p.key, "93d3ea")
			T.ok(rgb(c) ~= was, p.key .. ": picked")
			T.ok(ns.db.lookTweaks.classic.own[p.key], p.key .. ": kept")
			ns.SetColor(p.key, nil)
			T.eq(rgb(c), was, p.key .. ": the theme's own")
			T.eq(ns.db.lookTweaks, nil, p.key)
		end
	end
end)
-- the frame's and the backgrounds' own colours change nothing
T.catches("\tif TWEAK[part] then\n", "\tif PART[part] then\n")

T.test("pointing at a look, or at one part of the one worn: on the log at once, never saved, gone as the pointer leaves", function()
	local ns = T.Load({ db = { schema = 4, look = "slate", lookTweaks = { slate = { btn = "forest" }, wine = { btn = "steel" } } } })
	local worn, wear, n = nil, ns.WearLook, 0
	ns.WearLook = function(o)
		worn, n = o, n + 1
		wear(o)
	end
	local panel = rgb(ns.C.surfMid)
	ns.TryLook("wine")
	T.eq(worn.panel .. " " .. worn.btn, "wine steel", "with what was changed in it")
	T.ok(rgb(ns.C.surfMid) ~= panel, "its colours worn")
	T.eq(ns.Look(), "slate", "not saved")
	ns.TryLook("wine")
	T.eq(n, 1, "the same again: nothing drawn")
	ns.TryLook(nil, "names", "gold")
	T.eq(worn.panel .. " " .. worn.btn .. " " .. worn.names, "slate forest gold", "one part of the look worn")
	T.eq(ns.LookWorn().names, "game", "not saved")
	ns.TryLook()
	T.eq(worn.names, "game", "as it was")
	T.eq(rgb(ns.C.surfMid), panel)
	n = 0
	ns.TryLook()
	T.eq(n, 0, "nothing tried: nothing to put back")
	ns.TryLook("wine")
	ns.SetLook("wine")
	T.eq(CleanQuestLogDB.look, "wine", "a click keeps it")
	n = 0
	ns.TryLook()
	T.eq(n, 0, "and leaving puts nothing back")
	ns.WearLook = wear
end)
-- pointing at a look or a part shows nothing on the log
T.catches("\t\ttried = { key, q and tweaks(key)", "\t\ttried = nil and { key, q and tweaks(key)")

T.test("an error in a colour never stops the login: Game classic instead, the pick still saved", function()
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
	for i, case in ipairs({ { { look = "nope" }, "classic" }, { { look = 5 }, "classic" }, { { look = "classic" }, "classic" },
		{ { look = "slate", lookTweaks = "x" }, "slate" },
		{ { look = "slate", lookTweaks = { slate = { btn = "own", names = "gold", panel = "pine", own = { hardNo = "6aa9ee", line = "86b9d2", zones = "x" } },
			nope = {}, wine = 3, dusk = { btn = "steel" } } }, "slate", { slate = { own = { line = "86b9d2" } }, dusk = { btn = "steel" } } } }) do
		case[1].schema = 4
		local ns = T.Load({ db = case[1] })
		T.eq(ns.Look(), case[2], "case " .. i)
		T.same(ns.db.lookTweaks or {}, case[3] or {}, "case " .. i .. ": what holds, and is not the look's own")
	end
end)

T.test("My mix gone (round 66): an old save has the look it began as, with what of the mix can still be changed", function()
	for i, case in ipairs({ { nil, "classic" }, { "x", "classic" }, { { from = "pine" }, "pine" },
		{ { from = "pine", gold = "ice", panel = "own", own = { panel = "1b2420" }, btn = "own", names = "level", strong = 120 },
			"pine", nil, "level" },
		{ { from = "classic", btn = "steel" }, "classic", { classic = { btn = "steel" } } } }) do
		local ns = T.Load({ db = { schema = 2, look = "mix", lookMix = case[1] } })
		T.eq(ns.Look(), case[2], "case " .. i)
		T.same(ns.db.lookTweaks or {}, case[3] or {}, "case " .. i)
		T.eq(ns.db.questNames, case[4], "case " .. i .. ": its quest names, everywhere now")
		T.eq(ns.db.lookMix, nil)
	end
	local ns = T.Load({ db = { schema = 2, look = "wine", lookMix = { from = "pine", names = "level" } } })
	T.eq(ns.Look(), "wine", "a mix not worn is dropped")
	T.eq(ns.db.lookTweaks, nil)
end)

T.test("the look on the log already is left alone: pointed at, then clicked, one change; the one in use pointed at, none", function()
	T.MockLog()
	local ns = T.Load({ cdb = {} })
	ns.Show()
	ns.ToggleOptions()
	WOW.Advance(1)
	local n, way = 0, ns.LookWay
	ns.LookWay = function(o)
		n = n + 1
		return way(o)
	end
	ns.TryLook(ns.Look())
	ns.TryLook()
	WOW.Advance(1)
	T.eq(n, 0, "the one in use")
	ns.TryLook("wine")
	WOW.Advance(1)
	T.eq(n, 1, "pointed at")
	ns.SetLook("wine")
	WOW.Advance(1)
	T.eq(n, 1, "clicked: it is on already")
	T.eq(CleanQuestLogDB.look, "wine")
	ns.TryLook()
	WOW.Advance(1)
	T.eq(n, 1, "left")
	ns.SetLook("pine")
	T.eq(n, 2, "another")
end)
-- gone over into itself at each click
T.catches("if not (worn and Logic.SameLook(worn, new)) then", "if true then")
