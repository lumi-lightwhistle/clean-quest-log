-- options: the settings window (UI/Options/; round 66, the user's picks 23 Dec 2026, docs/decisions/settings.md): exactly over
-- the map, or a low strip at its foot; its pages; each control saves and draws at once; pointing at a choice tries it on the
-- log, unsaved; greyed ones say what they need; Reset asks once; one Esc shuts both. What the log shows beside each page:
-- test_optionsview.lua.
local TOL = 1e-3

local function open(db, opts)
	opts = opts or {}
	T.MockLog()
	if not opts.noQuestie then
		T.FakeQuestie()
	end
	if db then
		db.schema = db.schema or 3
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

local function page(ns, name)
	for i, P in ipairs(ns.OPTION_PAGES) do
		if P.name == name then
			ns.F.options.nav[i]:Click()
			WOW.Advance(SOON)
			return P, i
		end
	end
	T.fail("no page " .. name)
end

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

-- Quest list's other tab.
local function sizes(ns)
	page(ns, "Quest list")
	T.Choice(row(ns, "Tab"), "Size and order"):Click()
	WOW.Advance(SOON)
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
T.test("made on first use; the cog opens it exactly over the map, whichever side the list is; the cog again shuts it", function()
	for _, side in ipairs({ "right", "left" }) do
		local ns = open({ mapSide = side })
		T.eq(ns.F.options, nil, "not made at login")
		local p = cog(ns)
		T.ok(p:IsShown())
		local a, m = rect(p), rect(ns.F.mmMap)
		local one = ns.U(ns.Px(1.01)) + TOL -- a pixel
		T.ok(math.abs(a.l - m.l) <= 4 * one and math.abs(a.r - m.r) <= 4 * one, side .. ": as wide as the map, to the seam's gold")
		T.ok(math.abs(a.t - m.t) <= 2 * one and math.abs(a.b - m.b) <= one, side .. ": as high")
		local list = rect(ns.F.list)
		T.ok(a.r <= list.l + TOL or a.l >= list.r - TOL, side .. ": clear of the list, so each change is seen on it")
		ns.F.cog:Click()
		WOW.Advance(SOON)
		T.ok(not p:IsShown(), "shut")
	end
end)

T.test("every page: its button lit, its name and note; Quest chain and Map drop to a low strip at the map's foot", function()
	local ns = open()
	local p = cog(ns)
	local O = ns.Layout.opt
	local foot, names, side = rect(p).b, {}, row(ns, "Quest list side")
	for i, P in ipairs(ns.OPTION_PAGES) do
		names[i] = P.name
		page(ns, P.name)
		local buttons = P.low and p.tabs or p.nav
		for n, b in ipairs(buttons) do
			T.eq(b.on or false, n == i, P.name .. ": lit alone")
			T.eq(b:IsVisible(), true, P.name .. ": the pages' names there")
		end
		T.eq((P.low and p.nav or p.tabs)[1]:IsVisible(), false, "not the others")
		T.near(p:GetHeight(), ns.U(ns.Px(P.low and O.low.h or O.h)), TOL, P.name .. ": how high")
		T.near(rect(p).b, foot, TOL, P.name .. ": at the map's foot")
		T.eq(side:IsVisible(), i == 1, P.name .. ": one page at a time")
		if not P.low then
			T.eq(p.title:GetText(), P.name)
			T.eq(p.sub:GetText(), P.note)
		end
	end
	T.eq(table.concat(names, ", "), "General, Theme, Quest list, Quest page, Quest chain, Map")
	p.tabs[1]:Click()
	WOW.Advance(SOON)
	T.ok(p.nav[1]:IsVisible(), "a name on the strip opens its page")
	T.eq(#ns.errors, 0)
end)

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
	T.ok(built("Quest list side") and not built("Gap between quests"), "General alone")
	ns.SetListGap(3)
	sizes(ns)
	T.eq(built("Gap between quests").words:GetText(), "3")
end)

T.test("no two controls for one setting; every saved field a control names is one", function()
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
		n = n + 1
		if s.field then
			T.ok(not seen[s.field], "twice: " .. s.field)
			seen[s.field] = true
			T.ok(ns.NUMS[s.field] or ns.KeptSetting(s.field) ~= nil, s.label .. " reads a saved field")
		end
	end
	T.ok(n >= 30, "all of them: " .. n)
end)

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
	T.ok(p:IsMouseEnabled(), "the map under it takes no click")
	ns.SetScale(110)
	T.near(p:GetScale(), ns.frame:GetScale(), 1e-9, "scaled with the log")
	T.near(rect(p).b, rect(ns.F.mmMap).b, ns.U(ns.Px(2)), "still over the map")
end)

