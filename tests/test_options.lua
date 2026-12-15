-- options: the settings window (UI/Options/; the user's pick, 15 Dec 2026, the mock in
-- CQL-session-prompts/37-settings-window): made on first use; the cog opens it beside the log, as tall as it; every
-- page; switches, sliders and choices save and redraw; greyed rows say what they need; the XP bar off closes the window
-- up; quest spacing, scale, glides and the two sounds; Reset to defaults asks once; one Esc shuts both; the light.

local function open(db, noQuestie)
	T.MockLog()
	if not noQuestie then
		T.FakeQuestie()
	end
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	return ns
end

-- The user's screen in units (UIParent 2133.3 x 1200), for the docking; the stub's own is 1365.33 x 768.
local function wide(fn)
	local w, h = UIParent._w, UIParent._h
	UIParent._w, UIParent._h = 2133.33, 1200
	local ok, err = pcall(fn)
	UIParent._w, UIParent._h = w, h
	if not ok then
		error(err, 0)
	end
end

local function cog(ns)
	ns.F.cog:Click()
	WOW.Advance(0.1)
	return ns.F.options
end

local function row(ns, label)
	for _, r in ipairs(ns.Opt.controls) do
		if r.spec and r.spec.label == label then
			return r
		end
	end
	T.fail("no row " .. label)
end

local function seg(r, text)
	for _, s in ipairs(r.segs) do
		if s.label:GetText() == text then
			return s
		end
	end
	T.fail("no choice " .. text)
end

local function page(ns, name)
	for _, b in ipairs(ns.F.options.nav) do
		if b.label:GetText() == name then
			b:Click()
			return b
		end
	end
	T.fail("no page " .. name)
end

local function rect(f)
	local l, t, r, b = WOW.AbsRect(f)
	return { l = l, t = t, r = r, b = b }
end

local function greyed(r)
	return math.abs(r:GetAlpha() - 0.4) < 1e-6 and r.blocker:IsShown()
end

T.test("made on first use; the cog opens it 6 right of the log, 790 wide, as tall as it; the cog again shuts it", function()
	wide(function()
		local ns = open()
		ns.frame:ClearAllPoints()
		ns.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 66.8, -30.9) -- the user's place
		T.eq(ns.F.options, nil, "no settings window before the cog")
		local p = cog(ns)
		T.ok(p and p:IsShown(), "shown")
		local w, o = rect(ns.frame), rect(p)
		T.near(o.l - w.r, 6, 1e-3, "docked 6 right of the log")
		T.near(o.r - o.l, 790, 1e-3, "790 wide")
		T.near(o.t, w.t, 1e-3, "top with the log's")
		T.near(o.b, w.b, 1e-3, "foot with the log's")
		cog(ns)
		T.ok(not p:IsShown(), "the cog shuts it")
	end)
end)

T.test("no room on the right: it docks on the log's left; no room either side: pulled back onto the screen", function()
	wide(function()
		local ns = open()
		ns.frame:ClearAllPoints()
		ns.frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
		local p = cog(ns)
		local w, o = rect(ns.frame), rect(p)
		T.near(w.l - o.r, 6, 1e-3, "6 left of the log")
		ns.frame:ClearAllPoints()
		ns.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		ns.PlaceOptions()
		o = rect(p)
		T.near(o.r, 2133.33, 1e-3, "on the right, at the screen's edge")
	end)
end)

