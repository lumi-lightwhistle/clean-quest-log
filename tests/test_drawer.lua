-- drawer (build 2): the chain pane inside the wider window: want / sync, the window widening at once to 1094 and back
-- with its left edge kept, what moves with the right side, the C2 seam and the selection panel's, the shut anchor put
-- back (unless
-- the wide window was dragged), draw order and input, the Map button and its one gate (ns.PaneCan).
local function open(sel, opts)
	T.MockLog()
	T.FakeQuestie(opts)
	local ns = T.Load({ cdb = { selected = sel or 6184, drawerWant = true } })
	ns.Show()
	return ns
end

local function rel(region, f)
	local wl, wt = WOW.AbsRect(f)
	local l, t, r, b = WOW.AbsRect(region)
	return l - wl, wt - t, r - l, t - b
end

local function under(frame, out)
	out = out or {}
	out[#out + 1] = frame
	for _, c in ipairs({ frame:GetChildren() }) do
		under(c, out)
	end
	return out
end

local function box(ns, region, b, what)
	local x, y, w, h = rel(region, ns.frame)
	T.near(x, b.x, 0.01, what .. " x")
	T.near(y, b.y, 0.01, what .. " y")
	T.near(w, b.w, 0.01, what .. " w")
	T.near(h, b.h, 0.01, what .. " h")
end

-- A frame's first anchor, compared by value (the relative frame by identity).
local function samePoint(f, want, what)
	local got = { f:GetPoint(1) }
	for i = 1, 5 do
		if type(want[i]) == "number" then
			T.near(got[i], want[i], 0.01, what .. " " .. i)
		else
			T.ok(got[i] == want[i], what .. " " .. i)
		end
	end
end

local function checkOrder(ns)
	local f, F = ns.frame, ns.F
	local L = f:GetFrameLevel()
	T.eq(F.face:GetFrameLevel(), L + 10, "face at L+10")
	T.eq(f.NineSlice:GetFrameLevel(), L + 11)
	T.eq(F.tray:GetParent(), F.drawerBody, "the panel is the pane body's: over its plate, beside its scroll area")
	for _, top in ipairs({ F.drawer }) do
		T.eq(top:GetFrameLevel(), L + 12, "the pane is an ordinary child (L+12)")
		for _, d in ipairs(under(top)) do
			if d == F.drawerGrip or d == F.tabGrip then
				-- the thumbs' grips (ns.ThumbDrag: the chain's and, since 13 Dec 2026, the chain panel's tabs'), the
				-- exceptions: raised over every other frame in their area
				for _, o in ipairs(under(d == F.tabGrip and F.tabArea or F.drawerArea)) do
					if o ~= d then
						T.ok(d:GetFrameLevel() > o:GetFrameLevel(), "the grip over the chain's rows")
					end
				end
			elseif d ~= top then
				T.eq(d:GetFrameLevel(), d:GetParent():GetFrameLevel() + 1, "each descendant at its parent's level + 1")
			end
			T.ok(d:GetFrameLevel() < F.seams:GetFrameLevel(), "under the seams (L+20)")
		end
	end
	for _, c in ipairs({ f:GetChildren() }) do
		if c ~= F.face and c ~= f.NineSlice then
			T.ok(c:GetFrameLevel() >= L + 12, "other children at L+12 and up")
		end
	end
	T.ok(F.face:IsMouseEnabled())
	T.ok(F.drawer:IsMouseEnabled() and F.tray:IsMouseEnabled(), "the pane and the panel take the mouse")
end

T.test("want and sync", function()
	local Logic = T.Load().Logic
	T.eq(Logic.DrawerOpen(true, true), true)
	T.eq(Logic.DrawerOpen(true, false), false)
	T.eq(Logic.DrawerOpen(false, true), false)
end)

