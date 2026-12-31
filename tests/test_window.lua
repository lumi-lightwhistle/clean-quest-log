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
-- the settings window's show and hide scripts never set
T.catches("\thookShowHide(f)\n", "")
-- the title's X shuts nothing
T.catches('close:SetScript("OnClick", function()\n\t\t\tns.Hide()', 'close:SetScript("OnClick", function()\n\t\t\t-- shuts nothing')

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
-- a pressed title button isn't pushed in
T.catches("SetShown(not own and down", "Hide(")
-- the title buttons red under a look's own colour
T.catches("SetShown(not own and not ", "SetShown(not ")

T.test("in use, its ring and its icon shine, each icon with its own halo; pressed, the shine goes with the icon (31 Dec 2026)", function()
	local ns = open()
	local F, press = ns.F, ns.U(ns.Layout.redSquare.press)
	for name, b in pairs({ GlyphCog = F.cog, GlyphUnlock = F.lock }) do
		T.eq(b.lights[1]:IsShown(), false, name .. " not in use")
		b:Click()
		for i, t in ipairs(b.lights) do
			T.ok(t:IsShown(), name .. " in use " .. i)
		end
		T.eq(b.lights[3]:GetTexture(), ns.MEDIA .. name .. "Halo", "its own halo")
		T.eq(b.lights[4]:GetTexture(), b.glyph:GetTexture(), name .. ": the icon it shows")
		T.eq(b.lights[2]:GetVertexColor() > 0.9, true, name .. ": the ring gold")
		local x, y = WOW.AbsRect(b.lights[4])
		WOW.RunScript(b, "OnEnter")
		WOW.RunScript(b, "OnMouseDown", "LeftButton")
		local x2, y2 = WOW.AbsRect(b.lights[4])
		T.near(x2 - x, press, 1e-6, name .. " pressed: right with its icon")
		T.near(y2 - y, -press, 1e-6, name .. " pressed: and down")
		WOW.RunScript(b, "OnMouseUp", "LeftButton")
		WOW.RunScript(b, "OnLeave")
	end
end)
T.catches('L.lock.glyph, "GlyphUnlock")', 'L.lock.glyph, "GlyphCog")')
T.catches('t:SetPoint("CENTER", b.glyph, "CENTER"', 't:SetPoint("CENTER", b, "CENTER"')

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
-- the lock's click only ever unlocks
T.catches("SetUnlocked(not ns.Unlocked()", "SetUnlocked(true")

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
		page = function() -- at a page
			ns.OpenOptions("Map")
		end,
	}
	local shuts = {
		cog = function() F.cog:Click() end,
		done = function() F.options.done:Click() end,
		esc = function() WOW.PressEscape() end,
		x = function() F.close:Click() end,
		key = function() CleanQuestLog.Toggle() end,
		hidden = function() -- the whole UI (Alt+Z), and back
			UIParent:Hide()
			UIParent:Show()
		end,
		untold = function() -- the same, their own OnHide not sent: whether the game sends it for one a script hides on the way isn't known
			local own = F.options:GetScript("OnHide")
			F.options:SetScript("OnHide", nil)
			UIParent:Hide()
			UIParent:Show()
			F.options:SetScript("OnHide", own)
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
			ns.Show()
			lit(F.cog, false, msg .. ": dim")
		end
	end
end)
-- the cog's box stays dim while the settings are open
T.catches("\t\tF.cog.Light(true)\n", "")
-- the cog still lit once a hidden UI (Alt+Z) shut the settings
T.catches('f:HookScript("OnHide", W.Shut)', 'f:HookScript("OnHide", function() panel:Hide() end)')

T.test("the whole UI hidden (Alt+Z, a cinematic): the log shut, its map with it; it opens on the list, its map in it", function()
	for _, nested in ipairs({ "after", "at once" }) do
		WOW.nested = nested
		for _, view in ipairs({ "list", "page" }) do
			local what = view .. ", " .. nested
			T.MockLog()
			T.FakeQuestie()
			local w = T.FakeMap()
			local ns = T.Load({ cdb = { selected = 6184 } })
			ns.Show()
			if view == "page" then
				ns.PickQuest(6184)
			end
			WOW.Advance(1)
			T.ok(ns.MapDock.Docked(), "fixture: " .. what)
			UIParent:Hide()
			WOW.Advance(1)
			T.eq(w:IsShown(), false, what .. ": no map of the game's left")
			UIParent:Show()
			WOW.Advance(1)
			T.eq(ns.frame:IsShown(), false, what .. ": the log shut")
			T.eq(w:IsShown(), false, what .. ": the map not left open without it")
			T.eq(CleanQuestLogEscCatcher:IsShown(), false, what .. ": Esc has nothing of ours to shut")
			ns.Show()
			WOW.Advance(1)
			T.eq(ns.SwapView(), "list", what .. ": it opens on the list")
			T.ok(ns.MapDock.Docked() and w:IsVisible(), what .. ": the map in it")
			ns.Hide()
		end
	end
end)
-- a hidden UI leaves a page for the next open
T.catches('\ttry("list again", ns.ShutSwapWithWindow)', "\t")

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
-- the padlock's box stays dim while the window is unlocked
T.catches("\tF.lock.Light(on)\n", "")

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
			for i, deep in pairs({ [1] = 0.86, [3] = 0.82 }) do
				local r, g, bl = b.lights[i]:GetVertexColor()
				T.near(r + g + bl, C.hereName[1] + C.hereName[2] * deep + C.hereName[3], 1e-6, look .. ": its highlight, light " .. i)
			end
			local ring = { b.lights[2]:GetVertexColor() }
			for n = 1, 3 do
				T.ok(ring[n] >= C.hereName[n] - 1e-6, look .. ": the ring no darker")
			end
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
-- a title button in use goes dim as it is pressed
T.catches("\t\t\tt:SetShown(inUse)\n", "\t\t\tt:SetShown(inUse and not down)\n")

