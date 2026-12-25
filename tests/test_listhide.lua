-- listhide (round 40, the user's picks 21 Dec 2026; docs/decisions/frame.md "Hiding the quest list"): the arrow in the
-- map's foot corner by the panel hides the quest list. The window shrinks to the map's own width at once, the arrow
-- turns (left to hide a list on the right, right to bring it back; mirrored), the state is kept across a close, a
-- reopen and a login, a quest opened while hidden brings the list back with its page, and the XP bar follows the
-- width with its dividers at the full bar's twentieth (fewer when narrow), its numbers and the join its own.
local TOL = 0.01

local function open(db, sel)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184 } })
	ns.Show()
	return ns
end

-- The panel's frames and C1's seam: seen or not, as one string.
local function panel(ns)
	local F = ns.F
	local out = {}
	for _, k in ipairs({ "list", "page", "pageStrip", "listHead", "headJoin" }) do
		out[#out + 1] = k .. "=" .. tostring(F[k]:IsVisible())
	end
	out[#out + 1] = "c1=" .. tostring(F.seamParts[1]:IsVisible())
	return table.concat(out, " ")
end
local LIST = "list=true page=false pageStrip=false listHead=true headJoin=true c1=true"
local GONE = "list=false page=false pageStrip=false listHead=false headJoin=false c1=false"

local function arrow(ns)
	return (ns.F.listToggle._normal:GetTexture() or ""):match("SpellbookIcon%-(%a+)Page%-Up")
end

-- The XP dividers shown (their dark pixels), their x from the bar's start in units.
local function dividers(ns)
	local Y, P = ns.F.xpf, ns.Layout.foot
	local out = {}
	for _, pair in ipairs(Y.lines) do
		local post = pair[1]
		if post:IsShown() then
			local b = T.box(ns, post)
			out[#out + 1] = (b.x + b.w / 2) / ns.U(1) - P.x
		end
	end
	return out
end

local function checkPasses(ns)
	local out, fails = ns.CheckLines()
	T.eq(fails, 0, table.concat(out, "\n"))
end

----------------------------------------
T.test("the arrow hides the list: the window the map's width, the panel and C1's seam gone; again: all back", function()
	local ns = open()
	local L, F = ns.Layout, ns.F
	local full = { win = L.win.w, bw = L.foot.w, map = T.box(ns, F.mmMap), x = ns.frame:GetLeft() }
	T.near(full.win, 1042.6, TOL)
	T.eq(panel(ns), LIST)
	T.eq(arrow(ns), "Prev", "the list on the right, shown: the arrow points left, the way it goes")
	T.ok(F.listToggle:IsVisible(), "the arrow shows")
	F.listToggle:Click()
	T.eq(ns.ListHidden(), true)
	T.eq(ns.db.listHidden, true, "saved")
	T.near(L.win.w, 6.1 + 697 + 6.1, TOL, "the window: the map and the frame either side")
	T.near(ns.frame:GetWidth(), ns.U(L.win.w), TOL, "the frame resized at once")
	T.near(L.sec.xr, L.mmBox.map.x + L.mmBox.map.w, TOL, "the map's edge on the window's")
	T.eq(panel(ns), GONE)
	T.eq(arrow(ns), "Next", "hidden: it points right, the way the list comes back")
	T.near(ns.frame:GetLeft(), full.x, TOL, "the left edge stays: the map where it was")
	T.same(T.box(ns, F.mmMap), full.map, "the map's box unchanged")
	T.near(L.foot.w, full.bw - (L.mm.panel + L.sec.seam), TOL, "the XP bar short by the panel and its seam")
	checkPasses(ns)
	F.listToggle:Click()
	T.eq(ns.ListHidden(), false)
	T.eq(ns.db.listHidden, nil, "shown: the default, unsaved")
	T.near(L.win.w, full.win, TOL)
	T.near(L.foot.w, full.bw, TOL)
	T.eq(panel(ns), LIST)
	T.eq(arrow(ns), "Prev")
	checkPasses(ns)
end)

T.test("its place: the map's foot corner by the panel, over Blizzard's corner shadow; under the chain's drawer", function()
	local ns = open()
	local L, F = ns.Layout, ns.F
	local m, H = L.mmBox.map, L.mm.hide
	local b = T.box(ns, F.listToggle)
	local u = ns.U(1)
	T.near(b.x / u + b.w / u / 2, m.x + m.w - H.x, TOL, "its centre in from the map's right edge")
	T.near(b.y / u + b.h / u / 2, m.y + m.h - H.y, TOL, "and up from its foot")
	T.near(b.w / u, H.size, TOL)
	local s = T.box(ns, F.listShadow)
	T.near((s.x + s.w) / u, m.x + m.w, TOL, "the shadow's corner on the map's")
	T.near((s.y + s.h) / u, m.y + m.h, TOL)
	T.eq(F.listToggle:GetParent(), F.mmOver, "over the docked map")
	T.ok(F.listToggle:GetFrameLevel() < F.drawer:GetFrameLevel(), "under the drawer")
	T.eq(F.listToggle._pushed:GetTexture(), "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down", "Blizzard's pressed art")
	F.listToggle:Click()
	b = T.box(ns, F.listToggle)
	T.near(b.x / u + b.w / u / 2, m.x + m.w - H.x, TOL, "hidden: the same place")
end)

-- The chain's drawer over the arrow and its shadow (the user, 21 Dec 2026: "It should be underneath the quest chain
-- frame"): every frame of the drawer, its panel and edge above the arrow; the shadow on the layer's own frame, under
-- them; the arrow still over the layer (so over the map) and the drawer taking the mouse where it covers it.
local function lowest(frame)
	local n = frame:GetFrameLevel()
	for _, child in ipairs({ frame:GetChildren() }) do
		n = math.min(n, lowest(child))
	end
	return n
end

local function drawerOver(ns, how)
	local F = ns.F
	T.ok(ns.DrawerIsOpen() and F.drawer:IsVisible(), how .. ": the drawer open")
	local b = F.listToggle:GetFrameLevel()
	for _, k in ipairs({ "drawer", "tray", "mmEdge" }) do
		T.ok(lowest(F[k]) > b, how .. ": the drawer's " .. k .. " over the arrow")
	end
	T.eq(F.listShadow:GetParent(), F.mmOver, how .. ": the shadow on the layer's own frame")
	T.ok(b > F.mmOver:GetFrameLevel(), how .. ": the arrow over the layer, so over the map")
	T.ok(F.drawer:IsMouseEnabled(), how .. ": the drawer takes the clicks over it")
end

T.test("the chain's drawer lies over the arrow and its shadow, however it opens; the arrow back when it shuts", function()
	local ns = open(nil, 6184)
	local F = ns.F
	ns.HideChain()
	T.eq(ns.DrawerIsOpen(), false)
	T.ok(F.listToggle:IsVisible(), "shut: the arrow shows")
	ns.ShowChain()
	drawerOver(ns, "the page's chain line, the row menu")
	ns.ApplyLevels()
	ns.Stack(true)
	drawerOver(ns, "new levels and a raise")
	F.listToggle:Click()
	drawerOver(ns, "hidden while open")
	F.listToggle:Click()
	drawerOver(ns, "shown again while open")
	ns.HideChain()
	ns.KeepSettings({ autoChain = true })
	ns.PickQuest(6184)
	drawerOver(ns, "Auto-open chains")
	ns = open({ mapSide = "left" }, 6184)
	ns.ShowChain()
	drawerOver(ns, "the list on the left")
	ns.HideChain()
	T.ok(ns.F.listToggle:IsVisible(), "shut again: the arrow shows")
end)
-- the hide arrow draws over the chain's drawer
T.catches("SetFrameLevel(base + 1", "SetFrameLevel(base + 99")

T.test("its tooltip says what a click does, and changes under the pointer", function()
	local ns = open()
	local b = ns.F.listToggle
	WOW.RunScript(b, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Hide quest list")
	WOW.mouseOver[b] = true
	b:Click()
	T.eq(WOW.tooltip.lines[1].text, "Show quest list")
end)

T.test("kept: closed and reopened, and across a login", function()
	local ns = open()
	ns.F.listToggle:Click()
	ns.Hide()
	ns.Show()
	T.eq(panel(ns), GONE, "reopened hidden")
	T.near(ns.Layout.win.w, 709.2, TOL)
	local saved = ns.db
	ns = open(saved)
	T.eq(ns.ListHidden(), true)
	T.near(ns.Layout.win.w, 709.2, TOL, "a login lays it out hidden")
	T.eq(panel(ns), GONE)
	T.eq(arrow(ns), "Next")
	T.eq(open({ listHidden = "yes" }).ListHidden(), false, "an odd value: shown")
end)

T.test("Reset to defaults keeps it (the list's state, not a setting)", function()
	local ns = open({ listHidden = true })
	ns.ResetSettings()
	T.eq(ns.ListHidden(), true)
	T.eq(panel(ns), GONE)
end)

T.test("a quest opened while hidden (a tracker's click, a list pick): the list back with its page, saved", function()
	local ns = open({ listHidden = true })
	T.ok(ns.OpenQuest(6184), "opened")
	T.eq(ns.ListHidden(), false, "shown again")
	T.eq(ns.db.listHidden, nil)
	T.eq(ns.SwapView(), "page")
	T.ok(ns.F.page:IsVisible(), "its page shows")
	T.near(ns.Layout.win.w, 1042.6, TOL)
	checkPasses(ns)
	-- hidden on a page, then a quest opened: the page again (Swap's view kept while hidden)
	ns.F.listToggle:Click()
	T.eq(ns.SwapView(), "page", "the view kept")
	T.eq(panel(ns), GONE)
	ns.Hide()
	T.ok(ns.OpenQuest(6184))
	T.eq(ns.ListHidden(), false)
	T.ok(ns.F.page:IsVisible(), "shut on the page and opened again: the page shows")
	T.eq(ns.F.list:IsVisible(), false)
end)
-- a quest opened while the list is hidden leaves it hidden
T.catches("ns.ShowListForQuest() or ", "")

T.test("mirrored (the list on the left): the arrow points right to hide; the window's right edge stays", function()
	local ns = open({ mapSide = "left" })
	local F = ns.F
	local right = ns.frame:GetRight()
	local mapL = F.mmMap:GetLeft()
	T.eq(arrow(ns), "Next")
	local L, m = ns.Layout, ns.Layout.mmBox.map
	local b, u = T.box(ns, F.listToggle), ns.U(1)
	T.near(b.x / u + b.w / u / 2, m.x + L.mm.hide.x, TOL, "the map's left corner")
	F.listToggle:Click()
	T.near(ns.frame:GetRight(), right, TOL, "the right edge stays")
	T.near(F.mmMap:GetLeft(), mapL, TOL, "the map where it was on screen")
	T.near(L.mmBox.map.x, L.sec.xl, TOL, "flush with the frame on the left")
	T.eq(arrow(ns), "Prev")
	T.eq(panel(ns), GONE)
	checkPasses(ns)
	F.listToggle:Click()
	T.near(ns.frame:GetRight(), right, TOL, "and back")
end)
-- the arrow isn't mirrored with the list on the left
T.catches('(hidden == (side ~= "left"))', "hidden")

T.test("the XP bar: dividers a twentieth of the full bar apart, fewer when narrow; its parts on the narrow bar",
	function()
		local ns = open()
		local L = ns.Layout
		local full = L.foot.w
		local step = full / 20
		local p = dividers(ns)
		T.eq(#p, 19, "shown: nineteen, a twentieth apart")
		for i, x in ipairs(p) do
			T.near(x, full * i / 20, 0.05, "divider " .. i)
		end
		ns.F.listToggle:Click()
		local bw = L.foot.w
		p = dividers(ns)
		T.eq(#p, math.floor(bw / step), "hidden: the same spacing, " .. math.floor(bw / step) .. " of them")
		T.eq(#p, 13)
		for i, x in ipairs(p) do
			T.near(x, step * i, 0.05, "divider " .. i .. " at the full bar's spacing")
		end
		local Y = ns.F.xpf
		local hit = T.box(ns, Y.hit)
		T.near(hit.w / ns.U(1), bw, TOL, "the hover's box the narrow bar")
		T.ok(Y.readyHit:IsShown(), "the ready part on the narrow bar")
		local r = T.box(ns, Y.readyHit)
		T.ok((r.x + r.w) / ns.U(1) <= ns.Layout.foot.x + bw + TOL, "within it")
		T.HoverXP(ns, Y.hit, Y.readyHit, function()
			for _, l in ipairs(WOW.tooltip.lines) do
				if (l.text or ""):find("of level", 1, true) then
					return "bar"
				end
			end
			return "ready"
		end)
	end)
-- the narrow XP bar keeps twenty dividers
T.catches("local step = X.step", "local step = bw / X.segs")
