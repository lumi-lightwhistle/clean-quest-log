-- options: the settings (UI/Options/; round 82, 25 Dec 2026, docs/decisions/settings.md): over the map, at its end away from the chain; ten
-- pages in four groups, all of each over the foot; each control saves and draws at once; pointing at a choice tries it on the log,
-- unsaved; faint ones say what they need; Reset asks what first; one Esc shuts both. What the log shows beside each page:
-- test_optionsview.lua, test_optionsdark.lua (what stays bright); the pages of colours: test_pagetheme.lua, of the list: test_pagelist.lua.
local TOL = 1e-3

-- opts.me: the player, where not as in the mock's log ({ level, xp, max }).
local function open(db, opts)
	opts = opts or {}
	T.MockLog()
	for k, v in pairs(opts.me or {}) do
		WOW.player[k] = v
	end
	if not opts.noQuestie then
		T.FakeQuestie()
	end
	if db then
		db.schema = 4
	end
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

-- What the settings do comes softly, some of it after a rest (Core/Motion.lua): by then it is there.
local SOON = 0.6

local function cog(ns)
	ns.F.cog:Click()
	WOW.Advance(SOON)
	return ns.F.options
end

local page = T.SettingsPage

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function sizes(ns)
	page(ns, "List size", "Quests")
end

local function rect(f)
	local l, t, r, b = WOW.AbsRect(f)
	return { l = l, t = t, r = r, b = b }
end

