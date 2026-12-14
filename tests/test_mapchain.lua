-- mapchain (MM2, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): Map mode's quest chain. The drawer by the list and
-- from the far edge (236 wide over the map's edge, as tall as its content, the panel's foot on its foot, over
-- Blizzard's map, the window never widened), both sides; the map's chain button and its "No chain" state; the Quest |
-- Chain tabs; the page's chain line opening it in every place; the setting's radios; Lumi's mode put back.
local TOL = 0.01

local function open(sel, db, want)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db or { mode = "map" }, cdb = { selected = sel or 6184, drawerWant = want ~= false } })
	ns.Show()
	return ns
end

local function rel(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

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
	T.eq(ns.IsWide(), false, "the window keeps its width")
	T.near(ns.frame:GetWidth(), L.win.w, TOL)
	T.ok(F.drawer:IsShown() and F.tray:IsShown())
	T.eq(F.wingHead:IsShown(), false, "no pane header")
	local b, foot = body(ns)
	T.near(b.x, m.x + m.w - 236, TOL, "at the map's right edge (the list's side)")
	T.near(b.y, m.y, TOL, "from the map's top")
	T.near(b.w, 236, TOL)
	T.ok(b.h <= m.h + TOL, "never past the map")
	local need = F.mapH + L.wing.sub.h + F.drawerTotal + F.trayLift
	T.near(b.h, math.min(m.h, need), TOL, "as tall as its content")
	T.eq(F.drawerThumb and F.drawerThumb:IsShown() or false, false, "no scroll thumb when the rows fit")
	T.near(foot, b.y + b.h, TOL, "the panel's foot on the drawer's")
	T.near(rel(ns, F.tray).w, 236, TOL)
	T.eq(F.drawer:GetParent(), F.mmOver, "in the overlay on UIParent: a window's child never draws over its strata")
	T.eq(F.mmOver:GetParent(), UIParent)
	T.ok(F.mmOver:IsShown())
	T.eq(F.mmChainBtn:GetParent(), F.mmOver)
	ns.Hide()
	T.eq(F.mmOver:IsShown(), false, "shut with the window")
	ns.Show()
	T.ok(F.mmOver:IsShown() and F.drawer:IsVisible())
	T.eq(F.drawer:GetFrameStrata(), "DIALOG", "over the docked map (HIGH)")
	T.eq(F.tray:GetFrameStrata(), "DIALOG")
	T.ok(F.chainSub:IsShown() and F.chainSub.step:GetText():find("Step", 1, true))
	T.ok(F.mapSlot:GetHeight() > 0, "the map slot shut but never 0 high (no rect in game, nor under it)")
	local function deepest(fr)
		local n = fr:GetFrameLevel()
		for _, c in ipairs({ fr:GetChildren() }) do
			n = math.max(n, deepest(c))
		end
		return n
	end
	T.ok(F.tray:GetFrameLevel() > deepest(F.drawer), "the panel over the whole pane")
	T.ok(F.mmChainBtn:GetFrameLevel() > deepest(F.tray), "the button over both")
	-- the map's chain button: left of the drawer, lit; a click shuts it and saves the wish
	local btn = F.mmChainBtn
	T.ok(btn:IsShown() and not btn.none and btn.on)
	local r = rel(ns, btn)
	T.near(r.x + r.w, m.x + m.w - 236 - L.mm.chain.btn["in"], TOL, "beside the open drawer")
	btn:Click()
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(CleanQuestLogCharDB.drawerWant, false, "the wish saved, as Lumi's")
	r = rel(ns, btn)
	T.near(r.x + r.w, m.x + m.w - L.mm.chain.btn["in"], TOL, "back in the corner")
	btn:Click()
	T.ok(ns.DrawerIsOpen())
end)

