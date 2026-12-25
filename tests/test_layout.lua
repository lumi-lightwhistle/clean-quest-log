-- layout: the boxes L.Arrange makes (Core/Layout/Arrange.lua) fit together: the frame, the panes, the seams, the title bar's
-- buttons, however the window is laid out; the built window's parts lie in them, at any k. What the popup, the page's corners and a
-- row still have of the approved picture is checked against its measured boxes (tests/fixtures/boxes.lua) to 0.5 units.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local D = B.states.default.boxes
local TOL = 0.5

local function near(a, b, what)
	T.near(a, b, TOL, what)
end

-- The boxes after PLAYER_LOGIN: what the window draws.
local function live()
	return T.Load({}).Layout
end

T.test("what is still the approved picture's: the popup, the page's corners, a row", function()
	local L = live()
	near(L.pop.btnH, D["div#bAb"].h, "the popup's button height (the mock's)")
	local pop = B.states.default.popup
	near(L.pop.w, pop["div#pop"].w, "popup w")
	near(2 + L.pop.padX, pop["div#popt"].x - pop["div#pop"].x, "popup text x")
	near(2 + L.pop.padT, pop["div#popt"].y - pop["div#pop"].y, "popup text y")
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
-- the popup one unit wider than the mock's
T.catches("pop = { w = 320", "pop = { w = 321")

-- Every way the window can be laid out, each from the one before it: { what it is, its boxes }.
local function ways()
	local L, i = live(), 0
	return function()
		i = i + 1
		if i > 16 then
			return
		end
		local n = i - 1
		local o = { side = n % 2 == 0 and "right" or "left", hidden = math.floor(n / 2) % 2 == 1, xp = math.floor(n / 4) % 2 == 0,
			chain = n < 8 and "near" or "far" }
		L.Arrange(o)
		return ("panel %s, list %s, XP bar %s, chain %s"):format(o.side, o.hidden and "hidden" or "shown", o.xp and "on" or "off", o.chain),
			L, o
	end
end

T.test("across and down: the frame, the map and the panel fill the window, however it is laid out", function()
	local E = 1e-6
	for way, L, o in ways() do
		local S, map, H = L.sec, L.mmBox.map, L.head
		local first, last = o.side == "right" and map or L.list, o.side == "right" and L.list or map
		if o.hidden then
			first, last = map, map
		else
			T.near(first.x + first.w + S.seam, last.x, E, way .. ": the map and the panel a seam apart")
			T.near(first.x + first.w + S.seam / 2, S.c1, E, way .. ": C1 between them")
		end
		T.near(first.x, S.xl, E, way .. ": from the frame's left edge")
		T.near(last.x + last.w, S.xr, E, way .. ": to its right")
		T.near(L.win.w - S.xr, S.xl, E, way .. ": the frame as wide on either side")
		T.near(map.y, H.y + H.cap + H.line, E, way .. ": the panes under the headers' row")
		T.near(map.y + map.h, S.bot, E, way .. ": down to their foot")
		T.near(L.win.h - L.win.foot, o.xp and L.foot.y + L.foot.h or S.bot, E, way .. ": the lip under the XP bar, else under the panes")
		T.near(L.close.x + L.close.w, L.win.w - 8.87, E, way .. ": the close box in the window's corner")
		local at = (o.side == "right") == (o.chain == "near") and map.x + map.w - L.wing.w or map.x
		T.near(L.wing.x, at, E, way .. ": the chain at its edge of the map")
		T.eq(L.wing.right, at > map.x, way .. ": and says which")
	end
end)
-- the seam counted twice
T.catches("panelX = S.xl, S.xl + map.w + S.seam", "panelX = S.xl, S.xl + map.w + 2 * S.seam")
-- without the XP bar the window keeps its room
T.catches("(L.foot.on and L.foot.y + L.foot.h or S.bot)", "(L.foot.y + L.foot.h)")
-- the chain by the panel whatever is picked
T.catches("W.right = right ~= far", "W.right = right")

T.test("sections: the page, strip and footer meet with one seam between each pair", function()
	local L = live()
	local S, w = L.sec, L.sec.seam
	local E = 1e-6
	T.near(w, 3.4, E, "seam width")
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
	-- the footer: the XP bar, under its seam, from one side of the frame to the other, on the lip
	T.near(L.foot.y, S.bot + w, E, "footer under its seam")
	T.near(L.foot.h, 10, E, "as high as the game's bar (18 px; 14 Dec 2026)")
	T.near(L.foot.y + L.foot.h, L.win.h - L.win.foot, E, "on the lip")
	T.near(L.foot.x, S.xl, E, "from the frame's left edge")
	T.near(L.foot.x + L.foot.w, S.xr, E, "to its right")
	T.eq(L.xpf.segs, 20, "the game's twenty segments")
	T.near(L.xpf.step * 20, L.foot.w, E, "a twentieth of the bar apart")
	-- the buttons: one bar, the strip's thirds edge to edge, its whole height; no Close
	local Bt = L.buttons
	T.eq(Bt.close, nil, "Close is dropped")
	for _, key in ipairs({ "abandon", "track", "share", "stepBack" }) do
		T.near(Bt[key].y, L.strip.y, E, key .. ": the bar's top")
		T.near(Bt[key].h, L.strip.h, E, key .. ": its height")
	end
	T.near(Bt.abandon.x, L.strip.x, E, "Abandon from the bar's left end")
	T.near(Bt.track.x, Bt.abandon.x + Bt.abandon.w, E, "Track joined to it")
	T.near(Bt.share.x, Bt.track.x + Bt.track.w, E, "Share joined to Track")
	T.near(Bt.share.x + Bt.share.w, L.strip.x + L.strip.w, E, "Share to the right end")
	T.near(Bt.track.w, L.strip.w / 3, E, "thirds")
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
	near(h, L.win.h, "window height at k " .. k)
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
		at(F[key], L.buttons[key], key)
	end
	local S, w = L.sec, L.sec.seam
	local foot = L.head.y + L.head.cap + L.head.line
	at(F.seamParts[1], { x = S.c1 - w / 2, y = foot, w = w, h = S.bot - foot }, "C1 seam, under the headers' row")
	at(F.headJoin, { x = S.c1 - w / 2, y = L.head.y, w = w, h = foot - L.head.y }, "the headers' join over C1")
	at(F.seamParts[2], { x = S.xl - L.xpf.tuck, y = S.bot, w = S.xr - S.xl + 2 * L.xpf.tuck, h = w }, "footer seam, under the border each side")
	T.eq(F.seamParts[3], nil, "no seam over the button bar (round 39)")
	T.eq(F.drawer:IsShown(), false, "the chain pane shut")
	return ns
end

T.test("any k keeps the window its size in units and every box where it was", function()
	local ns = placed(nil, 1.27)
	T.near(ns.frame:GetScale(), 1 / 1.27, 1e-9)
end)

-- Build 1 (header-ux round 2 on the panes mock P): one header component on each pane, the cog beside the close box.
T.test("pane headers: one component over each section's top, the panes under its foot, the cog beside the x", function()
	local L = live()
	local H, E = L.head, 1e-6
	T.near(H.y, L.mmBox.band.y, E, "level with the band over the map: its top")
	T.near(H.cap + H.line, L.mmBox.band.h, E, "and its foot")
	T.near(H.cap, L.mm.crumb.bar * L.mm.crumb.scale, E, "the crumbs' bar flush in the fill")
	T.near(H.mid, H.cap / 2, E, "items on the fill's middle")
	T.near(H.line, 2.22, E, "foot line 4 px")
	T.near(H.topLine + H.line, H.y, E, "Classic's top line just above the headers")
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