T.test("Done shuts it, not the log; pointed at, its fill is brighter", function()
	local ns = open()
	local p = cog(ns)
	local was = p.done.fill._colorTex[1]
	enter(p.done)
	T.ok(p.done.fill._colorTex[1] > was, "brighter")
	leave(p.done)
	T.eq(p.done.fill._colorTex[1], was)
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
	local h0, list0, map0 = ns.frame:GetHeight(), rect(F.list), rect(F.mmMap)
	local sw = row(ns, "Show XP bar")
	T.ok(sw.on)
	sw:Click()
	T.eq(ns.db.xpShow, false, "saved")
	T.ok(not sw.on, "and shown off")
	T.ok(not F.footer:IsShown() and not F.seamParts[2]:IsShown(), "no footer, no seam")
	T.near(h0 - ns.frame:GetHeight(), 13.4, TOL, "13.4 shorter")
	T.same(rect(F.list), list0, "the list kept")
	T.same(rect(F.mmMap), map0, "the map kept")
	T.near(rect(p).b, rect(F.mmMap).b, ns.U(ns.Px(2)), "the settings over it still")
	ns.Hide()
	ns.Show()
	WOW.Advance(0.3)
	T.ok(not F.footer:IsShown(), "still none after a reopen")
	cog(ns)
	row(ns, "Show XP bar"):Click()
	T.near(ns.frame:GetHeight(), h0, TOL, "on: the height back")
	T.ok(F.footer:IsShown() and F.seamParts[2]:IsShown())
end)

T.test("pointing at a choice shows it on the log, unsaved; leaving puts the log back; a click keeps it", function()
	local ns = open({ texList = "coll" })
	ns.SetTex("heads", "look", "line") -- bare headings, no maps: the list's picture whole behind a full log
	ns.SetTex("open", "maps", false)
	cog(ns)
	page(ns, "Quest list")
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
	-- Spacing: a whole set at once
	cog(ns)
	sizes(ns)
	local spacing = row(ns, "Spacing")
	T.eq(lit(spacing), "Standard")
	enter(T.Choice(spacing, "Roomy"))
	T.eq(ns.Layout.row.font, 13, "tried: the list in it")
	leave(T.Choice(spacing, "Roomy"))
	T.eq(ns.Layout.row.font, 12)
	T.eq(ns.db.questText, nil)
end)

T.test("a choice that would move the window is only on a click: the list's side, how a quest opens, the scale", function()
	local ns = open()
	cog(ns)
	for label, field in pairs({ ["Quest list side"] = "mapSide", ["Quest page animation"] = "swapMotion" }) do
		for _, s in ipairs(row(ns, label).segs) do
			enter(s)
			T.eq(ns.Setting(field), ns.KeptSetting(field), label .. ": nothing tried")
			leave(s)
		end
	end
	T.Choice(row(ns, "Quest list side"), "Left"):Click()
	T.eq(ns.db.mapSide, "left")
	WOW.Advance(SOON) -- behind the settings, once they cover both sides
	T.eq(ns.Layout.mmBox.side, "left", "the window laid out anew")
	T.ok(ns.F.options:IsShown(), "the settings moved with it")
	T.Choice(row(ns, "Quest page animation"), "None"):Click()
	T.eq(ns.SwapMotion(), "instant")
end)

