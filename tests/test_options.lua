-- options: the settings window (UI/Options/; the user's picks 23 and 24 Dec 2026, docs/decisions/settings.md): exactly over the map,
-- lower for what is about the map or the chain; its pages and their parts; each control saves and draws at once; pointing at a
-- choice tries it on the log, unsaved; greyed ones say what they need; Reset asks once; one Esc shuts both. What the log shows
-- beside each page: test_optionsview.lua.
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

local page = T.SettingsPage

local function row(ns, label)
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

local function sizes(ns)
	page(ns, "Quest list", "Size and spacing")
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

-- How red a button's words are: one lit has the accent's, the rest white.
local function pale(b)
	return select(3, b.label:GetTextColor())
end

T.test("every page: its name lit and marked, its hint at the foot; Quest chain and Map as low as their settings", function()
	local ns = open()
	local p = cog(ns)
	local O, W = ns.Layout.opt, ns.Opt.Win
	local foot, wide, names, side = rect(p).b, p:GetWidth(), {}, row(ns, "Quest list side")
	for i, P in ipairs(ns.OPTION_PAGES) do
		names[i] = P.name
		local leaf = page(ns, P.name)
		for n, b in ipairs(p.nav) do
			T.eq(b:IsVisible(), true, P.name .. ": every page's name there")
			if n ~= i then
				T.ok(pale(b) > pale(p.nav[i]), P.name .. ": lit alone")
			end
		end
		T.near(rect(W.mark).l, rect(p.nav[i]).l, TOL, P.name .. ": the mark under it")
		T.near(rect(W.mark).r, rect(p.nav[i]).r, TOL, P.name .. ": as wide")
		T.near(p:GetHeight(), ns.U(ns.Px(P.high or O.h)), TOL, P.name .. ": how high")
		T.near(p:GetWidth(), wide, TOL, P.name .. ": as wide as ever")
		T.near(rect(p).b, foot, TOL, P.name .. ": at the map's foot")
		T.eq(side:IsVisible(), i == 1, P.name .. ": one page at a time")
		T.eq(leaf:IsVisible(), true)
		if P.hint then
			T.eq(leaf.hint:GetText(), P.hint)
			T.ok(leaf.hint:IsVisible(), P.name .. ": its hint")
		end
	end
	T.eq(table.concat(names, ", "), "General, Theme, Quest list, Quest page, Quest chain, Map")
	T.eq(#ns.errors, 0)
end)
-- every page visited stays up under the next
T.catches("l.Turn(i == n, snap)", "l.Turn(true, snap)")
-- the chain's and the map's page cover the map
T.catches('= W.Says("high") or ', "= ")

T.test("a page's parts: a name across its top each, one part on show; it stays on it from page to page, the settings on theirs", function()
	local ns = open()
	local p = cog(ns)
	for name, parts in pairs({ Theme = "Theme, Quest names, Chain steps", ["Quest list"] = "Background, Zone headings, Size and spacing" }) do
		local leaf = page(ns, name)
		local got = {}
		for i, b in ipairs(leaf.parts) do
			got[i] = b.label:GetText()
			b:Click()
			WOW.Advance(SOON)
			for n, l in pairs(leaf.box.leaves) do
				T.eq(l:IsVisible(), n == i, name .. ", " .. got[i] .. ": alone")
			end
			for n, other in ipairs(leaf.parts) do
				T.ok(n == i or pale(other) > pale(b), got[i] .. ": lit alone")
			end
			local def = leaf.box.defs[i]
			T.eq(def.note and leaf.box.leaves[i].note:GetText(), def.note, "what it is, beside the names")
		end
		T.eq(table.concat(got, ", "), parts)
	end
	page(ns, "General")
	local list = page(ns, "Quest list")
	T.ok(list.box.leaves[3]:IsVisible(), "back on the part it was left on")
	p.done:Click()
	WOW.Advance(SOON)
	cog(ns)
	T.ok(list.box.leaves[3]:IsVisible(), "and the settings on the page")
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
	ns.KeepSettings({ listGap = 3 })
	page(ns, "Quest list")
	T.ok(not built("Gap between quests"), "a part of one, on its own first visit")
	sizes(ns)
	T.eq(built("Gap between quests").words:GetText(), "3")
end)

T.test("no two controls for one setting; every saved field a control names is one", function()
	local ns = open()
	cog(ns)
	for _ = 1, 2 do -- built on the first visit alone
		for _, P in ipairs(ns.OPTION_PAGES) do
			for _, b in ipairs(page(ns, P.name).parts or {}) do
				b:Click()
				WOW.Advance(SOON)
			end
		end
	end
	local seen, n = {}, 0
	for _, r in ipairs(ns.Opt.controls) do
		local s = r.spec
		n = n + 1
		if s.field then
			T.ok(not seen[s.field], "twice: " .. s.field)
			seen[s.field] = true
			T.ok(ns.SETTINGS[s.field].outside or ns.KeptSetting(s.field) ~= nil, s.label .. " reads a saved field")
		end
	end
	T.ok(n >= 28, "all of them: " .. n)
end)
-- a page built again at every visit
T.catches("if not (leaf and leaf.whole) then", "if true then")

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
	T.ok(p:IsMouseEnabled(), "the map under it takes no click")
	ns.KeepSettings({ scale = 110 })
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
	local sw = row(ns, "XP bar")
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
	row(ns, "XP bar"):Click()
	T.near(ns.frame:GetHeight(), h0, TOL, "on: the height back")
	T.ok(F.footer:IsShown() and F.seamParts[2]:IsShown())
end)

T.test("pointing at a choice shows it on the log, unsaved; leaving puts the log back; a click keeps it", function()
	local ns = open({ texList = "coll" })
	ns.KeepSettings({ texHeads = "line" }) -- bare headings, no maps: the list's picture whole behind a full log
	ns.KeepSettings({ openMaps = false })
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
	for label, field in pairs({ ["Quest list side"] = "mapSide", ["Page animation"] = "swapMotion" }) do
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
	T.Choice(row(ns, "Page animation"), "None"):Click()
	T.eq(ns.Setting("swapMotion"), "instant")
end)

T.test("the list's sizes: each slider draws the list at it; Compact, Standard and Roomy set all seven, else it says they are yours", function()
	local ns = open()
	cog(ns)
	sizes(ns)
	local L, size = ns.Layout, row(ns, "Size")
	local note = page(ns, "Quest list", "Size and spacing").note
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
	T.ok(not (tile(size, "compact").on or tile(size, "standard").on or tile(size, "roomy").on), "sizes of your own: none of the three")
	T.eq(note:GetText(), "Your own sizes. Pick a picture to go back to it.")
	local zone = L.zone.h
	tile(size, "roomy"):Click()
	T.ok(tile(size, "roomy").on)
	T.eq(note:GetText(), "Pick a size, or set each part yourself")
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

T.test("sounds: Opening and closing off silences the log's own", function()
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
	row(ns, "Opening and closing"):Click()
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
	T.eq(ns.Setting("listGap"), 5, "pressed half way along 0 to 10: 5")
	T.eq(ns.Layout.row.h, 23, "the list's rows at 18 + 5")
	at(1.3)
	WOW.NextFrame()
	T.eq(ns.Setting("listGap"), 10, "dragged past the end: held")
	at(0.11)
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
T.test("without Questie: what needs it faint and says so in place of its note; the rest as ever; no error", function()
	local ns = open(nil, { noQuestie = true })
	cog(ns)
	for _, label in ipairs({ "Reputation", "Chain position", "Text under a step", "Steps with text", "Quest icons", "Dim other quests" }) do
		local r = row(ns, label):GetParent() -- the setting's row
		T.ok(r.off, label)
		T.ok(r.note:GetText():find("Questie", 1, true), label .. ": says so, under its name")
	end
	T.ok(not row(ns, "Reward choice box"):GetParent().off)
	T.eq(page(ns, "Quest chain").hint:GetText(), "Quest chains come from Questie.")
	T.ok(row(ns, "Chain position").cover:IsShown(), "a click on it does nothing")
	T.eq(#ns.errors, 0)
end)
-- what needs Questie takes clicks without it
T.catches("cover:SetShown(not ok)\n\tend", "cover:Hide()\n\tend")

T.test("Reset to defaults asks once; a click elsewhere cancels; the second click resets every setting", function()
	local ns = open({ listGap = 3, xpShow = false, mapSide = "left", texList = "smooth", look = "wine",
		lookTweaks = { wine = { btn = "steel" } } })
	local p = cog(ns)
	T.eq(ns.Layout.row.h, 21, "spacing 3 at load")
	p.reset:Click()
	T.eq(p.reset.text:GetText(), "Click again to reset", "asks")
	T.eq(ns.Setting("listGap"), 3, "nothing reset yet")
	WOW.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
	T.eq(p.reset.text:GetText(), "Reset all settings", "a click elsewhere cancels")
	p.reset:Click()
	p.reset:Click()
	WOW.Advance(SOON)
	T.eq(ns.Layout.row.h, 18)
	T.ok(ns.Setting("xpShow") and ns.F.footer:IsShown(), "the XP bar")
	T.same({ ns.Setting("mapSide"), ns.Setting("texList"), ns.Look() }, { "right", "book", "classic" })
	T.eq(ns.db.lookTweaks, nil)
	T.eq(p.reset.text:GetText(), "Reset all settings", "the button back")
end)
-- Reset all settings doesn't ask
T.catches("ask(not self.asking)", "ask(false)")
-- it goes on asking, whatever is clicked
T.catches('ns.Elsewhere("settings", unask, b)', 'ns.Elsewhere("settings", function() end, b)')

T.test("saved picks survive a reload: off stays off, an off-step scale snaps, junk and defaults dropped", function()
	local ns = open({ xpShow = false, soundWindow = false, soundFocus = false, scale = 83, listGap = "x", texHeads = "map" })
	T.ok(not ns.Setting("xpShow") and not ns.Setting("soundWindow") and not ns.Setting("soundFocus"), "off")
	T.ok(not ns.F.footer:IsShown(), "no footer after the load")
	T.eq(ns.db.scale, 85, "83 snapped to 85")
	T.eq(ns.db.listGap, nil, "junk dropped")
	T.eq(ns.db.texHeads, nil, "a default unsaved")
	local ns2 = T.Load({ db = { schema = 3, xpShow = true, soundWindow = "no", scale = 100, listGap = 99 }, cdb = {} })
	T.ok(ns2.Setting("xpShow") and ns2.Setting("soundWindow"), "anything but false: on")
	T.eq(ns2.db.xpShow, nil)
	T.eq(ns2.db.scale, nil)
	T.eq(ns2.db.listGap, 10, "held at the end")
end)