T.test("the far edge and the mirrored side: the drawer and the button at the right edges", function()
	local ns = open()
	local L = ns.Layout
	ns.SetMapChain("far")
	local m = L.mmBox.map
	T.near(body(ns).x, m.x, TOL, "far: the map's left edge")
	local r = rel(ns, ns.F.mmChainBtn)
	T.near(r.x + r.w, m.x + m.w - L.mm.chain.btn["in"], TOL, "the button stays by the list")
	ns.SetMapSide("left")
	m = L.mmBox.map
	T.near(body(ns).x, m.x + m.w - 236, TOL, "mirrored, far: the map's right edge")
	ns.SetMapChain("near")
	T.near(body(ns).x, m.x, TOL, "mirrored, by the list: the map's left edge")
	r = rel(ns, ns.F.mmChainBtn)
	T.near(r.x, m.x + 236 + L.mm.chain.btn["in"], TOL, "the button past it")
	T.eq(CleanQuestLogDB.mapChain, "near")
end)

T.test("no chain: the button says so and the drawer stays shut; the wish is kept for the next chain", function()
	local ns = open()
	local F = ns.F
	local id = single(ns)
	T.ok(id, "a single quest in the log")
	ns.SelectQuest(id)
	T.eq(ns.DrawerIsOpen(), false)
	T.ok(F.mmChainBtn:IsShown() and F.mmChainBtn.none, "No chain")
	T.ok(F.mmChainBtn.label:IsShown() and F.mmChainBtn.label:GetText() == "No chain")
	T.near(F.mmChainBtn:GetWidth(), ns.U(ns.Layout.mm.chain.btn.noW), TOL)
	F.mmChainBtn:Click()
	T.eq(ns.S.want, true, "a click does nothing")
	ns.SelectQuest(6184)
	T.ok(ns.DrawerIsOpen(), "the next chain opens it")
end)

T.test("tab in the quest: Quest | Chain over the page; the chain line and the tab open it; Chain · none", function()
	local ns = open(6184, { mode = "map", mapChain = "tab" })
	local F, L = ns.F, ns.Layout
	T.eq(ns.DrawerIsOpen(), false, "the page shows the quest first, whatever the wish")
	T.eq(F.mmChainBtn:IsShown(), false, "no map button")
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

T.test("the cog: Map mode options > Quest chain radios; Lumi's mode put back after the chain was over the map", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	ns.SetMapChain("tab")
	T.eq(CleanQuestLogDB.mapChain, "tab")
	T.ok(F.mmTabs:IsShown())
	ns.SetMapChain("near")
	T.eq(F.mmTabs:IsShown(), false)
	T.near(L.ps.y, L.page.y, TOL, "the page's text back at its top")
	T.ok(ns.DrawerIsOpen())
	ns.SetMode("lumi")
	T.eq(ns.IsWide(), true, "Lumi's pane opens with the wish, the window wide")
	T.ok(F.wingHead:IsShown(), "its header back")
	T.eq(F.drawer:GetFrameStrata(), ns.frame:GetFrameStrata(), "back in the window's strata")
	T.eq(F.drawer:GetParent(), ns.frame, "back in the window")
	T.eq(F.tray:GetParent(), ns.frame)
	T.ok(F.tray:GetFrameLevel() > F.drawer:GetFrameLevel(), "the panel over the pane")
	T.eq(F.mmOver:IsShown(), false)
	T.eq(L.trayFoot, nil)
	T.near(L.wing.y, 30.7, TOL, "the pane's own top")
	T.eq(F.mmChainBtn:IsShown() or F.mmTabs:IsShown(), false)
	T.near(rel(ns, F.drawer).x, L.wing.x, TOL)
end)

T.test("saved: unknown chain places dropped at login; the default unset", function()
	local ns = open(6184, { mode = "map", mapChain = "ribbon" })
	T.eq(CleanQuestLogDB.mapChain, nil)
	T.eq(ns.MapChain(), "near")
	ns = open(6184, { mode = "map", mapChain = "far" })
	T.eq(ns.MapChain(), "far")
end)