T.test("the list's sizes: each slider draws the list at it; Compact, Standard and Roomy set all seven", function()
	local ns = open()
	cog(ns)
	sizes(ns)
	local L, spacing = ns.Layout, row(ns, "Spacing")
	local function drawn()
		for _, r in ipairs(ns.F.rows) do
			if r:IsShown() then
				T.near(r:GetHeight(), ns.U(r.data.kind == "zone" and L.zone.h or L.row.h), 1e-6)
			end
		end
	end
	T.eq(L.row.h, 18, "today's pitch")
	local gap = row(ns, "Gap between quests")
	WOW.RunScript(gap, "OnMouseWheel", 1)
	T.eq(ns.db.listGap, 1, "saved")
	T.eq(L.row.h, 19)
	T.eq(gap.words:GetText(), "1")
	drawn()
	T.eq(lit(spacing), "", "sizes of your own: none of the three")
	local zone = L.zone.h
	T.Choice(spacing, "Roomy"):Click()
	T.eq(lit(spacing), "Roomy")
	for field, v in pairs(ns.LIST_SIZES.roomy) do
		T.eq(ns.Setting(field), v, field)
	end
	T.near(L.zone.h, zone + 4, 0.5, "4 higher, to the pixel")
	drawn()
	T.Choice(spacing, "Compact"):Click()
	T.ok(L.row.h < 18, "smaller words, closer rows")
	drawn()
	T.Choice(spacing, "Standard"):Click()
	for field in pairs(ns.LIST_SIZES.standard) do
		T.eq(ns.db[field], nil, field .. ": the default, unsaved")
	end
	T.eq(L.row.h, 18)
	ns.SetListGap(3)
	T.eq(T.Load({ db = ns.db, cdb = {} }).Layout.row.h, 21, "a saved gap applies at load")
end)

T.test("scale: 80 to 120 in fives; the window's scale follows and its top left stays on screen", function()
	local ns = open()
	cog(ns)
	local before = rect(ns.frame)
	WOW.RunScript(row(ns, "Window scale"), "OnMouseWheel", 1)
	T.eq(ns.db.scale, 105, "105 saved")
	T.eq(row(ns, "Window scale").words:GetText(), "105%")
	T.near(ns.frame:GetScale(), 1.05, 1e-9)
	local after = rect(ns.frame)
	T.near(after.l, before.l, TOL, "left kept on screen")
	T.near(after.t, before.t, TOL, "top kept on screen")
	ns.SetScale(200)
	T.eq(ns.Scale(), 120, "held at 120")
	ns.SetScale(83)
	T.eq(ns.Scale(), 85, "snapped to fives")
	ns.SetScale(100)
	T.eq(ns.db.scale, nil, "100: unsaved")
	local calls, was = 0, ns.ApplyScale
	ns.ApplyScale = function()
		calls = calls + 1
		was()
	end
	ns.SetScale(102.4)
	T.eq(calls, 0, "within one step: nothing drawn")
	ns.SetScale(103)
	T.eq(calls, 1)
end)

T.test("sounds: Opening and closing the log off silences the log's own", function()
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
	row(ns, "Opening and closing the log"):Click()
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
	local track = row(ns, "Gap between quests")
	local function at(share)
		WOW.cursorX = (track:GetLeft() + share * track:GetWidth()) * track:GetEffectiveScale()
	end
	at(0.5)
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	WOW.Advance(0.3) -- the knob comes to the hand
	T.eq(ns.ListGap(), 5, "pressed half way along 0 to 10: 5")
	T.eq(ns.Layout.row.h, 23, "the list's rows at 18 + 5")
	at(1.3)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 10, "dragged past the end: held")
	at(0.11)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 1, "dragged back")
	WOW.RunScript(track, "OnMouseUp", "LeftButton")
	at(0.9)
	WOW.Advance(SOON)
	T.eq(ns.ListGap() .. " " .. tostring(ns.db.listGap), "1 1", "after the release the pointer moves nothing")
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	WOW.Advance(0.3)
	WOW.RunScript(track, "OnHide") -- the settings shut mid-drag (the game hides the track with it)
	at(0)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 9, "hidden mid-drag: it stops")
	WOW.cursorX = nil
