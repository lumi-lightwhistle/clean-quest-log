-- hand: the settings under the hand (round 75, 24 Dec 2026, docs/decisions/settings-feel.md; UI/Options/OptionsHand.lua, OptionsControls.lua,
-- OptionsSlider.lua, OptionsTiles.lua): a control acts as the button goes down and takes it back when the pointer slides off before
-- it is let go; Done and Reset wait for the release; a slider follows the hand and settles on its step, is held a little at what it
-- comes with and set to it by two quick clicks; the wheel and the arrow keys change what is under the pointer, the keys not in a
-- fight; Undo takes back the last change, whole; and nothing runs once the hand is still.
local SOON = 0.6

local function open(db)
	T.MockLog()
	T.FakeQuestie()
	if db then
		db.schema = 3
	end
	local ns = T.Load({ db = db, cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(0.3)
	ns.F.cog:Click()
	WOW.Advance(SOON)
	return ns
end

local page = T.SettingsPage

local function over(b, on)
	WOW.mouseOver[b] = on or nil
	WOW.RunScript(b, on and "OnEnter" or "OnLeave")
end

local function down(b)
	over(b, true)
	WOW.RunScript(b, "OnMouseDown", "LeftButton")
end

-- Let go; on it, the game's click follows.
local function up(b)
	WOW.RunScript(b, "OnMouseUp", "LeftButton")
	if WOW.mouseOver[b] then
		WOW.RunScript(b, "OnClick", "LeftButton")
	end
end

local function at(b, share)
	WOW.cursorX = (b:GetLeft() + share * b:GetWidth()) * b:GetEffectiveScale()
end

----------------------------------------
-- A press
----------------------------------------
T.test("a switch and a choice act as the button goes down, once; the click that follows changes nothing more", function()
	local ns = open()
	local sw = T.SettingRow(ns, "XP bar")
	down(sw)
	T.eq(ns.db.xpShow, false, "down: off")
	WOW.NextFrame()
	up(sw)
	T.eq(ns.db.xpShow, false, "let go: still")
	over(sw, false)
	page(ns, "Quest chain")
	local r = T.SettingRow(ns, "Text under a step")
	local a, b = r.segs[1], r.segs[2]
	local other = a.on and b or a
	down(other)
	T.ok(other.on, "down: picked")
	up(other)
	T.ok(other.on, "and stays")
	T.eq(#ns.errors, 0)
end)
-- a press and its click each change a switch
T.catches("if not pressed then\n\t\t\tclick(self)", "if true then\n\t\t\tclick(self)")

T.test("slid off before letting go: as it was, and nothing to undo; back on it: changed again", function()
	local ns = open()
	local sw = T.SettingRow(ns, "XP bar")
	down(sw)
	T.eq(ns.db.xpShow, false)
	over(sw, false)
	WOW.NextFrame()
	T.eq(ns.Setting("xpShow"), true, "off it: back")
	T.ok(sw.on, "and shown so")
	over(sw, true)
	WOW.NextFrame()
	T.eq(ns.Setting("xpShow"), false, "on it again")
	over(sw, false)
	WOW.NextFrame()
	up(sw)
	WOW.Advance(SOON)
	T.eq(ns.db.xpShow, nil, "let go off it: as saved before")
	T.ok(not ns.Opt.CanUndo(), "no change was made")
	T.ok(ns.Resting(), "and nothing runs")
end)
-- sliding off a control before letting go still changes it
T.catches("\t\t\telseif h.before then\n\t\t\t\tK.PutBack(spec, ns.SettingsSince(h.before))\n", "")

T.test("a choice pointed at is on the log already: its click saves it and draws nothing", function()
	local ns = open()
	page(ns, "Quest chain")
	local r, n = T.SettingRow(ns, "Text under a step"), 0
	local draw = ns.RenderDrawer
	ns.RenderDrawer = function(...)
		n = n + 1
		return draw(...)
	end
	local other = r.segs[1].on and r.segs[2] or r.segs[1]
	over(other, true)
	WOW.Advance(SOON)
	T.eq(n, 1, "pointed at: drawn")
	down(other)
	WOW.NextFrame()
	up(other)
	WOW.Advance(SOON)
	T.eq(n, 1, "clicked: not again")
	T.ok(ns.db[r.spec.field], "saved")
	over(other, false)
	WOW.Advance(SOON)
	T.eq(n, 1, "and stays")
end)
-- a click on what already shows draws it once more
T.catches("changed[field] = another(field, new[field])", "changed[field] = true")

T.test("a choice held and slid along its words picks the one under the pointer; a picture slid off goes back", function()
	local ns = open()
	local r = T.SettingRow(ns, "Page animation")
	local first
	for _, s in ipairs(r.segs) do
		first = not s.on and first or first or (not s.on and s)
	end
	first = first or r.segs[1]
	down(first)
	T.ok(first.on)
	local last = r.segs[#r.segs]
	over(first, false)
	WOW.mouseOver[last] = true
	WOW.NextFrame()
	T.ok(last.on and not first.on, "slid to the last")
	WOW.RunScript(first, "OnMouseUp", "LeftButton")
	WOW.mouseOver[last] = nil
	WOW.Advance(SOON)
	T.eq(ns.Setting("swapMotion"), last.value)
	page(ns, "Quest list")
	local back = T.SettingRow(ns, "Background").tiles
	local was, t = ns.Setting("texList"), back[3]
	T.ok(t.value ~= was, "fixture")
	down(t)
	T.eq(ns.Setting("texList"), t.value)
	over(t, false)
	WOW.NextFrame()
	T.eq(ns.Setting("texList"), was, "off the picture: back")
	up(t)
	T.eq(ns.Setting("texList"), was)
end)

T.test("Done and Reset wait for the release: slid off, nothing happens", function()
	local ns = open({ listGap = 3 })
	local p = ns.F.options
	down(p.done)
	WOW.Advance(SOON)
	T.ok(p:IsShown(), "held: still open")
	over(p.done, false)
	WOW.NextFrame()
	up(p.done)
	WOW.Advance(SOON)
	T.ok(p:IsVisible(), "let go elsewhere: open")
	down(p.done)
	up(p.done)
	WOW.Advance(SOON)
	T.ok(not p:IsShown(), "let go on it: shut")
end)

T.test("a lot of fast clicks: every one counts, all lands where the last one put it, nothing left running", function()
	local ns = open()
	local parts = page(ns, "Quest list").parts
	local tiles = T.SettingRow(ns, "Background").tiles
	local heads = T.SettingRow(ns, "Zone headings").tiles
	for i = 1, 40 do
		local t = i % 2 == 0 and tiles[i % #tiles + 1] or heads[i % #heads + 1]
		down(parts[i % 2 + 1])
		up(parts[i % 2 + 1])
		over(parts[i % 2 + 1], false)
		down(t)
		up(t)
		over(t, false)
		WOW.Advance(i % 3 * 0.02 + 0.001)
	end
	local list, head = tiles[40 % #tiles + 1].value, heads[39 % #heads + 1].value
	T.eq(ns.Setting("texList") .. " " .. ns.Setting("texHeads"), list .. " " .. head)
	WOW.Advance(SOON)
	T.ok(ns.Resting(), "still")
	local n = 0
	for _, row in ipairs(ns.F.rows) do
		n = n + (row:IsShown() and 1 or 0)
		T.near(row:GetAlpha(), 1, 1e-6, "each row whole")
	end
	T.ok(n > 3, "the list there")
	T.eq(#ns.errors, 0)
end)

T.test("a page's name has a light behind it only while the pointer is on it (a gradient takes no SetAlpha: 24 Dec 2026)", function()
	local ns = open()
	local b = ns.F.options.nav[3]
	local function light()
		return b.over._calls.SetGradient[2].a
	end
	T.eq(light(), 0, "none")
	over(b, true)
	WOW.Advance(SOON)
	T.ok(light() > 0.05, "pointed at: " .. light())
	over(b, false)
	WOW.Advance(SOON)
	T.eq(light(), 0, "gone again")
end)
-- every page's name lit all the time
T.catches(" * b.lit, 0) -- (a gradient takes no SetAlpha", ", 0)\n\t\t\tb.over:SetAlpha(b.lit")

----------------------------------------
-- A slider
----------------------------------------
T.test("a slider's knob comes to the hand, goes with it between the steps, and settles on the nearest", function()
	local ns = open()
	page(ns, "Quest list", "Zone headings")
	local b = T.SettingRow(ns, "texHeadsStrong")
	local n = ns.SETTINGS[b.spec.field]
	at(b, 0.313)
	down(b)
	WOW.Advance(0.3)
	local v = ns.Setting(b.spec.field)
	T.near(v, b.spec.min + 0.313 * (b.spec.max - b.spec.min), 1e-3, "the log at what is under the hand, between two steps")
	T.eq(ns.db[b.spec.field], nil, "not saved yet")
	T.eq(b.words:GetText():match("%d+"), tostring(ns.SnapNumber(b.spec.field, v)), "its value on a step")
	up(b)
	over(b, false)
	T.eq(ns.db[b.spec.field], ns.SnapNumber(b.spec.field, v), "let go: the nearest saved")
	WOW.Advance(SOON)
	T.eq(ns.Setting(b.spec.field), ns.SnapNumber(b.spec.field, v), "and the log on it")
	-- a click beside the knob, let go on the way: off in the first frame, and no slower for the letting go
	local function knob()
		for _, t in ipairs({ b:GetRegions() }) do
			local p, _, rp, x = t:GetPoint(1)
			if p == "CENTER" and rp == "TOPLEFT" then
				return x / ns.Opt.P(1)
			end
		end
	end
	WOW.Advance(1)
	at(b, 0.9)
	local x0 = knob()
	down(b)
	WOW.Advance(1 / 60)
	local x1 = knob()
	T.ok(x1 > x0 + 1, "off in the first frame")
	WOW.Advance(1 / 60)
	local x2 = knob()
	up(b)
	WOW.Advance(1 / 60)
	T.ok(knob() - x2 > 0.5 * (x2 - x1), "let go: on at the speed it has")
	over(b, false)
	-- held a little where it comes with
	local usual = (n.default - b.spec.min) / (b.spec.max - b.spec.min)
	at(b, usual)
	WOW.Advance(1)
	down(b)
	WOW.Advance(0.3)
	WOW.cursorX = WOW.cursorX + 2 * ns.Opt.P(1) * b:GetEffectiveScale()
	WOW.NextFrame()
	local off = (ns.Setting(b.spec.field) - n.default) / (b.spec.max - b.spec.min) * b:GetWidth() / ns.Opt.P(1)
	T.ok(off > 0 and off < 1.5, "2 px off it: less than that: " .. off)
	up(b)
	over(b, false)
	WOW.cursorX = nil
	T.ok(ns.Resting() or WOW.Advance(SOON) == nil and ns.Resting(), "still")
end)
-- the log goes in steps while a slider is in the hand
T.catches("return spec.fine and v or ns", "return ns")

T.test("a size's slider: the list on a whole step in the hand and as the knob settles, never between two", function()
	local ns = open()
	page(ns, "Quest list", "Size and spacing")
	local b = T.SettingRow(ns, "listGap")
	local field = b.spec.field
	local seen = {}
	local set = ns.ApplyListSize
	ns.ApplyListSize = function(...)
		seen[#seen + 1] = ns.Setting(field)
		return set(...)
	end
	at(b, 0.813)
	down(b)
	WOW.Advance(0.3)
	up(b)
	over(b, false)
	WOW.Advance(SOON)
	T.ok(#seen >= 1, "drawn")
	for _, v in ipairs(seen) do
		T.eq(v, ns.SnapNumber(field, v), "a whole step")
	end
	T.eq(seen[#seen], ns.db[field], "the last the one saved")
	WOW.cursorX = nil
end)
-- the list goes through sizes between its steps as the slider settles
T.catches("ns.HoldSetting(spec.field, not there and shown(at) or nil)", "ns.HoldSetting(spec.field, not there and value(at) or nil)")

T.test("two quick clicks set what it comes with; two slow ones don't", function()
	local ns = open()
	page(ns, "Quest list", "Size and spacing")
	local b = T.SettingRow(ns, "Gap between quests")
	local function click()
		down(b)
		WOW.NextFrame()
		up(b)
	end
	at(b, 0.8)
	click()
	T.eq(ns.db.listGap, 8)
	WOW.Advance(1)
	click()
	T.eq(ns.db.listGap, 8, "a second later: a press of its own")
	WOW.Advance(0.1)
	click()
	WOW.Advance(SOON)
	T.eq(ns.Setting("listGap"), 0, "at once after it: as it comes")
	-- its knob on its way there still (seen in game, 24 Dec 2026: it went on saying what the first click set)
	click()
	WOW.NextFrame()
	click()
	WOW.Advance(1)
	T.eq(ns.Setting("listGap"), 0, "the very next frame too")
	T.eq(b.words:GetText(), "0", "and it says so")
	click()
	WOW.NextFrame()
	WOW.RunScript(b, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.eq(ns.Setting("listGap"), 7, "a notch as it settles: from what it was let go at")
	T.eq(b.words:GetText(), "7", "it says that")
	WOW.cursorX = nil
end)
-- two quick clicks on a slider do nothing
T.catches("\t\tif twice then\n", "\t\tif false then\n")
-- a second change as the knob settles isn't shown
T.catches("settling and x.to ~= to", "false")

----------------------------------------
-- The wheel and the keys
----------------------------------------
T.test("the arrow keys change the control under the pointer, not in a fight; elsewhere they are the game's again", function()
	local ns = open()
	page(ns, "Quest list", "Size and spacing")
	local b = T.SettingRow(ns, "Gap between quests")
	T.eq(WOW.bindings.LEFT, nil, "none till then")
	over(b, true)
	T.ok(WOW.bindings.LEFT and WOW.bindings.RIGHT and not WOW.bindings.UP, "along alone")
	WOW.PressKey("RIGHT")
	WOW.PressKey("RIGHT")
	WOW.PressKey("LEFT")
	T.eq(ns.db.listGap, 1)
	WOW.EnterCombat("event-first")
	WOW.PressKey("RIGHT")
	T.eq(ns.db.listGap, 1, "a fight: the keys rest")
	over(b, false)
	T.ok(pcall(over, b, true), "on another control in the fight: no key asked for")
	WOW.RunScript(b, "OnMouseWheel", 1)
	T.eq(ns.db.listGap, 2, "the wheel doesn't")
	WOW.LeaveCombat()
	over(b, false)
	WOW.Advance(1)
	T.eq(WOW.bindings.LEFT, nil, "off it: the game's")
	page(ns, "Theme")
	local tiles = T.SettingRow(ns, "Theme").tiles
	over(tiles[1], true)
	T.ok(WOW.bindings.UP and WOW.bindings.DOWN, "the ten themes: up and down too")
	WOW.PressKey("DOWN")
	T.eq(ns.Look(), tiles[6].value, "a line down")
	over(tiles[1], false)
	T.eq(#ns.errors, 0)
end)
-- the arrow keys asked for in a fight
T.catches("and not ns.InCombat() and want ", "")

----------------------------------------
-- Undo
----------------------------------------
T.test("Undo takes back the last change, once: a whole drag, a run of the wheel, a reset; not there while there is none", function()
	local ns = open()
	local p = ns.F.options
	T.ok(not p.undo:IsShown() or p.undo:GetAlpha() < 0.01, "none yet")
	page(ns, "Quest list", "Size and spacing")
	local b = T.SettingRow(ns, "Gap between quests")
	at(b, 0.2)
	down(b)
	for i = 3, 7 do
		at(b, i / 10)
		WOW.Advance(0.1)
	end
	up(b)
	over(b, false)
	WOW.Advance(SOON)
	T.ok(ns.db.listGap >= 6 and p.undo:IsShown() and p.undo:GetAlpha() > 0.99, "dragged; Undo there")
	p.undo:Click()
	WOW.Advance(SOON)
	T.eq(ns.db.listGap, nil, "all of the drag")
	T.ok(not ns.Opt.CanUndo() and not p.undo:IsShown(), "once")
	over(b, true)
	for _ = 1, 4 do
		WOW.RunScript(b, "OnMouseWheel", 1)
	end
	T.eq(ns.db.listGap, 4)
	p.undo:Click()
	T.eq(ns.db.listGap, nil, "all four notches")
	over(b, false)
	ns.KeepSettings({ listGap = 5 })
	page(ns, "General")
	T.SettingRow(ns, "XP bar"):Click()
	p.reset:Click()
	p.reset:Click()
	WOW.Advance(SOON)
	T.ok(ns.Setting("xpShow") and ns.Setting("listGap") == 0, "reset")
	p.undo:Click()
	WOW.Advance(SOON)
	T.ok(not ns.Setting("xpShow") and ns.Setting("listGap") == 5, "a reset taken back")
	T.eq(#ns.errors, 0)
end)
-- Undo takes back one notch of the wheel
T.catches("run and last.before or ", "")
