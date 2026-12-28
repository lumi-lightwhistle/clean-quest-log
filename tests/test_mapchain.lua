-- mapchain (MM2, CQL-session-prompts/29-map-mode/BUILD-PLAN.md): Map mode's quest chain. The drawer by the list and
-- from the far edge (236 wide over the map's edge, as tall as its content, over
-- Blizzard's map, the window never widened), both sides; no map button (gone 17 Dec 2026); a saved "In a tab" (gone
-- 24 Dec 2026); the page's chain line opening it; Auto-open chains; the one gate (Questie).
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

-- The drawer's body: x, y, w, h against the window.
local function body(ns)
	return rel(ns, ns.F.drawerBody)
end

T.test("the drawer by the list: over the map's near edge, 236 wide, as tall as its content, over Blizzard's map", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	local m = L.mmBox.map
	T.ok(ns.DrawerIsOpen(), "the wish opens it")
	T.near(ns.frame:GetWidth(), L.win.w, TOL)
	T.ok(F.drawer:IsShown())
	local b = body(ns)
	T.near(b.x, m.x + m.w - 236, TOL, "at the map's right edge (the list's side)")
	T.near(b.y, m.y, TOL, "from the map's top")
	T.near(b.w, 236, TOL)
	T.ok(b.h <= m.h + TOL, "never past the map")
	local need = L.chainTabs.h + ns.DrawerKit.StepsView.total + F.trayLift
	T.near(b.h, math.min(m.h, need), TOL, "as tall as its content")
	T.eq(F.drawerThumb and F.drawerThumb:IsShown() or false, false, "no scroll thumb when the rows fit")
	T.eq(F.drawer:GetParent(), F.mmOver, "in the overlay on UIParent: a window's child never draws over its strata")
	T.eq(F.mmOver:GetParent(), UIParent)
	T.ok(F.mmOver:IsShown())
	ns.Hide()
	T.eq(F.mmOver:IsShown(), false, "shut with the window")
	ns.Show()
	T.ok(F.mmOver:IsShown() and F.drawer:IsVisible())
	T.eq(F.drawer:GetFrameStrata(), ns.frame:GetFrameStrata(), "the window's strata (its one stack, ns.Stack)")
	T.ok(F.chainTabs.tabs[1]:IsVisible(), "with its strip")
	local function deepest(fr)
		local n = fr:GetFrameLevel()
		for _, c in ipairs({ fr:GetChildren() }) do
			n = math.max(n, deepest(c))
		end
		return n
	end
	-- the chain panel round (14 Dec 2026): a metal line on the drawer's open sides, over all of it; a shadow
	T.ok(F.mmEdge:IsShown() and F.mmEdge:GetFrameLevel() > deepest(F.drawer), "the drawer's edge, over the pane")
	-- round 2: flush under the header (no top line; nor a shade since round 44: its title is one band with the page's
	-- chain header); a foot line short of the footer, else the tuck
	T.eq(F.mmEdge.top, nil, "no line under the header")
	T.eq(F.mmEdge.tuckTop, nil, "no shade over the title")
	T.ok(F.mmEdge.side[1]:IsShown() and F.mmEdge.side[2]:IsShown())
	T.eq(F.mmEdge.foot:IsShown(), not F.mmEdge.tuckFoot:IsShown())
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
	ns.KeepSettings({ mapChain = "far" })
	local m = L.mmBox.map
	T.near(body(ns).x, m.x, TOL, "far: the map's left edge")
	ns.KeepSettings({ mapSide = "left" })
	m = L.mmBox.map
	T.near(body(ns).x, m.x + m.w - 236, TOL, "mirrored, far: the map's right edge")
	ns.KeepSettings({ mapChain = "near" })
	T.near(body(ns).x, m.x, TOL, "mirrored, by the list: the map's left edge")
	T.eq(CleanQuestLogDB.mapChain, "near")
end)
-- the far drawer opens at the near edge
T.catches("W.right and x + w - L.mm.chain.w or x", "right and x + w - L.mm.chain.w or x")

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

