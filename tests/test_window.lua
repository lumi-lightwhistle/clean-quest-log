-- window: the window's own chrome, clicked: the title's X shuts it all, the lock, the cog and the padlock lit while they are in
-- use, dragging the window by its title
-- (unlocked only; the place kept), and the warm-up (everything drawn once while the window is shut,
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

T.test("the title bar's four: dark boxes with a gold icon (round 68), none of the art their button came with", function()
	T.MockLog()
	local ns = T.Load({})
	ns.Show()
	for _, b in ipairs({ ns.F.cog, ns.F.lock, ns.F.maxBtn, ns.F.close }) do
		T.ok(b.well and b.glyph, "a box and its icon")
		T.near(b:GetWidth(), ns.U(ns.Layout.cog.w), 1e-6)
	end
	local b = CreateFrame("Button", nil, ns.frame) -- as Blizzard's close button is, red
	local red = b:CreateTexture()
	function b:GetNormalTexture()
		return red
	end
	ns.HeadBox.TitleArt(b, "GlyphClose", 9)
	T.eq(red:GetAlpha(), 0, "its red clear")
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

-- Title button b lit as the sort button is while it is on (its three lights, no dark well, its icon whole), or dim.
local function lit(ns, b, want, msg)
	T.eq(#b.lights, 3, msg .. ": its lights")
	for _, t in ipairs(b.lights) do
		T.eq(t:IsShown(), want, msg)
	end
	T.eq(b.well.fill[5]:IsShown(), not want, msg .. ": the dark well")
	T.near(b.glyph._calls.SetDesaturation[1], want and 0 or ns.Layout.here.btn.off.grey, 1e-6, msg .. ": its icon")
end

T.test("the cog is lit while the settings are open, however they opened and shut", function()
	local ns = open()
	local F = ns.F
	lit(ns, F.cog, false, "dim at first")
	local opens = {
		cog = function() F.cog:Click() end,
		slash = function() SlashCmdList.CLEANQUESTLOG("options") end,
		more = function() -- Edit mode's "More settings" (its button: test_edit.lua)
			ns.ToggleEdit()
			lit(ns, F.cog, false, "dim in Edit mode")
			ns.OpenOptions("Quest list")
		end,
	}
	local shuts = {
		cog = function() F.cog:Click() end,
		done = function() F.options.done:Click() end,
		edit = function() ns.ToggleEdit() end,
		esc = function() WOW.PressEscape() end,
		x = function() F.close:Click() end,
		key = function() CleanQuestLog.Toggle() end,
		hidden = function() -- the whole UI (Alt+Z), and back
			UIParent:Hide()
			UIParent:Show()
		end,
	}
	for how, go in pairs(opens) do
		for by, stop in pairs(shuts) do
			local msg = how .. ", then " .. by
			go()
			T.ok(F.options:IsVisible(), msg .. ": open")
			lit(ns, F.cog, true, msg .. ": lit")
			lit(ns, F.lock, false, msg .. ": the padlock dim")
			stop()
			WOW.Advance(0.6)
			T.ok(not F.options:IsShown(), msg .. ": shut")
			ns.EndEdit()
			ns.Show()
			lit(ns, F.cog, false, msg .. ": dim")
		end
	end
end)

T.test("the padlock is lit while the window is unlocked; dim once locked, shut and opened, or after a reload", function()
	local ns = open()
	local F = ns.F
	lit(ns, F.lock, false, "locked")
	F.lock:Click()
	lit(ns, F.lock, true, "unlocked")
	lit(ns, F.cog, false, "the cog its own")
	F.lock:Click()
	lit(ns, F.lock, false, "locked again")
	F.lock:Click()
	ns.Hide()
	ns.Show()
	lit(ns, F.lock, false, "opened again")
	F.lock:Click()
	local again = T.Load({ db = ns.db, cdb = ns.cdb })
	again.Show()
	lit(again, again.F.lock, false, "after a reload")
	lit(again, again.F.cog, false, "the cog too")
end)

T.test("lit, the pointer and a press show on it as on the sort button, a new theme keeps it lit; the other two have no lights",
	function()
	local ns = open()
	local F, C, B = ns.F, ns.C, ns.Layout.here.btn
	F.cog:Click()
	F.lock:Click()
	local w = ns.Layout.cog.w
	T.near(F.cog.lights[1]:GetWidth(), ns.U(B.glow * w / ns.Layout.head.ctl), 1e-6, "its glow as far out for its size")
	T.near(F.cog.lights[2]:GetWidth(), ns.U(w), 1e-6)
	for _, b in ipairs({ F.cog, F.lock }) do
		WOW.RunScript(b, "OnEnter")
		T.ok(b.lit:IsShown() and not b.dark:IsShown(), "the pointer's light over it")
		lit(ns, b, true, "pointed at")
		WOW.RunScript(b, "OnMouseDown", "LeftButton")
		T.ok(b.dark:IsShown() and not b.lit:IsShown(), "pressed: dark")
		lit(ns, b, true, "pressed")
		WOW.RunScript(b, "OnMouseUp", "LeftButton")
		WOW.RunScript(b, "OnLeave")
		T.ok(not b.dark:IsShown() and not b.lit:IsShown(), "the pointer away")
		lit(ns, b, true, "still lit")
	end
	ns.SetLook("iron")
	for _, b in ipairs({ F.cog, F.lock }) do
		T.ok(b.lights[1]:IsShown() and not b.well.fill[5]:IsShown(), "lit in the new theme")
		T.near((b.lights[1]:GetVertexColor()), C.hereName[1], 1e-6, "in its highlight")
	end
	F.cog:Click()
	T.ok(not F.cog.lights[1]:IsShown() and F.lock.lights[1]:IsShown(), "each its own")
	T.eq(#F.maxBtn.lights + #F.close.lights, 0, "the maximise button and the X never light")
end)

T.test("unlocked, the title drags the window and the place is kept, after a reload too; locked or lower: no drag", function()
	UIParent._w, UIParent._h = 2133.33, 1200 -- the user's screen in UI units
	local ns = open()
	local F, f = ns.F, ns.frame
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
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 1100)
	WOW.RunScript(F.face, "OnMouseUp", "LeftButton")
	T.eq(ns.db.point[3], 200, "a mouse up with no drag saves nothing")
	local again = T.Load({ db = ns.db, cdb = { selected = 6184 } })
	local point, _, rel, x, y = again.frame:GetPoint(1)
	T.same({ point, rel, x, y }, { "TOPLEFT", "BOTTOMLEFT", 200, 1150 }, "after a reload: the same place")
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
	local ns = T.Load({ db = { schema = 3, sortGroups = "game" }, cdb = { selected = 6184, drawerWant = true } })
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