-- How far groove g's slot and first piece lie from whole pixels of the screen, the worst of them (of a pixel).
local function smeared(g)
	local most, k = 0, select(2, GetPhysicalScreenSize()) / 1200
	for _, t in ipairs({ g.rim[1], g.rim[2], g.steps[1][2] }) do
		local left, top, w, h = WOW.AbsRect(t)
		for _, v in ipairs({ left, top, left + w, top - h }) do
			most = math.max(most, math.abs(v * k - math.floor(v * k + 0.5)))
		end
	end
	return most
end

T.test("unlocked, the title drags the window and the place is kept, after a reload too; locked or lower: no drag", function()
	UIParent._w, UIParent._h = 2133.33, 1200 -- the user's screen in UI units
	local ns = open({ selected = 6184, drawerWant = true })
	ns.OpenSwap()
	WOW.Advance(1)
	local F, f = ns.F, ns.frame
	local head, down = F.chainBar.bar, F.chainLine.slots[1]
	T.ok(smeared(head) < 1e-3 and smeared(down) < 1e-3, "fixture: the chain's bars on whole pixels")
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
	T.near(smeared(head), 0, 1e-3, "the header's bar on whole pixels of the screen there too")
	T.near(smeared(down), 0, 1e-3, "and the ones down the chain")
	-- let go elsewhere while the page is away
	ns.SwapBack()
	WOW.Advance(1)
	pointAt(ns, 5, 100)
	WOW.RunScript(F.face, "OnMouseDown", "LeftButton")
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 200.4, 1149.7)
	WOW.RunScript(F.face, "OnMouseUp", "LeftButton")
	ns.OpenSwap()
	WOW.Advance(1)
	T.near(smeared(head), 0, 1e-3, "and once the page is there again")
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 1100)
	WOW.RunScript(F.face, "OnMouseUp", "LeftButton")
	T.near(ns.db.point[3], 200.4, 1e-6, "a mouse up with no drag saves nothing")
	-- the window shut with the title still held
	pointAt(ns, 5, 100)
	WOW.RunScript(F.face, "OnMouseDown", "LeftButton")
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 250, 1120)
	f._calls.StopMovingOrSizing = nil
	WOW.PressEscape()
	T.ok(not f:IsShown() and f._calls.StopMovingOrSizing, "let go as it shuts")
	T.near(ns.db.point[3], 250, 1e-6, "where it was, saved")
	ns.Show()
	ns.db.point[3], ns.db.point[4] = 200, 1150
	local again = T.Load({ db = ns.db, cdb = { selected = 6184 } })
	local point, _, rel, x, y = again.frame:GetPoint(1)
	T.same({ point, rel, x, y }, { "TOPLEFT", "BOTTOMLEFT", 200, 1150 }, "after a reload: the same place")
end)
-- a dragged window's grooves left between pixels
T.catches("ns.SaveWindowPoint()\n\t\t\tns.SettleGrooves()\n", "ns.SaveWindowPoint()\n")
-- one that moved while it was out of sight left so
T.catches('\tns.Try("grooves", ns.SettleGrooves)', "\t")
-- its slot laid again and its pieces not
T.catches("for i = 1, g.n do\n\t\t\t\t\tlocal ts", "for i = 1, 0 do\n\t\t\t\t\tlocal ts")
-- shut with the title held: open again, it follows the pointer
T.catches('\tf:HookScript("OnHide", letGo)', "\t")
-- a drag's new place isn't saved
T.catches("\n\t\t\tns.SaveWindowPoint()", "")