-- The lit choices of words in r.
local function lit(r)
	local on = {}
	for _, s in ipairs(r.segs) do
		on[#on + 1] = s.on and s.label:GetText() or nil
	end
	return table.concat(on, ",")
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

local function tile(r, v)
	for _, b in ipairs(r.tiles) do
		if b.value == v then
			return b
		end
	end
	T.fail("no picture " .. tostring(v))
end

----------------------------------------
-- The window
----------------------------------------
T.test("made on first use; the cog opens it over the map, at its end away from the chain, whichever side that is; the cog again shuts it", function()
	for _, side in ipairs({ "right", "left" }) do
		for _, chain in ipairs({ "near", "far" }) do
			local ns, what = open({ mapSide = side, mapChain = chain }), side .. " " .. chain
			T.eq(ns.F.options, nil, "not made at login")
			local p = cog(ns)
			T.ok(p:IsShown())
			local a, m, c = rect(p.box), rect(ns.F.mmMap), rect(ns.F.drawer)
			local one = ns.U(ns.Px(1.01)) + TOL -- a pixel
			T.ok(math.abs(a.t - m.t) <= 2 * one and math.abs(a.b - m.b) <= one, what .. ": as high as the map")
			T.ok((side == "right") == (chain == "near") == (c.l > a.l), what .. ": the chain on its own side")
			T.near(c.l > a.l and a.l - m.l or a.r - m.r, 0, 4 * one, what .. ": at the map's other end")
			T.ok(a.r <= c.l + one or a.l >= c.r - one, what .. ": clear of the chain's column")
			local list = rect(ns.F.list)
			T.ok(a.r <= list.l + TOL or a.l >= list.r - TOL, what .. ": and of the list, so each change is seen")
			ns.F.cog:Click()
			WOW.Advance(SOON)
			T.ok(not p:IsShown(), "shut")
		end
	end
end)

-- How blue a word is: the one lit is gold.
local function pale(b)
	return select(3, b.label:GetTextColor())
end

T.test("the pages: each one's name lit and marked, one page at a time, all of it over the foot, a line of colours open in it too", function()
	WOW.letter = 0.45 -- (the game's own is about 0.43: at the stub's 0.5 two notes take a line more than they do)
	local ns = open()
	local p = cog(ns)
	local W, names, groups, last = ns.Opt.Win, {}, {}, nil
	local foot = rect(p.undo).t
	for i, P in ipairs(ns.OPTION_PAGES) do
		names[i], groups[#groups + 1] = P.name, P.group
		local leaf = page(ns, P.name)
		for n, b in ipairs(p.nav) do
			T.ok(b:IsVisible() and (n == i or pale(b) > pale(p.nav[i])), P.name .. ": lit alone")
		end
		T.near(rect(W.mark).t, rect(p.nav[i]).t, 0.2, P.name .. ": the mark at it")
		T.ok(W.page == leaf and leaf:IsVisible() and not (last and last:IsVisible()), P.name .. ": alone")
		last = leaf
		for _, r in ipairs(ns.Opt.controls) do
			if r:IsVisible() and r:GetParent() ~= p.show and r.spec.label ~= "Foot" then
				T.ok(rect(r).b >= foot - TOL, P.name .. ", " .. tostring(r.spec.label) .. ": over the foot by " .. (rect(r).b - foot) / ns.Opt.P(1))
			end
		end
		for _, l in ipairs(leaf.lines or {}) do
			l.head:Click()
			WOW.Advance(SOON)
			T.ok(l.extra > 0 and rect(leaf.lines[#leaf.lines]).b >= foot - TOL, P.name .. ": a line open")
			for _, r in ipairs(l.rows) do
				T.ok(rect(r).b >= rect(l).b - TOL, P.name .. ": all its colours in it")
			end
		end
	end
	T.eq(table.concat(names, ", "), "Theme, Theme colours, Quest names, Background, Zone bars, List size, Quest page, Quest chain, Map, Window, Sound")
	T.eq(table.concat(groups, ", "), "Colours, Quest list, Quests, General")
	WOW.letter = nil
	T.eq(#ns.errors, 0)
end)
-- every page visited stays up under the next
T.catches("other.Turn(i == n, snap)", "other.Turn(true, snap)")

T.test("List size's tabs: one group of sliders on show; it stays on it from page to page, and the settings on theirs", function()
	local ns = open()
	local p = cog(ns)
	local bars = page(ns, "List size", "Zone bars")
	local list = ns.Opt.Win.page
	T.eq(#list.tabs, 2)
	T.ok(bars:IsVisible() and not list.tabs[2].leaf:IsVisible(), "one of them")
	page(ns, "Map")
	T.ok(not bars:IsVisible())
	page(ns, "List size")
	T.ok(bars:IsVisible(), "still on it")
	p.done:Click()
	WOW.Advance(SOON)
	cog(ns)
	T.ok(bars:IsVisible(), "and the settings on the page")
	T.eq(#ns.errors, 0)
end)
-- both groups of sliders over each other
T.catches("t.Turn(i == n, snap)", "t.Turn(true, snap)")

T.test("a page is built on its first visit, and shows settings changed before it", function()
	local ns = open()
	cog(ns)
	local function built(label)
		for _, r in ipairs(ns.Opt.controls) do
			if r.spec.label == label then
				return r
			end
		end
	end
	T.ok(built("Theme") and not built("Space between quests"), "Theme alone")
	ns.KeepSettings({ listGap = 3 })
	sizes(ns)
	T.eq(built("Space between quests").words:GetText(), "5")
end)

T.test("no two controls for one setting, but the emblem and where it stands; every saved field a control names is one", function()
	local ns = open()
	cog(ns)
	for _ = 1, 2 do -- built on the first visit alone
		for _, P in ipairs(ns.OPTION_PAGES) do
			page(ns, P.name)
		end
	end
	local seen, n = {}, 0
	for _, r in ipairs(ns.Opt.controls) do
		local s = r.spec
		if s.field then
			n = n + 1
			T.ok(not seen[s.field], "twice: " .. s.field)
			seen[s.field] = true
			T.ok(ns.SETTINGS[s.field].outside or ns.KeptSetting(s.field) ~= nil, s.label .. " reads a saved field")
		end
	end
	T.eq(n, 29, "all of them")
	for _, P in ipairs(ns.OPTION_PAGES) do
		for _, field in ipairs(P.fields or {}) do
			T.ok(seen[field], P.name .. "'s reset names " .. field .. ", which is on it")
			seen[field] = nil
		end
	end
	seen.mapIcons = nil -- (every character's, and Questie's own: Reset leaves it)
	T.eq(next(seen), nil, "on a page whose Reset leaves it")
end)
-- a page built again at every visit
T.catches("if not (p and p.whole) then", "if true then")
-- a page's Reset leaves one of its settings
T.catches('"questPad", "questIndent" } },\n\t{ group = "Quests"', '"questPad" } },\n\t{ group = "Quests"')

T.test("one Esc shuts the log and the settings; the log opens again without them", function()
	local ns = open()
	local p = cog(ns)
	WOW.PressEscape()
	WOW.Advance(0.1)
	T.ok(not ns.frame:IsShown() and not p:IsVisible(), "both shut")
	ns.Show()
	WOW.Advance(0.1)
	T.ok(not p:IsShown(), "not back with the log")
end)
-- the settings stay up when the log shuts
T.catches('\tf:HookScript("OnHide", W.Shut) -- the log shut', "\t-- the log shut")

T.test("over the docked map: a toplevel at the log's scale and strata, raised after the map; it takes the map's mouse", function()
	local ns = open()
	local p = cog(ns)
	T.eq(p:GetParent(), UIParent, "not the log's child")
	T.eq(p:GetFrameStrata(), ns.frame:GetFrameStrata(), "the log's strata")
	T.ok(p:GetRaisedFrameLevel() > ns.frame:GetRaisedFrameLevel(), "raised after the log")
	local map = ns.MapDock.Docked() and ns.MapDock.Map()
	T.ok(not map or p:GetRaisedFrameLevel() > map:GetRaisedFrameLevel(), "and after the map")
	ns.Stack(true)
	T.ok(p:GetRaisedFrameLevel() > ns.frame:GetRaisedFrameLevel(), "on every raise")
	T.ok(p.box:IsMouseEnabled(), "the map under it takes no click")
	ns.KeepSettings({ scale = 110 })
	T.near(p:GetScale(), ns.frame:GetScale(), 1e-9, "scaled with the log")
	T.near(rect(p.box).b, rect(ns.F.mmMap).b, ns.U(ns.Px(2)), "still over the map")
end)

T.test("Done shuts it, not the log; pointed at, it is lit", function()
	local ns = open()
	local p = cog(ns)
	T.ok(not p.done.hl:IsShown())
	enter(p.done)
	T.ok(p.done.hl:IsShown(), "lit")
	leave(p.done)
	T.ok(not p.done.hl:IsShown())
	p.done:Click()
	WOW.Advance(SOON)
	T.ok(not p:IsShown() and ns.frame:IsShown())
end)

----------------------------------------
-- The controls
----------------------------------------
T.test("a switch saves at once: the XP bar off, its footer gone and the window closed up; on again; still so after a reopen", function()
	local ns = open()
	local p = cog(ns)
	local F = ns.F
	page(ns, "Window")
	local h0, list0, map0 = ns.frame:GetHeight(), rect(F.list), rect(F.mmMap)
	local sw = row(ns, "XP bar")
	T.ok(sw.on)
	sw:Click()
	T.eq(ns.db.xpShow, false, "saved")
	T.ok(not sw.on, "and shown off")
	T.ok(not F.footer:IsShown() and not F.seamParts[2]:IsShown(), "no footer, no seam")
	T.near(h0 - ns.frame:GetHeight(), 13.4, TOL, "13.4 shorter")
	T.same(rect(F.list), list0, "the list kept")
	T.same(rect(F.mmMap), map0, "the map kept")
	T.near(rect(p.box).b, rect(F.mmMap).b, ns.U(ns.Px(2)), "the settings over it still")
	ns.Hide()
	ns.Show()
	WOW.Advance(0.3)
	T.ok(not F.footer:IsShown(), "still none after a reopen")
	cog(ns)
	row(ns, "XP bar"):Click()
	T.near(ns.frame:GetHeight(), h0, TOL, "on: the height back")
	T.ok(F.footer:IsShown() and F.seamParts[2]:IsShown())
end)

T.test("pointing at a choice shows it on the log, unsaved; leaving puts the log back; a click keeps it", function()
	local ns = open({ texList = "coll" })
	ns.KeepSettings({ texHeads = "line" }) -- bare headings, no maps: the list's picture whole behind a full log
	ns.KeepSettings({ openMapStrong = 0, openPicStrong = 0 })
	cog(ns)
	page(ns, "Background")
	local back = row(ns, "Background")
	local function art()
		local s = ns.F.listSurf
		return s.art and s.art:IsShown() and "book" or s.tile and s.tile:IsShown() and "stone" or "none"
	end
	T.eq(art(), "stone")
	enter(tile(back, "book"))
	T.eq(art(), "book", "on the log")
	T.eq(ns.db.texList, "coll", "not saved")
	T.ok(tile(back, "coll").on and not tile(back, "book").on, "the saved one still marked")
	leave(tile(back, "book"))
	T.eq(art(), "stone", "as it was")
	enter(tile(back, "book"))
	tile(back, "book"):Click()
	leave(tile(back, "book"))
	T.eq(art() .. " " .. ns.db.texList, "book book", "a click keeps it")
	T.ok(tile(back, "book").on)
	tile(back, "coll"):Click()
	WOW.Advance(SOON)
	-- from one to the next: the log never goes through the saved one, a picture passed by never shows
	local seen, was = {}, ns.RenderListArt
	ns.RenderListArt = function(...)
		seen[#seen + 1] = ns.Setting("texList")
		return was(...)
	end
	WOW.RunScript(tile(back, "book"), "OnEnter")
	WOW.RunScript(tile(back, "book"), "OnLeave")
	enter(tile(back, "smooth"))
	WOW.RunScript(tile(back, "smooth"), "OnLeave")
	enter(tile(back, "book"))
	T.eq(table.concat(seen, " "), "smooth book", "one draw each, once rested on")
	WOW.RunScript(tile(back, "book"), "OnLeave")
	enter(tile(back, "smooth"))
	T.eq(ns.Setting("texList") .. " " .. ns.KeptSetting("texList"), "smooth coll")
	-- the window shut with one tried: nothing of it stays
	ns.F.options:Hide()
	T.eq(ns.Setting("texList"), "coll", "shut: as saved")
	ns.RenderListArt = was
	-- a size: a whole set at once
	cog(ns)
	sizes(ns)
	local size = row(ns, "Size")
	T.ok(tile(size, "standard").on)
	enter(tile(size, "roomy"))
	T.eq(ns.Layout.row.font, 13, "tried: the list in it")
	leave(tile(size, "roomy"))
	T.eq(ns.Layout.row.font, 12)
	T.eq(ns.db.questText, nil)
end)
-- pointing at a choice saves it
T.catches("TrySettings(t and t.values", "KeepSettings(t and t.values or {}")
-- a choice passed by shows on the log
T.catches("want[what] = v\n\t\taim(what)", "want[what] = v\n\t\tshow[what]()")

T.test("a choice that would move the window is only on a click: the list's side, how a quest opens, the scale", function()
	local ns = open()
	cog(ns)
	for label, field in pairs({ ["Quest list side"] = "mapSide", ["How the page opens"] = "swapMotion" }) do
		for _, s in ipairs(row(ns, label).segs) do
			enter(s)
			T.eq(ns.Setting(field), ns.KeptSetting(field), label .. ": nothing tried")
			leave(s)
		end
	end
	T.Choice(row(ns, "Quest list side"), "Left side"):Click()
	T.eq(ns.db.mapSide, "left")
	WOW.Advance(SOON) -- behind the settings, once they cover both sides
	T.eq(ns.Layout.mmBox.side, "left", "the window laid out anew")
	T.ok(ns.F.options:IsShown(), "the settings moved with it")
	T.Choice(row(ns, "How the page opens"), "Just appear"):Click()
	T.eq(ns.Setting("swapMotion"), "instant")
end)

T.test("the list's sizes: each slider draws the list at it; Small, Normal and Big set all seven", function()
	local ns = open()
	cog(ns)
	sizes(ns)
	local L, size = ns.Layout, row(ns, "Size")
	local function drawn()
		for _, r in ipairs(ns.F.rows) do
			if r:IsShown() then
				T.near(r:GetHeight(), ns.U(r.data.kind == "zone" and L.zone.h or L.row.h), 1e-6)
			end
		end
	end
	T.eq(L.row.h, 18, "today's pitch")
	local gap = row(ns, "Space between quests")
	WOW.RunScript(gap, "OnMouseWheel", 1)
	T.eq(ns.db.listGap, 1, "saved")
	T.eq(L.row.h, 19)
	T.eq(gap.words:GetText(), "3")
	drawn()
	T.ok(not (tile(size, "compact").on or tile(size, "standard").on or tile(size, "roomy").on), "sizes of your own: none of the three")
	local zone = L.zone.h
	tile(size, "roomy"):Click()
	T.ok(tile(size, "roomy").on)
	for field, v in pairs(ns.LIST_SIZES.roomy) do
		T.eq(ns.Setting(field), v, field)
	end
	T.near(L.zone.h, zone + 4, 0.5, "4 higher, to the pixel")
	drawn()
	tile(size, "compact"):Click()
	T.ok(L.row.h < 18, "smaller words, closer rows")
	drawn()
	tile(size, "standard"):Click()
	for field in pairs(ns.LIST_SIZES.standard) do
		T.eq(ns.db[field], nil, field .. ": the default, unsaved")
	end
	T.eq(L.row.h, 18)
	ns.KeepSettings({ listGap = 3 })
	T.eq(T.Load({ db = ns.db, cdb = {} }).Layout.row.h, 21, "a saved gap applies at load")
end)
-- the room between quests never reaches the list's rows
T.catches("BASE.more + s.listGap", "BASE.more")

T.test("scale: 80 to 120 in fives; the window's scale follows and its top left stays on screen", function()
	local ns = open()
	cog(ns)
	local before = rect(ns.frame)
	WOW.RunScript(row(ns, "Window size"), "OnMouseWheel", 1)
	T.eq(ns.db.scale, 105, "105 saved")
	T.eq(row(ns, "Window size").words:GetText(), "105%")
	T.near(ns.frame:GetScale(), 1.05, 1e-9)
	local after = rect(ns.frame)
	T.near(after.l, before.l, TOL, "left kept on screen")
	T.near(after.t, before.t, TOL, "top kept on screen")
	ns.KeepSettings({ scale = 200 })
	T.eq(ns.Setting("scale"), 120, "held at 120")
	ns.KeepSettings({ scale = 83 })
	T.eq(ns.Setting("scale"), 85, "snapped to fives")
	ns.KeepSettings({ scale = 100 })
	T.eq(ns.db.scale, nil, "100: unsaved")
	local calls, was = 0, ns.ApplyScale
	ns.ApplyScale = function()
		calls = calls + 1
		was()
	end
	ns.KeepSettings({ scale = 102.4 })
	T.eq(calls, 0, "within one step: nothing drawn")
	ns.KeepSettings({ scale = 103 })
	T.eq(calls, 1)
end)

T.test("sounds: Open and close off silences the log's own", function()
	local ns = open()
	local played, was = 0, PlaySound
	PlaySound = function()
		played = played + 1
	end
	ns.Hide()
	ns.Show()
	local on = played
	T.ok(on >= 2, "both by default")
	cog(ns)
	row(ns, "Open and close"):Click()
	ns.Hide()
	played = 0
	ns.Show()
	T.eq(played, 0, "none while off")
	PlaySound = was
end)

----------------------------------------
-- A slider's drag
----------------------------------------
T.test("a drag: the press sets the value under the pointer, it follows to the release, then stops", function()
	local ns = open()
	cog(ns)
	sizes(ns)
	local track = row(ns, "Space between quests")
	local function at(share)
		WOW.cursorX = (track:GetLeft() + share * track:GetWidth()) * track:GetEffectiveScale()
	end
	at(0.5)
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	WOW.Advance(0.3) -- the knob comes to the hand
	T.eq(ns.Setting("listGap"), 4, "pressed half way along -2 to 10: 4")
	T.eq(ns.Layout.row.h, 22, "the list's rows at 18 + 4")
	at(1.3)
	WOW.NextFrame()
	T.eq(ns.Setting("listGap"), 10, "dragged past the end: held")
	at(0.26)
	WOW.NextFrame()
	T.eq(ns.Setting("listGap"), 1, "dragged back")
	WOW.RunScript(track, "OnMouseUp", "LeftButton")
	at(0.9)
	WOW.Advance(SOON)
	T.eq(ns.Setting("listGap") .. " " .. tostring(ns.db.listGap), "1 1", "after the release the pointer moves nothing")
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	WOW.Advance(0.3)
	WOW.RunScript(track, "OnHide") -- the settings shut mid-drag (the game hides the track with it)
	at(0)
	WOW.NextFrame()
	T.eq(ns.Setting("listGap"), 9, "hidden mid-drag: it stops")
	WOW.cursorX = nil
end)
-- a slider follows the pointer after the release
T.catches('b:SetScript("OnMouseUp", function(self, button)\n\t\tif button == "LeftButton" then',
	'b:SetScript("OnMouseUp", function(self, button)\n\t\tif false then')
-- a drag runs on with the settings shut
T.catches('pressed = nil\n\tend)\n\tb:HookScript("OnHide", function(self)\n\t\tK.LetGo(self)\n\tend)\n', "pressed = nil\n\tend)\n")

T.test("Window size's drag: the window stays as it is till the hand lets go; an outline shows the size it will have", function()
	local ns = open()
	cog(ns)
	local track = row(ns, "Window size")
	local function at(share)
		WOW.cursorX = (track:GetLeft() + share * track:GetWidth()) * track:GetEffectiveScale()
	end
	local before, made, create = rect(ns.frame), nil, CreateFrame
	CreateFrame = function(...)
		made = create(...)
		return made
	end
	at(0.75)
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	CreateFrame = create
	WOW.Advance(0.3)
	T.eq(ns.Setting("scale"), 100, "three quarters along 80 to 120: not yet")
	T.eq(track.words:GetText(), "110%", "its value beside it")
	T.near(ns.frame:GetScale(), 1, 1e-9)
	T.ok(made and made:IsShown(), "the outline")
	local out = rect(made)
	T.near((out.r - out.l) / (before.r - before.l), 1.1, 1e-6, "as big as it will be")
	T.near(out.l, before.l, TOL, "from the same corner")
	T.near(out.t, before.t, TOL)
	WOW.RunScript(track, "OnMouseUp", "LeftButton")
	WOW.Advance(SOON)
	T.eq(ns.db.scale, 110, "let go: saved")
	T.near(ns.frame:GetScale(), 1.1, 1e-9)
	T.near(ns.F.options:GetScale(), 1.1, 1e-9, "the settings with it")
	T.ok(not made:IsShown(), "the outline gone")
	WOW.cursorX = nil
end)
-- the window rescales under the hand that drags Window size
T.catches("outlined(shown(at))", "ns.KeepSettings({ scale = shown(at) })")

----------------------------------------
-- What it needs, resetting, saving
----------------------------------------
T.test("without Questie: what needs it faint, and it says so; the rest as ever; no error", function()
	local ns = open(nil, { noQuestie = true })
	cog(ns)
	local function gated(label)
		return row(ns, label).cover and row(ns, label).cover:IsShown()
	end
	T.ok(gated("Reputation reward"))
	T.eq(row(ns, "Reputation reward"):GetParent().note[1]:GetText(), "This needs Questie, a separate add-on", "in place of its note")
	T.ok(not gated("Box around rewards"), "the rest of the page as ever")
	for name, labels in pairs({ ["Quest chain"] = { "Side of the map", "Show what to do" }, Map = { "Show quest icons from", "Fade other quests" } }) do
		local p, says = page(ns, name), false
		for _, fs in ipairs({ p:GetRegions() }) do
			says = says or fs:GetObjectType() == "FontString" and (fs:GetText() or ""):find("Questie, a separate add-on", 1, true) ~= nil
		end
		T.ok(says and p.faint, name .. ": said once, over them all")
		for _, label in ipairs(labels) do
			T.ok(gated(label), label)
		end
	end
	page(ns, "Window")
	T.eq(row(ns, "Quest list side"):GetParent().note[1]:GetText(), "Which side of the map your quests are on", "nothing about chains")
	local said = {}
	for _, name in ipairs({ "Theme colours", "Window" }) do
		local function look(f)
			for _, r in ipairs({ f:GetRegions() }) do
				said[#said + 1] = r:GetObjectType() == "FontString" and r:GetText() or nil
			end
			for _, c in ipairs({ f:GetChildren() }) do
				look(c)
			end
		end
		look(page(ns, name))
	end
	local all = table.concat(said, "\n")
	T.ok(all:find("In the list\n", 1, true) and not all:lower():find("chain", 1, true), all)
	T.eq(#ns.errors, 0)
end)
-- a line of the colours speaks of chains that aren't there
T.catches("not ns.Questie.Loaded() and p.alone or p.note", "p.note")
-- a page speaks of chains that aren't there
T.catches('ns.Questie.Loaded() and "mapSide" or', '"mapSide" or')
-- what needs Questie takes clicks without it
T.catches("cover:SetShown(not ok)\n\tend", "cover:Hide()\n\tend")

-- The user, 25 Dec 2026 (docs/decisions/xp-bar.md, "No bar at the highest level").
T.test("the highest level: no XP bar, its switch off and faint, saying why; the choice kept for the other characters", function()
	local ns = open()
	local tall = ns.frame:GetHeight()
	ns = open({}, { me = { level = WOW.player.maxLevel, xp = 0, max = 0 } })
	T.near(tall - ns.frame:GetHeight(), 13.4, TOL, "the window closed up")
	T.ok(not ns.F.footer:IsShown() and not ns.F.seamParts[2]:IsShown(), "no footer, no seam")
	cog(ns)
	page(ns, "Window")
	local sw = row(ns, "XP bar")
	T.ok(not sw.on and sw.cover:IsShown(), "off, and not to be clicked")
	local note = sw:GetParent().note
	T.eq(note[1]:GetText(), "You are at the highest level,", "in place of its note")
	T.eq(note[2]:GetText(), "so there is no XP to show", "in two lines: one runs under the switch")
	T.eq(ns.db.xpShow, nil, "nothing saved")
	T.ok(not ns.Differs(), "nor anything for Reset to do")
	T.eq(#ns.errors, 0)
end)
-- the switch says on where there is no bar
T.catches('return ns.KeptSetting("xpShow") and levelling()', 'return ns.KeptSetting("xpShow")')
-- the switch can be clicked there
T.catches('over = "lists", gate = levelling,', 'over = "lists",')
-- the bar as ever at the highest level
T.catches('return ns.Setting("xpShow") and not ns.Snapshot.AtMax()', 'return ns.Setting("xpShow")')

T.test("the highest level reached: the XP bar goes at once, its switch with it; the log shut, by the time it opens", function()
	for _, shut in ipairs({ false, true }) do
		local ns = open(nil, { me = { level = WOW.player.maxLevel - 1 } })
		cog(ns)
		page(ns, "Window")
		local tall, sw = ns.frame:GetHeight(), row(ns, "XP bar")
		local left, top = ns.frame:GetLeft(), ns.frame:GetTop()
		T.ok(sw.on and not sw.cover:IsShown() and ns.F.footer:IsShown(), "a level before: there")
		if shut then
			ns.Hide()
		end
		WOW.player.level, WOW.player.xp, WOW.player.max = WOW.player.maxLevel, 0, 0
		WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.NextFrame()
		if shut then
			ns.Show()
			WOW.Advance(SOON)
		else
			WOW.Advance(SOON)
			T.ok(not sw.on and sw.cover:IsShown(), "its switch says so")
		end
		T.ok(not ns.F.footer:IsShown(), "gone")
		T.near(tall - ns.frame:GetHeight(), 13.4, TOL, "the window closed up")
		T.near(ns.frame:GetLeft(), left, TOL, "where it was")
		T.near(ns.frame:GetTop(), top, TOL)
		T.eq(#ns.errors, 0)
	end
end)
-- reached with the log open: the bar stays
T.catches("ns.SettleXPBar()\n\t\treturn", "return")
-- the switch left on
T.catches("ns.ApplyMode()\n\t\tns.Opt.Refresh()", "ns.ApplyMode()")

T.test("your XP not known yet as you log in: the bar is there by the time the log opens", function()
	T.MockLog()
	local most = WOW.player.max
	WOW.player.max = 0
	local ns = T.Load()
	WOW.player.max = most
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.NextFrame()
	ns.Show()
	T.ok(ns.F.footer:IsShown() and ns.F.xpf.earned:IsShown())
	T.eq(#ns.errors, 0)
end)
-- laid out as it was at login
T.catches("ns.SettleXPBar()\n\t\tns.RenderAll()", "ns.RenderAll()")

T.test("Reset asks what first: this page or everything; Cancel, or another page, is none of it", function()
	local ns = open({ listGap = 3, xpShow = false, mapSide = "left", texList = "smooth", look = "wine",
		lookTweaks = { wine = { btn = "steel" } }, questNames = "gold" })
	local p = cog(ns)
	local function click(b)
		b:Click()
		WOW.Advance(SOON) -- what was there is gone before the other comes
	end
	local function asks()
		return p.ask:IsVisible() and not p.reset:IsVisible() and not p.done:IsVisible()
	end
	T.eq(ns.Layout.row.h, 21, "spacing 3 at load")
	click(p.reset)
	T.ok(asks())
	T.ok(p.this.can and p.all.can, "both have something to do")
	T.eq(ns.Setting("listGap"), 3, "nothing reset yet")
	click(p.no)
	T.ok(not asks() and p.reset:IsVisible(), "Cancel")
	click(p.reset)
	page(ns, "Background")
	WOW.Advance(SOON)
	T.ok(not asks(), "another page: it asks no more")
	click(p.reset)
	click(p.this)
	WOW.Advance(SOON)
	T.eq(ns.Setting("texList") .. " " .. ns.Setting("listGap") .. " " .. ns.Look(), "book 3 wine", "this page alone")
	click(p.reset)
	T.ok(not p.this.can and p.all.can, "nothing left on it to reset")
	click(p.this)
	T.ok(asks(), "a click on that does nothing")
	click(p.no)
	local function colours()
		return ((ns.LookChanges() or {}).btn or "none") .. " " .. ns.LookWorn().names .. " " .. ns.Look()
	end
	T.eq(colours(), "steel gold wine")
	for _, at in ipairs({ { "Quest names", "steel game wine" }, { "Theme colours", "none game wine" }, { "Theme", "none game classic" } }) do
		page(ns, at[1])
		click(p.reset)
		click(p.this)
		T.eq(colours(), at[2], at[1] .. " alone")
	end
	click(p.reset)
	click(p.all)
	WOW.Advance(SOON)
	T.eq(ns.Layout.row.h, 18)
	T.ok(ns.Setting("xpShow") and ns.F.footer:IsShown(), "the XP bar")
	T.same({ ns.Setting("mapSide"), ns.Setting("texList"), ns.Look() }, { "right", "book", "classic" })
	T.ok(not ns.Differs() and not p.reset.can, "nothing left to reset")
	T.eq(#ns.errors, 0)
end)
-- Reset doesn't ask
T.catches("asks:Go(on and 1 or 0)", "")
-- another page, and it still asks: This page would be that one
T.catches("K.Rest()\n\tW.Ask(false)", "K.Rest()")
-- This page resets everything
T.catches("reset(ns.OPTION_PAGES[W.current])", "reset(nil)")

T.test("saved picks survive a reload: off stays off, an off-step scale snaps, junk and defaults dropped", function()
	local ns = open({ xpShow = false, soundWindow = false, soundFocus = false, scale = 83, listGap = "x", texHeads = "map" })
	T.ok(not ns.Setting("xpShow") and not ns.Setting("soundWindow") and not ns.Setting("soundFocus"), "off")
	T.ok(not ns.F.footer:IsShown(), "no footer after the load")
	T.eq(ns.db.scale, 85, "83 snapped to 85")
	T.eq(ns.db.listGap, nil, "junk dropped")
	T.eq(ns.db.texHeads, nil, "a default unsaved")
	local ns2 = T.Load({ db = { schema = 4, xpShow = true, soundWindow = "no", scale = 100, listGap = 99 }, cdb = {} })
	T.ok(ns2.Setting("xpShow") and ns2.Setting("soundWindow"), "anything but false: on")
	T.eq(ns2.db.xpShow, nil)
	T.eq(ns2.db.scale, nil)
	T.eq(ns2.db.listGap, 10, "held at the end")
end)
