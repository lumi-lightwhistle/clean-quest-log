-- theme: the window's frame and its XP bar. The painted Default theme (Full / Trimmed, T1) went at the user's word
-- (13 Dec 2026): an old save's theme fields are dropped and Classic is drawn; the XP bar FINAL rebuilt to fill the
-- footer's section (the channel the whole section, the fill flush to its border, the crest's centre on C2's, the marks'
-- teeth in whole pixels); the ring and the headers on Classic's lines; and the TGAs the bar names.
local function open(db, cdb)
	T.MockLog()
	T.FakeQuestie()
	local c = cdb or {}
	c.selected = c.selected or 6184
	local ns = T.Load({ db = db, cdb = c })
	ns.Show()
	WOW.RunTimers()
	return ns
end

local function rel(region, f)
	local wl, wt = WOW.AbsRect(f)
	local l, t, r, b = WOW.AbsRect(region)
	return l - wl, wt - t, r - l, t - b
end

local function shown(r)
	return r:IsShown() and (r:GetParent() == nil or r:GetParent():IsVisible())
end

----------------------------------------
T.test("an old save's painted theme is dropped: Classic's frame, the NineSlice, the inlaid bar", function()
	for _, db in ipairs({ {}, { theme = "default", themeDetail = "trimmed" }, { theme = "nope", themeDetail = 3 } }) do
		local ns = open(db)
		T.eq(CleanQuestLogDB.theme, nil, "no theme field")
		T.eq(CleanQuestLogDB.themeDetail, nil, "no detail field")
		T.ok(ns.frame.NineSlice:IsShown(), "the template's frame")
		T.ok(ns.F.headTopLine:IsShown(), "Classic's top line over the headers")
		T.ok(shown(ns.F.xpf.root), "the inlaid bar")
		T.ok(ns.F.xpf.top:GetFrameLevel() > ns.F.seams:GetFrameLevel(), "the bar's frame lines over the footer seam")
	end
end)