-- The user, 28 Dec 2026: "We either handle Questie or we don't" (docs/decisions/app.md, "No Questie, no chains").
T.test("the one gate: no Questie, or its database alone: nothing of a chain anywhere, and no link that goes nowhere", function()
	for _, name in ipairs({ "neither", "its database alone" }) do
		T.MockLog()
		if name ~= "neither" then
			T.FakeQuestie()
			Questie = nil
		end
		local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
		ns.Show()
		local seen = 0
		for _, row in ipairs(ns.F.rows) do
			if row:IsShown() and row.data.kind == "quest" then
				seen = seen + 1
				T.eq(row.chain:IsShown(), false, name .. ": no chain mark on " .. row.data.q.title)
			end
		end
		T.ok(seen > 5, "quests in the list")
		ns.PickQuest(6184)
		WOW.Advance(1)
		T.eq(ns.HasChain(), false, name)
		T.eq(ns.F.chainBar:IsShown(), false, name .. ": no header")
		T.eq(ns.DrawerIsOpen(), false, name)
		T.eq(ns.F.pageBlocks.metaBtn:IsShown(), false, name .. ": no turn-in link")
		T.eq(CleanQuestLogCharDB.drawerWant, true, name .. ": the wish kept for when Questie is there")
		T.eq(T.Chat(), nil, name)
		T.eq(#ns.errors, 0)
	end
end)
-- its database alone is Questie enough
T.catches("return Q.Loaded() and (not w or", "return (not w or")

T.test("without Questie the first open says so, once; again only after Questie was back", function()
	local SAYS = "Clean Quest Log: Quest chains need Questie, a separate add-on. Install it or turn it on to see them."
	local function open(cdb, questie)
		T.MockLog()
		Questie = nil
		if questie then
			T.FakeQuestie()
		end
		WOW.printed = {}
		local ns = T.Load({ cdb = cdb, tell = true })
		T.eq(T.Chat(), nil, "nothing at login")
		ns.Show()
		return T.Chat()
	end
	local cdb = {}
	T.eq(open(cdb), SAYS)
	T.eq(cdb.noQuestie, true)
	T.eq(open(cdb), nil, "told already")
	T.eq(open(cdb, true), nil, "with Questie: nothing to say")
	T.eq(cdb.noQuestie, nil)
	T.eq(open(cdb), SAYS, "Questie gone again")
end)
-- at each open
T.catches("if gone and not ns.cdb.noQuestie then", "if gone then")
-- never again
T.catches("ns.SaveNoQuestie(gone)", "ns.SaveNoQuestie(true)")

T.test("Questie loading: no chain yet; ready later opens it unasked", function()
	T.MockLog()
	T.FakeQuestie({ ready = false })
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.eq(ns.DrawerIsOpen(), false, "Questie loading")
	T.QuestieReady()
	T.ok(ns.DrawerIsOpen(), "Questie said it is ready")
end)

-- Auto-open chains (the user, 17 Dec 2026, docs/decisions/chain.md): on, every quest opened or stepped to shows its
-- chain (a single quest none); the chain line, the turn-in line and Back shut it for that quest only; off, as before.
T.test("Auto-open chains: every quest opened shows its chain; shut by hand for that quest only; off as before", function()
	local ns = open(6184, { autoChain = false }, false)
	local other = single(ns)
	T.eq(ns.DrawerIsOpen(), false, "the wish off")
	ns.KeepSettings({ autoChain = true })
	T.ok(ns.DrawerIsOpen(), "turned on: the quest shown opens its chain")
	T.eq(CleanQuestLogCharDB.drawerWant, true, "the wish saved")
	ns.HideChain() -- the page's chain line
	T.eq(ns.DrawerIsOpen(), false, "shut by hand")
	ns.SelectQuest(other)
	T.eq(ns.DrawerIsOpen(), false, "a single quest: none")
	ns.PickQuest(6184) -- a click: the next quest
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
	ns.KeepSettings({ autoChain = false })
	T.ok(ns.DrawerIsOpen(), "turned off: nothing shuts")
	ns.HideChain()
	ns.SelectQuest(other)
	ns.SelectQuest(6184)
	T.eq(ns.DrawerIsOpen(), false, "off: as before")
	-- saved: on after a reload
	ns = open(6184, { autoChain = true }, false)
	T.eq(ns.Setting("autoChain"), true, "kept after a reload")
end)

-- The user, 25 Dec 2026 (docs/decisions/chain.md): only a quest the player opens opens its chain.
T.test("Auto-open chains: stepped to with Up / Down it opens; the Ready tab, an abandon and the menu's Abandon open none", function()
	local function has(ns)
		return ns.HasChain() and ns.DrawerIsOpen()
	end
	local ns = open(6184, { autoChain = true }, false)
	for _ = 1, 40 do
		ns.MoveSelection(1)
		if ns.HasChain() then
			break
		end
	end
	T.ok(has(ns), "stepped to")
	-- the Ready tab
	ns = open(6184, { autoChain = true }, false)
	for _, q in ipairs(ns.M.quests) do
		q.ready = q.id == 6184
	end
	ns.SelectQuest(single(ns))
	T.eq(ns.DrawerIsOpen(), false, "fixture")
	ns.SetFilter("ready")
	T.eq(ns.S.sel, 6184, "its first quest selected")
	T.ok(ns.HasChain() and not ns.DrawerIsOpen(), "the Ready tab: no chain")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "nor the wish saved")
	-- an abandon: the next quest, here one with a chain
	ns = open(6184, { autoChain = true }, false)
	local gone = single(ns)
	ns.SelectQuest(gone)
	ns.AfterAbandon({ gone, 6184 }, gone)
	T.eq(ns.S.sel, 6184, "the next quest")
	T.ok(ns.HasChain() and not ns.DrawerIsOpen(), "after an abandon: no chain")
	-- a chain already open stays open over the next quest's
	ns = open(6184, { autoChain = true }, true)
	gone = single(ns)
	ns.SelectQuest(gone)
	ns.AfterAbandon({ gone, 6184 }, gone)
	T.ok(has(ns), "one wished open before stays")
end)
T.catches("\tif opened then\n\t\tns.AutoOpenChain()\n\tend", "\tns.AutoOpenChain()")
T.catches("ns.SelectQuest(id, nil, true)", "ns.SelectQuest(id)")