-- Counts what a draw of the window draws: its list, page and chain, each once.
local function countDraws(ns)
	local n = { list = 0, page = 0, chain = 0 }
	for part, name in pairs({ list = "RenderList", page = "RenderPage", chain = "RenderDrawer" }) do
		local real = ns[name]
		ns[name] = function(...)
			n[part] = n[part] + 1
			return real(...)
		end
	end
	return function()
		return n.list .. " " .. n.page .. " " .. n.chain
	end
end

T.test("warm-up: shut, Questie ready: the window drawn once, a part a frame; the first open makes nothing new", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = { schema = 4, sortGroups = "game" }, cdb = { selected = 6184, drawerWant = true } })
	local draws = countDraws(ns)
	WOW.Advance(0.9)
	T.eq(draws(), "0 0 0", "not yet: it looks once a second")
	T.eq(#ns.F.chainRows, 0)
	local was, most = 0, 0
	for _ = 1, 30 do
		WOW.Advance(0.05) -- (a frame)
		local now = 0
		for n in draws():gmatch("%d+") do
			now = now + n
		end
		was, most = now, math.max(most, now - was)
	end
	T.eq(most, 1, "a part a frame")
	T.eq(draws(), "1 1 1", "drawn once")
	T.eq(ns.frame:IsShown(), false, "still shut")
	T.eq(#ns.F.chainRows, 6, "the chain's rows made")
	T.ok(T.rowFor(ns, 7261), "the list drawn")
	WOW.Advance(3)
	T.eq(draws(), "1 1 1", "only once")
	local frames = #WOW.frames
	ns.Show()
	T.eq(#WOW.frames, frames, "the first open makes no new frames")
	T.eq(ns.frame:IsShown(), true)
end)
-- the warm-up waits the whole minute though Questie is ready
T.catches("ns.Questie.Ready() or ", "")
-- all of it in one frame
T.catches("return ns.DrawAhead() -- till", "while ns.DrawAhead() do end -- till")

T.test("warm-up waits for Questie: nothing drawn while it loads, drawn within a second once it is ready", function()
	T.MockLog()
	T.FakeQuestie({ ready = false })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	local draws = countDraws(ns)
	WOW.Advance(3.05)
	T.eq(draws(), "0 0 0", "Questie still loading: nothing drawn")
	T.QuestieReady()
	WOW.Advance(1.5)
	T.eq(draws(), "1 1 1", "Questie ready: drawn")
end)

T.test("warm-up without Questie: nothing to wait for, the first poll draws once; an open still draws", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184 } })
	local draws = countDraws(ns)
	WOW.Advance(0.9)
	T.eq(draws(), "0 0 0", "not yet: it looks once a second")
	WOW.Advance(0.6)
	T.eq(draws(), "1 1 1", "no Questie global: drawn at the first poll (lean-down SP5, L9)")
	T.eq(ns.frame:IsShown(), false, "still shut")
	WOW.Advance(60)
	T.eq(draws(), "1 1 1", "only once")
	ns.Show()
	T.eq(draws(), "2 1 2", "an open draws as ever: the list and what is beside it")
end)
-- without Questie the warm-up waits a minute
T.catches('rawget(_G, "Questie") == nil or ', "")