T.test("opening widens the window at once to 1094, its left edge kept; a quest without a chain keeps it open", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = false } })
	ns.Show()
	local L, F = ns.Layout, ns.F
	local l0, t0 = WOW.AbsRect(ns.frame)
	T.eq(ns.IsWide(), false)
	T.near(ns.frame:GetWidth(), 836, 0.01, "shut width")
	T.eq(F.drawer:IsShown() or F.tray:IsShown(), false, "pane and tray hidden while shut")
	ns.SetDrawer(true)
	T.eq(ns.DrawerIsOpen(), true)
	T.eq(ns.IsWide(), true)
	T.near(ns.frame:GetWidth(), 1094, 0.01, "open width (no slide: at once)")
	local l1, t1 = WOW.AbsRect(ns.frame)
	T.near(l1, l0, 0.01, "left edge kept")
	T.near(t1, t0, 0.01, "top kept")
	T.ok(F.drawer:IsShown() and F.tray:IsShown())
	box(ns, F.drawer, L.wing, "pane")
	box(ns, F.tray, L.tray, "tray")
	box(ns, F.close, { x = L.close.x + 258, y = L.close.y, w = L.close.w, h = L.close.h }, "close")
	box(ns, F.cog, { x = L.cog.x + 258, y = L.cog.y, w = L.cog.w, h = L.cog.h }, "cog")
	ns.SelectQuest(2741) -- no chain: since build 3 the pane stays open on its map (and, since P3, the panel)
	T.eq(ns.DrawerIsOpen(), true, "a quest with no chain keeps the pane open")
	T.eq(ns.F.chainSub:IsShown(), false, "no chain: no sub-header")
	local _, py, _, ph = rel(F.tray, ns.frame)
	T.near(py + ph, L.sec.b0, 0.01, "no chain: the panel still ends on the footer's foot")
	T.near(py, L.wing.y + L.head.cap + L.head.line + ns.F.mapH, 0.01, "and runs up to the map")
	ns.SetDrawer(false)
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(ns.S.want, false)
	T.near(ns.frame:GetWidth(), 836, 0.01, "narrow again")
	local l2 = WOW.AbsRect(ns.frame)
	T.near(l2, l0, 0.01, "left edge kept on shutting")
	T.eq(F.drawer:IsShown(), false)
	box(ns, F.close, L.close, "close back")
end)

T.test("the seams: C2 and the panel's shown only open, the footer seam to C2 open, to the inside edge shut", function()
	local ns = open(6184)
	local L, F = ns.Layout, ns.F
	local S, parts = L.sec, F.seamParts
	T.ok(parts[4]:IsShown(), "C2 seam while open")
	local x, _, w = rel(parts[4], ns.frame)
	T.near(x + w / 2, S.c2, 0.01, "C2 centred on 829.9")
	local fx, _, fw = rel(parts[2], ns.frame)
	T.near(fx, S.xl, 0.01)
	T.near(fx + fw, S.c2, 0.01, "footer seam to C2 open: the panel runs down beside the footer")
	T.ok(parts[5]:IsShown(), "the panel's seam on a chain")
	local px, py, pw, ph = rel(parts[5], ns.frame)
	T.near(px, L.wing.x, 0.01)
	T.near(pw, L.wing.w, 0.01)
	T.near(py, S.b0 - 133 - S.seam, 0.01, "above the 133-high panel")
	T.near(ph, S.seam, 0.01)
	ns.SelectQuest(2741)
	T.eq(parts[5]:IsShown(), false, "no chain: no seam, the panel runs up to the map")
	ns.SetDrawer(false)
	T.eq(parts[4]:IsShown(), false, "no C2 seam shut")
	T.eq(parts[5]:IsShown(), false, "no panel seam shut")
	fx, _, fw = rel(parts[2], ns.frame)
	T.near(fx + fw, S.xr, 0.01, "footer seam to 828.2 shut")
end)

T.test("shutting puts the shut anchor back; a dragged wide window keeps its place and saves it", function()
	local ns = open(6184)
	local f, F = ns.frame, ns.F
	ns.SetDrawer(false)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "CENTER", 40, 10)
	local before = { f:GetPoint(1) }
	for i = 1, 2 do
		ns.SetDrawer(true)
		-- the screen clamping the wide window: moved left while open (the stub doesn't clamp)
		local l, t = WOW.AbsRect(f)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l - 50, t)
		ns.SetDrawer(false)
		samePoint(f, before, "the shut anchor is back, no drift (" .. i .. ")")
	end
	ns.SetDrawer(true)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700)
	F.moving = true
	WOW.RunScript(F.face, "OnMouseUp")
	T.eq(F.wideMoved, true)
	ns.SetDrawer(false)
	local l, t = WOW.AbsRect(f)
	T.near(l, 300, 0.01, "dragged left kept")
	T.near(t, 700, 0.01, "dragged top kept")
	T.near(f:GetWidth(), 836, 0.01)
	T.eq(ns.db.point[1], "TOPLEFT", "the dragged place is saved")
	T.near(ns.db.point[3], 300, 0.01)
	-- the client re-anchors a drag to the nearest point: a wide window dragged right ends on TOPRIGHT; the save
	-- (read at the next login, the window shut) is its top left, without SetWide(false) running (an L / x close)
	ns.SetDrawer(true)
	f:ClearAllPoints()
	f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", 1900, 650)
	F.moving = true
	WOW.RunScript(F.face, "OnMouseUp")
	T.eq(ns.db.point[1], "TOPLEFT", "a right-hand drag saves the top left")
	T.near(ns.db.point[3], 1900 - 1094, 0.01, "the wide window's left edge")
	T.near(ns.db.point[4], 650, 0.01)
