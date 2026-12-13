-- layout: Core/Layout.lua against the mock's measured boxes (tools/mock-boxes.json via tests/fixtures/boxes.lua) to
-- 0.5 units, except the boxes the panes build moved (the list, the page, the footer, the buttons: checked against
-- BUILD-BRIEF section 1's sections instead) and the header row build 1 replaced (the pane headers and the cog:
-- checked against header-ux round 2); the built window places its frames at those boxes; any k keeps the window
-- 836 x 558 UIParent units.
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
	same(L.list, "div#win>div.list:1", nil, { "x" })
	same(L.ls, "div#ls", nil, { "x" })
	same(L.close, "i#xhit")
	same(L.xpl, "div#xpl", nil, { "x", "w", "h" })
	same(L.xpb, "div#win>div.xpb:9", nil, { "x", "w", "h" })
	same(L.top, "div#win>div.top:3")
	same(L.bot, "div#win>div.bot:4")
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
	near(L.corner.out, D["div#win>div.page:2"].x - D["div#win>div.page:2>i.cg.tl:0"].x, "corner guard 1 outside")
	near(L.corner.size, D["div#win>div.page:2>i.cg.tl:0"].w, "corner guard size")
	near(L.ps.x + L.ps.padL, D["div#ps>div.ph:0"].x, "page content x (kept where it was)")
	near(L.ps.padT, D["div#ps>div.ph:0"].y - D["div#ps"].y, "page content inset from the page's top")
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
	T.near(S.bot, 535.2, E, "the panes' foot (F6, the footer round)")
	T.near(S.b0, L.bot.y, E, "the footer ends on the bottom lip")
	-- the list: the left edge to C1
	T.near(L.list.x, S.xl, E, "list x")
	local H = L.head
	T.near(L.list.y, S.top + H.cap + H.line, E, "list body under its header")
	T.near(L.list.x + L.list.w, S.c1 - w / 2, E, "list right edge at the seam")
	T.near(L.list.y + L.list.h, S.bot, E, "list foot")
	T.near(L.ls.w, L.list.w - 2, E, "list scroll area: inset 2 on the right")
	T.near(L.ls.h, L.list.h - 8, E, "list scroll area: 4 top and bottom")
	-- the page: C1 to the right edge, down to the strip's seam; the strip under it, down to the panes' foot
	T.near(L.page.x, S.c1 + w / 2, E, "page x at the seam")
	T.near(L.page.x + L.page.w, S.xr, E, "page right edge")
	T.near(L.page.y, S.top + H.cap + H.line, E, "page body under its header")
	T.near(L.page.y + L.page.h + w, L.strip.y, E, "the strip's seam between page and strip")
	T.near(L.strip.y + L.strip.h, S.bot, E, "strip foot")
	T.near(L.strip.h, 26.6, E, "strip height")
	T.near(L.strip.x, L.page.x, E, "strip x")
	T.near(L.strip.w, L.page.w, E, "strip width")
	T.near(L.ps.x, L.page.x, E, "page scroll area x")
	T.near(L.ps.h, L.page.h - 8, E, "page scroll area ends 8 above the strip's seam")
	T.near(L.ps.w, L.page.w - 2, E, "page scroll area: inset 2 on the right")
	T.near(L.ps.contentW, L.ps.w - L.ps.padL - L.ps.padR - L.thumb.w, E, "page content width")
	-- the footer (F6 "Inlaid in the lip"): the footer seam, then 13.6 to the bottom lip; the bar's channel under the
	-- seam, resting on the lip, its notch's point at the crest's left point, the crest flush with the right claw
	T.near(L.foot.y, S.bot + w, E, "footer under its seam")
	T.near(L.foot.y, S.foot, E)
	T.near(L.foot.h, 13.6, E, "footer height")
	T.near(L.foot.y + L.foot.h, S.b0, E, "footer foot")
	T.near(L.foot.x, S.xl, E)
	T.near(L.foot.x + L.foot.w, S.xr, E)
	local P, K, Wl = L.xpf.fill, L.xpf.crest, L.xpf.well
	-- the rebuild (13 Dec 2026): the bar fills the footer's section, the fill flush to its border (the intervals
	-- round 3, the user's pick; it was seated 2 px in)
	T.near(Wl.y, S.foot, E, "the channel under the footer seam")
	T.near(Wl.y + Wl.h, S.b0, E, "the channel down to the lip")
	T.eq(Wl.pad, 0, "the fill flush")
	T.near(P.y, Wl.y + Wl.pad, E, "the fill below the seam")
	T.near(P.y + P.f, S.b0 - Wl.pad, E, "the fill above the lip")
	T.near(P.x, S.xl, E, "the fill from the frame's left edge")
	T.near(P.x + P.bw, K.x - K.size / 2, E, "the fill to the crest's left point")
	-- a screen pixel under the centre line, so its points' lit rim lines up with the bar's centre (round 3, the user)
	T.near(K.y, Wl.y + Wl.h / 2 + 1 / 1.8, 0.01, "the crest a pixel under the section's centre line")
	T.near(K.size, 28, E, "today's crest")
	-- the user (12 Dec): the bar never moves with the Map pane; (13 Dec) the crest's centre on C2, the vertical border
	-- where the chain pane opens
	T.eq(L.xpf.open, nil, "one place, open or shut")
	T.near(K.x, S.c2, E, "the crest's centre on C2")
	T.near(S.c2 + w / 2, L.wing.x, E, "the chain pane's left edge")
	T.near(L.xpb.y + L.xpb.h / 2, 529.2, E, "classic's old bar box (not shown since F6)")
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
	local H = L.head
	at(F.listHead, { x = L.listHead.x, y = H.y, w = L.listHead.w, h = H.cap + H.line }, "list header")
	at(F.pageHead, { x = L.pageHead.x, y = H.y, w = L.pageHead.w, h = H.cap + H.line }, "page header")
	at(F.cog, L.cog, "cog")
	at(F.close, L.close, "close box")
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
	T.eq(F.drawer:IsShown(), false, "the chain pane shut")
	at(F.xp.caps[1], { x = 7, y = 520.2, w = 19, h = 18 }, "left cap")
	at(F.xp.caps[2], { x = 810, y = 520.2, w = 19, h = 18 }, "right cap")
	return ns
