-- layout: Core/Layout.lua against the mock's measured boxes (tools/mock-boxes.json via tests/fixtures/boxes.lua) to
-- 0.5 units, except the boxes the panes build moved (the list, the page, the footer, the buttons: checked against
-- BUILD-BRIEF section 1's sections instead); the built window places its frames at those boxes; any k keeps the
-- window 836 x 558 UIParent units.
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
	same(L.list, "div#win>div.list:1", nil, { "x", "y" })
	same(L.ls, "div#ls", nil, { "x", "y" })
	same(L.page, "div#win>div.page:2", nil, { "y" })
	same(L.ps, "div#ps", nil, { "y" })
	same(L.close, "i#xhit")
	same(L.badge, "i#rbg")
	same(L.all, "div#all")
	same(L.search, "div#sbx")
	same(L.cog, "div#win>i.cog:5")
	same(L.xpl, "div#xpl", nil, { "x", "w", "h" })
	same(L.xpb, "div#win>div.xpb:9", nil, { "x", "w", "h" })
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
	-- the spark and caps keep their place on the bar (the bar moved down 8.2 in the footer)
	local spark, bar = D["div#win>div.xpb:9>span.xpk:0"], D["div#win>div.xpb:9"]
	near(L.spark.y, spark.y - bar.y, "spark y on the bar")
	near(L.spark.w, spark.w)
	near(L.spark.h, spark.h)
	local capL, capR = D["div#win>div.xpb:9>span.xcap.l:1"], D["div#win>div.xpb:9>span.xcap.r:2"]
	near(L.xpb.x + L.cap.x, capL.x, "left cap x")
	near(L.cap.y, capL.y - bar.y, "cap y on the bar")
	near(L.xpb.x + L.xpb.w - L.cap.x - L.cap.w, capR.x, "right cap x")
	near(L.cap.w, capL.w)
	near(L.cap.h, capL.h)
	near(L.buttons.h, D["div#bAb"].h, "button height")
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
	near(L.corner.out, D["div#win>div.page:2"].x - D["div#win>div.page:2>i.cg.tl:0"].x, "corner guard 1 outside")
	near(L.corner.size, D["div#win>div.page:2>i.cg.tl:0"].w, "corner guard size")
	near(L.ps.x + L.ps.padL, D["div#ps>div.ph:0"].x, "page content x (kept where it was)")
	near(L.ps.y + L.ps.padT, D["div#ps>div.ph:0"].y, "page content y")
	near(L.ps.contentW, D["div#ps>div.ph:0"].w, "page content width")
	near(L.row.wScroll, L.ls.w - L.thumb.w, "row width beside the thumb")
	near(L.row.h, D["div#ls>div.row.zh.on:0"].h, "row pitch")
end)

-- The panes build (BUILD-BRIEF section 1) on today's frame: flush sections, one 3.4 seam centred on each line.
T.test("sections: the list, page, strip and footer tile the window with one seam between each pair", function()
	local L = T.Load().Layout
	local S, w = L.sec, L.sec.seam
	local E = 1e-6
	T.near(w, 3.4, E, "seam width")
	T.near(S.c1, 401.835, E, "C1, the brief's column line")
	T.near(S.bot, 502.8, E, "the panes' foot")
	T.near(S.b0, L.bot.y, E, "the footer ends on the bottom lip")
	-- the list: the left edge to C1
	T.near(L.list.x, S.xl, E, "list x")
	T.near(L.list.y, S.top, E, "list y")
	T.near(L.list.x + L.list.w, S.c1 - w / 2, E, "list right edge at the seam")
	T.near(L.list.y + L.list.h, S.bot, E, "list foot")
	T.near(L.ls.w, L.list.w - 2, E, "list scroll area: inset 2 on the right")
	T.near(L.ls.h, L.list.h - 8, E, "list scroll area: 4 top and bottom")
	-- the page: C1 to the right edge, down to the strip's seam; the strip under it, down to the panes' foot
	T.near(L.page.x, S.c1 + w / 2, E, "page x at the seam")
	T.near(L.page.x + L.page.w, S.xr, E, "page right edge")
	T.near(L.page.y, S.top, E, "page y")
	T.near(L.page.y + L.page.h + w, L.strip.y, E, "the strip's seam between page and strip")
	T.near(L.strip.y + L.strip.h, S.bot, E, "strip foot")
	T.near(L.strip.h, 26.6, E, "strip height")
	T.near(L.strip.x, L.page.x, E, "strip x")
	T.near(L.strip.w, L.page.w, E, "strip width")
	T.near(L.ps.x, L.page.x, E, "page scroll area x")
	T.near(L.ps.h, L.page.h - 8, E, "page scroll area ends 8 above the strip's seam")
	T.near(L.ps.w, L.page.w - 2, E, "page scroll area: inset 2 on the right")
	T.near(L.ps.contentW, L.ps.w - L.ps.padL - L.ps.padR - L.thumb.w, E, "page content width")
	-- the footer: the footer seam, then 46 to the bottom lip, the bar centred in it
	T.near(L.foot.y, S.bot + w, E, "footer under its seam")
	T.near(L.foot.y, S.foot, E)
	T.near(L.foot.h, 46, E, "footer height")
	T.near(L.foot.y + L.foot.h, S.b0, E, "footer foot")
	T.near(L.foot.x, S.xl, E)
	T.near(L.foot.x + L.foot.w, S.xr, E)
	T.near(L.xpb.y + L.xpb.h / 2, 529.2, E, "bar centred in the footer")
	T.near(L.xpl.y + L.xpl.h, L.xpb.y - 1.5, E, "the +N line 1.5 above the bar")
	-- the buttons: three 124 wide, 6 apart, centred on the page, 3.6 above the strip's foot; no Close
	local Bt = L.buttons
	T.eq(Bt.close, nil, "Close is dropped")
	T.near(Bt.y + Bt.h, L.strip.y + L.strip.h - L.strip.btnB, E, "button foot")
	T.near(Bt.track.x, Bt.abandon.x + 124 + 6, 1e-3, "Track 6 after Abandon")
	T.near(Bt.share.x, Bt.track.x + 124 + 6, 1e-3, "Share 6 after Track")
	T.near((Bt.abandon.x + Bt.share.x + Bt.share.w) / 2, L.page.x + L.page.w / 2, 1e-3, "centred on the page")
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
	at(F.footer, L.foot, "footer")
	at(F.pageStrip, L.strip, "button strip")
	for _, key in ipairs({ "abandon", "track", "share" }) do
		local b = L.buttons[key]
		at(F[key], { x = b.x, y = L.buttons.y, w = b.w, h = L.buttons.h }, key)
	end
	local S, w = L.sec, L.sec.seam
	at(F.seamParts[1], { x = S.c1 - w / 2, y = S.top, w = w, h = S.bot - S.top }, "C1 seam")
	at(F.seamParts[2], { x = S.xl, y = S.bot, w = S.xr - S.xl, h = w }, "footer seam")
	at(F.seamParts[3], { x = L.strip.x, y = L.strip.y - w, w = L.strip.w, h = w }, "strip seam")
	at(F.drawer, { x = L.drawer.x, y = L.drawer.y, w = L.drawer.w }, "closed drawer")
	at(F.tab, { x = 834, y = 82, w = 26, h = 124 }, "closed tab")
	at(F.xp.caps[1], { x = 7, y = 520.2, w = 19, h = 18 }, "left cap")
	at(F.xp.caps[2], { x = 810, y = 520.2, w = 19, h = 18 }, "right cap")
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
