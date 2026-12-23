-- window: the window's own chrome, clicked: the title's X shuts it all, the lock, dragging the window by its title
-- (unlocked only; the place kept), the toast's fade, and the warm-up (everything drawn once while the window is shut,
-- so the first open draws nothing new).
local function open(cdb)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = cdb or { selected = 6184 } })
	ns.Show()
	return ns
end

-- The pointer over the window, `down` units below its top and `right` in from its left (the game's pixels).
local function pointAt(ns, down, right)
	local f = ns.frame
	local es = f:GetEffectiveScale()
	WOW.cursorX = (f:GetLeft() + ns.U(right)) * es
	WOW.cursorY = (f:GetTop() - ns.U(down)) * es
end

T.test("the title's X shuts the window, the docked map and the settings window with it", function()
	T.MockLog()
	T.FakeQuestie()
	local w = T.FakeMap()
	local ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	w.deliver()
	w.deliver()
	ns.ToggleOptions()
	local F = ns.F
	T.ok(ns.MapDock.Docked() and w:IsShown() and F.options:IsShown(), "fixture: the map docked, the settings open")
	F.close:Click()
	T.eq(ns.frame:IsShown(), false, "the window shut")
	T.eq(ns.MapDock.Docked(), false, "the map let go")
	T.eq(w:IsShown(), false, "and shut")
	T.eq(F.options:IsShown(), false, "the settings window shut")
end)

T.test("the lock: a click unlocks (the open padlock, its tip), a second locks; shut and opened again: locked", function()
	local ns = open()
	local F = ns.F
	T.eq(ns.Unlocked(), false, "locked at first")
	T.eq(F.lock.glyph:GetTexture(), ns.MEDIA .. "GlyphLock")
	WOW.mouseOver[F.lock] = true
	WOW.RunScript(F.lock, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Locked")
	F.lock:Click()
	T.eq(ns.Unlocked(), true, "a click unlocks")
	T.eq(F.lock.glyph:GetTexture(), ns.MEDIA .. "GlyphUnlock", "the open padlock")
	T.eq(WOW.tooltip.lines[1].text, "Unlocked", "the tooltip follows at once")
	T.eq(WOW.tooltip.lines[2].text, "Drag the title to move the window. Click to lock.")
	F.lock:Click()
	T.eq(ns.Unlocked(), false, "a second click locks")
	T.eq(F.lock.glyph:GetTexture(), ns.MEDIA .. "GlyphLock")
	F.lock:Click()
	ns.Hide()
	ns.Show()
	T.eq(ns.Unlocked(), false, "shut unlocked, opened again: locked")
	T.eq(F.lock.glyph:GetTexture(), ns.MEDIA .. "GlyphLock")
end)

T.test("unlocked, the title drags the window and the place is kept, after a reload too; locked or lower: no drag", function()
	UIParent._w, UIParent._h = 2133.33, 1200 -- the user's screen in UI units: room for the settings beside the log
	local ns = open()
	local F, f = ns.F, ns.frame
	ns.ToggleOptions()
	pointAt(ns, 5, 100) -- in the title strip
	WOW.RunScript(F.face, "OnMouseDown", "LeftButton")
	T.eq(rawget(f._calls or {}, "StartMoving"), nil, "locked: no drag")
	F.lock:Click()
	pointAt(ns, ns.Layout.titleDrag.h + 1, 100) -- just under the strip
	WOW.RunScript(F.face, "OnMouseDown", "LeftButton")
	T.eq(f._calls and f._calls.StartMoving, nil, "under the title: no drag")
	pointAt(ns, 5, 100)
	WOW.RunScript(F.face, "OnMouseDown", "LeftButton")
	T.ok(f._calls.StartMoving, "unlocked, in the title: the game moves it")
	f:ClearAllPoints() -- where the game leaves it
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 200, 1150)
	WOW.RunScript(F.face, "OnMouseUp", "LeftButton")
	T.ok(f._calls.StopMovingOrSizing, "the mouse up ends the move")
	local p = ns.db.point or {}
	T.same({ p[1], p[2], p[3], p[4] }, { "TOPLEFT", "BOTTOMLEFT", 200, 1150 }, "the place is saved")
	for i, t in ipairs({ F.chainBar.bar.rim[2], F.chainBar.bar.steps[1][2] }) do
		local _, top = WOW.AbsRect(t)
		top = top * select(2, GetPhysicalScreenSize()) / 1200
		T.near(top - math.floor(top + 0.5), 0, 1e-3, "the chain's bar on whole pixels of the screen there too " .. i)
	end
	local _, _, r = WOW.AbsRect(f)
	local ol = WOW.AbsRect(F.options)
	T.near(ol - r, 6, 1e-3, "the settings window docks again, 6 right of the window's new place")
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 1100)
	WOW.RunScript(F.face, "OnMouseUp", "LeftButton")
	T.eq(ns.db.point[3], 200, "a mouse up with no drag saves nothing")
	local again = T.Load({ db = ns.db, cdb = { selected = 6184 } })
	local point, _, rel, x, y = again.frame:GetPoint(1)
	T.same({ point, rel, x, y }, { "TOPLEFT", "BOTTOMLEFT", 200, 1150 }, "after a reload: the same place")
end)