T.test("warm-up: the window opened in the middle of it is drawn by its open alone, whole; the pictures come all the same", function()
	for n = 0, 9 do
		T.MockLog()
		T.FakeQuestie()
		local ns = T.Load({ db = { schema = 4, sortGroups = "game" }, cdb = { selected = 6184, drawerWant = true } })
		WOW.Advance(0.95)
		while not ns.Input.warmed do
			WOW.Advance(0.05)
		end
		for _ = 1, n do
			WOW.Advance(0.05)
		end
		local draws = countDraws(ns)
		ns.Show()
		T.ok(T.rowFor(ns, 7261), n .. ": the list drawn")
		WOW.Advance(1)
		T.eq(draws(), "1 0 1", n .. ": by the open, nothing after it")
		T.ok(ns.Input.holder and ns.Input.zone, n .. ": the pictures")
		T.eq(#ns.errors, 0)
	end
end)
-- the preloading goes on drawing under the open window
T.catches("if at > 2 or not ns.frame:IsShown() then", "if true then")

T.test("after login the game's tooltip is put on what you wear and a weapon of each kind, and shut in the same frame: other add-ons are ready before your first hover", function()
	local shown, real, frame = {}, GameTooltip.SetItemByID, 0
	GameTooltip.SetItemByID = function(tip, id)
		shown[#shown + 1] = { id = id, frame = frame }
		tip:Show()
		return real(tip, id)
	end
	local ok, err = pcall(function()
		local function login(fight)
			T.MockLog()
			shown, frame = {}, 0
			for _, id in ipairs({ 700, 701, 36, 35, 2361 }) do
				WOW.items[id] = { name = "Item " .. id, quality = 1, icon = 1, cached = true }
			end
			WOW.items[2092] = { name = "Worn Dagger", quality = 1, icon = 1 } -- comes late
			WOW.worn, WOW.lockdown = { [5] = 700, [16] = 701 }, fight
			return T.Load({ cdb = { selected = 6184 } })
		end
		local function run(n)
			for _ = 1, n do
				frame = frame + 1
				WOW.Advance(0.05)
				T.eq(GameTooltip:IsShown(), false, "never left up")
			end
		end
		local ns = login()
		run(60)
		T.eq(#shown, 5, "each once: what you wear (no off hand), then the weapons loaded")
		T.eq(shown[1].id, 700)
		for i = 2, #shown do
			T.ok(shown[i].frame > shown[i - 1].frame, "one a frame")
		end
		WOW.LoadItem(2092)
		run(10)
		T.eq(shown[6] and shown[6].id, 2092, "a late one once it has come")
		run(200)
		T.eq(#shown, 6, "and no more")
		T.eq(#ns.errors, 0)

		login(true)
		run(100)
		T.eq(#shown, 0, "not in a fight")
		WOW.lockdown = false
		GameTooltip:SetOwner(UIParent)
		GameTooltip:Show()
		for _ = 1, 20 do
			WOW.Advance(0.05)
		end
		T.eq(#shown, 0, "nor over the tooltip you are reading")
		T.ok(GameTooltip:IsShown(), "which stays")
		GameTooltip:Hide()
		run(30)
		T.eq(#shown, 5, "then")
	end)
	GameTooltip.SetItemByID, WOW.worn, WOW.lockdown = real, nil, false
	assert(ok, err)
end)
-- the first hover got the other add-ons ready
T.catches("\ttipsAhead,\n}", "}")
-- the tooltip left up in the corner
T.catches("pcall(GameTooltip.SetItemByID, GameTooltip, id)\n\tGameTooltip:Hide()", "pcall(GameTooltip.SetItemByID, GameTooltip, id)")
-- the tooltip you are reading taken away
T.catches("if ns.InCombat() or GameTooltip:IsShown() then", "if ns.InCombat() then")
-- in a fight, where another add-on's work can be stopped by the game
T.catches("if ns.InCombat() or GameTooltip:IsShown() then", "if GameTooltip:IsShown() then")
-- a late one never shown
T.catches("\t\t\tdue[#due + 1] = id -- asked for", "\t\t\t-- asked for")

T.test("the window's pictures and your zone's map are in use from login on, by clear frames always in sight", function()
	T.MockLog()
	for ui, file in pairs({ [1436] = "MAP:1436", [1433] = "MAP:1433" }) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { file } }
	end
	WOW.playerMap = 1436
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	WOW.Advance(2)
	local I = ns.Input
	local function kept(f)
		local has = {}
		T.ok(f:IsVisible() and f:GetAlpha() == 0 and not f:IsMouseEnabled(), "in sight for the game, not for you")
		for _, t in ipairs({ f:GetRegions() }) do
			has[t:GetTexture()] = t:IsShown() or nil
		end
		return has
	end
	local has, n, late = kept(I.holder), 0, {}
	ns.OpenSwap(true)
	ns.Show()
	WOW.Advance(1)
	for _, t in ipairs(WOW.frames) do
		local file = t._kind == "Texture" and t:IsVisible() and t:GetTexture()
		if file and tostring(file):find("CleanQuestLog", 1, true) and t:GetParent() ~= I.holder then
			n = n + 1
			late[file] = not has[file] or nil
		end
	end
	T.ok(n > 50, "fixture")
	late[ns.MEDIA .. "CornerShadeChain"], late[ns.MEDIA .. "SoftShadow"] = nil, nil -- (two small ones an open page turns to)
	T.eq(next(late), nil, "in use before the window showed")
	T.ok(has[ns.F.pageArt:GetTexture()], "the page's paper")
	T.ok(kept(I.zone)["MAP:1436"], "your zone's map")
	T.eq(I.zone:GetRegions()._texArgs[3], "TRILINEAR", "smoothed as the game's map has it: a file of its own to the game")
	ns.Hide()
	WOW.playerMap = 1433
	WOW.Fire("ZONE_CHANGED_NEW_AREA")
	T.ok(kept(I.zone)["MAP:1433"], "the next one's, there")
end)
-- none kept
T.catches("t:SetAllPoints(holder)\n\t\tt:SetTexture(file)\n", "")
-- the zone's files kept as the game's map never asks for them: read again as it shows
T.catches('got[i].file, nil, nil, "TRILINEAR")', "got[i].file)")
-- the zone of the login for good
T.catches('ns.On("ZONE_CHANGED_NEW_AREA", holdZone)', "")
-- hidden: the game reads nothing for them
T.catches("\tf:SetAlpha(0)\n\tf:EnableMouse(false)", "\tf:Hide()\n\tf:EnableMouse(false)")