T.test("the bar in the game's XP bar's look: its height, centred, to C2, twenty dividers, the whole footer", function()
	local ns = open({}, { drawerWant = false })
	local F, f, L = ns.F, ns.frame, ns.Layout
	local S, X, P, Wl = L.sec, L.xpf, L.xpf.fill, L.xpf.well
	local Y = F.xpf
	T.near(Wl.y, S.foot, 1e-6, "the section under the footer seam")
	T.near(P.x, S.xl, 1e-6, "from the frame's left edge")
	T.near(P.f, 10, 1e-6, "the game's height: its 18 px fill (14 Dec 2026)")
	T.near(P.y, Wl.y, 1e-6, "the whole section")
	T.near(P.x + P.bw, X.crest.x, 1e-6, "to its end")
	T.near(X.crest.x, S.c2, 1e-6, "its end on C2")
	local x, y, w, h = rel(Y.channel, f)
	local k = L.xpf.tuck
	T.ok(k > 0, "the bar runs under the window's border")
	T.near(x, P.x - k, 0.01, "channel u: tucked under the border")
	T.near(y, P.y, 0.01, "channel v")
	T.near(w, P.bw + 2 * k, 0.01, "channel the bar's length, tucked both ends")
	local sx, _, sw = rel(F.seamParts[2], f)
	T.near(sx, L.sec.xl - k, 0.01, "the footer seam runs under the border on the left")
	T.near(sx + sw, L.sec.c2 + k, 0.01, "and on the right, past the bar's end")
	T.near(h, P.f, 0.01, "channel the bar's height")
	T.eq(Y.crest, nil, "no crest (the user, 14 Dec 2026)")
	T.eq(Y.dia, nil, "no diamond")
	ns.SetDrawer(true)
	T.same({ rel(Y.channel, f) }, { x, y, w, h }, "open: the bar where it was")
	ns.SetDrawer(false)
	-- the dividers (N1's twenty, D4's bronze): 5 px wide, from the seam's bronze over the bar to the lip's under it
	ns.SetXPDividers("posts")
	T.eq(X.segs, 20, "the game's twenty")
	T.eq(#Y.posts, X.segs - 1, "segs - 1 dividers")
	local px = ns.XPPixel()
	for i, post in ipairs(Y.posts) do
		local dx, dy, dw, dh = rel(post, f)
		T.near(dx + dw / 2, P.x + P.bw * i / X.segs, 1e-6, "divider " .. i .. " on its segment's end")
		T.near(dw, 5 * px, 1e-6, "five pixels")
		T.near(dy, P.y - 2 * px, 1e-6, "from the seam's bronze, 2 px over the bar")
		T.near(dy + dh, P.y + P.f + 3 * px, 1e-6, "to the lip's, 3 px under it")
		T.ok(post._texture:find("xp_divider$"), "our bronze divider")
		T.eq(post:GetParent(), Y.top, "over the fill and the seam")
		T.ok(post:IsShown(), "posts picked")
		T.eq(Y.lines[i][1]:IsShown() or Y.lines[i][2]:IsShown(), false, "no hairlines with the posts")
	end
	-- hairlines (db.xpDividers "lines", the default): a dark screen pixel on the segment's end and a light one
	-- after it, over the fill's rows only; no posts
	ns.SetXPDividers("lines")
	for i, post in ipairs(Y.posts) do
		local dark, lit = Y.lines[i][1], Y.lines[i][2]
		T.eq(post:IsShown(), false, "no post " .. i)
		T.ok(dark:IsShown() and lit:IsShown(), "hairline " .. i)
		local dx, dy, dw, dh = rel(dark, f)
		local lx, ly, lw, lh = rel(lit, f)
		T.near(dx + dw / 2, P.x + P.bw * i / X.segs, 1e-6, "the dark pixel on segment " .. i .. "'s end")
		T.near(lx, dx + dw, 1e-6, "the light one right after it")
		T.near(dw, px, 1e-6, "a screen pixel")
		T.near(lw, px, 1e-6)
		T.near(dy, P.y, 1e-6, "over the fill's rows only")
		T.near(dh, P.f, 1e-6)
		T.near(ly, P.y, 1e-6)
		T.near(lh, P.f, 1e-6)
		T.eq(dark:GetParent(), Y.top, "over the fill")
	end
	ns.SetXPDividers("posts")
	T.ok(Y.posts[1]:IsShown() and not Y.lines[1][1]:IsShown(), "posts again")
	-- the bar fills the footer section: the seam on its top, its foot on the lip, no gap (the user, 14 Dec 2026)
	T.near(P.y, S.foot, 1e-6, "under the footer seam")
	T.near(P.y + P.f, S.b0, 1e-6, "on the lip")
	T.near(Wl.h, P.f, 1e-6, "the section the bar's height")
end)

-- The footer has no plate of its own (CO6, A12): the bar's opaque channel, over it, covers it whole at any width,
-- height and scale; the bar off, the footer hides.
T.test("the footer: no plate; the bar's channel covers it whole, at any size; the bar off, no footer", function()
	local ns = open()
	local F = ns.F
	local function covered(what)
		local fl, ft, fr, fb = WOW.AbsRect(F.footer)
		local cl, ct, cr, cb = WOW.AbsRect(F.xpf.channel)
		T.ok(cl <= fl + 1e-6 and cr >= fr - 1e-6 and ct >= ft - 1e-6 and cb <= fb + 1e-6, what .. ": covered whole")
		T.eq(F.xpf.channel._colorTex[4], 1, what .. ": opaque")
		T.ok(F.xpf.root:GetFrameLevel() > F.footer:GetFrameLevel(), what .. ": over it")
	end
	for _, r in ipairs({ F.footer:GetRegions() }) do
		T.ok(false, "a region of the footer's own: " .. tostring(r:GetObjectType()))
	end
	covered("at first")
	ns.SetScale(120)
	covered("at 120 %")
	ns.SetMapSide("left")
	covered("the log on the left")
	ns.SetXPShow(false)
	T.eq(F.footer:IsShown(), false, "the bar off: no footer")
	ns.SetXPShow(true)
	T.ok(F.footer:IsShown() and shown(F.xpf.root), "on again: the footer and its bar")
	covered("on again")
end)

T.test("the TGAs the bar names exist and are powers of two", function()
	local names = {}
	for _, n in ipairs({ "xp_stone60", "xp_bar", "xp_divider" }) do
		names[n] = true
	end
	local function pow2(n)
		return n >= 1 and n <= 2048 and math.floor(math.log(n) / math.log(2) + 0.5) == math.log(n) / math.log(2)
	end
	for n in pairs(names) do
		local fh = io.open(CQL_ROOT .. "/Media/Themes/default/" .. n .. ".tga", "rb")
		T.ok(fh, n .. ".tga exists")
		if fh then
			local hdr = fh:read(18)
			fh:close()
			local w = hdr:byte(13) + hdr:byte(14) * 256
			local h = hdr:byte(15) + hdr:byte(16) * 256
			T.ok(pow2(w) and pow2(h), n .. " is " .. w .. "x" .. h)
		end
	end
end)

----------------------------------------
-- The painted bar in the window (the rules are tests/test_xp.lua's)
----------------------------------------
local function rect(r)
	local l, t, rr, b = WOW.AbsRect(r)
	return l, t, rr - l, t - b
end

T.test("the bar: fills from the model, the feather join, the glass light, the hit areas and their tooltips", function()
	local ns = open()
	local Y, P = ns.F.xpf, ns.Layout.xpf.fill
	local o = Y.d
	local BAR = ns.MEDIA .. "Themes\\default\\xp_bar"
	T.ok(o and not o.capped, "drawn from the model")
	T.ok(o.r > o.c and o.c > 0, "the mock log: earned and ready XP")
	local fl, ft = rect(ns.frame)
	local u = ns.U(1)
	local k = ns.Layout.xpf.tuck
	local j = o.join
	T.ok(j, "a feather join")
	-- earned: the rested blue on our own tube texture, from under the window's border, on under the join to its end
	local el, et, ew, eh = rect(Y.earned)
	T.near(el - fl, (P.x - k) * u, 0.01, "earned from under the window's border: no end of its own")
	T.near(ft - et, P.y * u, 0.01, "at the fill's top")
	T.near(ew, (j.x1 + k) * u, 0.01, "earned runs on under the join to its end")
	T.near(eh, P.f * u, 0.01, "fill height")
	T.eq(Y.earned:GetTexture(), BAR, "CQL's own tube texture")
	T.same({ Y.earned:GetVertexColor() }, { ns.C.xpfEarned[1], ns.C.xpfEarned[2], ns.C.xpfEarned[3], 1 }, "rested blue")
	-- the join: the ready part's texture and colour fading in from nothing, 24 screen px centred on the earned end
	local px = ns.XPPixel()
	T.near(j.x1 - j.x0, ns.Layout.xpf.feather * px, 1e-6, "24 screen pixels")
	T.near((j.x0 + j.x1) / 2, o.c, 1e-6, "centred on the earned part's end")
	local jl, _, jw, jh = rect(Y.join)
	T.near(jl - fl, (P.x + j.x0) * u, 0.01, "join x")
	T.near(jw, (j.x1 - j.x0) * u, 0.01, "join w")
	T.near(jh, P.f * u, 0.01, "join h")
	T.eq(Y.join:GetTexture(), BAR)
	local gr = Y.join._calls.SetGradient
	T.eq(gr[1], "HORIZONTAL", "a left-to-right fade")
	T.same({ gr[2].r, gr[2].g, gr[2].b, gr[2].a }, { ns.C.xpfIce[1], ns.C.xpfIce[2], ns.C.xpfIce[3], 0 }, "from clear")
	T.same({ gr[3].r, gr[3].g, gr[3].b, gr[3].a }, { ns.C.xpfIce[1], ns.C.xpfIce[2], ns.C.xpfIce[3], 1 }, "to ice")
	-- ready: ice, from where the join is whole to its end
	T.ok(Y.ready:IsShown(), "ready XP shown")
	local rl, rt, rw, rh = rect(Y.ready)
	T.near(rl - fl, (P.x + j.x1) * u, 0.01, "ready from the join's end")
	T.near(rw, (o.r - j.x1) * u, 0.01, "to r")
	T.eq(Y.ready:GetTexture(), BAR)
	T.same({ Y.ready:GetVertexColor() }, { ns.C.xpfIce[1], ns.C.xpfIce[2], ns.C.xpfIce[3], 1 }, "ice")
	-- the glass top light: still, white, ADD, a pixel under the fill's top, 4 pixels, fading down, over the whole fill
	local G = ns.Layout.xpf.glass
	local gl, gt, gw, gh = rect(Y.glass)
	T.near(gl - fl, (P.x - k) * u, 0.01, "glass from under the border")
	T.near(gw, (o.r + k) * u, 0.01, "to the fill's end")
	T.near(ft - gt, (P.y + G.y * px) * u, 0.01, "a pixel under the fill's top")
	T.near(gh, G.h * px * u, 0.01, "four pixels")
	T.eq(Y.glass._calls.SetBlendMode[1], "ADD")
	local vg = Y.glass._calls.SetGradient
	T.eq(vg[1], "VERTICAL")
	T.eq(vg[2].a, 0, "clear at its foot")
	T.eq(vg[3].a, ns.C.xpfGlass[4], "lit at its top")
	-- nothing moves: no OnUpdate on the bar, no selected quest's part
	T.eq(Y.fx, nil, "no motion frame")
	for _, gone in ipairs({ "ghost", "dash", "selHit", "glint", "sparkL", "sparkR", "purple", "blue" }) do
		T.eq(Y[gone], nil, "no " .. gone)
	end
	-- the hit areas
	local hl, ht, hw, hh = rect(Y.readyHit)
	T.ok(Y.readyHit:IsShown(), "the ready hit frame shows")
	T.near(hl - fl, (P.x + o.c) * u, 0.01, "hit x: the ready part's start")
	T.near(ht, rt, 0.01, "hit y")
	T.near(hw, (o.r - o.c) * u, 0.01, "hit w")
	T.near(hh, rh, 0.01, "hit h")
	T.ok(Y.hit:GetFrameLevel() > Y.top:GetFrameLevel(), "the hit frame over the frame lines")
	T.eq(Y.top:GetFrameLevel(), ns.frame:GetFrameLevel() + 22, "the frame lines over the seams and the frame (F6)")
	T.ok(Y.top:GetFrameLevel() > ns.F.seams:GetFrameLevel())
	T.eq(Y.readyHit:IsMouseEnabled(), false, "one owner: the ready segment is a box, the bar's hit frame takes the mouse")
	-- T1: one tooltip, lit by the part under the pointer, the same whatever is selected
	local function kind()
		for _, l in ipairs(WOW.tooltip.lines) do
			if (l.text or ""):find("of level", 1, true) then
				return "cur"
			end
		end
		return "ready"
	end
	T.HoverXP(ns, Y.hit, Y.readyHit, function()
		return kind() == "ready" and "ready" or "bar"
	end)
	T.eq(WOW.tooltip.lines[1].text, "Level " .. ns.M.player.level, "one tooltip: it starts with the level")
	for _, l in ipairs(WOW.tooltip.lines) do
		T.ok(not (l.text or ""):find("Selected", 1, true), "no selected quest's row")
	end
	local function at(x)
		WOW.cursorX = x * Y.hit:GetEffectiveScale()
		WOW.RunScript(Y.hit, "OnUpdate", 0.01)
	end
	WOW.RunScript(Y.hit, "OnEnter")
	at(Y.readyHit:GetLeft() - ns.U(5))
	T.eq(kind(), "cur", "over the earned part: earned")
	-- R4: the centre text only while the pointer is on the bar, with no plate (the user, 12 Dec); just the numbers
	T.eq(Y.text:GetText(), "|cffffffff7,802 / 187,900|r", "centre text: the numbers alone")
	T.ok(Y.text:IsShown(), "on the bar: the text")
	T.eq(Y.plate, nil, "no plate under it")
	WOW.RunScript(Y.hit, "OnLeave")
	WOW.cursorX = nil
	T.eq(Y.text:IsShown(), false, "off the bar: no text")
	ns.RenderXPF()
	T.eq(Y.text:IsShown(), false, "a render keeps it hidden")
	-- selecting another quest changes nothing on the bar (it no longer redraws on a selection)
	local before = { rect(Y.ready) }
	for _, q in ipairs(ns.M.quests) do
		if q.id ~= ns.S.sel then
			ns.SelectQuest(q.id)
			break
		end
	end
	T.same({ rect(Y.ready) }, before, "the ready part where it was")
	T.ok(Y.hit:IsVisible() and Y.readyHit:IsVisible(), "the bar's hit areas take the mouse")
end)

T.test("the XP tooltip: the bar and rule as wide as the text column, a darker backing under it, gone with it", function()
	local ns = open()
	local Y = ns.F.xpf
	local set, col = {}, 250
	local lines = {}
	for i = 1, 12 do
		local fs = CreateFrame("Frame")
		fs.GetLeft = function() return 20 end
		fs.SetText = function(_, s) set[i] = s end
		_G["GameTooltipTextLeft" .. i], lines[i] = fs, "GameTooltipTextLeft" .. i
	end
	GameTooltipTextRight1 = { GetRight = function() return 20 + col end }
	local function widths(s)
		local w = 0
		for n in s:gmatch("|T[^:]+:%d+:(%d+):") do
			w = w + tonumber(n)
		end
		return w
	end
	WOW.RunScript(Y.hit, "OnEnter")
	local drawn = 0
	for i, s in pairs(set) do
		T.eq(widths(s), col, "line " .. i .. ": the column's width")
		drawn = drawn + 1
	end
	T.eq(drawn, 2, "the mini bar and the rule")
	local b = ns.F.xpTipBack
	T.ok(b and b:IsShown(), "the darker backing")
	T.eq(b:GetFrameLevel(), math.max(0, GameTooltip:GetFrameLevel() - 1), "under the tooltip")
	WOW.RunScript(Y.hit, "OnLeave")
	T.eq(b:IsShown(), false, "gone with the pointer")
	-- the window shut under the pointer: the bar hides with no leave
	set, col = {}, 100
	WOW.RunScript(Y.hit, "OnEnter")
	T.eq(next(set), nil, "a column no wider than the bar's least: left as added")
	T.ok(b:IsShown())
	WOW.RunScript(Y.hit, "OnHide")
	T.eq(b:IsShown(), false, "gone with the bar")
	for _, name in ipairs(lines) do
		_G[name] = nil
	end
	GameTooltipTextRight1 = nil
end)

T.test("square ends: a little XP shows at once, flush with the left edge, and grows (no end clamp)", function()
	local ns = open()
	local Y, P = ns.F.xpf, ns.Layout.xpf.fill
	local px = ns.XPPixel()
	local function width(xp)
		WOW.player.xp = xp
		WOW.Fire("PLAYER_XP_UPDATE", "player")
		WOW.Advance(2)
		T.eq(ns.M.player.xp, xp, "the model took it")
		T.ok(Y.earned:IsShown(), xp .. " XP: the earned part shows")
		local k = ns.Layout.xpf.tuck
		T.near(rel(Y.earned, ns.frame), P.x - k, 1e-6, "from under the window's border")
		local _, _, w = rel(Y.earned, ns.frame)
		-- the earned part runs on under the feather join (if any) to its end
		T.near(w - k, Y.d.join and Y.d.join.x1 or Y.d.c, 1e-6, xp .. " XP: to the join's end")
		return Y.d.c
	end
	T.near(width(1), px, 1e-6, "1 XP: one screen pixel (it was half the fill's height)")
	T.near(width(2), px, 1e-6, "2 XP: still the one pixel")
	local max = WOW.player.max
	local w = width(math.floor(max / 100))
	T.near(w, Y.bw * math.floor(max / 100) / max, 1e-6, "1 %: its own share of the bar")
	T.ok(width(math.floor(max / 50)) > w, "and more XP draws more")
end)

T.test("the bar live: ready to level turns it green; the hand-in and level-up clear it", function()
	local ns = open()
	local Y = ns.F.xpf
	local ready = {}
	for _, q in ipairs(ns.M.quests) do
		if q.ready then
			ready[#ready + 1] = q.id
		end
	end
	T.ok(#ready > 0, "the mock log has ready quests")
	local r0 = Y.d.r
	T.eq(Y.d.R, ns.M.readyXP, "every ready quest in the ready part")
	-- short of the level: the ready part and its join ice
	WOW.player.xp = WOW.player.max - ns.M.readyXP - 500
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Advance(2)
	T.eq(Y.d.levelUp, false, "ready XP alone does not level you")
	T.eq(Y.ready:GetVertexColor(), ns.C.xpfIce[1], "the ready part ice")
	T.ok(r0 ~= Y.d.r, "the bar follows the XP")
	WOW.player.xp = WOW.player.max - ns.M.readyXP + 100
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Advance(2)
	local o = Y.d
	T.eq(o.levelUp, true, "ready XP levels you")
	local gr, gn, gb = Y.ready:GetVertexColor()
	T.same({ gr, gn, gb }, { ns.C.xpfGreen[1], ns.C.xpfGreen[2], ns.C.xpfGreen[3] }, "the ready fill turns lime")
	local jg = Y.join._calls.SetGradient
	T.same({ jg[3].r, jg[3].g, jg[3].b }, { ns.C.xpfGreen[1], ns.C.xpfGreen[2], ns.C.xpfGreen[3] }, "the join fades to lime")
	T.ok(Y.join:IsShown(), "the join still there")
	-- turn them all in: level 57, 100 XP in
	for _, id in ipairs(ready) do
		WOW.RemoveQuest(id, true)
	end
	WOW.player.level = WOW.player.level + 1
	WOW.player.xp = 100
	WOW.Fire("QUEST_TURNED_IN", ready[1], 0, 0)
	WOW.Fire("PLAYER_LEVEL_UP", WOW.player.level)
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.Advance(2)
	o = Y.d
	T.eq(ns.M.readyXP, 0, "nothing ready")
	T.eq(o.levelUp, false)
	T.eq(Y.ready:IsShown(), false, "no ready fill")
	T.eq(Y.join:IsShown(), false, "no join with nothing ready")
	T.eq(Y.readyHit:IsShown(), false, "no ready hit area")
	local _, _, ew = rel(Y.earned, ns.frame)
	T.near(ew, o.c + ns.Layout.xpf.tuck, 1e-6, "earned ends at its own end")
	local _, _, gw = rel(Y.glass, ns.frame)
	T.near(gw, o.c + ns.Layout.xpf.tuck, 1e-6, "the glass over the earned part only")
	T.ok(Y.text:GetText():find("100 / ", 1, true), "the new level's numbers")
end)

-- Build 1: the list's header runs under the portrait ring. The stand-in's ButtonFrameTemplate has no NineSlice pieces,
-- so this test gives it the portrait corner the client's PortraitFrameTemplate layout makes (OVERLAY, -13, 16).
-- Build 1: the list's header runs under the portrait ring. The stand-in's ButtonFrameTemplate has no NineSlice pieces,
-- so this test gives it the portrait corner the client's PortraitFrameTemplate layout makes (OVERLAY, -13, 16).
T.test("the ring over the list's header: the book cut to the hole, Classic's corner and gild lifted", function()
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ noLogin = true, cdb = { selected = 6184 } })
	local real = CreateFrame
	CreateFrame = function(kind, name, parent, template, ...)
		local fr = real(kind, name, parent, template, ...)
		if template == "ButtonFrameTemplate" then
			local c = fr.NineSlice:CreateTexture(nil, "OVERLAY")
			c:SetPoint("TOPLEFT", fr.NineSlice, "TOPLEFT", -13, 16)
			c:SetSize(84, 84)
			fr.NineSlice.TopLeftCorner = c
		end
		return fr
	end
	WOW.Fire("PLAYER_LOGIN")
	CreateFrame = real
	ns.Show()
	local F, f, L = ns.F, ns.frame, ns.Layout
	local corner = f.NineSlice.TopLeftCorner
	T.eq(corner:GetParent(), F.ringMetal, "the corner over the header")
	T.eq(F.gildCorner:GetParent(), F.ringMetal, "its gild with it")
	T.eq(select(1, corner:GetDrawLayer()), "OVERLAY", "its layer kept")
	T.eq(F.book:GetParent(), F.ring, "the book over the header")
	local L0 = f:GetFrameLevel()
	T.eq(F.ring:GetFrameLevel(), L0 + 26, "over the window's border")
	T.eq(F.ringMetal:GetFrameLevel(), L0 + 27, "the corner over the book")
	T.ok(F.listHead:GetFrameLevel() < F.ring:GetFrameLevel(), "the header under them")
	T.ok(F.seams:GetFrameLevel() < f.NineSlice:GetFrameLevel(), "the seams under the window's border")
	T.ok(f.NineSlice:GetFrameLevel() < F.ring:GetFrameLevel(), "the ring over the border")
	T.ok(F.xpf.top:GetFrameLevel() < f.NineSlice:GetFrameLevel(), "the bar's dividers and text under the border")
	local function maskAt(b, what)
		local x, y, w, h = rel(F.bookMask, f)
		T.near(x, b.x, 0.01, what .. " x")
		T.near(y, b.y, 0.01, what .. " y")
		T.near(w, b.w, 0.01, what .. " w")
		T.near(h, b.h, 0.01, what .. " h")
	end
	maskAt(L.ring, "the ring")
	T.ok(F.ringMetal:IsShown() and F.headTopLine:IsShown(), "the corner and the top line")
	T.ok(F.ring:IsShown(), "the book shows")
end)

T.test("the list's header: one centre line for every item, tabs from the top, the fold button under the close box", function()
	local ns = open({}, { drawerWant = true })
	local F, L = ns.F, ns.Layout
	local H = L.head
	-- an item's vertical centre, units down from its header's top (text: its capitals' centre, the ink drop taken off)
	local function mid(region, head)
		local _, t = WOW.AbsRect(head)
		local _, rt, _, rb = WOW.AbsRect(region)
		local drop = 0
		if region:GetObjectType() == "FontString" then
			drop = H.ink * select(2, region:GetFont()) / L.k
		end
		return (t - (rt + rb) / 2) / L.k - drop
	end
	local function check(want, what)
		local items = {
			{ F.all.label, F.listHead }, { F.all.count, F.listHead },
			{ F.ready.label, F.listHead }, { F.search, F.listHead }, { F.searchBtn, F.listHead }, { F.fold, F.listHead },
		}
		for i, it in ipairs(items) do
			T.near(mid(it[1], it[2]), want, 0.01, what .. ": item " .. i .. " on the line")
		end
		for _, b in ipairs({ { F.all, F.listHead }, { F.ready, F.listHead } }) do
			local _, bt = WOW.AbsRect(b[1])
			local _, ht = WOW.AbsRect(b[2])
			T.near(bt, ht, 0.001, what .. ": a tab hangs from the header's top (its underline on the foot line)")
		end
	end
	check(H.mid, "Classic")
	-- the same inset at both ends of every header
	local function inset(region, head, side)
		local hl, _, hr = WOW.AbsRect(head)
		local l, _, r = WOW.AbsRect(region)
		return (side == "left" and (l - hl) or (hr - r)) / L.k
	end
	-- the fold button under the close box: its right edge the close box's face's (the user, 14 Dec 2026)
	local X = L.close
	T.near(inset(F.fold, F.listHead, "right"), L.listHead.x + L.listHead.w - (X.x + X.w - X.rim), 0.01, "the fold button")
end)
