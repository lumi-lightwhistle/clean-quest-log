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

-- What shows of title button b: Blizzard's red one "up" or "sunk", or a look's own "face", "dark" while pressed.
local function shows(b, want, msg)
	local own = b.own and b.own.face[1]:IsShown() or false
	T.eq((b.up:IsShown() and "up" or "") .. (b.sunk:IsShown() and "sunk" or "") .. (own and "face" or "")
		.. (own and b.ownDark:IsShown() and " dark" or ""), want, msg)
	T.eq(b.own and b.own.rim[1]:IsShown() or false, own, msg .. ": its rim with it")
end

-- The colour title button b's own face is tinted, how far its icon stands from its middle.
local function face(b)
	return (b.own.face[1]:GetVertexColor())
end
local function iconAt(b)
	local _, _, _, x, y = b.glyph:GetPoint(1)
	return x, y
end

T.test("the title bar's four are red, pushed in while pressed and out again, in a look's own button colour where it has one (round 76)",
	function()
	local ns = open()
	local F, press = ns.F, ns.U(ns.Layout.redSquare.press)
	for _, look in ipairs({ "classic", "copper", "midnight", "classic" }) do
		ns.SetLook(look)
		local own = ns.C.art.btn ~= nil
		T.eq(own, look == "midnight", "fixture: whose buttons are its own colour")
		local up, down = own and "face" or "up", own and "face dark" or "sunk"
		for i, b in ipairs({ F.cog, F.lock, F.maxBtn, F.close }) do
			local msg = look .. " " .. i
			shows(b, up, msg)
			local rest, gold = own and face(b), (b.glyph:GetVertexColor())
			WOW.RunScript(b, "OnEnter")
			shows(b, up, msg .. " pointed at")
			T.eq(b.lit:IsShown(), not own, msg .. ": Blizzard's light on the red one")
			T.ok(not own or face(b) > rest, msg .. ": its own colour brighter")
			WOW.RunScript(b, "OnMouseDown", "LeftButton")
			shows(b, down, msg .. " pressed")
			T.ok(not b.lit:IsShown() and (not own or face(b) < rest), msg .. " pressed: darker")
			local x, y = iconAt(b)
			T.near(x, press, 1e-6, msg .. " pressed: its icon right")
			T.near(y, -press, 1e-6, msg .. " pressed: and down")
			T.ok(b.glyph:GetVertexColor() < gold, msg .. " pressed: and dimmer")
			WOW.RunScript(b, "OnLeave")
			shows(b, up, msg .. " slid off")
			WOW.RunScript(b, "OnMouseDown", "LeftButton")
			WOW.RunScript(b, "OnMouseUp", "LeftButton")
			shows(b, up, msg .. " let go")
			x, y = iconAt(b)
			T.ok(x == 0 and y == 0 and b.glyph:GetVertexColor() == gold, msg .. ": its icon back")
		end
	end
end)

T.test("the title bar's four: as wide, each with a gold icon, none of the art their button came with", function()
	T.MockLog()
	local ns = T.Load({})
	ns.Show()
	for _, b in ipairs({ ns.F.cog, ns.F.lock, ns.F.maxBtn, ns.F.close }) do
		T.ok(b.up and b.glyph, "a square and its icon")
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

-- Title button b in use (its rim gold, a glow round it, a warm light on it), or not.
local function lit(b, want, msg)
	T.eq(#b.lights, 4, msg .. ": its lights")
	for _, t in ipairs(b.lights) do
		T.eq(t:IsShown(), want, msg)
	end
end

T.test("the cog is lit while the settings are open, however they opened and shut", function()
	local ns = open()
	local F = ns.F
	lit(F.cog, false, "dim at first")
	local opens = {
		cog = function() F.cog:Click() end,
		slash = function() SlashCmdList.CLEANQUESTLOG("options") end,
		more = function() -- Edit mode's "More settings" (its button: test_edit.lua)
			ns.ToggleEdit()
			lit(F.cog, false, "dim in Edit mode")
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
			lit(F.cog, true, msg .. ": lit")
			lit(F.lock, false, msg .. ": the padlock dim")
			stop()
			WOW.Advance(0.6)
			T.ok(not F.options:IsShown(), msg .. ": shut")
			ns.EndEdit()
			ns.Show()
			lit(F.cog, false, msg .. ": dim")
		end
	end
end)

T.test("the padlock is lit while the window is unlocked; dim once locked, shut and opened, or after a reload", function()
	local ns = open()
	local F = ns.F
	lit(F.lock, false, "locked")
	F.lock:Click()
	lit(F.lock, true, "unlocked")
	lit(F.cog, false, "the cog its own")
	F.lock:Click()
	lit(F.lock, false, "locked again")
	F.lock:Click()
	ns.Hide()
	ns.Show()
	lit(F.lock, false, "opened again")
	F.lock:Click()
	local again = T.Load({ db = ns.db, cdb = ns.cdb })
	again.Show()
	lit(again.F.lock, false, "after a reload")
	lit(again.F.cog, false, "the cog too")
end)

T.test("in use the rim is the look's gold, pressed or pointed at too, and in a new look; the other two have no lights", function()
	local ns = open()
	local F, C = ns.F, ns.C
	F.cog:Click()
	F.lock:Click()
	for _, look in ipairs({ "classic", "midnight", "iron" }) do
		ns.SetLook(look)
		local own = C.art.btn ~= nil
		for _, b in ipairs({ F.cog, F.lock }) do
			lit(b, true, look .. " in use")
			for i = 1, 3 do
				local r, g, bl = b.lights[i]:GetVertexColor()
				T.ok(r == C.hereName[1] and g == C.hereName[2] and bl == C.hereName[3], look .. ": its highlight, light " .. i)
			end
			T.near(select(4, b.lights[2]:GetVertexColor()), own and 0.16 or 0.3, 1e-6, look .. ": how warm")
			WOW.RunScript(b, "OnEnter")
			lit(b, true, look .. " pointed at")
			WOW.RunScript(b, "OnMouseDown", "LeftButton")
			lit(b, true, look .. " pressed")
			shows(b, own and "face dark" or "sunk", look .. " in use and pressed")
			WOW.RunScript(b, "OnMouseUp", "LeftButton")
			WOW.RunScript(b, "OnLeave")
			lit(b, true, look .. " still in use")
		end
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
