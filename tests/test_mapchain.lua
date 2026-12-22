-- mapchain (MM2, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): Map mode's quest chain. The drawer by the list and
-- from the far edge (236 wide over the map's edge, as tall as its content, the panel's foot on its foot, over
-- Blizzard's map, the window never widened), both sides; no map button (gone 17 Dec 2026); the Quest | Chain tabs; the
-- page's chain line opening it in every place; Auto-open chains; the setting's radios; the one gate (Questie).
local TOL = 0.01

local function open(sel, db, want)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = want ~= false } })
	ns.Show()
	return ns
end

local rel = T.box

-- A quest in the log with no chain.
local function single(ns)
	local ids = {}
	for id in pairs(ns.M.byId) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		if not ns.Questie.Chain(id) then
			return id
		end
	end
end

-- The drawer's body: x, y, w, h against the window, and the panel's foot.
local function body(ns)
	local b = rel(ns, ns.F.drawerBody)
	local t = rel(ns, ns.F.tray)
	return b, t.y + t.h
end

T.test("the drawer by the list: over the map's near edge, 236 wide, as tall as its content, over Blizzard's map", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	local m = L.mmBox.map
	T.ok(ns.DrawerIsOpen(), "the wish opens it")
	T.near(ns.frame:GetWidth(), L.win.w, TOL)
	T.ok(F.drawer:IsShown() and F.tray:IsShown())
	local b, foot = body(ns)
	T.near(b.x, m.x + m.w - 236, TOL, "at the map's right edge (the list's side)")
	T.near(b.y, m.y, TOL, "from the map's top")
	T.near(b.w, 236, TOL)
	T.ok(b.h <= m.h + TOL, "never past the map")
	local need = L.wing.sub.h + F.drawerTotal + F.trayLift
	T.near(b.h, math.min(m.h, need), TOL, "as tall as its content")
	T.eq(F.drawerThumb and F.drawerThumb:IsShown() or false, false, "no scroll thumb when the rows fit")
	T.near(foot, b.y + b.h, TOL, "the panel's foot on the drawer's")
	T.near(rel(ns, F.tray).w, 236, TOL)
	T.eq(F.drawer:GetParent(), F.mmOver, "in the overlay on UIParent: a window's child never draws over its strata")
	T.eq(F.mmOver:GetParent(), UIParent)
	T.ok(F.mmOver:IsShown())
	ns.Hide()
	T.eq(F.mmOver:IsShown(), false, "shut with the window")
	ns.Show()
	T.ok(F.mmOver:IsShown() and F.drawer:IsVisible())
	T.eq(F.drawer:GetFrameStrata(), ns.frame:GetFrameStrata(), "the window's strata (its one stack, ns.Stack)")
	T.eq(F.tray:GetFrameStrata(), ns.frame:GetFrameStrata())
	T.ok(F.chainSub:IsShown() and F.chainSub.step:GetText():find("Step", 1, true))
	local function deepest(fr)
		local n = fr:GetFrameLevel()
		for _, c in ipairs({ fr:GetChildren() }) do
			n = math.max(n, deepest(c))
		end
		return n
	end
	T.ok(F.tray:GetFrameLevel() > deepest(F.drawer), "the panel over the whole pane")
	-- the chain panel round (14 Dec 2026): a metal line on the drawer's open sides, over the panel; a shadow
	T.ok(F.mmEdge:IsShown() and F.mmEdge:GetFrameLevel() > deepest(F.tray), "the drawer's edge, over the panel")
	-- round 2: flush under the header (no top line, a tuck shade); a foot line short of the footer, else the tuck
	T.eq(F.mmEdge.top, nil, "no line under the header")
	T.ok(F.mmEdge.tuckTop:IsShown() and F.mmEdge.side[1]:IsShown() and F.mmEdge.side[2]:IsShown())
	T.eq(F.mmEdge.foot:IsShown(), not F.mmEdge.tuckFoot:IsShown())
	T.ok(F.traySeam and F.traySeam:IsShown(), "the window's gold seam between the steps and the tabs")
	T.ok(F.mmShadow.side:IsShown(), "its shadow on the map side")
	-- shut (the page's line, the menu: ns.HideChain): the drawer and its edge go, the wish saved
	ns.HideChain()
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(F.mmEdge:IsShown(), false, "the edge goes with the drawer")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "the wish saved, as Lumi's")
	ns.ShowChain()
	T.ok(ns.DrawerIsOpen())
end)

