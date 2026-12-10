-- layout: Core/Layout.lua against the mock's measured boxes (tools/mock-boxes.json via tests/fixtures/boxes.lua) to
-- 0.5 units; the built window places its frames at those boxes; any k keeps the window 836 x 558 UIParent units.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local D = B.states.default.boxes
local TOL = 0.5

local function near(a, b, what)
	T.near(a, b, TOL, what)
end

local function same(lbox, key, what, fields)
	local m = D[key]
	T.ok(m, "mock box " .. key)
	for _, f in ipairs(fields or { "x", "y", "w", "h" }) do
		if lbox[f] then
			near(lbox[f], m[f], (what or key) .. "." .. f)
		end
	end
end

T.test("Layout values match the mock's boxes", function()
	local L = T.Load().Layout
	same(L.win, "div#win")
	same(L.fbg, "div#win>div.fbg:0")
	same(L.list, "div#win>div.list:1")
	same(L.ls, "div#ls")
	same(L.page, "div#win>div.page:2")
	same(L.ps, "div#ps")
	same(L.close, "i#xhit")
	same(L.badge, "i#rbg")
	same(L.all, "div#all")
	same(L.search, "div#sbx")
	same(L.cog, "div#win>i.cog:5")
	same(L.xpl, "div#xpl")
	same(L.xpb, "div#win>div.xpb:9")
	same(L.top, "div#win>div.top:3")
	same(L.bot, "div#win>div.bot:4")
	near(L.all.x + L.all.padL, D["div#all>i"].x, "All icon x")
	near(L.all.icon.w, D["div#all>i"].w, "All icon w")
	near(L.pill.y, D["div#pill"].y, "pill y")
	near(L.pill.h, D["div#pill"].h, "pill h")
	near(836 - L.pill.right, D["div#pill"].x + D["div#pill"].w, "pill right edge")
	near(D["div#pill"].x + L.pill.pad + L.pill.cap, D["div#pill>span.pk:0"].x, "pill text inset")
	near(L.knots.y, D["div#win>i.tkn:2"].y, "knots y")
	near(L.knots.h, D["div#win>i.tkn:2"].h, "knots h")
	local spark = D["div#win>div.xpb:9>span.xpk:0"]
	near(L.xpb.y + L.spark.y, spark.y, "spark y")
	near(L.spark.w, spark.w)
	near(L.spark.h, spark.h)
	local capL, capR = D["div#win>div.xpb:9>span.xcap.l:1"], D["div#win>div.xpb:9>span.xcap.r:2"]
	near(L.xpb.x + L.cap.x, capL.x, "left cap x")
	near(L.xpb.y + L.cap.y, capL.y, "cap y")
	near(L.xpb.x + L.xpb.w - L.cap.x - L.cap.w, capR.x, "right cap x")
	near(L.cap.w, capL.w)
	near(L.cap.h, capL.h)
	local Bt = L.buttons
	for key, b in pairs({ ["div#bAb"] = Bt.abandon, ["div#bTr"] = Bt.track, ["div#win>div.btn.bb.off:12"] = Bt.share,
		["div#bCl"] = Bt.close }) do
		near(b.x, D[key].x, key .. ".x")
		near(b.w, D[key].w, key .. ".w")
		near(Bt.y, D[key].y, key .. ".y")
		near(Bt.h, D[key].h, key .. ".h")
	end
	local pop = B.states.default.popup
	near(L.pop.x, pop["div#pop"].x, "popup x")
	near(L.pop.y, pop["div#pop"].y, "popup y")
	near(L.pop.w, pop["div#pop"].w, "popup w")
	near(L.pop.x + 2 + L.pop.padX, pop["div#popt"].x, "popup text x")
	near(L.pop.y + 2 + L.pop.padT, pop["div#popt"].y, "popup text y")
	near(L.pop.btnW, pop["span#pyes"].w, "popup button w")
	near(L.pop.x + (L.pop.w - 2 * L.pop.btnW - L.pop.gap) / 2, pop["span#pyes"].x, "Accept x")
	near(pop["span#pno"].x - pop["span#pyes"].x - L.pop.btnW, L.pop.gap, "popup gap")
	near(L.toast.y, D["div#toast"].y, "toast y")
	-- the drawer, open in the default state
	local dr = D["div#dr"]
	near(L.drawer.x + L.drawer.slide, dr.x, "open drawer x")
	near(L.drawer.y, dr.y, "drawer y")
	near(L.drawer.w, dr.w, "drawer w")
	near(L.drawer.pad.l, D["div#din"].x - dr.x, "inner panel left")
	near(L.drawer.pad.t, D["div#din"].y - dr.y, "inner panel top")
	near(L.drawer.w - L.drawer.pad.l - L.drawer.pad.r, D["div#din"].w, "inner panel width")
	local tab = D["div#dtab"]
	near(L.tab.x, tab.x - dr.x, "tab x in the drawer")
	near(L.tab.y, tab.y - dr.y, "tab y in the drawer")
	near(L.tab.w, tab.w)
	near(L.tab.h, tab.h)
	near(L.tab.seal.y, D["i#dseal"].y - tab.y, "seal y")
	near(L.tab.cx, D["div#dtab>svg"].x + D["div#dtab>svg"].w / 2 - tab.x, "tab column centre")
	near(L.page.x - L.corner.out, D["div#win>div.page:2>i.cg.tl:0"].x, "corner guard x")
	near(L.corner.size, D["div#win>div.page:2>i.cg.tl:0"].w, "corner guard size")
	near(L.ps.x + L.ps.padL, D["div#ps>div.ph:0"].x, "page content x")
	near(L.ps.y + L.ps.padT, D["div#ps>div.ph:0"].y, "page content y")
	near(L.ps.contentW, D["div#ps>div.ph:0"].w, "page content width")
	near(L.row.wScroll, D["div#ls>div.row.zh.on:0"].w, "row width beside the thumb")
	near(L.row.h, D["div#ls>div.row.zh.on:0"].h, "row pitch")
end)