end

T.test("the window places its frames at the Layout boxes (k = 1)", function()
	placed(nil, 1)
end)

T.test("any k keeps the window 836 x 558 and every box where it was", function()
	local ns = placed(nil, 1.27)
	T.near(ns.frame:GetScale(), 1 / 1.27, 1e-9)
end)

-- Build 2: the chain pane widens the window by dx; its sections and seams follow BUILD-BRIEF sections 1-2 (2.5 units
-- left of the brief's drawer, as P1 kept the outer edges: docs/decisions.md).
T.test("the wider window: 1094, the pane and the panel right of C2, their seams centred, headers ending on them", function()
	local L = T.Load().Layout
	local S, W, R, E = L.sec, L.wing, L.tray, 1e-6
	T.near(L.wide.w, L.win.w + L.wide.dx, E, "1094 = 836 + 258")
	T.near(S.c2, S.xr + S.seam / 2, E, "C2 seam right of the page's edge")
	T.near(W.x, S.c2 + S.seam / 2, E, "the pane starts at C2's seam")
	T.near(W.x + W.w, S.xr + L.wide.dx, E, "and ends at the frame's moved inside edge")
	T.near(W.y, L.head.y, E, "the pane's header on the others' row")
	T.near(W.y + W.h, S.bot, E, "the pane ends on the panes' foot")
	T.near(R.x, W.x, E)
	T.near(R.w, W.w, E)
	T.near(R.h, 133, E, "the selection panel (P3): 133 high (150 until Leads to went, 12 Dec 2026)")
	T.near(R.y + R.h, S.b0, 0.01, "the panel ends with the footer")
	T.near(L.close.x + L.wide.dx, 1070, E, "the close box moves out with the right side")
end)

T.test("the window placed open (k = 1 and 1.27): 1094 wide, the pane and tray at their boxes", function()
	for _, k in ipairs({ 1, 1.27 }) do
		T.MockLog()
		T.FakeQuestie()
		local ns = T.Load({ noLogin = true, cdb = { selected = 6184, drawerWant = true } })
		ns.Layout.k = k
		WOW.Fire("PLAYER_LOGIN")
		ns.Show()
		local f, F, L = ns.frame, ns.F, ns.Layout
		local _, _, w = rel(f, f)
		near(w, 1094, "window width at k " .. k)
		local function at(region, bx, what)
			local x, y, rw, rh = rel(region, f)
			near(x, bx.x, what .. ".x")
			near(y, bx.y, what .. ".y")
			near(rw, bx.w, what .. ".w")
			near(rh, bx.h, what .. ".h")
		end
		at(F.drawer, L.wing, "pane")
		at(F.tray, L.tray, "tray")
		local H = L.head
		at(F.wingHead, { x = L.wing.x, y = H.y, w = L.wing.w, h = H.cap + H.line }, "pane header")
		local S, sw = L.sec, L.sec.seam
		at(F.seamParts[4], { x = S.c2 - sw / 2, y = S.top, w = sw, h = S.b0 - S.top }, "C2 seam")
		at(F.seamParts[2], { x = S.xl, y = S.bot, w = S.c2 - S.xl, h = sw }, "footer seam")
		at(F.seamParts[5], { x = L.wing.x, y = L.tray.y - sw, w = L.wing.w, h = sw }, "panel seam")
		at(F.footer, L.foot, "footer unchanged")
	end
end)

-- Build 1 (header-ux round 2 on the panes mock P): one header component on each pane, the cog beside the close box.
T.test("pane headers: one component over each section's top, the panes under its foot, the cog beside the x", function()
	local L = T.Load().Layout
	local S, H, E = L.sec, L.head, 1e-6
	T.near(S.top, 30.7, E, "the sections start at the brief's 30.7")
	T.near(H.y, S.top, E, "the headers start there")
	T.near(H.cap, 22.22, E, "fill 40 px")
	T.near(H.line, 2.22, E, "foot line 4 px")
	T.near(H.under.y + H.under.h, H.cap + H.line / 2 + 0.5555, 0.01, "the chosen tab's underline on the line's gold")
	T.near(H.topLine + H.line, H.y, E, "Classic's top line just above the headers")
	-- the list's: from its left edge to C1's seam; the page's: from C1's seam to the right edge
	T.near(L.listHead.x, S.xl, E)
	T.near(L.listHead.x + L.listHead.w, S.c1 - S.seam / 2, E)
	T.near(L.pageHead.x, S.c1 + S.seam / 2, E)
	T.near(L.pageHead.x + L.pageHead.w, S.xr, E)
	-- the tabs start past the book's ring in every frame (round 2's LIST_X0, 215 px at 1.8 px per unit)
	T.near(L.listHead.tabX, (215 - 100.2) / 1.8 - 1.67, 0.01, "tabs at round 2's 215 px")
	T.ok(L.listHead.tabX > L.ring.x + L.ring.w, "tabs right of the ring")
	T.ok(L.ring.y + L.ring.h < H.y + H.cap + H.line, "the ring's hole ends above the list's body")
	-- the controls: 20 high (36 px), centred on the fill
	T.near(H.ctl, 20, E)
	-- the cog: 36 px, on the close box's rows, its right edge 6 px left of the close box's rim (screen col 1563)
	T.near(L.cog.w, 20, E)
	T.near(L.cog.x + L.cog.w, (1563 - 6 - 100.2) / 1.8, 0.01, "6 px left of the x's rim")
	T.near(L.cog.y, (64 - 55.6) / 1.8, 0.01, "on the x's rows")
end)