T.test("the far edge and the mirrored side: the drawer at the right edges", function()
	local ns = open()
	local L = ns.Layout
	ns.SetMapChain("far")
	local m = L.mmBox.map
	T.near(body(ns).x, m.x, TOL, "far: the map's left edge")
	ns.SetMapSide("left")
	m = L.mmBox.map
	T.near(body(ns).x, m.x + m.w - 236, TOL, "mirrored, far: the map's right edge")
	ns.SetMapChain("near")
	T.near(body(ns).x, m.x, TOL, "mirrored, by the list: the map's left edge")
	T.eq(CleanQuestLogDB.mapChain, "near")
end)

T.test("no chain: the drawer stays shut; the wish is kept for the next chain", function()
	local ns = open()
	local id = single(ns)
	T.ok(id, "a single quest in the log")
	ns.SelectQuest(id)
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(ns.S.want, true, "the wish kept")
	ns.SelectQuest(6184)
	T.ok(ns.DrawerIsOpen(), "the next chain opens it")
end)

T.test("tab in the quest: Quest | Chain over the page; the chain line and the tab open it; Chain · none", function()
	local ns = open(6184, { mapChain = "tab" })
	local F, L = ns.F, ns.Layout
	ns.OpenSwap() -- the quest's page, where the tabs are
	T.eq(ns.DrawerIsOpen(), false, "the page shows the quest first, whatever the wish")
	local strip = F.mmTabs
	T.ok(strip:IsShown())
	local tb = L.mmBox.tabs
	T.near(rel(ns, strip).y, L.page.y, TOL, "at the page's top")
	T.near(L.ps.y, L.page.y + L.mm.chain.tabs.h, TOL, "the page's text under it")
	T.ok(strip.chain.label:GetText():find("Chain \194\183 step", 1, true))
	T.ok(strip.quest.rule:IsShown() and not strip.chain.rule:IsShown())
	-- the page's chain line opens the Chain tab
	ns.ShowChain()
	T.ok(ns.DrawerIsOpen())
	T.ok(strip.chain.rule:IsShown())
	local b, foot = body(ns)
	T.near(b.x, tb.x, TOL)
	T.near(b.y, tb.y + tb.h, TOL, "under the tabs")
	T.near(b.w, L.mm.panel, TOL, "the panel's width")
	T.near(foot, L.page.y + L.page.h, TOL, "to the page's foot")
	strip.quest:Click()
	T.eq(ns.DrawerIsOpen(), false)
	strip.chain:Click()
	T.ok(ns.DrawerIsOpen())
	-- a single quest: Chain · none, greyed, does nothing
	ns.SelectQuest(single(ns))
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(strip.chain.label:GetText(), "Chain \194\183 none")
	T.ok(strip.chain.none)
	strip.chain:Click()
	T.eq(ns.DrawerIsOpen(), false)
end)

T.test("the cog: Quest chain > Show it (its setter); the tabs and back", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	ns.OpenSwap() -- the quest's page, where the tabs are
	ns.SetMapChain("tab")
	T.eq(CleanQuestLogDB.mapChain, "tab")
	T.ok(F.mmTabs:IsShown())
	ns.SetMapChain("near")
	T.eq(F.mmTabs:IsShown(), false)
	T.near(L.ps.y, L.page.y, TOL, "the page's text back at its top")
	T.ok(ns.DrawerIsOpen())
	T.eq(F.drawer:GetParent(), F.mmOver, "still over the map")
end)

T.test("the one gate: Questie absent, its database alone, loading; ready later opens the chain unasked", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.eq(ns.PaneCan(), false, "no Questie")
	T.eq(ns.DrawerIsOpen(), false)
	T.MockLog()
	T.FakeQuestie()
	Questie = nil -- QuestieDB alone (LibQuestieDB): data, but not Questie itself
	ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.ok(ns.HasChain(), "the chain comes from the database alone")
	T.eq(ns.PaneCan(), false, "but the drawer needs Questie itself")
	T.MockLog()
	T.FakeQuestie({ ready = false })
	ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.eq(ns.DrawerIsOpen(), false, "Questie loading")
	Questie.API.isReady = true
	WOW.Advance(0.1)
	T.ok(ns.DrawerIsOpen(), "the ticker saw Questie ready")
	ns.SelectQuest(single(ns))
	T.ok(ns.PaneCan(), "a quest with no chain passes the gate too")
end)

