-- edit: Edit mode (UI/Edit/; round 68, the user's go 24 Dec 2026, docs/decisions/edit-mode.md): the switch in the title bar, a
-- click on each part of the log opens its own box, a colour is the same wherever its kind of thing is, Undo, All colours, the
-- game's colour wheel; the log as it was after.

local function open(db, sel, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	if opts.questie ~= false then
		T.FakeQuestie()
	end
	db = db or {}
	db.schema = 3
	db.sortGroups = db.sortGroups or "game" -- the made-up log's own order: where the tests click
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = opts.want or false } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

local function edit(db, view, opts)
	local ns = open(db, nil, opts)
	ns.F.editSwitch:Click()
	WOW.Advance(0.05)
	if view then
		ns.Edit.Show(view)
		WOW.Advance(1)
	end
	return ns
end

-- A log of one zone.
local function ONE(q)
	return q.zone == "Winterspring"
end

-- A region's box on the screen's grid (the cursor's), left, top, right, foot.
local function box(ns, a, b)
	local s = ns.frame:GetEffectiveScale()
	return a:GetLeft() * s, a:GetTop() * s, (b or a):GetRight() * s, (b or a):GetBottom() * s
end

-- What takes a click at x, y: Edit mode's topmost button there.
local function under(ns, x, y)
	local best
	for _, c in ipairs({ ns.F.edit:GetChildren() }) do
		if c:IsVisible() and (c:IsMouseEnabled() or c:IsObjectType("Button")) and c:GetRight() then
			local l, t, r, f = box(ns, c)
			if x >= l and x <= r and y <= t and y >= f and (not best or c:GetFrameLevel() > best:GetFrameLevel()) then
				best = c
			end
		end
	end
	return best
end

-- The nth part with this key (and id) on screen.
local function part(ns, key, nth, id)
	local items, n = ns.Edit.Read()
	nth = nth or 1
	for i = 1, n do
		local it = items[i]
		if it.key == key and (id == nil or it.id == id) then
			nth = nth - 1
			if nth == 0 then
				return it
			end
		end
	end
	T.fail("no part " .. tostring(key))
end

-- The pointer over a part (the start of its words, else its middle), and what is there.
local function point(ns, it)
	local l, t, r, f = box(ns, it.a, it.b)
	WOW.cursorX, WOW.cursorY = (it.high or it.wide) and l + 6 or (l + r) / 2, it.high and select(2, box(ns, it.a)) - 1 or (t + f) / 2
	local b = under(ns, WOW.cursorX, WOW.cursorY)
	if b then
		WOW.RunScript(b, "OnEnter")
	end
	WOW.NextFrame()
	return b
end

local function click(ns, key, nth, id)
	local b = point(ns, part(ns, key, nth, id))
	T.ok(b, "something takes the click on " .. key)
	b:Click()
	WOW.Advance(0.05)
	return ns.Edit.Box()
end

-- The swatches of a box: the row of kind `key`.
local function swatches(ns, key)
	for _, r in ipairs(ns.Opt.controls) do
		if r.p and r.p.key == key and r.list and r:IsVisible() then
			return r
		end
	end
	T.fail("no swatches for " .. key)
end

local function ice(ns, key)
	for _, b in ipairs(swatches(ns, key).list) do
		if b:IsShown() and b.pick.name == "Ice" then
			return b
		end
	end
	T.fail("no Ice")
end

-- A quest's or a step's swatch by what is said of it ("blue"; "default": the theme's own).
local function swatch(ns, key, says)
	for _, b in ipairs(swatches(ns, key).list) do
		if b.says == says then
			return b
		end
	end
	T.fail("no " .. says)
end

-- The first quest in the list that isn't the picked one, and its kind (Logic.QUEST_KINDS).
local function quest(ns)
	local items, n = ns.Edit.Read()
	for i = 1, n do
		local k = ns.Logic.QuestKind(items[i].key)
		if k and k.key ~= "ready" and items[i].id ~= ns.S.sel then
			return items[i], k
		end
	end
	T.fail("no quest to click")
end

local function same(a, b, what)
	for i = 1, 3 do
		T.near(a[i], b[i], 1 / 255, what)
	end
end

-- The same colour, however bright it is drawn.
local function tinted(a, b, what)
	T.near(a[1] / a[3], b[1] / b[3], 0.03, what)
	T.near(a[2] / a[3], b[2] / b[3], 0.03, what)
end

local BLUE = { 0x6a / 255, 0xa9 / 255, 0xee / 255 }

----------------------------------------
-- On and off
----------------------------------------
T.test("the switch: the mode on, its card over the map; off again, and with a fight, the log and the settings", function()
	local ns = open()
	local F = ns.F
	local function is(on, when)
		T.eq(ns.Editing() and true or false, on, when)
		T.eq(ns.Edit.card ~= nil and ns.Edit.card:IsVisible(), on, when .. ": its card")
		T.eq((F.editSwitch.knob:GetPoint(1)), on and "RIGHT" or "LEFT", when .. ": the switch says so")
		T.eq((" " .. table.concat(ns.Running(), " ")):find(" edit mode", 1, true) ~= nil, on, when .. ": at work each frame")
		T.eq((ns.Edit.Box()), nil, when .. ": no box")
	end
	T.ok(F.editSwitch:IsVisible())
	is(false, "the log opens")
	F.editSwitch:Click()
	is(true, "a click")
	ns.Edit.Open(part(ns, "map"))
	T.ok(ns.Edit.Box(), "fixture: a part's box open")
	F.editSwitch:Click()
	is(false, "another")
	F.editSwitch:Click()
	is(true, "on again")
	F.cog:Click()
	T.ok(F.options:IsShown(), "the settings take its place")
	is(false, "the settings")
	F.editSwitch:Click()
	T.ok(not F.options:IsShown(), "and it theirs")
	is(true, "from the settings")
	ns.Hide()
	ns.Show()
	WOW.Advance(0.3)
	is(false, "off with the log")
	F.editSwitch:Click()
	WOW.RunScript(F.editSwitch, "OnEnter")
	T.ok(GameTooltip:IsShown(), "fixture: pointed at")
	WOW.EnterCombat("event-first")
	is(false, "off as a fight starts")
	T.ok(not GameTooltip:IsShown(), "and no word of a click to finish")
	F.editSwitch:Click()
	is(false, "and not on in one")
	WOW.LeaveCombat()
	F.editSwitch:Click()
	is(true, "after it")
end)
-- Edit mode stays on in a fight; off, it is at work all the same, its switch says it is on, or its box comes back with it
T.catches("if ns.Editing() then\n\t\tlayer:Hide()", "if ns.Editing() and not ns.InCombat() then\n\t\tlayer:Hide()")
T.catches("\t\tlooking:Stop()\n\t\tE.Shut()", "\t\tE.Shut()")
T.catches("\t\tlooking:Stop()\n\t\tE.Shut()", "\t\tlooking:Stop()")
T.catches("\t\tns.PaintEditSwitch()\n\t\tGameTooltip_Hide()", "\t\tGameTooltip_Hide()")

T.test("the buttons that are settings already take their own clicks: nothing of Edit mode lies over them", function()
	for _, side in ipairs({ "right", "left" }) do
		for _, view in ipairs({ "list", "steps" }) do
			local ns = edit({ mapSide = side }, view)
			local F = ns.F
			for name, b in pairs({ search = F.searchBtn, all = F.all, ready = F.ready, pin = F.hereSwitch, sort = F.sortButton,
				fold = F.fold, cog = F.cog, lock = F.lock, max = F.maxBtn, close = F.close, switch = F.editSwitch, auto = F.swapAuto }) do
				if b:IsVisible() then
					local l, t, r, f = box(ns, b)
					for _, x in ipairs({ l + 1, (l + r) / 2, r - 1 }) do
						T.ok(not under(ns, x, (t + f) / 2), side .. " " .. view .. ": " .. name)
					end
				end
			end
		end
	end
end)
-- Edit mode takes the clicks of the title bar's own buttons
T.catches('BOTTOMRIGHT", sw, "BOTTOMLEFT', 'BOTTOMRIGHT", F.close, "BOTTOMRIGHT')

----------------------------------------
-- What is clicked, and the box it opens
----------------------------------------
T.test("each part of the log opens its own box, on the map and clear of the card", function()
	local want = { list = { zones = "Zone names", heads = "Zone headings", open = "Open zones", back = "Background", book = "General", path = "Map path", map = "Map", xp = "XP bar", line = "Frame and lines" },
		steps = { stepDone = "Finished steps", stepNow = "Your step", stepNext = "Later steps", zones = "Zone names", page = "Quest page",
			medals = "XP and coins", buttons = "Buttons", path = "Map path" } }
	for _, side in ipairs({ "right", "left" }) do
		for view, parts in pairs(want) do
			local ns = edit({ mapSide = side }, view)
			for _, k in ipairs(view == "list" and ns.Logic.QUEST_KINDS or {}) do -- each kind of quest in the list its own
				local items, n = ns.Edit.Read()
				for i = 1, n do
					parts[k.key] = items[i].key == k.key and k.name or parts[k.key]
				end
			end
			for key, name in pairs(parts) do
				local b, picked
				if key == "back" or key == "map" or key == "open" then -- under other parts: opened as a click on it does
					ns.Edit.Open(part(ns, key))
					b, picked = ns.Edit.Box()
				else
					b, picked = click(ns, key)
				end
				T.ok(b and b:IsVisible(), side .. " " .. view .. " " .. key)
				T.eq(b.title:GetText(), name)
				T.eq(picked.key, key)
				local l, t, r, f = box(ns, b)
				local ml, mt, mr, mf = box(ns, ns.F.mmMap)
				T.ok(l >= ml - 0.01 and r <= mr + 0.01 and t <= mt + 0.01 and f >= mf - 0.01, key .. ": on the map")
				T.ok(t < select(4, box(ns, ns.Edit.card)), key .. ": under the card")
			end
			ns.Edit.Shut()
			T.ok(ns.Edit.Box() == nil)
		end
	end
end)

T.test("the box to choose from, and the example quest when none is open", function()
	local ns = edit(nil, "page")
	T.ok(ns.F.page:IsVisible())
	if ns.ExampleQuest() then
		T.eq(click(ns, "choose").title:GetText(), "Reward choice box")
	end
	ns.F.editSwitch:Click()
	WOW.Advance(1)
	T.eq(ns.SwapView(), "list", "the list again: it was open")
	T.ok(ns.ExampleQuest() == nil)
end)

T.test("every box: the settings page it leads to is there; each setting is one the add-on has", function()
	local ns = open()
	local pages = {}
	for _, p in ipairs(ns.OPTION_PAGES) do
		pages[p.name] = p
	end
	for key, def in pairs(ns.Edit.BOXES) do
		T.ok(pages[def.page], key .. ": its page")
		for _, one in ipairs(def.rows or {}) do
			local spec = ns.Opt.Spec(one)
			T.ok(not (" " .. spec.label .. " "):lower():find(" its? "), spec.label .. ": names its thing")
		end
	end
	ns.F.editSwitch:Click()
	click(ns, "zones").more:Click()
	T.ok(ns.F.options:IsShown() and not ns.Editing(), "More settings")
	T.ok(ns.F.cog.lights[1]:IsShown(), "and the cog lit")
	T.ok(T.SettingRow(ns, "questPad"):IsVisible(), "on the page of the list, at its sizes")
	for key, def in pairs(ns.Edit.BOXES) do
		ns.OpenOptions(def.page, def.part, def.kind)
		local page
		for i, p in ipairs(ns.OPTION_PAGES) do
			page = p.name == def.page and ns.Opt.Win.body.box.leaves[i] or page
		end
		T.ok(page:IsVisible(), key .. ": its page opens")
		T.ok(not def.part or page.box.leaves[def.part]:IsVisible(), key .. ": its part")
	end
end)
-- a box that leads to a part its page hasn't got
T.catches('page = "Theme", part = 3, kind = s.key', 'page = "Theme", part = 4, kind = s.key')

T.test("a box's pictures: four in one row; nine in rows of three, none over another, all inside it", function()
	local ns = edit()
	for _, n in ipairs({ 3, 4, 9 }) do
		local tiles, choices = {}, {}
		for i = 1, n do
			choices[i] = { ns.Logic.TEX_LOOKS[(i - 1) % 3 + 1][1], "Look " .. i }
		end
		local f = ns.Edit.BuildBox(ns.F.edit, { name = "Background", note = "Behind the list", page = "Quest list",
			tiles = { "texList", label = "Look", o = choices, paint = function(b)
				tiles[#tiles + 1] = b
			end } })
		f:SetPoint("TOPLEFT")
		f:Show()
		T.eq(#tiles, n)
		for i, b in ipairs(tiles) do
			T.ok(b:GetLeft() > f:GetLeft() and b:GetRight() < f:GetRight() and b:GetBottom() > f.undo:GetTop(), n .. ": inside, tile " .. i)
			local last = tiles[i - 1]
			T.ok(not last or b:GetLeft() > last:GetRight() or b:GetTop() < last:GetBottom(), n .. ": clear of the one before, tile " .. i)
		end
		T.eq(tiles[1]:GetTop() == tiles[n]:GetTop(), n <= 4, n .. ": one row")
		f:Hide()
	end
end)

T.test("the nine backgrounds: three to a row, whose they are before them; the box over the map, the list on either side, the window small", function()
	for _, at in ipairs({ { "right" }, { "left" }, { "right", 80 }, { "left", 80 } }) do
		local side = at[1]
		local ns = edit({ mapSide = side, scale = at[2] }, nil, { filter = ONE }) -- a short list: its bare panel under the pointer
		T.eq(ns.Setting("scale"), at[2] or 100)
		local f = click(ns, "back")
		local tiles, words = nil, {}
		for _, r in ipairs(ns.Opt.controls) do
			tiles = r:IsVisible() and r.tiles or tiles
		end
		for _, t in ipairs({ f:GetRegions() }) do
			words[t.GetText and t:GetText() or ""] = t
		end
		T.eq(#tiles, 9)
		for i, whose in ipairs(ns.Logic.TEX_SIDES) do
			local b, w = tiles[3 * i - 2], words[whose] or T.fail("no " .. whose)
			T.near((w:GetTop() + w:GetBottom()) / 2, (b:GetTop() + b:GetBottom()) / 2, 0.01, whose .. ": beside its three")
			T.ok(w:GetLeft() + w:GetStringWidth() < b:GetLeft(), whose .. ": clear of them")
		end
		local m, l, t, r, foot = ns.Layout.mmBox.map, box(ns, f)
		local fl, ft = box(ns, ns.frame)
		local s = ns.frame:GetEffectiveScale()
		T.ok(l >= fl + m.x * s and r <= fl + (m.x + m.w) * s and t <= ft - m.y * s and foot >= ft - (m.y + m.h) * s, side .. ": inside the map")
	end
end)
-- a row of backgrounds without its name beside it
T.catches("B.x, top + h / 2, WHITE", "B.x, top, WHITE")

T.test("pointing into the Background box shows the list's own ground, its zones folded; leaving it, the list as it was", function()
	local ns = edit()
	local function rows()
		local open, zones = 0, 0
		for _, r in ipairs(ns.rows) do
			zones = zones + (r.kind == "zone" and 1 or 0)
			open = open + (r.kind == "quest" and 1 or 0)
		end
		return open, zones
	end
	local function over(frame, on)
		WOW.mouseOver[frame] = on or nil
		WOW.RunScript(frame, on and "OnEnter" or "OnLeave")
	end
	local was, zones = rows()
	T.ok(was > 5, "fixture: zones open")
	local f = click(ns, "back")
	T.eq((rows()), was, "opened by a click on the list: as it was")
	over(f, true)
	WOW.Advance(0.6)
	T.eq((rows()), 0, "folded")
	T.eq(select(2, rows()), zones)
	local tiles
	for _, r in ipairs(ns.Opt.controls) do
		tiles = r:IsVisible() and r.tiles or tiles
	end
	WOW.RunScript(f, "OnLeave") -- onto a picture, still over the box
	over(tiles[4], true)
	WOW.Advance(0.6)
	T.eq((rows()), 0, "on a picture too")
	tiles[4]:Click()
	WOW.Advance(0.6)
	T.eq((rows()), 0, "and as it is picked")
	WOW.mouseOver[f] = nil
	over(tiles[4], false)
	WOW.Advance(0.6)
	T.eq((rows()), was, "off the box: the list again")
	over(f, true)
	WOW.Advance(0.6)
	f.shut:Click()
	T.eq((rows()), was, "and as the box shuts")
	T.eq(#ns.errors, 0)
end)
-- a background is picked with the list's zones over it
T.catches("\tif def.peek then\n\t\tK.Peeks(f, def.peek)\n\tend\n", "")

-- Round 74: the same choices as Settings > Quest list.
T.test("the headings' box has the mark's two choices, the one inside a zone its two switches; each on the log at once, and Undo", function()
	local ns = edit({ headText = 16 })
	local function has(key)
		ns.Edit.Open(part(ns, key))
		local f, out = ns.Edit.Box(), {}
		for _, r in ipairs(ns.Opt.controls) do
			if r:IsVisible() and r.spec and r.spec.field then
				out[r.spec.field] = r
				local says = r:GetParent().label
				T.ok(not says or says:GetLeft() + says:GetStringWidth() < r:GetLeft(), r.spec.field .. ": clear of its name")
			end
		end
		return f, out
	end
	local f, on = has("heads")
	T.ok(on.texHeads and on.headMark and on.headMarkAt and on.texHeadsStrong, "the look, the mark, where it goes, the strength")
	local bare = on.texHeads.tiles[4]
	T.ok(bare.name:GetRight() < bare:GetRight(), "Simple's little picture: its name, whole")
	T.near(select(2, bare.name:GetFont()), ns.Type.body * ns.Layout.k, 1e-6, "Simple's picture: one size, whatever the list's")
	on.headMark.segs[2]:Click()
	on.headMarkAt.segs[1]:Click()
	T.eq(ns.db.headMark .. " " .. ns.db.headMarkAt, "word name")
	f.undo:Click()
	T.eq(ns.Setting("headMark") .. " " .. ns.Setting("headMarkAt"), "icon right", "Undo")
	f, on = has("open")
	T.ok(on.openMaps and on.openPics and on.texOpenDark and on.texOpenStrong, "the switches, the darkness, the strength")
	on.openMaps:Click()
	on.openPics:Click()
	T.ok(on.texOpenStrong.cover:IsShown() and not on.texOpenDark.cover:IsShown(), "nothing to be strong")
	f.undo:Click()
	T.ok(ns.Setting("openMaps") and ns.Setting("openPics") and not on.texOpenStrong.cover:IsShown(), "Undo")
end)
-- Simple's little picture as big as the list's text
T.catches("ns.Text(p, B.font, C", "ns.Text(p, L.zone.font, C")

T.test("More settings opens the part that has them: the backgrounds, the headings, the sizes; that kind of quest, that step", function()
	local ns = edit(nil, nil, { filter = ONE })
	local function to(key)
		if not ns.Editing() then
			ns.F.editSwitch:Click()
			WOW.Advance(0.05)
		end
		click(ns, key).more:Click()
		WOW.Advance(0.05)
		local page = ns.Opt.Win.body.box
		local at = page.leaves[page.now]
		return page.defs[page.now].name .. " " .. at.box.defs[at.box.now].name, at.box.leaves[at.box.now]
	end
	T.eq(to("back"), "Quest list Background")
	T.eq(to("heads"), "Quest list Zone headings")
	T.eq(to("zones"), "Quest list Size and spacing")
	ns.F.editSwitch:Click()
	WOW.Advance(0.05)
	local _, k = quest(ns)
	local where, leaf = to(k.key)
	T.eq(where, "Theme Quest names")
	local kinds = leaf.box.leaves[2]
	T.ok(kinds:IsVisible(), "its own colours")
	for _, r in ipairs(kinds.rows) do
		T.eq(r.on, r.k.key == k.key, r.k.key)
	end
	ns.F.editSwitch:Click()
	ns.Edit.Show("steps")
	WOW.Advance(1)
	where, leaf = to("stepDone")
	T.eq(where .. " " .. leaf.row.p.key, "Theme Chain steps stepDone")
end)
-- More settings opens the part without them
T.catches("OpenOptions(def.page, def.part", "OpenOptions(def.page, nil")

T.test("the part under the pointer has its name; the picked one and its kind have a line, cut to their pane", function()
	local ns = edit()
	point(ns, part(ns, "zones", 2))
	T.ok(ns.Edit.tag:IsShown())
	T.eq(ns.Edit.tag.words:GetText(), "Zone names")
	WOW.cursorX, WOW.cursorY = 0, 0
	local _, k = quest(ns)
	local of = 0
	for _, r in ipairs(ns.F.rows) do
		of = of + (r:IsShown() and r.data.q and ns.QuestKind(r.data.q) == k.key and 1 or 0)
	end
	click(ns, k.key)
	T.ok(of > 1 and of < #ns.M.quests, "fixture: some of that kind")
	local list = ns.Edit.Clip("list")
	local whole, faint = 0, 0
	for _, pane in ipairs({ list, ns.Edit.Clip("held") }) do
		for i = 1, pane.used do
			whole = whole + (pane.marks[i].a == 1 and 1 or 0)
			faint = faint + (pane.marks[i].a < 1 and 1 or 0)
		end
	end
	T.ok(whole >= 1 and faint >= 1 and whole + faint <= of + 1, "one whole, the others of its kind faint, no other kind's: " .. whole .. ", " .. faint)
	ns.Edit.Shut()
	WOW.cursorX, WOW.cursorY = 0, 0
	WOW.NextFrame()
	T.eq(list.used, 0, "none once it is shut")
end)

T.test("the chain's own two tabs still work", function()
	local ns = edit(nil, "steps")
	local tabs = ns.F.chainTabs.tabs
	WOW.mouseOver[tabs[2]] = true
	local l, t, r, f = box(ns, tabs[2])
	under(ns, (l + r) / 2, (t + f) / 2):Click()
	WOW.mouseOver[tabs[2]] = nil
	WOW.Advance(0.5)
	T.ok(ns.Edit.Box() == nil and tabs[2].on ~= tabs[1].on, "the other tab, no box")
end)

----------------------------------------
-- Colours
----------------------------------------
T.test("a quest clicked: its kind's number and name, each its own colour; pointing saves nothing; Undo; it stays with its theme", function()
	local ns = edit({ openMaps = false, openPics = false }) -- (on a zone's drawing a dim one is a little brighter: openzone)
	local it, k = quest(ns)
	local box1 = click(ns, k.key, 1, it.id)
	T.eq(box1.title:GetText(), k.name)
	local row = part(ns, k.key, 1, it.id).a:GetParent()
	local function inks()
		return { row.level:GetTextColor() }, { row.title:GetTextColor() }
	end
	local no, name = inks()
	local b = swatch(ns, k.title, "blue")
	WOW.RunScript(b, "OnEnter")
	WOW.Advance(0.6)
	local no2, name2 = inks()
	tinted(name2, BLUE, "its name tried on the log")
	same(no2, no, "not its number")
	T.ok(not ns.LookChanges(), "not kept")
	WOW.RunScript(b, "OnLeave")
	WOW.Advance(0.6)
	same(select(2, inks()), name, "as it was")
	b:Click()
	T.eq(ns.LookChanges().own[k.title], "6aa9ee")
	WOW.Advance(0.6)
	tinted(select(2, inks()), BLUE, "kept")
	T.ok(ns.db.lookTweaks == nil and ns.Edit.Box().save.can, "to be saved")
	ns.Edit.Box().save:Click()
	T.eq(ns.db.lookTweaks.classic.own[k.title], "6aa9ee", "Save colours")
	T.eq(ns.Edit.Box().save.text:GetText() .. tostring(ns.Edit.Box().save.can), "Savedfalse")
	swatch(ns, k.no, "purple"):Click()
	swatch(ns, k.title, "default"):Click()
	T.eq(ns.LookChanges().own[k.title], nil, "the theme's own")
	local f = ns.Edit.Box()
	T.ok(f.undo.can and f.save.can)
	f.undo:Click()
	T.same(ns.LookChanges() or {}, {}, "Undo: as the box found it, before all of it")
	ns.SetOwnColor(k.title, "6aa9ee")
	ns.SaveLook()
	ns.SetLook("wine")
	T.ok(not (ns.LookChanges() and ns.LookChanges().own), "another theme has its own")
	ns.SetLook("classic")
	T.eq(ns.LookChanges().own[k.title], "6aa9ee")
	T.eq(#ns.errors, 0)
end)
-- Undo leaves the colour
T.catches("K.PutBack(f.out, ns.SettingsSince(f.was, f.holds))", "")

T.test("a chain's step clicked: finished ones, yours, later ones, a colour each and what is said under them", function()
	local ns = edit(nil, "steps")
	local C = ns.C
	for key, state in pairs({ stepDone = "done", stepNow = "current", stepNext = "ahead" }) do
		local f = click(ns, key)
		T.eq(#f.specs .. f.specs[1].field, "1chainLine", key)
		swatch(ns, key, "blue"):Click()
		WOW.Advance(0.6)
		same(C.rowTitle[state], BLUE, key)
		local n = 0
		for _, r in ipairs(ns.F.chainRows) do
			local s = r:IsShown() and r.data and r.data.state
			if s and (s == state or state == "ahead" and s ~= "done" and s ~= "current") then
				n = n + 1
				tinted({ r.title:GetTextColor() }, BLUE, key .. ": " .. r.data.title)
			end
		end
		T.ok(n > 0, key .. ": some of them on screen")
		f.undo:Click()
		T.eq(ns.LookChanges(), nil)
	end
	T.eq(#ns.errors, 0)
end)

T.test("Undo puts back a slider and a switch too", function()
	local ns = edit()
	local b = click(ns, "zones")
	local was = ns.db.headText
	for _, spec in ipairs(b.specs) do
		local v = spec.max
		if spec.field == "zoneHigh" then
			v = false
		end
		ns.Opt.Pick(spec, v)
	end
	ns.Opt.Refresh()
	T.eq(ns.Setting("zoneHigh"), false)
	T.ok(b.undo.can)
	ns.KeepSettings({ zoneFirst = true }) -- the pin over the list, clicked meanwhile
	local draw, n = ns.RenderList, 0
	ns.RenderList = function(...)
		n = n + 1
		return draw(...)
	end
	b.undo:Click()
	T.eq(ns.Setting("zoneHigh"), true)
	T.eq(ns.db.headText, was)
	T.eq(n, 1, "both, and the list drawn once")
	T.eq(ns.Setting("zoneFirst"), true, "what isn't the box's stays")
	T.ok(not b.undo.can)
	ns.ToggleOptions()
	T.eq(ns.Opt.CanUndo(), false, "the settings have nothing of it to take back")
	T.eq(#ns.errors, 0)
end)
-- a box's Undo takes back what was done beside it
T.catches("(not only or only[field]) and", "")

T.test("a colour picked in a box is the settings' last change too: their Undo takes it back", function()
	local ns = edit()
	click(ns, "zones")
	ice(ns, "zones"):Click()
	T.eq(ns.LookChanges().own.zones, "9fd0ea")
	ns.ToggleOptions()
	T.eq(ns.Opt.CanUndo(), true)
	ns.F.options.undo:Click()
	T.eq(ns.LookChanges(), nil)
	T.eq(ns.Opt.CanUndo(), false)
end)
-- the settings know nothing of it
T.catches("K.Kept()\n\t\tK.Change({}, function()", "K.Kept()\n\t\t;(function(_, fn) fn() end)({}, function()")

T.test("Highlight current zone off: your zone's name as the others', in the list and the chain", function()
	WOW.place = { real = "Winterspring" }
	local ns = edit({ zoneFirst = true })
	local function name()
		for _, row in ipairs(ns.F.listHeld.rows) do
			if row:IsShown() and row.data and row.data.kind == "zone" then
				return { row.name:GetTextColor() }
			end
		end
	end
	same(name(), ns.C.hereName, "gold")
	ns.KeepSettings({ zoneHigh = false })
	same(name(), ns.C.zone, "as the others")
	ns.Edit.Show("steps")
	WOW.Advance(1)
	for _, h in ipairs(ns.F.chainHeads) do
		if h:IsShown() and h.state == "cur" then
			same({ h.name:GetTextColor() }, ns.C.zone, "the chain's too")
		end
	end
end)

T.test("All colours: eight kinds, one open at a time, the quests' first, which leads to the settings; Reset asks first", function()
	local ns = edit()
	ns.Edit.card.all.part:Click()
	local b = ns.Edit.Box()
	T.eq(b.title:GetText(), "All colours")
	T.eq(#b.rows, 9)
	b.rows[2]:Click()
	b.rows[3]:Click()
	T.ok(not b.rows[2].swatches:IsShown() and b.rows[3].swatches:IsShown(), "one at a time")
	T.eq(b.rows[2].p.key .. " " .. b.rows[3].p.key, "zones words")
	T.eq(b.rows[3].says:GetText(), "Theme's own")
	T.ok(not b.more.can, "nothing to go back from")
	ice(ns, "words"):Click()
	T.ok(ns.LookChanges().own.words)
	b.rows[3]:Click()
	T.ok(b.rows[3].says:IsShown() and not b.rows[4].says:IsShown(), "shut, a changed one still says so")
	T.eq(b.rows[3].says:GetText(), "Ice")
	b.more:Click()
	T.ok(ns.LookChanges(), "asked first")
	T.eq(b.more.text:GetText(), "Click again to reset")
	b.more:Click()
	T.ok(not b.rows[3].says:IsShown() and b.more.text:GetText() == "Back to defaults")
	T.ok(ns.LookChanges() == nil, "the theme as it comes")
	b.undo:Click()
	T.ok(ns.LookChanges() == nil, "as it was opened")
	ns.Edit.card.all.part:Click()
	T.ok(ns.Edit.Box() == nil, "the same button shuts it")
	-- the quests' row: their colours in the settings
	ns.Edit.card.all.part:Click()
	b = ns.Edit.Box()
	T.eq(b.rows[1].p.name, "Quest colours")
	T.ok(not b.rows[1].says:IsShown(), "the theme's own")
	ns.SetOwnColor("stepNow", "6aa9ee")
	ns.Opt.Refresh()
	T.eq(b.rows[1].says:IsShown() and b.rows[1].says:GetText(), "Changed", "a step's too")
	b.rows[1]:Click()
	WOW.Advance(1)
	T.ok(ns.F.options:IsShown() and not ns.Editing(), "to the settings")
	local names = ns.Opt.Win.body.box.leaves[2].box
	T.ok(names.now == 2 and names.leaves[2].box.now == 2, "Theme, Quest names, the kinds")
	T.eq(#ns.errors, 0)
end)

T.test("All colours stays open from the list to a quest to its chain; a part's own box goes with its part", function()
	local ns = edit()
	ns.Edit.card.all.part:Click()
	local b = ns.Edit.Box()
	b.rows[5]:Click()
	for i, view in ipairs({ "page", "page", "list" }) do
		ns.Edit.card.parts[i % 3 + 1]:Click()
		WOW.Advance(1)
		T.eq(ns.SwapView(), view)
		T.ok(ns.Edit.Box() == b and b:IsShown() and b.rows[5].swatches:IsShown(), "still there " .. i)
		T.ok(ns.Edit.card.all.part.on, "and lit " .. i)
	end
	ice(ns, (b.rows[3]:Click() or b.rows[3].p.key)):Click()
	T.ok(b.undo.can)
	ns.Edit.Shut()
	click(ns, "zones")
	ns.Edit.card.parts[2]:Click()
	WOW.Advance(1)
	T.eq(ns.Edit.Box(), nil)
	T.eq(#ns.errors, 0)
end)
-- All colours shuts as you look at a quest
T.catches("if shown ~= boxes.all ", "if shown ")

T.test("every swatch of every kind, pointed at and clicked: its name over it, its colour worn, the theme's own first and no other like it", function()
	local ns = edit()
	for _, look in ipairs({ "classic", "midnight", "wine", "quiet" }) do
		ns.SetLook(look)
		ns.Edit.OpenAll()
		local b = ns.Edit.Box()
		for i = 2, #b.rows do -- (the first is the quests': test_pagetheme.lua)
			local r = b.rows[i]
			r:Click()
			local row, seen, n = r.swatches, {}, 0
			for i, s in ipairs(row.list) do
				if s:IsShown() then
					n = n + 1
					local name = s.pick.name
					T.ok(not seen[name], look .. ": two called " .. name)
					seen[name] = true
					WOW.RunScript(s, "OnEnter")
					T.eq(r.says:GetText(), name, "pointed at")
					s:Click()
					T.ok(row.at == i and s.on, look .. " " .. r.p.key .. ": " .. name .. " worn")
					T.eq(ns.LookChanged(look), i > 1, look .. " " .. r.p.key .. " " .. name)
					WOW.RunScript(s, "OnLeave")
				end
			end
			T.ok(row.list[1].pick.first and seen["Theme's own"], "the theme's own first")
			T.ok(n >= 6, look .. " " .. r.p.key .. ": only " .. n)
			row.list[1]:Click()
			T.ok(not ns.LookChanged(look), r.p.key .. ": the theme's own again")
		end
		ns.Edit.Shut()
	end
	T.eq(#ns.errors, 0)
end)

T.test("where the list fades out there is no quest to click, but its background", function()
	local ns = edit()
	T.ok(ns.F.listFade:IsShown(), "more below")
	local l, _, r, f = box(ns, ns.F.listArea)
	WOW.cursorX, WOW.cursorY = (l + r) / 2, f + 4
	T.eq((ns.Edit.Read() and ns.Edit.Under() or {}).key, "back")
	local clip = ns.Edit.Clip("list")
	T.ok(clip:GetBottom() > ns.F.listArea:GetBottom() + 5 and clip:GetTop() == ns.F.listArea:GetTop() - ns.U(select(4, ns.ListPane())), "nor outlined")
end)

T.test("Your own: the game's wheel; the log follows it, Cancel puts back what was there", function()
	local ns = edit()
	local rgb = { 1, 1, 1 }
	local wheel = CreateFrame("Frame")
	ColorPickerFrame = wheel
	function wheel:GetColorRGB()
		return rgb[1], rgb[2], rgb[3]
	end
	function wheel:SetupColorPickerAndShow(info)
		self.info, self.swatchFunc = info, info.swatchFunc
		rgb = { info.r, info.g, info.b }
		self:Show()
		info.swatchFunc()
	end
	click(ns, "zones")
	ice(ns, "zones"):Click()
	local row = swatches(ns, "zones")
	row.own:Click()
	WOW.NextFrame()
	T.eq(ns.LookChanges().own.zones, "9fd0ea", "opening it changes nothing")
	rgb = { 1, 0, 1 }
	wheel.swatchFunc()
	T.eq(ns.LookChanges().own.zones, "9fd0ea", "once a frame")
	WOW.NextFrame()
	T.eq(ns.LookChanges().own.zones, "ff00ff")
	T.ok(row.at == nil, "none of the swatches")
	wheel.info.cancelFunc()
	T.eq(ns.LookChanges().own.zones, "9fd0ea", "Cancel")
	row.own:Click()
	rgb = { 0, 1, 1 }
	wheel.swatchFunc()
	WOW.NextFrame()
	ns.Edit.Shut()
	T.ok(not wheel:IsShown(), "it goes with the box")
	T.eq(ns.LookChanges().own.zones, "00ffff", "its colour kept")
	-- a quest's: More...
	local it, k = quest(ns)
	click(ns, k.key, 1, it.id)
	row = swatches(ns, k.no)
	row.more:Click()
	rgb = { 1, 0, 1 }
	wheel.swatchFunc()
	WOW.NextFrame()
	T.eq(ns.LookChanges().own[k.no], "ff00ff")
	for _, b in ipairs(row.list) do
		T.ok(not b.on, "none of the ten")
	end
	swatches(ns, k.title).list[2]:Click()
	T.ok(not wheel:IsShown(), "another colour picked: it goes")
	T.eq(ns.LookChanges().own[k.no], "ff00ff", "its colour stays")
	ColorPickerFrame = nil
end)

----------------------------------------
-- What the log shows
----------------------------------------
T.test("the list, a quest and a chain to click in; after, the log as the player left it, nothing saved", function()
	local ns = open(nil, 6184)
	ns.KeepSettings({ autoChain = false })
	ns.F.editSwitch:Click()
	local card = ns.Edit.card
	for i, want in ipairs({ "list", "page", "page" }) do
		card.parts[i]:Click()
		WOW.Advance(1)
		T.eq(ns.SwapView(), want, "view " .. i)
		T.ok(card.parts[i].on, "lit " .. i)
	end
	T.ok(ns.DrawerIsOpen(), "the chain open")
	ns.F.editSwitch:Click()
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. tostring(ns.DrawerIsOpen()), "list false")
	T.eq(ns.cdb.selected, 6184)
	T.eq(ns.cdb.drawerWant, false)
end)
-- Edit mode's own view of the log is kept as the player's
T.catches("K.ShowLog(nil) -- the log as the player left it\n\t\tns", "ns")

T.test("the log shut in Edit mode on a chain of the player's: theirs, open over the list, stays saved so", function()
	local ns = open(nil, 6184)
	ns.KeepSettings({ autoChain = false })
	ns.ShowChain()
	T.eq(ns.SwapView() .. " " .. tostring(ns.DrawerIsOpen()) .. " " .. tostring(ns.cdb.drawerWant), "list true true", "fixture")
	ns.F.editSwitch:Click()
	ns.Edit.card.parts[3]:Click()
	WOW.Advance(1)
	T.ok(not ns.ExampleChain() and ns.SwapView() == "page" and ns.DrawerIsOpen(), "fixture: a chain of their own to click in")
	ns.F.close:Click()
	WOW.Advance(1)
	T.eq(ns.cdb.drawerWant, true)
	ns.Show()
	WOW.Advance(1)
	T.eq(ns.SwapView() .. " " .. tostring(ns.DrawerIsOpen()), "list true")
	T.eq(#ns.errors, 0)
end)
-- shut as Edit mode shows it, not as the player left it
T.catches("\tns.Lend(nil)\n", "")

T.test("without Questie: no chain to show, its icons' choice greyed; an empty log: no error", function()
	local ns = edit(nil, nil, { questie = false })
	local chain = ns.Edit.card.parts[3]
	T.eq(chain.why, "Load Questie to use this")
	chain:Click()
	T.eq(ns.SwapView(), "list")
	ns.Edit.Open(part(ns, "map"))
	ns = edit(nil, nil, { filter = function()
		return false
	end })
	WOW.Advance(0.1)
	T.eq(ns.Edit.card.parts[3].why, nil, "a chain to click all the same: the example")
	ns.Edit.Show("page")
	WOW.Advance(1)
	click(ns, "page")
	T.eq(#ns.errors, 0)
end)

T.test("from Edit mode to the settings and back: what the one opened shows of the log, not what the other put back as it went", function()
	for _, nested in ipairs({ "after", "at once" }) do
		WOW.nested = nested
		local ns = open()
		ns.SetListHidden(true)
		ns.F.editSwitch:Click()
		WOW.Advance(1)
		ns.OpenOptions("Quest chain")
		WOW.Advance(1)
		T.ok(not ns.Editing() and ns.F.options:IsVisible(), nested .. ": the settings")
		T.ok(ns.ExampleChain() and ns.DrawerIsOpen(), nested .. ": the example their page is about")
		ns.F.editSwitch:Click()
		WOW.Advance(1)
		T.ok(ns.Editing() and not ns.F.options:IsShown(), nested .. ": Edit mode")
		T.ok(not ns.ListHidden() and not ns.ExampleChain(), nested .. ": the list out to be clicked")
		ns.F.editSwitch:Click()
		WOW.Advance(1)
		T.ok(ns.ListHidden() and not ns.ExampleQuest(), nested .. ": the log as the player left it")
	end
end)
-- the one going puts the log back over what the one coming shows
T.catches("\t\tfinish() -- before what", "\t\t-- before what")
T.catches("\t\tK.Win.Shut()\n", "\t\tF.options:Hide()\n")

T.test("a hidden list comes out to be clicked, and goes again", function()
	local ns = open()
	ns.SetListHidden(true)
	WOW.Advance(1)
	ns.F.editSwitch:Click()
	WOW.Advance(1)
	T.ok(ns.Editing() and ns.F.list:IsVisible() and not ns.ListHidden(), "out")
	ns.F.editSwitch:Click()
	WOW.Advance(1)
	T.ok(ns.ListHidden(), "away again")
	-- and as the log is closed with the mode, or the settings, still on
	for name, open2 in pairs({ edit = function()
		ns.F.editSwitch:Click()
	end, settings = function()
		ns.OpenOptions("Quest list")
	end }) do
		open2()
		WOW.Advance(1)
		T.ok(not ns.ListHidden(), name .. ": out")
		ns.F.close:Click()
		WOW.Advance(1)
		T.ok(ns.ListHidden(), name .. ": closed with it, away")
		ns.Show()
		WOW.Advance(1)
		T.ok(ns.ListHidden() and not ns.F.list:IsVisible(), name .. ": and as it opens again")
	end
	T.eq(#ns.errors, 0)
end)
-- a hidden list is back for good once the log is closed in Edit mode
T.catches("ns.ShutSwapWithWindow() -- it reopens on the list\n\t\tns.SettleList()", "ns.ShutSwapWithWindow() -- it reopens on the list")

T.test("a hidden list out for the settings is never saved so: a /reload meanwhile finds it hidden; the player's own arrow, or a quest opened, is", function()
	local ns = open({ listHidden = true })
	ns.OpenOptions("Quest list")
	WOW.Advance(1)
	T.ok(ns.F.list:IsVisible(), "out")
	T.eq(ns.db.listHidden, true, "for as long as they are open")
	ns.F.options:Hide()
	WOW.Advance(1)
	T.ok(ns.ListHidden() and not ns.F.list:IsVisible(), "away again")
	-- hidden from the arrow while they are open: the player's own
	ns = open()
	ns.OpenOptions("Quest list")
	WOW.Advance(1)
	ns.F.listToggle:Click()
	T.eq(ns.db.listHidden, true, "hidden from its arrow: saved")
	ns.F.options:Hide()
	WOW.Advance(1)
	T.ok(ns.ListHidden(), "and stays")
	-- a quest opened on the list that is out, or beside a page: it is back for good, as any quest opened brings it
	for _, name in ipairs({ "Quest list", "Quest page" }) do
		ns = open({ listHidden = true })
		ns.OpenOptions(name)
		WOW.Advance(1)
		ns.PickQuest(3509)
		WOW.Advance(1)
		ns.F.options:Hide()
		WOW.Advance(1)
		T.ok(not ns.ListHidden() and ns.F.page:IsVisible(), "its page")
		T.eq(ns.db.listHidden, nil, "saved")
		T.eq(#ns.errors, 0)
	end
end)
-- the settings' own view of the log is saved as the player's
T.catches("\t\tv.out = true\n", "\t\tv.out = true\n\t\tns.SaveListHidden(false)\n")
-- a quest opened while the settings are open leaves the list hidden after
T.catches("\tns.SaveListHidden(ns.ListHidden())\n", "")