T.test("the mock's zone state is its start rule: zones holding a non-sample quest open", function()
	local M = dofile(CQL_ROOT .. "/tests/fixtures/mockdata.lua")
	local open = {}
	for _, q in ipairs(M.quests) do
		if not q.sample then
			open[q.zone] = true
		end
	end
	local want = {}
	for _, z in ipairs(M.zones) do
		if open[z] then
			want[#want + 1] = z
		end
	end
	T.same(B.zoneState, want)
end)

-- A frame's box in UIParent units from the window's top-left (y down), through the stand-in's anchor resolver.
local function rel(region, f)
	local wl, wt = WOW.AbsRect(f)
	local l, t, r, b = WOW.AbsRect(region)
	T.ok(l, "resolvable anchors")
	return l - wl, wt - t, r - l, t - b
end

local function placed(ns, k)
	T.MockLog()
	ns = T.Load({ noLogin = true })
	ns.Layout.k = k
	WOW.Fire("PLAYER_LOGIN")
	ns.Show()
	local f, F, L = ns.frame, ns.F, ns.Layout
	local _, _, w, h = rel(f, f)
	near(w, 836, "window width at k " .. k)
	near(h, 558, "window height at k " .. k)
	local function at(region, bx, what)
		local x, y, rw, rh = rel(region, f)
		near(x, bx.x, what .. ".x")
		near(y, bx.y, what .. ".y")
		if bx.w then
			near(rw, bx.w, what .. ".w")
		end
		if bx.h then
			near(rh, bx.h, what .. ".h")
		end
	end
	at(F.list, L.list, "list")
	at(F.listArea, L.ls, "list scroll area")
	at(F.page, L.page, "page")
	at(F.all, L.all, "All tab")
	at(F.cog, L.cog, "cog")
	-- The search frame sits inside the mock's box by the template's art overhang, so its art lands on the box.
	local s = L.search
	at(F.search, { x = s.x + s.artL, y = s.y, w = s.w - s.artL - s.artR, h = s.h }, "search")
	at(F.close, L.close, "close box")
	at(F.badge, L.badge, "badge")
	at(F.xp.bar, L.xpb, "xp bar")
	at(F.xp.labels, L.xpl, "xp labels")
	at(F.abandon, { x = L.buttons.abandon.x, y = L.buttons.y, w = L.buttons.abandon.w, h = L.buttons.h }, "Abandon")
	at(F.closeBtn, { x = L.buttons.close.x, y = L.buttons.y, w = L.buttons.close.w, h = L.buttons.h }, "Close")
	at(F.drawer, { x = L.drawer.x, y = L.drawer.y, w = L.drawer.w }, "closed drawer")
	at(F.tab, { x = 834, y = 82, w = 26, h = 124 }, "closed tab")
	at(F.xp.caps[1], { x = 7, y = 512, w = 19, h = 18 }, "left cap")
	at(F.xp.caps[2], { x = 810, y = 512, w = 19, h = 18 }, "right cap")
	local pill = D["div#pill"]
	local px, py, pw, ph = rel(F.pill, f)
	near(px + pw, pill.x + pill.w, "pill right edge")
	near(py, pill.y, "pill y")
	near(ph, pill.h, "pill h")
	return ns
end

T.test("the window places its frames at the Layout boxes (k = 1)", function()
	placed(nil, 1)
end)

T.test("any k keeps the window 836 x 558 and every box where it was", function()
	local ns = placed(nil, 1.27)
	T.near(ns.frame:GetScale(), 1 / 1.27, 1e-9)
end)