end)

T.test("the Scale slider's drag: the window stays as it is till the hand lets go; an outline shows the size it will have", function()
	local ns = open()
	cog(ns)
	local track = row(ns, "Window scale")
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
	T.eq(ns.Scale(), 100, "three quarters along 80 to 120: not yet")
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

----------------------------------------
-- What it needs, resetting, saving
----------------------------------------
T.test("without Questie: what needs it greyed, with what it needs under the pointer; the rest as ever; no error", function()
	local ns = open(nil, { noQuestie = true })
	cog(ns)
	for _, label in ipairs({ "Show reputation medallion", "Chain position", "Step details", "Steps with details", "Auto-open chains",
		"Quest icons and areas", "Dim other quests" }) do
		local r = row(ns, label)
		T.ok(r.cover:IsShown() and r:GetAlpha() < 1, label)
		enter(r.cover)
		T.ok(tostring(WOW.tooltip.lines[2].text):find("Questie", 1, true), label .. ": says so")
		leave(r.cover)
	end
	T.eq(row(ns, "Reward choice box").cover, nil)
	T.eq(#ns.errors, 0)
end)

T.test("Reset to defaults asks once; a click elsewhere cancels; the second click resets every setting", function()
	local ns = open({ listGap = 3, xpShow = false, mapSide = "left", texList = "smooth", look = "wine",
		lookTweaks = { wine = { btn = "steel" } } })
	local p = cog(ns)
	T.eq(ns.Layout.row.h, 21, "spacing 3 at load")
	p.reset:Click()
	T.eq(p.reset.text:GetText(), "Click again to reset", "asks")
	T.eq(ns.ListGap(), 3, "nothing reset yet")
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.eq(p.reset.text:GetText(), "Reset all settings", "a click elsewhere cancels")
	p.reset:Click()
	p.reset:Click()
	WOW.Advance(SOON)
	T.eq(ns.Layout.row.h, 18)
	T.ok(ns.XPShow() and ns.F.footer:IsShown(), "the XP bar")
	T.same({ ns.MapSide(), ns.Tex("list", "look"), ns.Look() }, { "right", "book", "classic" })
	T.eq(ns.db.lookTweaks, nil)
	T.eq(p.reset.text:GetText(), "Reset all settings", "the button back")
end)

T.test("saved picks survive a reload: off stays off, an off-step scale snaps, junk and defaults dropped", function()
	local ns = open({ xpShow = false, soundWindow = false, soundFocus = false, scale = 83, listGap = "x", texHeads = "map" })
	T.ok(not ns.XPShow() and not ns.SoundWindow() and not ns.SoundFocus(), "off")
	T.ok(not ns.F.footer:IsShown(), "no footer after the load")
	T.eq(ns.db.scale, 85, "83 snapped to 85")
	T.eq(ns.db.listGap, nil, "junk dropped")
	T.eq(ns.db.texHeads, nil, "a default unsaved")
	local ns2 = T.Load({ db = { schema = 3, xpShow = true, soundWindow = "no", scale = 100, listGap = 99 }, cdb = {} })
	T.ok(ns2.XPShow() and ns2.SoundWindow(), "anything but false: on")
	T.eq(ns2.db.xpShow, nil)
	T.eq(ns2.db.scale, nil)
	T.eq(ns2.db.listGap, 10, "held at the end")
end)
