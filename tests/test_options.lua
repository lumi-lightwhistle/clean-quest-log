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
	return T.SettingRow(ns, label) or T.fail("no row " .. label)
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
		local kids = { p:GetChildren() }
		T.ok(kids[1] and kids[1]:GetObjectType() == "ScrollFrame" and kids[2] == p.side,
			"built in order: the pages' scroll, then the side column (their levels follow)")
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
	T.eq(#ns.OPTION_PAGES, 10, "ten pages, Colours and Textures after General")
	T.eq(ns.OPTION_PAGES[2].name, "Colours")
	T.eq(ns.OPTION_PAGES[3].name, "Textures")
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
	-- in game nine pages ran into the switch at the foot (22 Dec 2026): each page open, the XP bar shown and cut away
	for _, xp in ipairs({ true, false }) do
		ns.SetXPShow(xp)
		for _, P in ipairs(ns.OPTION_PAGES) do
			page(ns, P.name)
			local O = ns.Layout.opt
			T.ok(rect(p.nav[#p.nav]).b >= rect(p).b + ns.U(O.foot + O.nav.pin), P.name .. ": the last page over Show sections")
		end
	end
	ns.SetXPShow(true)
	T.eq(page(ns, "General").links, nil, "General: one section, no links")
	local ql = page(ns, "Quest list") -- Rows, and Order since round 41 (your zone first)
	T.ok(ql.links and ql.links[1]:IsShown() and ql.links[2]:IsShown(), "the Quest list's Rows and Order links")
	local b = page(ns, "Quest page")
	T.ok(b.links and b.links[1]:IsShown() and b.links[2]:IsShown(), "the Quest page's Look and Rewards links")
	row(ns, "Drop cap") -- built
	ns.SetShowSections(false)
	ns.RefreshOptions()
	T.ok(not b.links[1]:IsShown(), "Show sections off: no links")
end)

T.test("pages built on first visit: the cog builds the open page only; a page shows settings changed before its first "
	.. "visit; each page built once, its section links with it", function()
	local ns = open()
	local K = ns.Opt
	local pageOf = {}
	for i, P in ipairs(ns.OPTION_PAGES) do
		for _, g in ipairs(P.groups) do
			for _, spec in ipairs(g.rows) do
				pageOf[spec] = i
			end
		end
	end
	local function built()
		local n = {}
		for _, r in ipairs(K.controls) do
			local i = r.spec and pageOf[r.spec]
			if i then
				n[i] = (n[i] or 0) + 1
			end
		end
		return n
	end
	local p = cog(ns)
	T.same(built(), { 2 }, "the first click: General's 2 rows only")
	local xpPage, quest = 9, 8
	T.eq(ns.OPTION_PAGES[xpPage].name, "XP bar")
	T.eq(p.nav[quest].links, nil, "no links before the Quest page's visit")
	ns.SetXPShow(false) -- changed while the XP bar page is not built yet
	local real, last = K.Pill, {}
	K.Pill = function(...)
		local sw = real(...)
		local set = sw.SetOn
		function sw:SetOn(on)
			last[self] = on
			return set(self, on)
		end
		return sw
	end
	page(ns, "XP bar")
	K.Pill = real
	local show = row(ns, "Show the XP bar")
	T.eq(last[show.sw], false, "its switch drawn off at its first visit")
	T.ok(greyed(row(ns, "Dividers")), "Dividers greyed at its first visit")
	local n = #K.controls
	page(ns, "General")
	T.ok(not show:IsVisible(), "General shown: the XP bar page hidden")
	page(ns, "XP bar")
	T.eq(#K.controls, n, "a second visit builds nothing")
	local b = page(ns, "Quest page")
	T.ok(b.links and b.links[1]:IsShown(), "the Quest page's links on its first visit")
	T.eq(p.title:GetText(), "Quest page")
	ns.SetXPShow(true)
	-- every page visited: each frame at the level the window's tree rule gave the rest at create (ns.SetTreeLevel:
	-- its parent's + 1, or + raise), as when all 8 were built at the first click
	for _, P in ipairs(ns.OPTION_PAGES) do
		page(ns, P.name)
	end
	local want = {}
	for i, P in ipairs(ns.OPTION_PAGES) do
		for _, g in ipairs(P.groups) do
			for _, spec in ipairs(g.rows) do -- the tiles' grids are no rows (tests/test_colours.lua)
				want[i] = (want[i] or 0) + (spec.kind ~= "inset" and spec.kind ~= "looks" and 1 or 0)
			end
		end
	end
	T.same(built(), want, "every page's rows, each once")
	local off = {}
	local function walk(fr)
		for _, c in ipairs({ fr:GetChildren() }) do
			if c:GetFrameLevel() ~= fr:GetFrameLevel() + (c.raise or 1) then
				off[#off + 1] = c:GetFrameLevel() - fr:GetFrameLevel()
			end
			walk(c)
		end
	end
	walk(p)
	T.same(off, {}, "every frame at its parent's level + 1 (+ raise)")
end)

T.test("a switch: the row's click flips the idea and saves it; the switch itself too", function()
	local ns = open()
	cog(ns)
	local r = row(ns, "Drop cap")
	T.ok(ns.Idea("dropcap"), "on by default")
	r:Click()
	T.eq(ns.db.ideas.dropcap, false, "off, saved")
	r.sw:Click()
	T.eq(ns.db.ideas.dropcap, true, "on again")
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

T.test("the wheel glides the page a notch, though a scroll frame gives its offset back a hair off (in game, 22 Dec 2026)", function()
	local ns = open()
	local p = cog(ns)
	page(ns, "Colours")
	local scroll = p.scroll
	scroll._vrange = ns.U(400)
	local real = scroll.GetVerticalScroll
	function scroll:GetVerticalScroll()
		return real(self) * (1 + 3e-8)
	end
	WOW.RunScript(scroll, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(real(scroll), ns.U(ns.Layout.opt.wheel), 0.01, "one notch")
	WOW.RunScript(scroll, "OnMouseWheel", -1)
	WOW.Advance(0.05)
	WOW.RunScript(scroll, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(real(scroll), ns.U(3 * ns.Layout.opt.wheel), 0.01, "two more, the second mid-run")
end)

T.test("quest spacing: the steppers go 0 to 6; the quests' rows 18 + gap high; the list draws at it", function()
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
			local zone = fr.data.kind == "zone"
			drawn = drawn + (zone and 0 or 1)
			T.near(fr:GetHeight(), U(zone and L.zone.h or 19), 1e-6, "a quest's row 19 high, a heading as it was")
		end
	end
	T.ok(drawn > 5, "quests drawn")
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

T.test("greyed rows: Page turn with Opening and going back None (itself never greyed); a click does nothing", function()
	local ns = open()
	cog(ns)
	local cap = row(ns, "Drop cap")
	T.ok(not greyed(cap), "usable at first")
	T.ok(not greyed(cap), "the drop cap never greyed")
	T.ok(not greyed(row(ns, "Page turn")), "Slide (the default): Page turn usable")
	T.ok(not greyed(row(ns, "Opening and going back")), "Opening and going back usable")
	seg(row(ns, "Opening and going back"), "None"):Click()
	T.eq(ns.SwapMotion(), "instant")
	T.ok(greyed(row(ns, "Page turn")), "None: Page turn greyed")
	T.ok(not greyed(row(ns, "Opening and going back")), "Opening and going back never greyed")
	seg(row(ns, "Opening and going back"), "Fade"):Click()
	T.ok(not greyed(row(ns, "Page turn")), "Fade: Page turn usable again")
	seg(row(ns, "Opening and going back"), "None"):Click()
	local turn = row(ns, "Page turn")
	turn.blocker:GetScript("OnEnter")(turn.blocker)
	T.ok(GameTooltip:IsShown(), "the tooltip says what it needs")
	turn.blocker:GetScript("OnLeave")(turn.blocker)
end)

T.test("without Questie: quest areas, the reputation medallion and the chain greyed, the chain page's notice", function()
	local ns = open(nil, true)
	cog(ns)
	T.ok(greyed(row(ns, "Show quest areas with")), "quest areas greyed")
	T.eq(seg(row(ns, "Show quest areas with"), "Blizzard").fill:IsShown(), true, "Blizzard lit")
	T.ok(greyed(row(ns, "Reputation medallion")), "the reputation medallion greyed: Questie its only source")
	T.ok(greyed(row(ns, "Dim other quests' icons")), "dimming other quests' icons greyed: they are Questie's")
	for _, label in ipairs({ "Where it opens", "Step detail", "Show it on", "Markers", "XP on each step" }) do
		T.ok(greyed(row(ns, label)), label .. " greyed")
	end
	page(ns, "Quest chain")
	local function holds(fr, text) -- a string with these words anywhere under fr
		for _, r in ipairs({ fr:GetRegions() }) do
			if r.GetText and r:GetText() == text then
				return true
			end
		end
		for _, c in ipairs({ fr:GetChildren() }) do
			if holds(c, text) then
				return true
			end
		end
		return false
	end
	local chainPage = row(ns, "Where it opens"):GetParent():GetParent()
	T.ok(chainPage:IsVisible() and holds(chainPage, ns.OPTION_PAGES[8].questieNote), "the chain page's notice")
end)

T.test("Reset to defaults asks once; a click elsewhere cancels; the second click resets every setting", function()
	local ns = open({ listGap = 3, xpShow = false, showSections = false, mapSide = "left",
		ideas = { dropcap = false } })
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
	T.ok(ns.Idea("dropcap"), "the drop cap")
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

-- Whether two boxes (rect's) overlap (touching is apart).
local function meet(a, b)
	local w = math.min(a.r, b.r) - math.max(a.l, b.l)
	local h = math.min(a.t, b.t) - math.max(a.b, b.b)
	return w > 1e-3 and h > 1e-3
end

T.test("the light at 100% and 120% on the map, list, panel, page, rewards and chain; none overlap", function()
	wide(function()
		local ns = open()
		local F = ns.F
		ns.OpenSwap() -- the quest's page in the list's place: its parts lit as they show
		cog(ns)
		local function lit(label)
			row(ns, label).Enter()
			local b, tag = rect(F.optLight), F.optLight.chip.text:GetText()
			row(ns, label).Leave()
			return b, tag
		end
		local function same(got, want, key, at)
			for _, k in ipairs({ "l", "t", "r", "b" }) do
				T.near(got[k], want[k], 0.01, key .. "." .. k .. at)
			end
		end
		for _, scale in ipairs({ 100, 120 }) do
			local at = " at " .. scale .. "%"
			if scale ~= 100 then
				ns.SetScale(scale) -- the light was made at 100%: it follows
			end
			local map, list, page = rect(F.mmMap), rect(F.list), rect(F.page)
			local boxes = {}
			local function check(key, label, want, tag)
				local b, said = lit(label)
				same(b, want, key, at)
				T.eq(said, tag, key .. " named" .. at)
				boxes[key] = b
			end
			check("map", "Show quest areas with", map, "Map")
			check("list", "Focusing and tracking", list, "Quest list (Back shows it)")
			check("panel", "Opening and going back", list, "The quest, in the list's place")
			check("page", "Drop cap", page, "Quest page")
			check("rewards", "Reputation medallion", rect(F.rwPin), "Rewards")
			local body = rect(F.drawerBody)
			check("chain", "Where it opens", { l = body.l, r = body.r, t = body.t, b = map.b },
				"Quest chain (opens here)")
			for _, pair in ipairs({ { "map", "list" }, { "map", "panel" }, { "chain", "panel" } }) do
				T.eq(meet(boxes[pair[1]], boxes[pair[2]]), false, pair[1] .. " and " .. pair[2] .. " apart" .. at)
			end
			T.near(F.optLight:GetScale(), ns.frame:GetScale(), 1e-9, "the light at the log's scale" .. at)
		end
	end)
end)

-- The game sets a scroll frame's child at its top-left; the stub leaves it where it was put (nowhere).
local function placeChild(region)
	local f = region
	while f:GetParent():GetObjectType() ~= "ScrollFrame" do
		f = f:GetParent()
	end
	f:SetPoint("TOPLEFT", f:GetParent(), "TOPLEFT", 0, 0)
end

T.test("a slider's drag: the press sets the value under the pointer, it follows to the release, then stops", function()
	local ns = open()
	cog(ns)
	page(ns, "Quest list")
	local track = row(ns, "Quest spacing").track
	placeChild(track)
	local function at(share)
		WOW.cursorX = (track:GetLeft() + share * track:GetWidth()) * track:GetEffectiveScale()
	end
	at(0.5)
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(ns.ListGap(), 3, "pressed half way along 0 to 6: 3")
	T.eq(ns.Layout.row.h, 21, "the list's rows at 18 + 3")
	at(1.3)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 6, "dragged past the end: held at 6")
	at(0.1)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 1, "dragged back: 0.6 rounds to 1")
	T.eq(ns.db.listGap, 1, "saved as it goes")
	WOW.RunScript(track, "OnMouseUp", "LeftButton")
	at(0.9)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 1, "after the release the pointer moves nothing")
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(ns.ListGap(), 5)
	WOW.RunScript(track, "OnHide") -- the settings window shut mid-drag (the game hides the track with it)
	at(0)
	WOW.NextFrame()
	T.eq(ns.ListGap(), 5, "hidden mid-drag: it stops")
end)

T.test("the Scale slider's drag follows the pointer, not the window it rescales under it; a still pointer holds", function()
	local ns = open()
	cog(ns)
	local track = row(ns, "Scale").track
	placeChild(track)
	local es = track:GetEffectiveScale()
	local x0, w0 = track:GetLeft() * es, track:GetWidth() * es -- where the track was on screen at the press
	local function at(share)
		WOW.cursorX = x0 + share * w0
	end
	at(0.75)
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(ns.Scale(), 110, "pressed three quarters along 80 to 120: 110")
	T.near(ns.F.options:GetScale(), 1.1, 1e-9, "the settings window rescaled with the log")
	for _ = 1, 4 do
		WOW.NextFrame()
	end
	T.eq(ns.Scale(), 110, "the pointer still: the value holds as the window moves under it")
	at(0.25)
	WOW.NextFrame()
	T.eq(ns.Scale(), 90, "dragged to a quarter of where the track was: 90")
	WOW.NextFrame()
	T.eq(ns.Scale(), 90, "and holds")
	WOW.RunScript(track, "OnMouseUp", "LeftButton")
	at(1)
	WOW.NextFrame()
	T.eq(ns.Scale(), 90, "after the release the pointer moves nothing")
	WOW.cursorX = nil
end)

T.test("a value that hides the slider during the press stops the drag cleanly: no handler left running", function()
	local ns = open()
	cog(ns)
	local r = row(ns, "Scale")
	local track, set = r.track, r.spec.set
	placeChild(track)
	r.spec.set = function(v) -- as if the setting shut the settings window (the game hides the track with it)
		set(v)
		WOW.RunScript(track, "OnHide")
	end
	WOW.cursorX = (track:GetLeft() + 0.75 * track:GetWidth()) * track:GetEffectiveScale()
	WOW.RunScript(track, "OnMouseDown", "LeftButton")
	T.eq(ns.Scale(), 110, "the press set its value")
	T.eq(track:GetScript("OnUpdate"), nil, "the drag stopped with the hide")
	WOW.NextFrame()
	r.spec.set = set
	WOW.cursorX = nil
end)

T.test("the settings window's X and Done shut it; pointing at them lights them, leaving puts them back", function()
	local ns = open()
	local p = cog(ns)
	local OC, A = ns.C.opt, ns.C.optA
	local bar = p.title:GetParent()
	local close, done
	for _, fr in ipairs(WOW.frames) do
		if fr:GetParent() == bar and fr:GetObjectType() == "Button" then
			close = fr
		elseif fr.text and fr:GetObjectType() == "Button" and fr.text:GetText() == "Done" then
			done = fr
		end
	end
	local function colours(f, layer)
		local out = {}
		for _, t in ipairs({ f:GetRegions() }) do
			if t:GetDrawLayer() == layer and t._colorTex then
				local c = t._colorTex
				out[#out + 1] = string.format("%.2f,%.2f,%.2f,%.2f", c[1], c[2], c[3], c[4])
			end
		end
		return table.concat(out, " ")
	end
	local accent = string.format("%.2f,%.2f,%.2f", OC.accent[1], OC.accent[2], OC.accent[3])
	local strokes = colours(close, "ARTWORK")
	T.eq(strokes, "1.00,1.00,1.00,0.70 1.00,1.00,1.00,0.70", "the X: two white strokes")
	WOW.RunScript(close, "OnEnter")
	T.eq(colours(close, "ARTWORK"), accent .. ",1.00 " .. accent .. ",1.00", "pointed at: the strokes in the accent")
	T.ok(colours(close, "BORDER"):find(accent .. string.format(",%.2f", A.hot), 1, true), "and its edges")
	WOW.RunScript(close, "OnLeave")
	T.eq(colours(close, "ARTWORK"), strokes, "left: white again")
	close:Click()
	T.eq(p:IsShown(), false, "the X shuts the settings")
	T.eq(ns.frame:IsShown(), true, "not the log")
	cog(ns)
	local fill = colours(done, "BACKGROUND")
	WOW.RunScript(done, "OnEnter")
	T.ok(colours(done, "BACKGROUND") ~= fill, "Done pointed at: its fill brighter")
	T.ok(colours(done, "BORDER"):find(string.format(",%.2f", A.doneHot), 1, true), "and its edges")
	WOW.RunScript(done, "OnLeave")
	T.eq(colours(done, "BACKGROUND"), fill, "left: as it was")
	done:Click()
	T.eq(p:IsShown(), false, "Done shuts it")
end)
