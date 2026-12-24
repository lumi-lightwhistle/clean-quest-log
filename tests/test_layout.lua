-- layout: Core/Layout.lua's boxes as the player sees them (after PLAYER_LOGIN, where Map mode has moved 70 of them:
-- the window's size, the panes' column, the headers' row; tests/test_mapmode.lua checks those) against the mock's
-- measured boxes (tests/fixtures/boxes.lua, kept; its tools retired 16 Dec) to 0.5 units, except the boxes the panes build
-- moved (the list, the page, the footer, the buttons: checked against BUILD-BRIEF section 1's sections instead) and
-- the header row build 1 replaced (the pane headers and the cog: checked against header-ux round 2); the built window
-- places its frames at Map mode's boxes; any k keeps the window its size in UIParent units.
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

-- The boxes after PLAYER_LOGIN, Map mode's: what the window draws.
local function live()
	return T.Load({}).Layout
end

T.test("Layout values match the mock's boxes", function()
	local L = live()
	-- the window, its stone and the rails where Map mode keeps the mock's (it sizes them)
	same(L.win, "div#win", nil, { "x" })
	same(L.fbg, "div#win>div.fbg:0", nil, { "x", "y" })
	near(L.ls.x, L.list.x, "the list's scroll area at the list's left edge")
	same(L.top, "div#win>div.top:3", nil, { "x", "y", "h" })
	same(L.bot, "div#win>div.bot:4", nil, { "x", "h" })
	near(L.pop.btnH, D["div#bAb"].h, "the popup's button height (the mock's)")
	local pop = B.states.default.popup
	near(L.pop.y, pop["div#pop"].y, "popup y")
	near(L.pop.w, pop["div#pop"].w, "popup w")
	near(2 + L.pop.padX, pop["div#popt"].x - pop["div#pop"].x, "popup text x")
	near(L.pop.y + 2 + L.pop.padT, pop["div#popt"].y, "popup text y")
	near(L.pop.btnW, pop["span#pyes"].w, "popup button w")
	near((L.pop.w - 2 * L.pop.btnW - L.pop.gap) / 2, pop["span#pyes"].x - pop["div#pop"].x, "Accept x")
	near(pop["span#pno"].x - pop["span#pyes"].x - L.pop.btnW, L.pop.gap, "popup gap")
	near(L.corner.out, D["div#win>div.page:2"].x - D["div#win>div.page:2>i.cg.tl:0"].x, "corner guard 1 outside")
	near(L.corner.size, D["div#win>div.page:2>i.cg.tl:0"].w, "corner guard size")
	-- the page's pads: the page review's "Even 16" and "Compact" (14 Dec 2026), not the mock's
	T.eq(L.ps.padL, 16, "page content 16 in")
	T.eq(L.ps.padR, 16, "and 16 from the right")
	T.eq(L.ps.padT, 13, "page content inset from the page's top")
	near(L.ps.contentW, L.ps.w - 32, "page content width")
	near(L.row.wScroll, L.ls.w - L.thumb.w, "row width beside the thumb")
	near(L.row.h, D["div#ls>div.row.zh.on:0"].h, "row pitch")
end)

-- The panes build (BUILD-BRIEF section 1) on today's frame: flush sections, one 3.4 seam centred on each line.
T.test("sections: the page, strip and footer meet with one seam between each pair", function()
	local L = live()
	local S, w = L.sec, L.sec.seam
	local E = 1e-6
	T.near(w, 3.4, E, "seam width")
	T.near(S.b0, L.bot.y, E, "the footer ends on the bottom lip")
	-- the list's scroll area inside the list
	T.near(L.ls.w, L.list.w, E, "list scroll area: side to side")
	T.near(L.ls.y, L.list.y, E, "list scroll area: from the pane's very top (the first heading flush: the user, 23 Dec 2026)")
	T.near(L.ls.h, L.list.h - 2, E, "list scroll area: 2 at the foot")
	-- the page: C1 to the right edge, down to its button bar, flush (round 39 "One bar": no seam between); the bar
	-- down to the panes' foot
	T.near(L.page.x, S.c1 + w / 2, E, "page x at the seam")
	T.near(L.page.x + L.page.w, S.xr, E, "page right edge")
	T.near(L.page.y + L.page.h, L.strip.y, E, "the bar flush under the page")
	T.near(L.strip.y + L.strip.h, S.bot, E, "strip foot")
	T.near(L.strip.h, 19, E, "the bar's height (round 39)")
	T.near(L.strip.x, L.page.x, E, "strip x")
	T.near(L.strip.w, L.page.w, E, "strip width")
	T.near(L.ps.x, L.page.x, E, "page scroll area x")
	T.near(L.ps.h, L.page.h - 8, E, "page scroll area ends 8 above the bar")
	T.near(L.ps.w, L.page.w - 2, E, "page scroll area: inset 2 on the right")
	T.near(L.ps.contentW, L.ps.w - L.ps.padL - L.ps.padR, E, "page content width (the bar in the right margin)")
	-- the footer (F6 "Inlaid in the lip"): the footer seam, then 13.6 to the bottom lip; the bar's channel under the
	-- seam, resting on the lip, its notch's point at the crest's left point, the crest flush with the right claw
	T.near(L.foot.y, S.bot + w, E, "footer under its seam")
	T.near(L.foot.y, S.foot, E)
	T.near(L.foot.h, 10, E, "footer height: the XP bar's (14 Dec 2026)")
	T.near(L.foot.y + L.foot.h, S.b0, E, "footer foot")
	T.near(L.foot.x, S.xl, E)
	local P, K, Wl = L.xpf.fill, L.xpf.crest, L.xpf.well
	-- the rebuild (13 Dec 2026): the bar fills the footer's section, the fill flush to its border (the intervals
	-- round 3, the user's pick; it was seated 2 px in)
	T.near(Wl.y, S.foot, E, "the channel under the footer seam")
	T.near(Wl.y + Wl.h, S.b0, E, "the channel down to the lip")
	-- the game's XP bar's look (14 Dec 2026, H1 + N1): its height, centred in the section, from the frame's left edge
	-- to C2; no crest
	T.near(P.f, 10, E, "the game's bar height (18 px)")
	T.near(P.y + P.f / 2, Wl.y + Wl.h / 2, E, "the bar centred in the section")
	T.near(K.y, P.y + P.f / 2, E, "the centre line")
	T.near(P.x, S.xl, E, "the fill from the frame's left edge")
	T.near(P.x + P.bw, K.x, E, "the bar to its end")
	T.eq(L.xpf.segs, 20, "the game's twenty segments")
	T.eq(L.xpf.open, nil, "one place, open or shut")
	T.near(K.x, S.c2, E, "the bar's end on C2")
	-- the buttons: one bar, the strip's thirds edge to edge, its whole height; no Close
	local Bt = L.buttons
	T.eq(Bt.close, nil, "Close is dropped")
	T.near(Bt.y, L.strip.y, E, "the bar's top")
	T.near(Bt.h, L.strip.h, E, "its height")
	T.near(Bt.abandon.x, L.strip.x, E, "Abandon from the bar's left end")
	T.near(Bt.track.x, Bt.abandon.x + Bt.abandon.w, E, "Track joined to it")
	T.near(Bt.share.x, Bt.track.x + Bt.track.w, E, "Share joined to Track")
	T.near(Bt.share.x + Bt.share.w, L.strip.x + L.strip.w, E, "Share to the right end")
	T.near(Bt.track.w, L.strip.w / 3, E, "thirds")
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
	near(w, L.win.w, "window width at k " .. k)
	near(h, L.mm.height, "window height at k " .. k)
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
	at(F.cog, L.cog, "cog")
	at(F.close, L.close, "close box")
	at(F.footer, L.foot, "footer")
	at(F.pageStrip, L.strip, "button strip")
	for _, key in ipairs({ "abandon", "track", "share" }) do
		local b = L.buttons[key]
		at(F[key], { x = b.x, y = L.buttons.y, w = b.w, h = L.buttons.h }, key)
	end
	local S, w = L.sec, L.sec.seam
	local foot = L.head.y + L.head.cap + L.head.line
	at(F.seamParts[1], { x = S.c1 - w / 2, y = foot, w = w, h = S.bot - foot }, "C1 seam, under the headers' row")
	at(F.headJoin, { x = S.c1 - w / 2, y = L.head.y, w = w, h = foot - L.head.y }, "the headers' join over C1")
	at(F.seamParts[2], { x = S.xl - L.xpf.tuck, y = S.bot, w = S.c2 - S.xl + 2 * L.xpf.tuck, h = w }, "footer seam, under the border each side")
	T.eq(F.seamParts[3], nil, "no seam over the button bar (round 39)")
	T.eq(F.drawer:IsShown(), false, "the chain pane shut")
	return ns
end

T.test("the window places its frames at the Layout boxes (k = 1)", function()
	placed(nil, 1)
end)

T.test("any k keeps the window its size in units and every box where it was", function()
	local ns = placed(nil, 1.27)
	T.near(ns.frame:GetScale(), 1 / 1.27, 1e-9)
end)

-- Build 1 (header-ux round 2 on the panes mock P): one header component on each pane, the cog beside the close box.
T.test("pane headers: one component over each section's top, the panes under its foot, the cog beside the x", function()
	local L = live()
	local S, H, E = L.sec, L.head, 1e-6
	T.near(H.y, S.top, E, "the headers start where the sections do")
	T.near(H.cap + H.line, L.mm.head, E, "both headers L.mm.head high")
	T.near(H.mid, H.cap / 2, E, "items on the fill's middle")
	T.near(H.line, 2.22, E, "foot line 4 px")
	T.near(H.topLine + H.line, H.y, E, "Classic's top line just above the headers")
	-- the page's: from C1's seam to the right edge
	T.near(L.pageHead.x, S.c1 + S.seam / 2, E)
	T.near(L.pageHead.x + L.pageHead.w, S.xr, E)
	-- the tabs start past the book's ring
	T.ok(L.listHead.tabX > L.ring.x + L.ring.w, "tabs right of the ring")
	T.ok(L.ring.y + L.ring.h < H.y + H.cap + H.line, "the ring's hole ends above the list's body")
	-- the controls: 20 high (36 px), centred on the fill
	T.near(H.ctl, 20, E)
	-- the title bar's four: 30 px square (rounds 68 and 76, the user, 24 Dec 2026), 36 px from one to the next, on one row
	for i, b in ipairs({ L.cog, L.lock, L.mm.max, L.close }) do
		if b.w then
			T.near(b.w, 30 / 1.8, E, "box " .. i)
			T.near(b.h, b.w, E, "square " .. i)
		end
	end
	T.near(L.close.y + L.close.h / 2, 27 / 1.8, E, "on the middle of the bar, between its two gold lines")
	T.near(L.cog.y, L.close.y, 0.01, "on the x's rows")
	T.near(L.lock.y, L.close.y, 0.01, "the lock too")
end)