end)

T.test("SetWide does nothing when the width already matches", function()
	local ns = open(6184)
	local f = ns.frame
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 120, 800)
	ns.SetWide(true)
	samePoint(f, { "TOPLEFT", UIParent, "BOTTOMLEFT", 120, 800 }, "no re-anchor, no drift")
	ns.SetWide(false)
	ns.SetWide(false)
	T.near(f:GetWidth(), 836, 0.01)
end)

T.test("draw order and input after ApplyLevels", function()
	local ns = open(6184)
	checkOrder(ns)
end)

T.test("a raise is undone by the next ticker run", function()
	local ns = open(6184)
	local f = ns.frame
	f:SetFrameLevel(40)
	ns.F.face:SetFrameLevel(3)
	ns.F.drawer:SetFrameLevel(60)
	WOW.Advance(0.1)
	T.eq(ns.F.level, 40)
	checkOrder(ns)
end)

T.test("no tab: the page's red chain link opens the pane", function()
	local ns = open(6184)
	T.eq(ns.F["tab"], nil, "the drawer's tab is gone (build 2)")
	ns.SetDrawer(false)
	local link = ns.F.pageBlocks.link
	T.ok(link:IsShown(), "a chained quest shows the link")
	link:Click()
	T.eq(ns.DrawerIsOpen(), true)
	T.eq(ns.cdb.drawerWant, true, "the wish is saved")
	ns = open(6184, { ready = false }) -- the chain from the database, Questie still loading: as Map, nothing
	ns.F.pageBlocks.link:Click()
	T.eq(ns.DrawerIsOpen(), false, "the link waits for Questie, as Map does")
end)

