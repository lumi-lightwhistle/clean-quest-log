-- optionsview: what the log shows beside the settings window (UI/Options/OptionsShow.lua; round 66, the user's picks 23 Dec
-- 2026, docs/decisions/settings.md): Quest list the list, Quest page an example quest (UI/Page/PageExample.lua), Quest chain a
-- quest that has one; at once, nothing saved, the player's own view back after. And the two pages of pictures: Theme (its
-- corners, a part of the worn one changed under them) and Quest list.

local function open(db, sel, opts)
	opts = opts or {}
	T.MockLog(opts.filter)
	T.FakeQuestie()
	if db then
		db.schema = 3
	end
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = opts.want or false } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

-- What the settings do comes softly, some of it after a rest (Core/Motion.lua): by then it is there.
local SOON = 0.6

local function page(ns, name)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	for i, P in ipairs(ns.OPTION_PAGES) do
		if P.name == name then
			local tab = ns.F.options.tabs[i]
			local b = tab:IsVisible() and tab or ns.F.options.nav[i]
			b:Click()
			WOW.Advance(SOON)
			return
		end
	end
	T.fail("no page " .. name)
end

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function tile(r, v)
	for _, b in ipairs(r.tiles) do
		if b.value == v then
			return b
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

-- What the log shows: the view, the quest, whether the chain is open.
local function view(ns)
	return ns.SwapView() .. " " .. tostring(ns.S.sel) .. (ns.DrawerIsOpen() and " chain" or "")
end