-- Auto-open chains (the user, 17 Dec 2026, docs/decisions/chain.md): on, every quest opened or stepped to shows its
-- chain (a single quest none); the chain line, the turn-in line and Back shut it for that quest only; off, as before.
T.test("Auto-open chains: every quest opened shows its chain; shut by hand for that quest only; off as before", function()
	local ns = open(6184, nil, false)
	local other = single(ns)
	T.eq(ns.DrawerIsOpen(), false, "the wish off")
	ns.SetAutoChain(true)
	T.ok(ns.DrawerIsOpen(), "turned on: the quest shown opens its chain")
	T.eq(CleanQuestLogCharDB.drawerWant, true, "the wish saved")
	ns.HideChain() -- the page's chain line
	T.eq(ns.DrawerIsOpen(), false, "shut by hand")
	ns.SelectQuest(other)
	T.eq(ns.DrawerIsOpen(), false, "a single quest: none")
	ns.SelectQuest(6184) -- Up / Down, a click: the next quest
	T.ok(ns.DrawerIsOpen(), "the next quest opens it again")
	ns.PickTurnin()
	T.eq(ns.DrawerIsOpen(), false, "the turn-in line still shuts it, to show the whole map")
	ns.SelectQuest(other)
	ns.PickQuest(6184)
	T.ok(ns.DrawerIsOpen(), "and the next quest opens it")
	ns.SwapBack()
	T.eq(ns.DrawerIsOpen(), false, "Back still shuts it (17 Dec)")
	ns.PickQuest(6184)
	T.ok(ns.DrawerIsOpen(), "the next page opens it again, the same quest too")
	ns.SetAutoChain(false)
	T.ok(ns.DrawerIsOpen(), "turned off: nothing shuts")
	ns.HideChain()
	ns.SelectQuest(other)
	ns.SelectQuest(6184)
	T.eq(ns.DrawerIsOpen(), false, "off: as before")
	-- the tab place: the Chain tab instead
	ns = open(6184, { mapChain = "tab", autoChain = true }, false)
	ns.PickQuest(6184)
	T.eq(ns.S.mmTab, "chain", "the tab place: its Chain tab")
	T.ok(ns.DrawerIsOpen())
	-- stepped to from the list (Up / Down), then the switch turned off there: the next page opens on Quest
	ns.SwapBack()
	T.eq(ns.SwapView(), "list")
	ns.SelectQuest(other)
	ns.SelectQuest(6184)
	T.eq(ns.S.mmTab, "chain", "set for the next page")
	ns.SetAutoChain(false)
	ns.PickQuest(6184)
	T.eq(ns.S.mmTab, "quest", "off from the list: the page opens on Quest")
	T.eq(ns.DrawerIsOpen(), false)
	-- saved: on after a reload
	ns = open(6184, { autoChain = true }, false)
	T.eq(ns.AutoChain(), true, "kept after a reload")
end)

T.test("saved: unknown chain places dropped at login; the default unset", function()
	local ns = open(6184, { mapChain = "ribbon" })
	T.eq(CleanQuestLogDB.mapChain, nil)
	T.eq(ns.MapChain(), "near")
	ns = open(6184, { mapChain = "far" })
	T.eq(ns.MapChain(), "far")
end)

