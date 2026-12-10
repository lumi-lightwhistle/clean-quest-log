-- drawer: want / sync, tab text, draw order and input (levels, the face, the body hidden when shut, the tab at the
-- window's right edge), and ApplyLevels restoring all of this after a raise.
local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = sel or 6184, drawerWant = true } })
	ns.Show()
	return ns
end

local function rel(region, f)
	local wl, wt = WOW.AbsRect(f)
	local l, t, r, b = WOW.AbsRect(region)
	return l - wl, wt - t, r - l, t - b
end

local function under(frame, level, out)
	out = out or {}
	out[#out + 1] = frame
	for _, c in ipairs({ frame:GetChildren() }) do
		under(c, level, out)
	end
	return out
end

local function checkOrder(ns)
	local f, F = ns.frame, ns.F
	local L = f:GetFrameLevel()
	local face = F.face:GetFrameLevel()
	T.eq(face, L + 10, "face at L+10")
	for _, d in ipairs(under(F.drawer)) do
		T.ok(d:GetFrameLevel() < face, "drawer subtree under the face")
		local p = d:GetParent()
		if d ~= F.drawer then
			T.eq(d:GetFrameLevel(), p:GetFrameLevel() + 1, "each drawer descendant at its parent's level + 1")
		end
	end
	T.eq(F.drawer:GetFrameLevel(), L + 1)
	-- The drop shadow (L+9) was removed by the user (docs/decisions.md): nothing builds it and L+9 stays free.
	T.eq(F.shadow, nil, "no drop shadow")
	T.eq(f.NineSlice:GetFrameLevel(), L + 11)
	for _, c in ipairs({ f:GetChildren() }) do
		if c ~= F.drawer and c ~= F.face and c ~= f.NineSlice then
			T.ok(c:GetFrameLevel() >= L + 12, "other children at L+12 and up")
		end
	end
	T.ok(F.face:IsShown())
	T.ok(F.face:IsMouseEnabled())
	local p1, r1, rp1 = F.face:GetPoint(1)
	local p2, r2, rp2 = F.face:GetPoint(2)
	T.ok(r1 == f and r2 == f and p1 == "TOPLEFT" and rp1 == "TOPLEFT" and p2 == "BOTTOMRIGHT" and rp2 == "BOTTOMRIGHT",
		"face anchored to the window's full rectangle")
	T.eq(select("#", f:GetRegions()), 0, "the window frame draws nothing itself")
	T.eq(f.Bg:GetParent(), F.face)
	T.eq(f.TopTileStreaks:GetParent(), F.face)
	T.eq(f.TitleContainer.TitleText:GetParent(), f.TitleContainer, "the title stays with its container")
end

T.test("want and sync", function()
	local Logic = T.Load().Logic
	T.eq(Logic.DrawerOpen(true, true), true)
	T.eq(Logic.DrawerOpen(true, false), false)
	T.eq(Logic.DrawerOpen(false, true), false)
end)

T.test("opens for a chained quest, keeps the wish for one without", function()
	local ns = open(6184)
	T.ok(ns.HasChain(), "6184 has a chain")
	T.eq(ns.DrawerIsOpen(), true)
	T.ok(ns.F.drawerBody:IsShown())
	local x = rel(ns.F.drawer, ns.frame)
	T.near(x, 824, 0.01, "open drawer x")
	T.eq(ns.F.tab.text:GetText(), "Quest Chain  |cffe6e0d23/6|r")
	ns.S.sel = 2741
	ns.RenderDrawer()
	WOW.Advance(0.3)
	T.eq(ns.HasChain(), false)
	T.eq(ns.DrawerIsOpen(), false)
	T.eq(ns.S.want, true, "the wish is kept")
	T.eq(ns.F.tab:GetAlpha(), 0.5)
	T.eq(ns.F.tab.text:GetText(), "Quest Chain")
	T.eq(ns.F.drawerBody:IsShown(), false, "body hidden after the closing slide")
end)

T.test("draw order and input after ApplyLevels", function()
	local ns = open(6184)
	checkOrder(ns)
end)

T.test("closing slide: body hidden, only the tab at the window's right edge", function()
	local ns = open(6184)
	ns.SetDrawer(false)
	WOW.Advance(0.1)
	T.ok(ns.F.drawerBody:IsShown(), "still sliding")
	WOW.Advance(0.2)
	T.eq(ns.F.drawerBody:IsShown(), false)
	T.ok(ns.F.tab:IsShown())
	local x, y, w = rel(ns.F.tab, ns.frame)
	T.near(x, 834, 0.01, "tab x")
	T.near(y, 82, 0.01, "tab y")
	T.near(x + w - 836, 24, 0.01, "24 of its 26 units outside")
	T.eq(ns.S.want, false)
	T.eq(ns.cdb.drawerWant, false)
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

T.test("the tab text column: chevron then text, centred", function()
	local ns = open(6184)
	local tab = ns.F.tab
	local _, y = rel(tab.chevron, tab)
	T.ok(y > 6 and y < 20, "chevron near the top")
	local x, _, w = rel(tab.chevron, tab)
	T.near(x + w / 2, ns.Layout.tab.cx, 0.01, "chevron centred on the column")
end)

T.test("the turned tab text: its top-left pivot half a line right of the column, under the chevron", function()
	local ns = open(6184)
	local tab, text = ns.F.tab, ns.F.tab.text
	T.eq(ns.rotation, "SetRotation")
	local _, cy, _, ch = rel(tab.chevron, tab)
	local x, y = rel(text, tab)
	local lineH = text:GetStringHeight()
	-- Turned a quarter clockwise about its top-left, the text covers x - lineH .. x and runs down from y.
	T.near(x - lineH / 2, ns.Layout.tab.cx, 0.01, "text centred on the column")
	T.near(y, cy + ch + 5, 0.01, "text starts 5 under the chevron")
end)