----------------------------------------
-- Beside each page
----------------------------------------
T.test("from a quest's page: Quest list shows the list, the others go back to the quest; shut, all as it was, nothing saved", function()
	local ns = open()
	ns.SetAutoChain(false)
	ns.OpenSwap()
	WOW.Advance(1)
	local own = view(ns)
	T.eq(own, "page 6184")
	page(ns, "General")
	T.eq(view(ns), own, "General leaves it as it is")
	page(ns, "Quest list")
	T.eq(view(ns), "list 6184")
	page(ns, "Theme")
	T.eq(view(ns), own, "back")
	page(ns, "Quest chain")
	page(ns, "Quest list")
	ns.F.options:Hide()
	T.eq(view(ns), own, "shut: as it was")
	T.eq(ns.cdb.selected .. " " .. tostring(ns.cdb.drawerWant), "6184 false", "nothing saved")
	T.eq(#ns.errors, 0)
end)

T.test("Quest page: an example quest with everything a quest can give; its buttons off; the player's own comes back", function()
	local ns = open()
	ns.SetAutoChain(false)
	ns.OpenSwap()
	WOW.Advance(1)
	local B, F = ns.F.pageBlocks, ns.F
	local title = B.title:GetText()
	page(ns, "Quest page")
	T.eq(B.title:GetText(), "Example quest")
	T.eq(ns.S.sel, 6184, "the player's own stays the selected one")
	T.ok(F.rwPin.B.groups[1].back[1]:IsVisible(), "a box to choose from")
	for _, b in ipairs({ F.abandon, F.track, F.share }) do
		T.eq(b:IsEnabled(), false, "its buttons off")
	end
	-- the box's strength seen on it, the medallion on and off
	local box = row(ns, "Reward choice box")
	WOW.RunScript(box, "OnMouseWheel", 1)
	WOW.Advance(SOON)
	T.eq(ns.Tex("choose", "strong"), 130)
	local function medals()
		local n = 0
		for _, m in ipairs(F.rwPin.B.medals) do
			n = n + (m:IsShown() and 1 or 0)
		end
		return n
	end
	T.eq(medals(), 2, "its XP and coins")
	row(ns, "Show reputation medallion"):Click()
	T.eq(medals(), 3, "the reputation beside them, at once")
	T.ok(F.rwPin.B.medals[3]:GetAlpha() < 0.1, "coming")
	WOW.Advance(SOON)
	T.eq(F.rwPin.B.medals[3]:GetAlpha(), 1, "there")
	page(ns, "General")
	T.eq(B.title:GetText(), title, "back")
	T.ok(F.abandon:IsEnabled())
	page(ns, "Quest page")
	ns.Hide()
	ns.Show()
	WOW.Advance(1)
	T.ok(ns.ExampleQuest() == nil, "the log shut on it: gone")
	T.eq(#ns.errors, 0)
end)

T.test("an example quest with nothing selected, and with an empty log: no error", function()
	for _, none in ipairs({ false, true }) do
		local ns = open(nil, 1, { filter = none and function()
			return false
		end or nil })
		page(ns, "Quest page")
		T.eq(ns.F.pageBlocks.title:GetText(), "Example quest")
		for _, P in ipairs(ns.OPTION_PAGES) do
			page(ns, P.name)
		end
		ns.F.options:Hide()
		T.eq(#ns.errors, 0)
	end
end)

T.test("Quest chain: a quest's chain open, the selected one's if it has one; tries show on it; Auto-open opens and shuts it", function()
	local ns = open()
	page(ns, "Quest chain")
	T.eq(view(ns), "page 6184 chain")
	T.eq(ns.F.drawerChain.id or 6184, 6184)
	-- the steps clear of the strip: the room at the foot is the settings'
	local strip = select(2, WOW.AbsRect(ns.F.options))
	local _, _, _, foot = WOW.AbsRect(ns.F.drawer)
	T.ok(foot >= strip - 1e-3, "over the strip")
	local where = row(ns, "Chain position")
	enter(T.Choice(where, "Left side"))
	T.eq(ns.MapChain(), "far", "tried")
	T.ok(ns.DrawerIsOpen(), "the chain with it")
	leave(T.Choice(where, "Left side"))
	T.eq(ns.MapChain(), "near")
	T.eq(ns.db.mapChain, nil)
	local auto = row(ns, "Auto-open chains")
	auto:Click()
	WOW.Advance(1)
	T.eq(view(ns), "page 6184", "off: as a quest opened would be")
	auto:Click()
	WOW.Advance(1)
	T.eq(view(ns), "page 6184 chain")
	page(ns, "General")
	T.eq(view(ns), "list 6184", "the player's list again")
	-- a selected quest with no chain: the first that has one is shown, the player's comes back
	local other
	for _, q in ipairs(ns.M.quests) do
		other = other or not ns.Questie.HasChain(q.id) and q.id or nil
	end
	T.ok(other, "fixture")
	ns.SelectQuest(other)
	page(ns, "Quest chain")
	T.ok(ns.S.sel ~= other and ns.Questie.HasChain(ns.S.sel) and ns.DrawerIsOpen(), "one that has a chain")
	T.eq(ns.cdb.selected, other, "not saved as the player's")
	ns.F.options:Hide()
	T.eq(ns.S.sel, other)
end)

T.test("Map: the map clear of an open chain; the chain as it was after, nothing saved", function()
	local ns = open(nil, nil, { want = true })
	ns.OpenSwap()
	WOW.Advance(1)
	local own = view(ns)
	T.eq(own, "page 6184 chain")
	page(ns, "Map")
	T.eq(view(ns), "page 6184", "the map clear")
	ns.F.options:Hide()
	T.eq(view(ns), own, "the chain again")
	T.eq(ns.cdb.selected .. " " .. tostring(ns.cdb.drawerWant), "6184 true", "nothing saved")
end)

T.test("a quest picked on the log while a page shows its own view: that is the player's view now", function()
	local ns = open()
	page(ns, "Quest list")
	ns.PickQuest(3509)
	WOW.Advance(1)
	ns.F.options:Hide()
	WOW.Advance(1)
	T.eq(ns.S.sel, 3509)
	T.eq(ns.SwapView(), "page", "still on it")
end)

T.test("pointing at the list's ground or its foot clears the list; at a zone's or a quest's sizes, opens a zone; then as it was", function()
	local ns = open()
	page(ns, "Quest list")
	local function quests()
		local n = 0
		for _, r in ipairs(ns.rows) do
			n = n + (r.kind == "quest" and 1 or 0)
		end
		return n
	end
	local all = quests()
	T.ok(all > 5, "fixture")
	local back = row(ns, "Background")
	enter(back.tiles[1])
	T.ok(quests() < all, "zones folded, so the ground shows")
	T.eq(next(ns.cdb.closed), nil, "not the player's own folds")
	leave(back.tiles[1])
	WOW.RunScript(back.tiles[1]:GetParent(), "OnLeave")
	WOW.Advance(0.05)
	T.eq(quests(), all)
	for _, zone in ipairs(ns.M.zones) do
		ns.cdb.closed[zone] = true
	end
	ns.RenderList()
	T.eq(quests(), 0, "fixture: every zone folded")
	T.Choice(row(ns, "Tab"), "Size and order"):Click()
	enter(row(ns, "Gap between quests"))
	T.ok(quests() > 0, "a zone open to see it on")
	leave(row(ns, "Gap between quests"))
	WOW.RunScript(row(ns, "Gap between quests"):GetParent(), "OnLeave")
	WOW.Advance(0.05)
	T.eq(quests(), 0)
end)

----------------------------------------
-- Theme
----------------------------------------
T.test("Theme: ten corners of the window, five to a line, a name under each; a click wears one; three rows change it, each kept with it", function()
	local ns = open()
	page(ns, "Theme")
	local themes, change, P = row(ns, "Theme"), row(ns, "Change"), nil
	P = change:GetParent()
	T.eq(#themes.tiles, 10)
	for i, b in ipairs(themes.tiles) do
		T.near(b.name:GetLeft() + b.name:GetWidth() / 2, b:GetLeft() + b:GetWidth() / 2, 0.01, b.value .. ": its name in the middle")
		T.ok(b.name:GetTop() < b:GetBottom(), b.value .. ": under it")
		T.near(b:GetTop(), themes.tiles[i < 6 and 1 or 6]:GetTop(), 0.01, b.value .. ": in its line")
	end
	T.ok(tile(themes, "classic").on)
	enter(tile(themes, "midnight"))
	T.eq(ns.Look(), "classic", "tried, not saved")
	leave(tile(themes, "midnight"))
	tile(themes, "midnight"):Click()
	T.eq(ns.db.look, "midnight")
	T.ok(tile(themes, "midnight").on and not tile(themes, "classic").on)
	T.eq(P.cap:GetText(), "CHANGE MIDNIGHT")
	local names, green, btn = row(ns, "Quest names"), row(ns, "Completed"), row(ns, "Buttons")
	T.eq(#green.tiles .. " " .. #btn.tiles, "6 8")
	local soft, level = T.Choice(names, "Softer"), T.Choice(names, "Level only")
	T.ok(soft.on and not level.on, "Midnight's own names lit")
	T.ok(not P.save:IsShown() and not P.back:IsShown(), "nothing changed: neither button")
	enter(level)
	T.eq(ns.LookWorn().names, "soft", "tried, not saved")
	leave(level)
	level:Click()
	T.ok(ns.db.lookTweaks == nil and P.save:IsShown() and P.save.can and P.back:IsShown(), "worn, not saved: both buttons")
	P.save:Click()
	T.eq(P.save.text:GetText(), "Saved")
	T.ok(P.save:IsShown() and not P.save.can)
	T.same(ns.db.lookTweaks, { midnight = { names = "level" } })
	T.ok(level.on and not soft.on)
	tile(btn, "forest"):Click()
	T.eq(P.save.text:GetText(), "Save colours")
	P.save:Click()
	T.same(ns.db.lookTweaks.midnight, { names = "level", btn = "forest" }, "the names' change kept beside it")
	local mine = tile(themes, "midnight")
	T.ok(not mine.dot:IsShown(), "in use: its buttons say so")
	tile(themes, "wine"):Click()
	T.ok(mine.dot:IsShown() and not tile(themes, "wine").dot:IsShown(), "not in use: a dot by its name")
	T.ok(not P.save:IsShown() and not P.back:IsShown(), "Wine as it comes")
	mine:Click()
	T.ok(P.back:IsShown() and not P.save:IsShown(), "changed, all of it saved")
	P.back:Click()
	T.ok(ns.db.lookTweaks and P.back.text:GetText() == "Click again to reset", "asked first")
	P.back:Click()
	T.eq(ns.db.lookTweaks, nil, "Back to defaults")
	T.ok(not P.back:IsShown() and not P.save:IsShown())
	T.eq(#ns.errors, 0)
end)

T.test("Theme's rows: their choices end together; a small picture is painted in its choice, its words in the middle; the note names it", function()
	local ns = open()
	page(ns, "Theme")
	local names, green, btn = row(ns, "Quest names"), row(ns, "Completed"), row(ns, "Buttons")
	local edge = ns.Opt.P(ns.Layout.opt.tile.edge)
	for _, g in ipairs({ green, btn }) do
		local first, last = g.tiles[1], g.tiles[#g.tiles]
		T.near(first:GetLeft() - edge, names:GetLeft(), 0.01, "from the same place")
		T.near(last:GetRight() + edge, names:GetRight(), 0.01, "to the same place")
		T.near(first:GetTop() - first:GetBottom() + 2 * edge, names:GetTop() - names:GetBottom(), 0.01, "as high")
	end
	local seen = {}
	for _, b in ipairs(green.tiles) do
		local words, bar
		for _, t in ipairs({ b.pic:GetRegions() }) do
			if t:IsObjectType("FontString") then
				words = t
			elseif t:GetPoint(1) == "LEFT" then
				bar = t
			end
		end
		local l, r = words:GetLeft() - b:GetLeft(), b:GetRight() - bar:GetRight()
		T.near(l, r, 0.01, b.value .. ": in the middle")
		local c = ("%.3f %.3f %.3f"):format(words:GetTextColor()) .. " " .. ("%.3f %.3f %.3f"):format(unpack(bar._colorTex))
		T.ok(not seen[c], b.value .. ": like no other")
		seen[c] = true
	end
	local r = btn:GetParent()
	T.eq(r.note:GetText(), "Back, Track and others")
	enter(tile(btn, "forest"))
	T.eq(r.note:GetText(), "Forest", "pointed at: its name")
	leave(tile(btn, "forest"))
	T.eq(r.note:GetText(), "Back, Track and others")
end)

T.test("Theme: another one asks first while there are colours that aren't saved: cancel, save them, or let them go", function()
	local ns = open()
	page(ns, "Theme")
	local themes = row(ns, "Theme")
	local function pick(key)
		enter(tile(themes, key))
		tile(themes, key):Click()
		leave(tile(themes, key))
		return ns.Opt.ThemeAsked()
	end
	T.ok(not pick("wine") and ns.Look() == "wine", "nothing to lose: no question")
	ns.SetOwnColor("zones", "9fd0ea")
	T.ok(not pick("wine"), "the one worn")
	local ask = pick("midnight")
	T.ok(ask and ns.Look() == "wine" and ns.LookUnsaved(), "asked, nothing lost")
	T.eq(ask.title:GetText(), "Switch to Midnight?")
	T.eq(ask.line:GetText(), "Your new colours in Wine aren't saved")
	ask.stay:Click()
	WOW.Advance(SOON)
	T.ok(not ask:IsShown() and not ns.Opt.ThemeAsked() and ns.Look() == "wine" and ns.LookChanges().own.zones == "9fd0ea", "Cancel")
	T.near(ns.C.zone[1], 0x9f / 255, 0.01, "the log as it was, not the one asked about")
	enter(tile(themes, "dusk")) -- under the button just clicked
	WOW.Advance(0.1)
	T.near(ns.C.zone[1], 0x9f / 255, 0.01, "nor the one that lay under the question")
	WOW.cursorX = (WOW.cursorX or 0) + 3
	WOW.Advance(0.1)
	T.ok(math.abs(ns.C.zone[1] - 0x9f / 255) > 0.02, "until the pointer moves on it")
	leave(tile(themes, "dusk"))
	WOW.Advance(0.1)
	T.near(ns.C.zone[1], 0x9f / 255, 0.01)
	pick("midnight").save:Click()
	T.ok(not ns.Opt.ThemeAsked() and ns.Look() == "midnight" and not ns.LookUnsaved(), "saved, then the other")
	T.eq(ns.db.lookTweaks.wine.own.zones, "9fd0ea")
	T.ok(not pick("wine") and ns.LookChanges().own.zones == "9fd0ea", "they are back with their theme")
	ns.SetOwnColor("zones", "ffffff")
	pick("classic").drop:Click()
	T.eq(ns.Look(), "classic")
	T.eq(ns.db.lookTweaks.wine.own.zones, "9fd0ea", "what was saved before stays")
	ns.SetOwnColor("zones", "ffffff")
	pick("wine")
	ns.F.options:Hide()
	ns.ToggleOptions()
	page(ns, "Theme")
	T.ok(not ns.Opt.ThemeAsked() and ns.Look() == "classic" and ns.LookUnsaved(), "shut unanswered: as Cancel")
	T.eq(#ns.errors, 0)
end)

T.test("One colour is offered only where the theme's gold can be told from Level only's cream, or it is picked", function()
	local ns = open()
	page(ns, "Theme")
	local names, themes = row(ns, "Quest names"), row(ns, "Theme")
	local function offered()
		local x, all = names:GetLeft(), T.Choice(names, "One colour"):IsShown()
		for _, b in ipairs(names.segs) do
			if b:IsShown() then
				T.near(b:GetLeft(), x, 0.01, "side by side")
				x = b:GetRight()
			end
		end
		T.near(x, names:GetRight(), 0.01, "over the whole row")
		return all
	end
	T.ok(offered(), "Game classic: a yellow")
	tile(themes, "slate"):Click()
	T.ok(not offered(), "Slate: a champagne beside a cream")
	ns.SetLookPick("names", "gold")
	ns.RefreshOptions()
	T.ok(offered(), "picked before: there, and lit")
end)

----------------------------------------
-- Quest list's pictures
----------------------------------------
T.test("Quest list: each picture wears its own choice, in the theme worn; four headings, nine grounds", function()
	local ns = open()
	page(ns, "Quest list")
	local back, heads = row(ns, "Background"), row(ns, "Zone headings")
	T.eq(#back.tiles .. " " .. #heads.tiles, "9 4")
	T.eq(tostring(tile(back, "coll").surf.tile:GetTexture()):match("(%w+)$"), "TileCollections")
	for look, file in pairs(ns.Logic.TEX_ART) do
		local art = tile(back, look).surf.art
		T.eq(tostring(art:GetTexture()):match("(%w+)$"), file)
		T.near(art._calls.SetTexCoord[3], 0, 1e-6, look .. ": the whole of it")
		T.near(art._calls.SetTexCoord[4], 1, 1e-6, look)
	end
	local function tint()
		local g = tile(back, "coll").surf.tile._calls.SetGradient[2]
		return ("%.3f %.3f %.3f"):format(g.r, g.g, g.b)
	end
	local was = tint()
	ns.SetLook("wine")
	ns.RefreshOptions()
	WOW.Advance(SOON)
	T.ok(tint() ~= was, "drawn again in another theme")
	tile(back, "smooth"):Click()
	T.ok(tile(back, "smooth").on)
	T.eq(ns.Tex("list", "look"), "smooth")
end)

T.test("Quest list: every picture has its name under it, the picked one's lit; whose they are, three each", function()
	local ns = open()
	page(ns, "Quest list")
	local back = row(ns, "Background")
	local names, whose = {}, {}
	for i, b in ipairs(back.tiles) do
		names[i] = b.says:GetText()
		T.near(b.says:GetLeft() + b.says:GetWidth() / 2, b:GetLeft() + b:GetWidth() / 2, 0.01, names[i] .. ": in the middle under it")
		T.ok(b.says:GetTop() < b:GetBottom(), names[i])
	end
	T.eq(table.concat(names, ", "), "Collections, Old book, Smooth, Lion, Side lion, Banner, Crest, Side crest, Banner")
	for i, side in ipairs(ns.Logic.TEX_SIDES) do
		whose[i] = side
	end
	T.eq(#names / #whose, 3, table.concat(whose, ", "))
	local accent, white = ns.C.opt.accent, ns.C.white
	local function ink(b)
		local r, g, blue = b.says:GetTextColor()
		return r == accent[1] and g == accent[2] and blue == accent[3] and "lit" or r == white[1] and "plain"
	end
	T.eq(ink(tile(back, "book")) .. " " .. ink(tile(back, "lionTop")), "lit plain")
	tile(back, "lionTop"):Click()
	WOW.Advance(SOON)
	T.eq(ink(tile(back, "book")) .. " " .. ink(tile(back, "lionTop")), "plain lit")
end)

T.test("Quest list: a tab each for how it looks and its sizes; it opens on the first again", function()
	local ns = open()
	page(ns, "Quest list")
	local back, gap = row(ns, "Background"), row(ns, "Gap between quests")
	local function shown()
		return (back:IsVisible() and "looks" or "") .. (gap:IsVisible() and "sizes" or "")
	end
	T.eq(shown(), "looks")
	T.Choice(row(ns, "Tab"), "Size and order"):Click()
	WOW.Advance(SOON)
	T.eq(shown(), "sizes")
	T.eq(gap.words:GetText(), "0", "drawn as it is shown")
	page(ns, "General")
	page(ns, "Quest list")
	T.eq(shown(), "looks", "back from another page")
	ns.OpenOptions("Quest list", 2)
	WOW.Advance(SOON)
	T.eq(shown(), "sizes", "asked for")
	ns.F.options:Hide()
	ns.ToggleOptions()
	T.eq(shown(), "looks", "opened again")
	T.eq(next(ns.db.lookTweaks or {}), nil, "nothing saved")
end)

T.test("Quest list: a slider stands under its own pictures, clear of its name, all inside their section", function()
	local ns = open()
	page(ns, "Quest list")
	local function clear(tab)
		T.Choice(row(ns, "Tab"), tab):Click()
		WOW.Advance(SOON)
		local n = 0
		for _, r in ipairs(ns.Opt.controls) do
			if r:IsVisible() and r.words and r.value then
				local part, name = r:GetParent(), r.spec.label
				n = n + 1
				T.ok(r:GetLeft() > part:GetLeft() and r.words:GetParent():GetRight() < part:GetRight() and r:GetBottom() > part:GetBottom(), name .. ": inside")
				for _, t in ipairs({ part:GetRegions() }) do -- the words of its section that share its line
					local y = t.GetText and t:GetText() and (t:GetTop() + t:GetBottom()) / 2
					if y and math.abs(y - (r:GetTop() + r:GetBottom()) / 2) < 6 and t:GetLeft() < r:GetLeft() then
						T.ok(t:GetLeft() + t:GetStringWidth() + ns.Opt.P(ns.Layout.opt.slider.knob / 2) < r:GetLeft(), name .. ": clear of " .. t:GetText())
					end
				end
				for _, b in ipairs(part.tiles or {}) do
					T.ok(b.says:GetBottom() > r:GetTop(), name .. ": under the pictures")
				end
			end
		end
		return n
	end
	T.eq(clear("Appearance") .. " " .. clear("Size and order"), "4 7")
end)

----------------------------------------
-- The words (the wording review, 23 Dec 2026)
----------------------------------------
T.test("a choice pointed at: its setting's note says what it means; the note back as the pointer leaves", function()
	local ns = open()
	for _, c in ipairs({ { "Quest chain", "Step details", "Zone" }, { "Quest chain", "Steps with details", "Unfinished" },
		{ "Map", "Quest icons and areas", "Blizzard" }, { "Quest list", "Current zone", "Pinned to the top" } }) do
		page(ns, c[1])
		local r = row(ns, c[2])
		local note, seg = r:GetParent().note, T.Choice(r, c[3])
		local own = note:GetText()
		T.eq(own, r.spec.note, c[2])
		enter(seg)
		T.ok(note:GetText() ~= own and #note:GetText() > 0, c[3] .. ": what it means")
		if c[1] ~= "Map" then -- that one writes the game's own setting (test_mapchoice)
			seg:Click()
			T.ok(note:GetText() ~= own, c[3] .. ": still, clicked")
		end
		leave(seg)
		T.eq(note:GetText(), own, c[2] .. ": its own again")
	end
	T.eq(#ns.errors, 0)
end)

T.test("Chain position is a side of the map: near the list is the list's own side, and follows it across", function()
	local ns = open()
	page(ns, "Quest chain")
	local r = row(ns, "Chain position")
	local function lit()
		for _, s in ipairs(r.segs) do
			if s.on then
				return s.label:GetText()
			end
		end
	end
	T.eq(lit(), "Right side", "the list on the right, the chain by it")
	T.Choice(r, "Left side"):Click()
	T.eq(ns.MapChain(), "far")
	ns.SetMapSide("left")
	ns.Opt.Refresh()
	T.eq(lit(), "Right side", "still far from the list, now on the left")
	enter(T.Choice(r, "Left side"))
	T.eq(ns.MapChain(), "near", "tried: by the list")
	T.Choice(r, "Left side"):Click()
	leave(T.Choice(r, "Left side"))
	T.eq(ns.MapChain(), "near", "kept")
	T.Choice(r, "In a tab"):Click()
	T.eq(ns.MapChain(), "tab")
	T.eq(lit(), "In a tab")
	T.eq(#ns.errors, 0)
end)

T.test("the low strips' words stand clear of each other, each choice's note too, and inside the window", function()
	local ns = open()
	for _, name in ipairs({ "Quest chain", "Map" }) do
		page(ns, name)
		local cols, right = {}, select(3, WOW.AbsRect(ns.F.options))
		for _, r in ipairs(ns.Opt.controls) do
			local col = r.GetParent and r:GetParent()
			if r:IsVisible() and col and col.note then
				local at = WOW.AbsRect(col.label)
				local widest = math.max(col.label:GetStringWidth(), col.note:GetStringWidth())
				for _, o in ipairs(r.spec.o or {}) do
					col.note:SetText(o[3])
					widest = math.max(widest, col.note:GetStringWidth())
				end
				col.note:SetText(r.spec.note)
				cols[#cols + 1] = { at, math.max(at + widest * col.note:GetEffectiveScale(), (select(3, WOW.AbsRect(r)))), r.spec.label }
			end
		end
		table.sort(cols, function(a, b)
			return a[1] < b[1]
		end)
		T.ok(#cols >= 2, name)
		for i, c in ipairs(cols) do
			T.ok(c[2] < (cols[i + 1] and cols[i + 1][1] or right), c[3] .. ": clear of the next")
		end
	end
end)

T.test("Theme and Quest list say that pointing tries a choice; Bar height is the height drawn", function()
	local ns = open()
	for i, P in ipairs(ns.OPTION_PAGES) do
		page(ns, P.name)
		T.eq(ns.F.options.hint:IsVisible(), P.name == "Theme" or P.name == "Quest list", P.name)
		T.ok(ns.OPTION_PAGES[i].note, P.name)
	end
	page(ns, "Quest list")
	T.Choice(row(ns, "Tab"), "Size and order"):Click()
	local r = row(ns, "Bar height")
	T.eq(r.words:GetText(), "20")
	T.Choice(row(ns, "Spacing"), "Roomy"):Click()
	T.eq(r.words:GetText(), "24")
	T.near(ns.Layout.zone.h, 24, 0.5)
end)