-- Open reads pressed (round 41, the user's "Pressed", 17 Dec 2026): the pocket behind, the arrow pointing left, the icon
-- lit; under the pointer it brightens (never underlined); the press eases to the click's end, the release changes nothing.
-- Shut, it stands on a raised plate (round 42, "Raised, then pressed", 21 Dec 2026), brighter under the pointer; the
-- pocket eases in over it.
T.test("the page's chain line is a toggle: shows the chain, then hides it; raised shut, pressed and lit open", function()
	local ns = open(6184, nil, false)
	ns.OpenSwap() -- the quest's page, where the line is: seen, so its press eases
	WOW.Advance(1)
	local link = ns.F.pageBlocks.link
	local PK, C = ns.Layout.link.pocket, ns.C
	local pk = link.pocket
	T.ok(link:IsVisible(), "the line on show")
	local function col() return (link.text:GetTextColor()) end
	local x0, y0 = WOW.AbsRect(link.text)
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(link.lit:IsShown(), false, "shut: plain")
	T.eq(link.under, nil, "no underline at all")
	T.eq(pk:IsShown(), false, "no pocket")
	local pl = link.plate
	T.ok(pl:IsShown(), "the raised plate")
	T.near(pl:GetAlpha(), PK.rest, 1e-6, "at rest")
	T.ok(link:GetFrameLevel() > pl:GetFrameLevel(), "the line over its plate")
	T.ok(link.text:GetText():find("\226\128\186$"), "the arrow points on")
	T.ok(link:GetFrameLevel() > pk:GetFrameLevel(), "the line over its pocket")
	link:GetScript("OnEnter")(link)
	T.near(col(), C.linkHot[1], 1e-6, "brighter under the pointer")
	T.near(pl:GetAlpha(), PK.hot, 1e-6, "the plate too")
	T.ok(link.lit:IsShown(), "and the icon lit, as the turn-in line")
	T.eq(WOW.tooltip.lines[2].text, "Show the chain over the map")
	link:GetScript("OnMouseDown")(link, "LeftButton")
	T.ok(pk:IsShown(), "pressed: the pocket coming")
	T.near(pk:GetAlpha(), 0, 1e-6, "from nothing")
	T.ok(link.text:GetText():find("\226\128\185$"), "the arrow as the click leaves it")
	WOW.Advance(PK.ease + 0.05)
	T.near(pk:GetAlpha(), PK.a, 1e-6, "held: the click's end, no shallower step")
	T.eq(pl:IsShown(), false, "the plate pressed away")
	link:GetScript("OnHide")(link) -- the page hidden mid-hold, shown again by its parent: no pocket left over
	link:GetScript("OnShow")(link)
	T.eq(pk:IsShown(), false, "a press cut short leaves no pocket")
	-- a quick click: one ease from nothing to the open pocket, rising every frame, never back
	link:GetScript("OnMouseDown")(link, "LeftButton")
	local was, seen = 0, {}
	for i = 1, 30 do
		if i == 3 then
			link:GetScript("OnMouseUp")(link, "LeftButton")
			link:Click()
		end
		WOW.Advance(1 / 60)
		local a = pk:IsShown() and pk:GetAlpha() or 0
		T.ok(a >= was - 1e-9, "frame " .. i .. ": the pocket never goes back (" .. a .. " after " .. was .. ")")
		T.ok(a - was <= PK.a * 0.2, "frame " .. i .. ": no jump")
		seen[#seen + 1] = a
		was = a
	end
	T.near(was, PK.a, 1e-6, "the open pocket")
	T.ok(#seen > 5 and seen[5] < PK.a, "eased over frames, not at once")
	T.ok(ns.DrawerIsOpen(), "shown")
	T.ok(link.lit:IsShown(), "the icon lit")
	T.eq(link.lit._calls.SetBlendMode[1], "ADD")
	T.eq(WOW.tooltip.lines[2].text, "Hide the chain over the map", "the tooltip follows")
	T.ok(pk:IsShown(), "open: the pocket")
	T.near(pk:GetAlpha(), PK.a, 1e-6)
	T.ok(link.text:GetText():find("\226\128\185$"), "the arrow points left, at the chain")
	local x1, y1 = WOW.AbsRect(link.text)
	T.near(x1, x0, 0.01, "the line stays put")
	T.near(y1, y0, 0.01)
	-- the plate and the pocket round the line: its room, x at the sides and y over and under, the art's spill past it
	local spill = (PK.h - (15.5 + 2 * PK.y)) / 2
	local ll, lt, lr, lb = WOW.AbsRect(link)
	for _, f in ipairs({ pl, pk }) do
		local fl, ft, fr, fb = WOW.AbsRect(f)
		T.near(ll - fl, PK.x + spill, 0.01, "round the line")
		T.near(fr - lr, PK.x + spill, 0.01)
		T.near(ft - lt, PK.y + spill, 0.01)
		T.near(ft - fb, PK.h, 0.01, "the art's own height")
	end
	T.near(lt - lb, 15.5, 0.01, "the line a line high")
	link:GetScript("OnMouseDown")(link, "LeftButton")
	WOW.Advance(PK.ease / 2)
	local mid = pk:GetAlpha()
	T.ok(mid < PK.a and mid > 0, "the press eases the pocket out (to the shut look)")
	T.near(pl:GetAlpha(), (1 - mid / PK.a) * PK.hot, 1e-6, "the plate coming back as the pocket goes")
	link:GetScript("OnMouseUp")(link, "LeftButton") -- let go off the line: no click, so back again from where it stood
	WOW.Advance(1 / 60)
	T.ok(pk:GetAlpha() >= mid - 1e-9, "turned back without a jump")
	WOW.Advance(PK.ease)
	T.near(pk:GetAlpha(), PK.a, 1e-6)
	link:GetScript("OnMouseDown")(link, "RightButton")
	T.near(pk:GetAlpha(), PK.a, 1e-6, "not by the right button (Back)")
	link:GetScript("OnLeave")(link)
	T.near(col(), C.link[1], 1e-6, "its own red again")
	T.ok(link.lit:IsShown(), "lit while open")
	link:GetScript("OnHide")(link) -- the line hidden (no chain on the next page): its pocket, a sibling, with it
	T.eq(pk:IsShown(), false, "hidden with the line")
	link:GetScript("OnShow")(link)
	T.ok(pk:IsShown(), "and back with it")
	link:Click()
	WOW.Advance(PK.ease + 0.05)
	T.eq(pk:IsShown(), false, "shut: the pocket gone")
	T.ok(pl:IsShown(), "raised again")
	T.eq(ns.DrawerIsOpen(), false, "a second click hides it")
	T.eq(link.lit:IsShown(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, false, "the wish saved")
	-- opened and shut elsewhere (the row menu): the page's line follows
	ns.ShowChain()
	T.ok(ns.DrawerIsOpen())
	T.ok(link.lit:IsShown(), "lit with it")
	ns.HideChain()
	T.eq(link.lit:IsShown(), false)
	-- the tab place: back to the Quest tab
	ns.SetMapChain("tab")
	ns.ShowChain()
	T.eq(ns.S.mmTab, "chain")
	ns.HideChain()
	T.eq(ns.S.mmTab, "quest")
	T.eq(ns.DrawerIsOpen(), false)
end)

T.test("the page's turn-in line shuts the chain's drawer (the whole map shows; the user, 14 Dec); the tab place untouched", function()
	local ns = open(6184)
	local link = ns.F.pageBlocks.link
	T.ok(ns.DrawerIsOpen(), "open by the wish")
	T.ok(link.lit:IsShown())
	ns.PickTurnin()
	T.eq(ns.DrawerIsOpen(), false, "shut")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "saved")
	T.eq(link.lit:IsShown(), false, "the chain line shows it shut")
	ns.SetMapChain("tab")
	ns.ShowChain()
	ns.PickTurnin()
	T.eq(ns.S.mmTab, "chain", "the tab place: nothing to uncover")
end)

T.test("a new Scale: the layer over the map scaled before the chain's text is fitted (it stayed cut at the old one)", function()
	local ns = open()
	local F, K = ns.F, ns.DrawerKit
	T.ok(ns.DrawerIsOpen(), "the chain shows")
	local fit, fits, stale = K.Fit, 0, 0
	K.Fit = function(...)
		fits = fits + 1
		if math.abs(F.mmOver:GetScale() - ns.frame:GetScale()) > 1e-6 then
			stale = stale + 1
		end
		return fit(...)
	end
	for _, pct in ipairs({ 120, 100 }) do
		fits, stale = 0, 0
		ns.SetScale(pct)
		T.ok(fits > 0, pct .. "%: the chain's text fitted again")
		T.eq(stale, 0, pct .. "%: every fit at the window's scale")
	end
	K.Fit = fit
end)