T.test("the page header's Map button: opens and closes the pane, chosen while open, greyed without Questie", function()
	local ns = open(6184)
	local map, C = ns.F.mapBtn, ns.C
	T.eq(ns.DrawerIsOpen(), true)
	T.ok(map.on and not map.off, "chosen while the pane is open")
	T.ok(map.under:IsShown() and map.lit:IsShown(), "lit and underlined")
	T.near((map.label:GetTextColor()), C.gold[1], 1e-6, "gold label")
	map:Click()
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(ns.S.want, false, "the wish follows the button")
	T.ok(not map.on and not map.under:IsShown(), "not chosen while shut")
	map:Click()
	T.eq(ns.DrawerIsOpen(), true, "opens again")
	WOW.RunScript(map, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Close the map")
	map:Click()
	T.eq(WOW.tooltip.lines[1].text, "Open the map", "the tooltip under the pointer follows the click")
	map:Click()
	WOW.RunScript(map, "OnLeave")
	ns.SelectQuest(2741) -- no chain (build 3: its map)
	T.ok(not map.off and map.on, "not greyed without a chain")
	ns = open(6184, { ready = false })
	map = ns.F.mapBtn
	T.ok(map.off, "greyed while Questie loads")
	T.near((map.label:GetTextColor()), C.headOff[1], 1e-6, "grey label")
	ns.S.want = false
	map:Click()
	T.eq(ns.S.want, false, "a greyed Map does nothing")
end)

T.test("the Map button is the B1 tab: no rule before it, pad 7.2, a fill under the mouse, shut and open", function()
	local ns = open(6184)
	local F, C, L = ns.F, ns.C, ns.Layout
	local map, PH = F.mapBtn, L.pageHead
	T.eq(F.pageHead.divider, nil, "no rule before the Map tab")
	local grads = {}
	map.lit.SetGradient = function(_, _, bottom, top)
		grads[#grads + 1] = { top.r, top.g, top.b, top.a, bottom.a }
	end
	local function last()
		return grads[#grads]
	end
	local function near(g, rgb, a, what)
		T.near(g[1], rgb[1], 1e-6, what .. ": red")
		T.near(g[2], rgb[2], 1e-6, what .. ": green")
		T.near(g[3], rgb[3], 1e-6, what .. ": blue")
		T.near(g[4], a[1], 1e-6, what .. ": top alpha")
		T.near(g[5], a[2], 1e-6, what .. ": foot alpha")
	end
	-- its parts: pad, icon, gap, label, pad; its right edge on the header's end (flush to C2, as the mock's B1)
	local l, _, w = rel(map, F.pageHead)
	T.near(w / L.k, PH.map.pad * 2 + PH.icon + L.head.gap + map.label:GetStringWidth() / L.k, 1e-6, "pad 7.2 each side")
	T.near((l + w) / L.k, PH.w - PH.endGap, 1e-6, "flush to the header's right end")
	local il = rel(map.icon, map)
	T.near(il / L.k, PH.map.pad, 1e-6, "the icon 7.2 in")
	-- open, then open under the mouse: the fill warms, the label goes light gold; the underline stays
	T.ok(ns.DrawerIsOpen() and map.lit:IsShown() and map.under:IsShown(), "open: lit and underlined")
	WOW.RunScript(map, "OnEnter")
	near(last(), C.gold, PH.map.onHover, "open, hovered")
	T.ok(map.lit:IsShown() and map.under:IsShown(), "open, hovered: still lit and underlined")
	T.near((map.label:GetTextColor()), C.headOnHover[1], 1e-6, "open, hovered: light gold label")
	-- a click shuts it with the pointer still on it: the white fill, no underline
	map:Click()
	T.eq(ns.DrawerIsOpen(), false)
	near(last(), { 1, 1, 1 }, PH.map.hover, "shut, hovered")
	T.ok(map.lit:IsShown() and not map.under:IsShown(), "shut, hovered: a fill, no underline")
	T.near((map.label:GetTextColor()), C.headHover[1], 1e-6, "shut, hovered: the hover label")
	WOW.RunScript(map, "OnLeave")
	T.ok(not map.lit:IsShown() and not map.under:IsShown(), "shut: no fill")
	T.near((map.label:GetTextColor()), C.headLabel[1], 1e-6, "shut: the label colour")
	-- open again, the pointer gone: the chosen tab's 2 % to 15 %
	map:Click()
	near(last(), C.gold, L.head.tabOn, "open")
	T.near((map.label:GetTextColor()), C.gold[1], 1e-6, "open: gold label")
	-- greyed (Questie loading): no fill under the mouse
	ns = open(6184, { ready = false })
	map = ns.F.mapBtn
	WOW.RunScript(map, "OnEnter")
	T.ok(map.off and not map.lit:IsShown() and not map.under:IsShown(), "greyed: no fill under the mouse")
	T.near((map.label:GetTextColor()), C.headOff[1], 1e-6, "greyed: the grey label")
	WOW.RunScript(map, "OnLeave")
end)

T.test("ns.PaneCan: Questie absent, its database alone, loading, ready with and without a chain", function()
	T.MockLog()
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.eq(ns.PaneCan(), false, "no Questie")
	T.eq(ns.DrawerIsOpen(), false)
	T.ok(ns.F.mapBtn.off, "Map greyed without Questie")

	T.MockLog()
	T.FakeQuestie()
	Questie = nil -- QuestieDB alone (LibQuestieDB): data, but not Questie itself
	ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	ns.Show()
	T.ok(ns.HasChain(), "the chain comes from the database alone")
	T.eq(ns.PaneCan(), false, "but the pane needs Questie itself")
	T.ok(ns.F.mapBtn.off)

	ns = open(6184, { ready = false })
	T.eq(ns.PaneCan(), false, "Questie loading")
	T.eq(ns.DrawerIsOpen(), false)

	ns = open(6184)
	T.eq(ns.PaneCan(), true, "ready, chained")
	ns.SelectQuest(2741)
	T.eq(ns.PaneCan(), true, "ready, no chain (build 3: the map)")
end)

T.test("Questie becoming ready later opens the pane without a new selection", function()
	local ns = open(6184, { ready = false })
	T.eq(ns.DrawerIsOpen(), false)
	T.ok(ns.F.mapBtn.off)
	Questie.API.isReady = true
	WOW.Advance(0.1)
	T.eq(ns.DrawerIsOpen(), true, "the ticker saw Questie ready")
	T.ok(not ns.F.mapBtn.off, "Map no longer greyed")
	T.near(ns.frame:GetWidth(), 1094, 0.01)
end)