T.test("a toast fades in, holds, fades out and then hides; a second one while it shows comes at full at once", function()
	local ns = open()
	local t = ns.F.toast
	T.eq(t:IsShown(), false, "none at first")
	ns.Toast("Hello")
	T.eq(t:IsShown(), true)
	T.eq(t.text:GetText(), "Hello")
	T.near(t:GetAlpha(), 0, 1e-9, "from nothing")
	WOW.Advance(0.175)
	T.near(t:GetAlpha(), 0.5, 1e-6, "half way in")
	WOW.Advance(1.5)
	T.near(t:GetAlpha(), 1, 1e-9, "held")
	WOW.Advance(1.45)
	T.near(t:GetAlpha(), 0.5, 1e-6, "half way out")
	T.eq(t:IsShown(), true)
	WOW.Advance(0.25)
	T.eq(t:IsShown(), false, "and then hides")
	ns.Toast("One")
	WOW.Advance(1)
	ns.Toast("Two")
	T.eq(t.text:GetText(), "Two")
	T.near(t:GetAlpha(), 1, 1e-9, "the second at full at once, no fade in again")
end)

-- Counts ns.RenderAll calls (the warm-up's one draw).
local function countDraws(ns)
	local n, real = { 0 }, ns.RenderAll
	ns.RenderAll = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

T.test("warm-up: shut, Questie ready: the window drawn once within a second; the first open makes nothing new", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	local draws = countDraws(ns)
	WOW.Advance(0.9)
	T.eq(draws[1], 0, "not yet: it looks once a second")
	T.eq(#ns.F.chainRows, 0)
	WOW.Advance(0.2)
	T.eq(draws[1], 1, "drawn once")
	T.eq(ns.frame:IsShown(), false, "still shut")
	T.eq(#ns.F.chainRows, 6, "the chain's rows made")
	T.ok(T.rowFor(ns, 7261), "the list drawn")
	WOW.Advance(3)
	T.eq(draws[1], 1, "only once")
	local frames = #WOW.frames
	ns.Show()
	T.eq(#WOW.frames, frames, "the first open makes no new frames")
	T.eq(ns.frame:IsShown(), true)
end)

T.test("warm-up waits for Questie: nothing drawn while it loads, drawn within a second once it is ready", function()
	T.MockLog()
	T.FakeQuestie({ ready = false })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	local draws = countDraws(ns)
	WOW.Advance(3.05)
	T.eq(draws[1], 0, "Questie still loading: nothing drawn")
	Questie.API.isReady = true
	WOW.Advance(1)
	T.eq(draws[1], 1, "Questie ready: drawn")
end)

T.test("warm-up without Questie: nothing to wait for, the first poll draws once; an open still draws", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184 } })
	local draws = countDraws(ns)
	WOW.Advance(0.9)
	T.eq(draws[1], 0, "not yet: it looks once a second")
	WOW.Advance(0.2)
	T.eq(draws[1], 1, "no Questie global: drawn at the first poll (lean-down SP5, L9)")
	T.eq(ns.frame:IsShown(), false, "still shut")
	WOW.Advance(60)
	T.eq(draws[1], 1, "only once")
	ns.Show()
	T.eq(draws[1], 2, "an open draws as ever")
end)
