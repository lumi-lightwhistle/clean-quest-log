-- path (rounds 44 and 71, 24 Dec 2026; docs/decisions/path.md): the world path over the map, cut in the header's stone
-- (UI/Map/MapPath.lua): Blizzard's docked nav bar clear over it, each step where its button is and lit as the
-- pointer is on it, the place shown always; a label of the place while the map isn't here; its colours the look's.
local TOL = 0.01

local function docked(db)
	T.MockLog()
	T.FakeQuestie()
	local w = T.FakeMap()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = false }, db = db })
	ns.Show()
	w.deliver()
	w.deliver()
	T.ok(ns.MapDock.Docked(), "fixture: docked")
	return ns, w.NavBar, w
end

-- The steps shown, left to right: their parts, by what each draws.
local function steps(ns)
	local out, by = {}, {}
	for _, r in ipairs({ ns.F.mmPath:GetRegions() }) do
		if r:IsShown() then
			local file = r.GetTexture and tostring(r:GetTexture()):match("(%w+)%.?%w*$")
			if r:GetObjectType() == "FontString" and r ~= ns.F.mmPath.ruler then
				by[#by + 1] = { name = r }
				out[#out + 1] = by[#by]
			end
			if file == "PathArrow" or file == "PathCut" or file == "FoldArrow" then
				local b = T.box(ns, r, ns.F.mmPath)
				b.file, b.tex = file, r
				by.art = by.art or {}
				table.insert(by.art, b)
			end
		end
	end
	local lines = {}
	for _, b in ipairs(by.art or {}) do
		if b.file == "PathCut" then
			lines[#lines + 1] = b
		end
	end
	table.sort(lines, function(a, b)
		return a.x < b.x
	end)
	table.sort(out, function(a, b)
		return a.name:GetLeft() < b.name:GetLeft()
	end)
	local P, from = ns.Layout.mm.path, -1 -- a step's pieces lie past the last one's point
	for i, s in ipairs(out) do
		s.text = s.name:GetText()
		s.right = lines[i].x - P.groove.x -- where its button ends
		s.fills, s.arrows = {}, {}
		for _, b in ipairs(by.art) do
			if b.file == "PathArrow" and b.x > from + P.past - P.notch + TOL and b.x + b.w <= s.right + P.past + TOL then
				s.fills[#s.fills + 1] = b
			elseif b.file == "FoldArrow" and b.x > from and b.x < s.right then
				s.arrows[#s.arrows + 1] = b
			end
		end
		table.sort(s.fills, function(a, b)
			return a.x < b.x
		end)
		from = s.right
	end
	return out
end

local function rgb(...)
	return ("%.3f,%.3f,%.3f"):format(...)
end

-- A step's light: "none", else its colour and strength, the same in all its pieces.
local function light(s)
	local out
	for _, f in ipairs(s.fills) do
		local r, g, b, a = f.tex:GetVertexColor()
		local one = a == 0 and "none" or rgb(r, g, b) .. (" at %.2f"):format(a)
		T.eq(one, out or one, s.text .. ": one light")
		out = one
	end
	return out
end

-- What it should be: the place shown's, a step's under the pointer.
local function glow(ns, here, on)
	local P, c = ns.Layout.mm.path.light, here and ns.C.pathHere or ns.C.white
	return rgb(c[1], c[2], c[3]) .. (" at %.2f"):format(here and (on and P.hot or P.here) or P.on)
end

T.test("docked: a step where each of the game's buttons is, a groove after it; the place shown lit", function()
	local ns, nav = docked()
	local C, L = ns.C, ns.Layout
	local P, k = L.mm.path, L.mm.crumb.scale
	local got = steps(ns)
	T.eq(#got, 3)
	T.eq(got[1].text .. "/" .. got[2].text .. "/" .. got[3].text, "World/Kalimdor/Azshara")
	local slot = T.box(ns, ns.F.mmCrumbSlot, ns.F.mmPath)
	local x = slot.x
	for i, b in ipairs(nav.navList) do
		local s = got[i]
		local right = x + (b:GetWidth() + (b.xoffset or 0)) * k
		T.near(s.right, right, TOL, s.text .. ": ends where its button does")
		local first, last = s.fills[1], s.fills[#s.fills]
		T.near(first.x, i == 1 and 0 or x + P.past - P.notch + P.lip, TOL, s.text .. ": its light from the band's edge, or the groove")
		T.near(last.x + last.w, right + P.past, TOL, s.text .. ": its point past that, as pictured")
		for n = 2, #s.fills do
			T.near(s.fills[n].x, s.fills[n - 1].x + s.fills[n - 1].w, TOL, s.text .. ": no gap in it")
		end
		T.near(first.h, L.mmBox.band.h - L.head.line, TOL, "as high as the band's fill")
		if i > 1 then
			T.near(T.box(ns, s.name, ns.F.mmPath).x, x + P.bar.text * k, TOL, s.text .. ": its name where the game has it")
		end
		x = right
	end
	T.eq(#got[1].fills, 2, "World has no notch")
	T.eq(#got[2].fills, 3)
	T.eq(light(got[1]) .. "/" .. light(got[2]), "none/none", "the stone alone")
	T.eq(light(got[3]), glow(ns, true), "the place shown")
	T.eq(rgb(got[3].name:GetTextColor()), rgb(unpack(C.pathHereName)))
	T.eq(rgb(got[1].name:GetTextColor()), rgb(unpack(C.pathName)), "World as any step")
	T.eq(#got[1].arrows + #got[2].arrows, 0, "no menu, no arrow")
	T.eq(#got[3].arrows, 2, "a menu's arrow and its shade")
	T.ok(ns.F.mmPath.book:IsShown(), "the map on the left: the book's shade on it")
end)
-- the game's overlap of its first buttons left out
T.catches("(width + (b.xoffset or 0))", "width")

T.test("docked: the step under the pointer lights, its name white, or its menu's arrow; the place shown both, on its menu",
	function()
	local ns, nav = docked()
	local C = ns.C
	local mid, last = nav.navList[2], nav.navList[3]
	WOW.mouseOver[mid], WOW.mouseOver[ns.F.mmPath] = true, true
	WOW.NextFrame()
	local got = steps(ns)
	T.eq(light(got[2]), glow(ns, false, true), "lit")
	T.eq(rgb(got[2].name:GetTextColor()), rgb(unpack(C.white)))
	T.eq(light(got[1]), "none", "that one alone")
	WOW.mouseOver[mid], WOW.mouseOver[last] = nil, true
	WOW.NextFrame()
	got = steps(ns)
	T.eq(light(got[2]), "none", "off it: as it was")
	T.eq(rgb(got[2].name:GetTextColor()), rgb(unpack(C.pathName)))
	T.eq(light(got[3]), glow(ns, true), "where you are, off its menu: a click does nothing, so no more light")
	WOW.mouseOver[last.MenuArrowButton] = true
	WOW.NextFrame()
	got = steps(ns)
	T.eq(light(got[3]), glow(ns, true, true), "its menu, though: brighter")
	T.eq(rgb(got[3].name:GetTextColor()), rgb(unpack(C.white)), "its name too: it opens the menu")
	T.eq(rgb(got[3].arrows[2].tex:GetVertexColor()), rgb(unpack(C.pathArrowHot)))
	T.eq(got[3].arrows[2].tex:GetRotation(), 0)
	WOW.mouseOver[last.MenuArrowButton], WOW.mouseOver[last], last.MenuArrowButton.open = nil, nil, true
	WOW.NextFrame()
	WOW.mouseOver[ns.F.mmPath] = nil -- the pointer down on the menu
	WOW.NextFrame()
	got = steps(ns)
	T.near(got[3].arrows[2].tex:GetRotation(), math.pi, 1e-9, "its menu open: the arrow up")
	T.eq(light(got[3]), glow(ns, true, true), "and brighter while it is")
	T.eq(rgb(got[3].name:GetTextColor()), rgb(unpack(C.white)), "its name white while it is")
	last.MenuArrowButton.open = false
	WOW.NextFrame()
	got = steps(ns)
	T.eq(got[3].arrows[2].tex:GetRotation(), 0, "shut: down again")
	T.eq(light(got[3]), glow(ns, true))
	T.eq(rgb(got[3].name:GetTextColor()), rgb(unpack(C.pathHereName)))
	nav.fill({ { "World" }, { "Kalimdor", true }, { "Azshara", true } })
	mid = nav.navList[2]
	WOW.mouseOver[mid.MenuArrowButton], WOW.mouseOver[ns.F.mmPath] = true, true
	WOW.NextFrame()
	got = steps(ns)
	T.eq(light(got[2]), glow(ns, false, true), "a step before, on its menu: lit")
	T.eq(rgb(got[2].arrows[2].tex:GetVertexColor()), rgb(unpack(C.pathArrowHot)))
	T.eq(rgb(got[2].name:GetTextColor()), rgb(unpack(C.pathName)), "its name not: that goes to the map")
end)
-- the path under the pointer read twice a second, not at once
T.catches("not (over or path.live)", "not path.live")
-- a step's name dark while its list is open
T.catches("(s.hot or s.open) and", "s.hot and")
-- the place shown's name dark while it opens the list
T.catches("over and here or by and b:IsEnabled", "b:IsEnabled")

T.test("docked: another map's path at once; one too long for the bar starts with the button that lists the rest", function()
	local ns, nav, w = docked()
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Stranglethorn Vale", true }, { "Booty Bay" } })
	w.mapID = 947 -- the user's click on the map
	WOW.NextFrame()
	T.eq(#steps(ns), 4)
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Stranglethorn Vale", true }, { "Booty Bay" } }, 2)
	WOW.Advance(0.6) -- the same map, its bar laid out again: soon after
	local got = steps(ns)
	T.eq(#got, 3, "the two hidden ones gone")
	T.eq(got[1].text, "...")
	T.near(got[1].fills[1].x, 0, TOL, "to the edge")
	T.eq(light(got[1]), "none")
	T.eq(got[2].text, "Stranglethorn Vale")
	T.eq(light(got[2]), "none")
	T.eq(light(got[3]), glow(ns, true), "the place shown, last")
	nav.fill({ { "World" } })
	w.mapID = 1414
	WOW.NextFrame()
	got = steps(ns)
	T.eq(#got, 1, "the world map: World alone")
	T.eq(light(got[1]), glow(ns, true), "the place shown, so lit")
	T.eq(rgb(got[1].name:GetTextColor()), rgb(unpack(ns.C.pathHereName)))
	T.near(got[1].fills[1].x, 0, TOL, "from the edge, as ever")
end)
-- the world map's own path unlit
T.catches("i == 1, i == #list, b", "i == 1, i > 1 and i == #list, b")

T.test("no game map: the path to the quest's zone, a label; the map on the right: no book over it", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 92069 } })
	ns.Show()
	local got = steps(ns)
	T.eq(got[1].text, "World", "from World")
	T.eq(got[#got].text, ns.F.mapCtx.zName, "to the zone")
	T.eq(light(got[#got]), glow(ns, true))
	for _, s in ipairs(got) do
		T.eq(#s.arrows, 0, "nothing to open")
		T.ok(T.box(ns, s.name, ns.F.mmPath).x + s.name:GetStringWidth() / ns.Layout.k < s.right, s.text .. " fits its step")
	end
	T.ok(not ns.F.mmPath:IsMouseEnabled(), "a label: no clicks")
	ns.KeepSettings({ mapSide = "left" })
	ns.ApplyMode()
	T.eq(ns.F.mmPath.book:IsShown(), false)
	T.near(steps(ns)[1].fills[1].x, 0, TOL, "to the frame there too")
end)

T.test("opening, no path; released, the game's bar seen again and ours for the next opening", function()
	T.MockLog()
	T.FakeQuestie()
	local w = T.FakeMap()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = false } })
	ns.Show()
	w.deliver()
	w.deliver()
	T.eq(w.NavBar:GetAlpha(), 0)
	T.ok(ns.F.mmPath:IsShown())
	ns.Hide()
	T.eq(w.NavBar:GetAlpha(), 1, "the game's again")
	ns.Show()
	T.ok(ns.MapDock.Busy() and not ns.MapDock.Docked(), "fixture: on its way again")
	T.eq(ns.F.mmPath:IsShown(), false, "not the last map's meanwhile")
	w.deliver()
	w.deliver()
	T.ok(ns.F.mmPath:IsShown() and w.NavBar:GetAlpha() == 0, "docked again")
	w.NavBar.navList = nil -- a client whose bar has no such list
	w.mapID = 1414
	WOW.NextFrame()
	T.eq(ns.F.mmPath:IsShown(), false, "nothing to follow")
	T.eq(w.NavBar:GetAlpha(), 1, "so the game's own shows")
end)
-- the game's own map left with a clear nav bar
T.catches("if held then\n\t\tnavClear(false)\n", "if held then\n")
-- the last map's path left while the next one opens
T.catches("\t\tns.HidePath()\n", "")

T.test("a map the fight holds: its bar is seen while our window is shut, clear again when it is back", function()
	local ns, nav, w = docked()
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.Hide()
	T.ok(ns.MapDock.Stands() == "leaving shut" and w:IsShown(), "fixture: still where the slot was, on its own")
	T.eq(nav:GetAlpha(), 1, "its bar seen")
	ns.Show()
	T.eq(nav:GetAlpha(), 0, "ours again")
	ns.Hide()
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(not ns.MapDock.Docked(), "let go")
	T.eq(nav:GetAlpha(), 1)
end)
-- a clear nav bar on a map the fight holds after our window has gone
T.catches('\tpath:SetScript("OnHide", follow)\n', "")

T.test("a map the fight keeps from joining: the path to what is open meanwhile, not the last map's", function()
	local ns, nav, w = docked()
	WOW.EnterCombat()
	WOW.Secure(w.Hide, w) -- the game shuts its map
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "fixture: the window with it")
	ns.OpenQuest(92069)
	local got = steps(ns)
	T.eq(got[1].text, "World")
	T.eq(got[#got].text, ns.F.mapCtx.zName, "to the quest's zone")
	WOW.LeaveCombat()
	WOW.NextFrame()
	w.deliver()
	w.deliver()
	got = steps(ns)
	T.eq(got[#got].text, "Azshara", "docked: the game's own")
	T.eq(nav:GetAlpha(), 0)
end)
-- no path while the map waits for the fight's end
T.catches("\tif not Dock.Busy() then\n\t\tns.RenderPath", "\tif not (note or Dock.Busy()) then\n\t\tns.RenderPath")

T.test("a click on World, or on the one that lists the rest, ends where it is drawn to; as it was once let go",
	function()
	local ns, nav = docked()
	local P, k = ns.Layout.mm.path, ns.Layout.mm.crumb.scale
	local function reach(b, s) -- how far past its step's drawn point the button takes the mouse
		local _, cut = b:GetHitRectInsets()
		return (b:GetWidth() - cut) * k - (s.right + P.past - T.box(ns, ns.F.mmCrumbSlot, ns.F.mmPath).x)
	end
	T.near(reach(nav.homeButton, steps(ns)[1]), 0, TOL, "World's clicks end at its point")
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Booty Bay" } }, 1)
	WOW.Advance(0.6)
	T.near(reach(nav.overflowButton, steps(ns)[1]), 0, TOL, "and those of the list of the rest")
	ns.Hide()
	T.eq(select(2, nav.homeButton:GetHitRectInsets()), 0)
	T.eq(select(2, nav.overflowButton:GetHitRectInsets()), 0)
end)
-- World's clicks reach on over the next step
T.catches("held.key = path.key\n\t\tfitEnds()\n", "held.key = path.key\n")

-- Where button i's menu takes the mouse, in the path's units: { l, r, h, off = how far off its middle }.
local function menuArea(ns, nav, i)
	local k, s, m = ns.Layout.mm.crumb.scale, steps(ns)[i], nav.navList[i].MenuArrowButton
	local l, r, t, b = m:GetHitRectInsets()
	local _, _, _, x = m:GetPoint(1)
	local w, h = m:GetSize()
	return { l = s.right + (x - w + l) * k, r = s.right + (x - r) * k, h = (h - t - b) * k, off = t - b }
end

T.test("a menu opens from all of the place shown, from the end of the name on a step before it", function()
	local ns, nav, w = docked()
	local P, k = ns.Layout.mm.path, ns.Layout.mm.crumb.scale
	local function whole(i, why) -- from the step before's point to its own
		local s, a = steps(ns)[i], menuArea(ns, nav, i)
		T.near(a.l, steps(ns)[i - 1].right + P.past, TOL, why .. ": from the point of the step before")
		T.near(a.r, s.right + P.past, TOL, why .. ": to its own point")
		T.near(a.h, ns.F.mmPath.h, TOL, why .. ": the band's height")
		T.near(a.off, 0, TOL, why .. ": in its middle")
	end
	local function after(i, why) -- from its name's end to its point
		local s, a = steps(ns)[i], menuArea(ns, nav, i)
		local text = nav.navList[i].text:GetStringWidth() * k
		T.near(a.l, T.box(ns, s.name, ns.F.mmPath).x + text, TOL, why .. ": from its name's end, the name left to its map")
		T.near(a.r, s.right + P.past, TOL, why .. ": to its point")
		T.near(a.h, ns.F.mmPath.h, TOL, why .. ": the band's height")
	end
	whole(3, "Azshara")
	local was = nav.navList[3].MenuArrowButton
	nav.fill({ { "World" }, { "Eastern Kingdoms", true }, { "Stranglethorn Vale", true }, { "Booty Bay" } })
	w.mapID = 1434
	WOW.NextFrame()
	T.ok(nav.navList[2].MenuArrowButton == was, "fixture: the button used again, now a step before")
	after(2, "Eastern Kingdoms")
	after(3, "Stranglethorn Vale")
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Stranglethorn Vale", true } })
	w.mapID = 1435
	WOW.NextFrame()
	whole(3, "Stranglethorn Vale")
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Ashenvale", true } })
	w.mapID = 1440
	WOW.NextFrame()
	whole(3, "Ashenvale, narrower")
end)
-- the place shown opens its list from the end of its name only
T.catches("here and width - P.past / s or", "")
-- a step's name opens its list, no longer its map
T.catches("or B.step - B.text -", "or width - P.past / s -")
-- a reused button keeps the last place's click area
T.catches("fit.left ~= left or fit.key ~= path.key", "not fit.left")

T.test("the menus' own click areas back when the map is let go, those of the places left too", function()
	local ns, nav, w = docked()
	local all = {}
	local function keep()
		for i = 2, #nav.navList do
			all[nav.navList[i].MenuArrowButton] = true
		end
	end
	keep()
	nav.fill({ { "World" }, { "Eastern Kingdoms", true }, { "Stranglethorn Vale", true }, { "Booty Bay", true } })
	w.mapID = 1434
	WOW.NextFrame()
	keep()
	nav.fill({ { "World" }, { "Kalimdor" } })
	w.mapID = 1414
	WOW.NextFrame()
	local function out()
		local n = 0
		for m in pairs(all) do
			for _, v in ipairs({ m:GetHitRectInsets() }) do
				if v ~= 0 then
					n = n + 1
					break
				end
			end
		end
		return n
	end
	T.eq(out(), 3, "fixture: three reach out")
	ns.Hide()
	T.eq(out(), 0, "none now")
end)
-- the game's own map keeps our menus' click areas
T.catches("m:SetHitRectInsets(unpack(fit.own))", "local _ = m")

T.test("docked: '...' lit while its list is open; a menu's arrow comes and goes with it; no light under another window",
	function()
	local ns, nav = docked()
	local function lit(i, on)
		local s = steps(ns)[i]
		T.eq(light(s), on and glow(ns, false, true) or "none", s.text)
	end
	nav.fill({ { "World" }, { "Eastern Kingdoms", true }, { "Booty Bay" } })
	WOW.Advance(0.6)
	T.eq(#steps(ns)[2].arrows, 2, "a menu now")
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Booty Bay" } })
	WOW.Advance(0.6)
	T.eq(#steps(ns)[2].arrows, 0, "none now")
	local mid = nav.navList[2]
	WOW.mouseOver[ns.F.mmPath], WOW.mouseOver[mid] = true, true
	mid.IsMouseMotionFocus = function()
		return false
	end
	WOW.NextFrame()
	lit(2, false)
	mid.IsMouseMotionFocus = nil
	WOW.NextFrame()
	lit(2, true)
	WOW.mouseOver[mid] = nil
	nav.fill({ { "World" }, { "Eastern Kingdoms" }, { "Booty Bay" } }, 1)
	WOW.NextFrame()
	lit(1, false)
	nav.overflowButton.open = true
	WOW.NextFrame()
	WOW.mouseOver[ns.F.mmPath] = nil -- down on its list
	WOW.NextFrame()
	lit(1, true)
	T.eq(rgb(steps(ns)[1].name:GetTextColor()), rgb(1, 1, 1), "a step before the place too")
	nav.overflowButton.open = false
	WOW.NextFrame()
	lit(1, false)
end)

T.test("a look's colours on the path at once", function()
	local ns = docked()
	ns.SetLook("slate")
	local got = steps(ns)
	T.eq(light(got[3]), glow(ns, true))
	T.eq(rgb(got[3].name:GetTextColor()), rgb(unpack(ns.C.pathHereName)))
	T.ok(rgb(unpack(ns.C.pathHere)) ~= "0.894,0.722,0.408", "fixture: Slate's own")
	T.eq(rgb(unpack(ns.C.pathHere)), rgb(unpack(ns.C.hereEdge)), "the same light as the list header's lit boxes")
end)

-- Leatrix Maps' simple map frame hides the game's bar (29 Dec 2026).
T.test("docked, the game's bar hidden by another add-on: each step before the place shown takes our click to its map; no list, no arrow", function()
	WOW.mapInfo = { [947] = { name = "Azeroth", parentMapID = 946 }, [1414] = { name = "Kalimdor", parentMapID = 947 },
		[1447] = { name = "Azshara", parentMapID = 1414 } }
	local ns, nav, w = docked()
	w.mapID = 1447
	nav.navList[2].data = { id = 1414 }
	nav.navList[3].data = { id = 1447 }
	local function ours()
		local out = {}
		for _, b in ipairs({ ns.F.mmOver:GetChildren() }) do
			if b.ui and b:IsVisible() then
				out[#out + 1] = b
			end
		end
		table.sort(out, function(a, b)
			return a:GetLeft() < b:GetLeft()
		end)
		return out
	end
	WOW.now = WOW.now + 1
	WOW.NextFrame()
	T.eq(#ours(), 0, "the game's bar there: its own clicks")
	nav:Hide()
	WOW.now = WOW.now + 1
	WOW.NextFrame()
	local got, b = steps(ns), ours()
	T.eq(#got, 3, "still drawn")
	T.eq(#got[3].arrows, 0, "no list to open")
	T.eq(#b, 2, "World and Kalimdor, not the place shown")
	T.eq(b[1].ui .. "/" .. b[2].ui, "947/1414", "World: Azeroth, never its parent, a map the game hasn't")
	WOW.mapInfo[946], WOW.mapInfo[947].mapType = { name = "Cosmic", parentMapID = 0 }, 1
	b[2].ui = nil
	WOW.now = WOW.now + 1
	WOW.NextFrame()
	T.eq(ours()[1].ui, 947, "nor where it says something of it")
	WOW.mouseOver[b[2]], WOW.mouseOver[ns.F.mmPath] = true, true
	WOW.NextFrame()
	T.eq(light(steps(ns)[2]), glow(ns, false, true), "lit under the pointer")
	b[2]:Click()
	T.eq(w.mapID, 1414, "there")
	nav:Show()
	WOW.now = WOW.now + 1
	WOW.NextFrame()
	T.eq(#ours(), 0, "the bar back: its own again")
end)
T.catches("return not here and goes(b, i, list, map) or false", "return false")
T.catches("return not here and goes(b, i, list, map) or false", "return goes(b, i, list, map) or false")
T.catches("or not ns.MapInfo(info.parentMapID))", "or (info.parentMapID or 0) == 0)")
T.catches("info.mapType == WORLD_MAP or not", "not")
T.catches("by = mine and steps[n] and steps[n].click", "by = b")
T.catches("local menu = mine == nil and m ~= nil", "local menu = m ~= nil")