T.test("saved: unknown chain places dropped at login; the default unset", function()
	local ns = open(6184, { mapChain = "ribbon" })
	T.eq(CleanQuestLogDB.mapChain, nil)
	T.eq(ns.Setting("mapChain"), "near")
	ns = open(6184, { mapChain = "far" })
	T.eq(ns.Setting("mapChain"), "far")
end)

-- "In a tab" went 24 Dec 2026 (the user: "That shouldn't be a thing"): whoever had it gets the default side, for good.
T.test("saved: the chain in a tab becomes the drawer by the list at login, whichever side the list is", function()
	for _, side in ipairs({ "right", "left" }) do
		local ns = open(6184, { mapChain = "tab", mapSide = side })
		T.eq(CleanQuestLogDB.mapChain, nil, "dropped, so the next login has nothing to do")
		T.eq(ns.Setting("mapChain"), "near")
		ns.PickQuest(6184)
		T.ok(ns.DrawerIsOpen(), "its chain opens")
		local m = ns.Layout.mmBox.map
		T.near(body(ns).x, side == "right" and m.x + m.w - 236 or m.x, TOL, side .. ": over the map, by the list")
		ns.KeepSettings({ mapChain = "tab" })
		T.eq(ns.Setting("mapChain"), "near", "nor taken from anywhere else")
		T.eq(#ns.errors, 0)
	end
end)
-- a chain saved in the tab that is gone stays there
T.catches("near = true, far = true", "near = true, far = true, tab = true")

T.test("the page's turn-in line shuts the chain's drawer (the whole map shows; the user, 14 Dec)", function()
	local ns = open(6184)
	T.ok(ns.DrawerIsOpen(), "open by the wish")
	ns.PickTurnin()
	T.eq(ns.DrawerIsOpen(), false, "shut")
	T.eq(CleanQuestLogCharDB.drawerWant, false, "saved")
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
		ns.KeepSettings({ scale = pct })
		T.ok(fits > 0, pct .. "%: the chain's text fitted again")
		T.eq(stale, 0, pct .. "%: every fit at the window's scale")
	end
	K.Fit = fit
end)