T.test("every page: its button lit, its name on top; the section links under the open page", function()
	local ns = open()
	local p = cog(ns)
	T.eq(#ns.OPTION_PAGES, 8, "eight pages")
	for i, P in ipairs(ns.OPTION_PAGES) do
		local b = page(ns, P.name)
		T.eq(p.title:GetText(), P.name, "title " .. P.name)
		T.ok(b.accent:IsShown(), "lit " .. P.name)
		for j, other in ipairs(p.nav) do
			if j ~= i then
				T.ok(not other.accent:IsShown(), P.name .. ": not lit " .. ns.OPTION_PAGES[j].name)
			end
		end
	end
	local b = page(ns, "General")
	T.ok(b.links and b.links[1]:IsShown() and b.links[2]:IsShown(), "General's Layout and Frame links")
	row(ns, "Warm stone") -- built
	ns.SetShowSections(false)
	ns.RefreshOptions()
	T.ok(not b.links[1]:IsShown(), "Show sections off: no links")
end)

T.test("a switch: the row's click flips the idea and saves it; the switch itself too", function()
	local ns = open()
	cog(ns)
	local r = row(ns, "Warm stone")
	T.ok(ns.Idea("warm"), "on by default")
	r:Click()
	T.eq(ns.db.ideas.warm, false, "off, saved")
	r.sw:Click()
	T.eq(ns.db.ideas.warm, true, "on again")
	local hover = row(ns, "Mark the quest you point at")
	hover:Click()
	T.eq(ns.MapHover(), "off", "Mark the quest you point at: off")
end)

T.test("the XP bar off: saved, the footer and its seam gone, the window 13.4 shorter, the panes and map kept; on again", function()
	local ns = open()
	local p = cog(ns)
	page(ns, "XP bar")
	local F, L = ns.F, ns.Layout
	local h0, list0, map0 = ns.frame:GetHeight(), rect(F.list), rect(F.mmMap)
	local divs = row(ns, "Dividers")
	T.ok(not greyed(divs), "dividers usable")
	row(ns, "Show the XP bar"):Click()
	T.eq(ns.db.xpShow, false, "saved")
	T.ok(not F.footer:IsShown(), "no footer")
	T.ok(not F.seamParts[2]:IsShown(), "no footer seam")
	T.near(h0 - ns.frame:GetHeight(), 13.4, 1e-3, "13.4 shorter")
	T.same(rect(F.list), list0, "the list kept")
	T.same(rect(F.mmMap), map0, "the map kept")
	T.near(rect(p).b, rect(ns.frame).b, 1e-3, "the settings window as tall as the log")
	T.ok(greyed(divs), "dividers greyed")
	ns.Hide()
	ns.Show()
	WOW.Advance(0.3)
	T.ok(not F.footer:IsShown(), "still none after a reopen")
	ns.SetXPShow(true)
	T.near(ns.frame:GetHeight(), h0, 1e-3, "on: the height back")
	T.ok(F.footer:IsShown() and F.seamParts[2]:IsShown(), "on: the footer and its seam back")
	T.ok(ns.db.xpShow ~= false, "on saved")
	T.eq(L.win.h, h0 / L.k, "L.win.h back")
end)

T.test("quest spacing: the steppers go 0 to 6; the rows' pitch 18 + gap; the list draws at it", function()
	local ns = open()
	cog(ns)
	local r, L, U = row(ns, "Quest spacing"), ns.Layout, ns.U
	T.eq(L.row.h, 18, "today's pitch")
	r.less:Click()
	T.eq(ns.ListGap(), 0, "held at 0")
	r.more:Click()
	T.eq(ns.db.listGap, 1, "1 saved")
	T.eq(L.row.h, 19, "pitch 19")
	local drawn = 0
	for _, fr in ipairs(ns.F.rows) do
		if fr:IsShown() then
			drawn = drawn + 1
			T.near(fr:GetHeight(), U(19), 1e-6, "a drawn row 19 high")
		end
	end
	T.ok(drawn > 5, "rows drawn")
	for _ = 1, 10 do
		r.more:Click()
	end
	T.eq(ns.ListGap(), 6, "held at 6")
	for _ = 1, 10 do
		r.less:Click()
	end
	T.eq(ns.db.listGap, nil, "0: unsaved")
	T.eq(L.row.h, 18, "pitch back")
	ns.SetListGap(3)
	local ns2 = T.Load({ db = ns.db, cdb = { selected = 6184 } })
	T.eq(ns2.Layout.row.h, 21, "a saved gap applies at load")
end)

T.test("scale: 80 to 120 in fives; the window's scale follows and its top-left stays on screen", function()
	local ns = open()
	cog(ns)
	local r = row(ns, "Scale")
	local before = rect(ns.frame)
	r.more:Click()
	T.eq(ns.db.scale, 105, "105 saved")
	T.near(ns.frame:GetScale(), 1.05, 1e-9, "the window at 1.05")
	local after = rect(ns.frame)
	T.near(after.l, before.l, 1e-3, "left kept on screen")
	T.near(after.t, before.t, 1e-3, "top kept on screen")
	T.near(after.r - after.l, (before.r - before.l) * 1.05, 1e-3, "5 % wider on screen")
	ns.SetScale(200)
	T.eq(ns.Scale(), 120, "held at 120")
	ns.SetScale(83)
	T.eq(ns.Scale(), 85, "snapped to fives")
	ns.SetScale(100)
	T.eq(ns.db.scale, nil, "100: unsaved")
	T.near(ns.frame:GetScale(), 1, 1e-9, "the window at 1")
end)

T.test("no Glides: the Animation page holds only Opening and going back; an old saved glide dropped", function()
	local ns = open({ glide = "off" })
	T.eq(ns.db.glide, nil, "dropped at load")
	cog(ns)
	page(ns, "Animation")
	local labels = {}
	for _, P in ipairs(ns.OPTION_PAGES) do
		if P.name == "Animation" then
			for _, g in ipairs(P.groups) do
				for _, r in ipairs(g.rows) do
					labels[#labels + 1] = r.label
				end
			end
		end
	end
	T.same(labels, { "Opening and going back" })
	seg(row(ns, "Opening a quest"), "In its place"):Click()
	local r = row(ns, "Opening and going back")
	T.eq(#r.segs, 3, "None, Fade, Slide")
	T.eq(r.segs[1].label:GetText(), "None")
end)

T.test("sounds: Opening and closing the log off silences the log's own sounds", function()
	local ns = open()
	local played = 0
	local was = PlaySound
	PlaySound = function()
		played = played + 1
	end
	ns.Hide()
	ns.Show()
	local on = played
	T.ok(on >= 2, "both sounds by default")
	ns.SetSoundWindow(false)
	ns.Hide()
	ns.Show()
	T.eq(played, on, "none while off")
	PlaySound = was
end)

T.test("greyed rows: Drop cap and Ink rules with Blizzard's page, XP on ready quests with Blizzard's list, Page turn "
	.. "and Opening and going back without In its place; a click does nothing", function()
	local ns = open()
	cog(ns)
	local cap, xp = row(ns, "Drop cap"), row(ns, "XP on quests ready to hand in")
	T.ok(not greyed(cap) and not greyed(xp), "usable at first")
	seg(row(ns, "Page style"), "Blizzard"):Click()
	T.eq(ns.MapPage(), "bz", "Blizzard's page")
	T.ok(greyed(cap) and greyed(row(ns, "Ink rules")), "drop cap and ink rules greyed")
	seg(row(ns, "List style"), "Blizzard"):Click()
	T.ok(greyed(xp), "XP greyed")
	T.ok(greyed(row(ns, "Page turn")) and greyed(row(ns, "Opening and going back")), "split: swap's rows greyed")
	seg(row(ns, "Opening a quest"), "In its place"):Click()
	T.ok(not greyed(row(ns, "Page turn")), "In its place: Page turn usable")
	cap.blocker:GetScript("OnEnter")(cap.blocker)
	T.ok(GameTooltip:IsShown(), "the tooltip says what it needs")
	cap.blocker:GetScript("OnLeave")(cap.blocker)
end)

T.test("without Questie: quest areas and the chain greyed, With chain unpickable, the chain page's notice", function()
	local ns = open(nil, true)
	cog(ns)
	T.ok(greyed(row(ns, "Show quest areas with")), "quest areas greyed")
	T.eq(seg(row(ns, "Show quest areas with"), "Blizzard").fill:IsShown(), true, "Blizzard lit")
	local rw = row(ns, "Rewards style")
	local chain = seg(rw, "With chain")
	T.ok(chain.na, "With chain needs Questie")
	chain:Click()
	T.eq(ns.MapRewards(), "cql", "not picked")
	for _, label in ipairs({ "Where it opens", "Step detail", "Show it on", "Markers", "XP on each step", "Path line" }) do
		T.ok(greyed(row(ns, label)), label .. " greyed")
	end
	page(ns, "Quest chain")
end)

T.test("Reset to defaults asks once; a click elsewhere cancels; the second click resets every setting", function()
	local ns = open({ listGap = 3, xpShow = false, showSections = false, mapSide = "left",
		ideas = { warm = false } })
	local p = cog(ns)
	T.eq(ns.Layout.row.h, 21, "spacing 3 at load")
	p.reset:Click()
	T.eq(p.reset.text:GetText(), "Click again to reset", "asks")
	T.eq(ns.ListGap(), 3, "nothing reset yet")
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.eq(p.reset.text:GetText(), "Reset to defaults", "a click elsewhere cancels")
	p.reset:Click()
	p.reset:Click()
	T.eq(ns.ListGap(), 0, "spacing")
	T.eq(ns.Layout.row.h, 18, "pitch")
	T.ok(ns.XPShow() and ns.F.footer:IsShown(), "the XP bar")
	T.ok(ns.ShowSections(), "show sections")
	T.eq(ns.MapSide(), "right", "list side")
	T.ok(ns.Idea("warm"), "the ideas")
	T.eq(p.reset.text:GetText(), "Reset to defaults", "the button back")
end)

T.test("one Esc shuts the log and the settings; the log opens again without them", function()
	local ns = open()
	local p = cog(ns)
	WOW.PressEscape()
	WOW.Advance(0.1)
	T.ok(not ns.frame:IsShown(), "the log shut")
	T.ok(not p:IsVisible(), "the settings shut")
	ns.Show()
	WOW.Advance(0.1)
	T.ok(not p:IsShown(), "not back with the log")
end)

T.test("the light: pointing at a row lights its part of the log with its name; leaving puts it out", function()
	local ns = open()
	cog(ns)
	page(ns, "XP bar")
	local r = row(ns, "Show the XP bar")
	r.Enter()
	local light = ns.F.optLight
	T.ok(light and light:IsShown(), "lit")
	T.eq(light.chip.text:GetText(), "XP bar", "named")
	T.ok(r.edge:IsShown(), "the row edged")
	r.Leave()
	T.ok(not light:IsShown(), "out")
	row(ns, "List side").Enter()
	T.eq(light.chip.text:GetText(), "The whole window", "the frame")
	ns.F.options:Hide()
	T.ok(not light:IsShown(), "out as the window shuts")
end)

T.test("saved switches and sliders survive a reload: off stays off, an off-step scale snaps, junk dropped", function()
	local ns = open({ xpShow = false, soundWindow = false, soundFocus = false, showSections = false, scale = 83,
		listGap = "x" })
	T.ok(not ns.XPShow() and not ns.SoundWindow() and not ns.SoundFocus() and not ns.ShowSections(), "all four off")
	T.ok(not ns.F.footer:IsShown(), "no footer after the load")
	T.eq(ns.db.scale, 85, "83 snapped to 85")
	T.eq(ns.db.listGap, nil, "junk dropped")
	local db = { xpShow = true, soundWindow = "no", scale = 100, listGap = 9 }
	local ns2 = T.Load({ db = db, cdb = {} })
	T.ok(ns2.XPShow() and ns2.SoundWindow(), "anything but false: on (unsaved)")
	T.eq(ns2.db.xpShow, nil)
	T.eq(ns2.db.scale, nil, "the default unsaved")
	T.eq(ns2.db.listGap, 6, "held at 6")
end)

T.test("a slider drag within one step saves and redraws nothing", function()
	local ns = open()
	local calls, was = 0, ns.ApplyScale
	ns.ApplyScale = function()
		calls = calls + 1
		was()
	end
	ns.SetScale(101)
	ns.SetScale(102.4)
	T.eq(calls, 0, "still 100: no redraw")
	ns.SetScale(103)
	T.eq(calls, 1, "105: one redraw")
	ns.SetScale(104)
	T.eq(calls, 1, "105 again: none")
end)

T.test("over the docked map: a toplevel at the log's scale and strata, raised after the map by the window's stack", function()
	local ns = open()
	local p = cog(ns)
	T.eq(p:GetParent(), UIParent, "not the log's child")
	T.eq(p:GetFrameStrata(), ns.frame:GetFrameStrata(), "the log's strata")
	T.ok(p:GetRaisedFrameLevel() > ns.frame:GetRaisedFrameLevel(), "raised after the log")
	local map = ns.MapDock.Docked() and ns.MapDock.Map()
	if map then
		T.ok(p:GetRaisedFrameLevel() > map:GetRaisedFrameLevel(), "raised after the map")
	end
	ns.Stack(true)
	T.ok(p:GetRaisedFrameLevel() > ns.frame:GetRaisedFrameLevel(), "and on every raise")
	ns.SetScale(110)
	T.near(p:GetScale(), ns.frame:GetScale(), 1e-9, "scaled with the log")
end)
