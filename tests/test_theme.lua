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

-- The knots are a list of textures: all shown / none shown.
local function knots(ns, on)
	for _, t in ipairs(ns.F.knots) do
		if t:IsShown() ~= on then
			return false
		end
	end
	return #ns.F.knots > 0
end

------------------------------------------------------------------------------------------------------------------------
T.test("an old save's painted theme is dropped: Classic's frame, the NineSlice and the knots, the inlaid bar", function()
	for _, db in ipairs({ {}, { theme = "default", themeDetail = "trimmed" }, { theme = "nope", themeDetail = 3 } }) do
		local ns = open(db)
		T.eq(CleanQuestLogDB.theme, nil, "no theme field")
		T.eq(CleanQuestLogDB.themeDetail, nil, "no detail field")
		T.ok(ns.frame.NineSlice:IsShown(), "the template's frame")
		T.ok(knots(ns, true), "knots")
		T.ok(ns.F.headTopLine:IsShown(), "Classic's top line over the headers")
		T.ok(shown(ns.F.xpf.root), "the inlaid bar")
		T.eq(shown(ns.F.xp.bar), false, "classic's old bar hidden")
		T.ok(ns.F.xpf.top:GetFrameLevel() > ns.F.seams:GetFrameLevel(), "the crest over the footer seam")
	end
end)

T.test("the bar fills the footer's section: the channel, the fill flush in it, the crest on C2, the marks", function()
	local ns = open({}, { drawerWant = false })
	local F, f, L = ns.F, ns.frame, ns.Layout
	local S, X, P, Wl = L.sec, L.xpf, L.xpf.fill, L.xpf.well
	local Y = F.xpf
	-- the section: under the footer seam down to the lip, from the frame's left edge
	T.near(Wl.y, S.foot, 1e-6, "the well under the footer seam")
	T.near(Wl.y + Wl.h, S.b0, 1e-6, "down to the lip")
	T.near(P.x, S.xl, 1e-6, "from the frame's left edge")
	-- flush to the border (the intervals round 3, the user's pick, 13 Dec): no dark band above or below
	T.eq(Wl.pad, 0, "flush")
	T.near(P.y, Wl.y, 1e-6, "the fill from the seam")
	T.near(P.y + P.f, Wl.y + Wl.h, 1e-6, "down to the lip")
	T.near(X.crest.x, S.c2, 1e-6, "the crest's centre on C2's")
	-- one screen pixel under the section's middle, so its points' lit rim lines up with the bar's centre
	T.near(X.crest.y, Wl.y + Wl.h / 2 + 1 / 1.8, 0.01, "a pixel under the section's middle")
	T.near(P.x + P.bw, X.crest.x - X.crest.size / 2, 1e-6, "the fill to the crest's left point")
	local x, y, w, h = rel(Y.channel, f)
	T.near(x, P.x, 0.01, "channel u")
	T.near(y, Wl.y, 0.01, "channel v")
	T.near(w, X.crest.x - P.x, 0.01, "channel to the crest's centre")
	T.near(h, Wl.h, 0.01, "channel h: the whole section")
	local cx, cy, cw = rel(Y.crest, f)
	T.near(cx + cw / 2, S.c2, 0.01, "the crest drawn on C2's centre")
	T.near(cy + cw / 2, X.crest.y, 0.01)
	local open0 = { rel(Y.crest, f) }
	ns.SetDrawer(true)
	T.same({ rel(Y.crest, f) }, open0, "open: the crest where it was, on C2's seam")
	ns.SetDrawer(false)
	-- the marks (the intervals round 3, the user's "Smooth wedge"): tenths, a tooth grown out of the seam above and
	-- one out of the frame's rail below, their art's size in whole screen pixels, over every part; spaced to where the
	-- crest's side crosses the middle of a top tooth's part in the fill, so the last segment is as long as the others
	-- (it was the crest's point: the last one looked a mark short)
	T.eq(X.segs, 10, "tenths of a level")
	T.eq(#Y.posts, X.segs - 1, "segs - 1 marks")
	local _, ph = GetPhysicalScreenSize()
	local px = ph / (UIParent:GetHeight() * UIParent:GetEffectiveScale()) * Y.root:GetEffectiveScale() -- per unit
	local T0 = X.post
	local reach = P.bw + math.abs(X.crest.y - (Wl.y + (T0.reach - T0.top) / px / 2))
	T.near(Y.bw, reach, 1e-6, "the bar's length: to the crest's side at the teeth's middle")
	T.ok(Y.bw > P.bw and Y.bw < P.bw + X.crest.size / 2, "past the point, still under the crest")
	for i, post in ipairs(Y.posts) do
		local tx, ty, tw, th = rel(post.top, f)
		local bx, by, bw2, bh = rel(post.bot, f)
		T.near(tx + tw / 2, P.x + reach * i / X.segs, 1e-6, "mark " .. i .. " on its segment's end")
		T.near(bx, tx, 1e-6, "its two teeth in line")
		T.near(tw * px, T0.px, 1e-6, "mark " .. i .. ": its art's size in whole pixels")
		T.near(th, tw, 1e-6)
		T.near(bw2, tw, 1e-6)
		T.near(bh, tw, 1e-6)
		T.near(ty, Wl.y - T0.top / px, 1e-6, "the top tooth from the seam's dark line")
		T.near(by + bh, Wl.y + Wl.h + T0.bot / px, 1e-6, "the bottom one from the rail's top")
		T.ok(T0.reach / px < Wl.h / 2, "a hint at each edge, not across the bar")
		T.ok(post.top:IsShown() and post.bot:IsShown())
		T.ok(post.top._texture:find("xp_tooth_seam$"), "the seam's tooth")
		T.ok(post.bot._texture:find("xp_tooth_rail$"), "the rail's tooth")
		T.eq(post.top:GetParent(), Y.top, "over the fill, the dashes and the frame's border")
	end
end)

T.test("the TGAs the bar names exist and are powers of two", function()
	local names = {}
	for _, n in ipairs({ "xp_crest_off", "xp_crest_on", "xp_crest_s60", "xp_fill_p", "xp_fill_g", "xp_fill_i",
		"xp_stone60", "xp_halo", "xp_core", "xp_pulse", "xp_diamond_fill", "xp_dash", "xp_glint", "xp_ghost_cap",
		"xp_tooth_seam", "xp_tooth_rail" }) do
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

------------------------------------------------------------------------------------------------------------------------
-- The painted bar in the window (the rules are tests/test_xp.lua's)
------------------------------------------------------------------------------------------------------------------------
local function rect(r)
	local l, t, rr, b = WOW.AbsRect(r)
	return l, t, rr - l, t - b
end

T.test("the bar: fills from the model, the hit areas and their tooltips", function()
	local ns = open()
	local Y, P = ns.F.xpf, ns.Layout.xpf.fill
	local o = Y.d
	T.ok(o and not o.capped, "drawn from the model")
	local fl, ft = rect(ns.frame)
	local pl, pt, pw, ph = rect(Y.purple)
	T.near(pl - fl, P.x, 0.01, "purple from the frame's left edge: no rounded end")
	T.near(ft - pt, P.y, 0.01, "purple at the fill's top")
	T.near(pw, o.c, 0.01, "purple = current")
	T.eq(Y.purple:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_fill_p")
	T.eq(Y.capFill, nil, "no rounded end")
	T.near(ph, P.f, 0.01, "fill height")
	T.ok(Y.blue:IsShown() and o.r > o.c, "ready XP shown")
	local bl, bt, bw, bh = rect(Y.blue)
	local hl, ht, hw, hh = rect(Y.readyHit)
	T.ok(Y.readyHit:IsShown(), "the ready hit frame shows")
	T.near(hl, bl, 0.01, "hit x")
	T.near(ht, bt, 0.01, "hit y")
	T.near(hw, o.r - o.c, 0.01, "hit w")
	T.near(hh, bh, 0.01, "hit h")
	T.ok(Y.hit:GetFrameLevel() > Y.top:GetFrameLevel(), "the hit frame over the crest")
	T.eq(Y.top:GetFrameLevel(), ns.frame:GetFrameLevel() + 22, "the crest over the seams and the frame (F6)")
	T.ok(Y.top:GetFrameLevel() > ns.F.seams:GetFrameLevel())
	T.eq(Y.readyHit:IsMouseEnabled(), false, "one owner: the ready segment is a box, the bar's hit frame takes the mouse")
	-- T1: one tooltip, lit by the part under the pointer. The hysteresis walk (classic's) with no quest selected, so
	-- the ready part has earned and the empty channel either side; every part keeps EDGE past its ends, so with a
	-- selected quest its dashes would hold the pointer 1.5 into the ready part.
	local keep = ns.S.sel
	ns.S.sel = nil
	ns.RenderXPF()
	T.eq(Y.selHit:IsShown(), false, "no selected quest: no dashed part")
	local function kind()
		for _, l in ipairs(WOW.tooltip.lines) do
			if (l.text or ""):find("of level", 1, true) then
				return "cur"
			elseif (l.text or ""):find("Selected \194\183", 1, true) then
				return "sel"
			end
		end
		return "ready"
	end
	T.HoverXP(ns, Y.hit, Y.readyHit, function()
		return kind() == "ready" and "ready" or "bar"
	end)
	T.eq(WOW.tooltip.lines[1].text, "Level " .. ns.M.player.level, "one tooltip: it starts with the level")
	ns.S.sel = keep
	ns.RenderXPF()
	-- the selected quest's part (6184, ready: the dashed part after the ice) and earned
	T.ok(Y.selHit:IsShown() and Y.selHit:IsMouseEnabled() == false, "the selected quest's box, no mouse of its own")
	local function at(x)
		WOW.cursorX = x * Y.hit:GetEffectiveScale()
		WOW.RunScript(Y.hit, "OnUpdate", 0.01)
	end
	WOW.RunScript(Y.hit, "OnEnter")
	at((Y.selHit:GetLeft() + Y.selHit:GetRight()) / 2)
	T.eq(kind(), "sel", "over the dashes: the selected quest's row opened")
	at(Y.readyHit:GetLeft() - ns.U(5))
	T.eq(kind(), "cur", "over the purple: earned")
	-- R4: the centre text only while the pointer is on the bar, with no plate (the user, 12 Dec)
	T.ok(Y.text:GetText():find("7,802 / 187,900", 1, true), "centre text")
	T.ok(Y.text:IsShown(), "on the bar: the text")
	T.eq(Y.plate, nil, "no plate under it")
	WOW.RunScript(Y.hit, "OnLeave")
	WOW.cursorX = nil
	T.eq(Y.text:IsShown(), false, "off the bar: no text")
	ns.RenderXPF()
	T.eq(Y.text:IsShown(), false, "a render keeps it hidden")
	-- the selected quest (6184) is ready: its dashes lie on the ice, over its own share at the end, with no ghost fill
	-- (the blue never moves with the selection: the user, 12 Dec)
	T.eq(o.ol.over, true, "a ready selected quest: dashed over the blue")
	T.near(o.ol.s1, o.r, 1e-6, "its share ends where the blue does")
	T.eq(Y.ghost:IsShown(), false, "no ghost fill over the blue")
	T.eq(Y.ghostR:IsShown(), false)
	-- a quest not yet done: its dashes after the blue, the ghost fill under them
	for _, q in ipairs(ns.M.quests) do
		if not q.ready and (q.xp or 0) > 0 then
			ns.S.sel = q.id
			break
		end
	end
	ns.RenderXPF()
	T.eq(Y.d.r, o.r, "selecting another quest leaves the blue where it was")
	o = Y.d
	T.near(o.ol.s0, o.r, 1e-6, "after the blue")
	-- X3: the ice ready part; the dashes 1.9 wide on the theme's tile, along the top, down the square right end and
	-- back along the bottom, none at the left; flowing in an OnUpdate (the user's in-game look, 12 Dec; square 13 Dec)
	T.eq(Y.blue:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_fill_i", "X3 Ice")
	local X = ns.Layout.xpf
	T.eq(Y.dashN, 5, "top, the right end (and half a stroke past each corner), bottom")
	local first, last = Y.dash[1], Y.dash[Y.dashN]
	T.eq(first:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_dash")
	local fl, ft, fw, fh = rect(first)
	local sl, st, _, sh = rect(Y.ghost)
	T.near(fl, sl, 1e-6, "the top starts where the part does: no dashes at the left")
	local _, ph = GetPhysicalScreenSize()
	local px = ph / (UIParent:GetHeight() * UIParent:GetEffectiveScale()) * Y.root:GetEffectiveScale() -- per unit
	T.near(fh * px, math.floor(X.dash * ns.U(1) * px + 0.5), 1e-6, "the dash's stroke: whole pixels, about 1.9")
	local ll, lt, lw, lh = rect(last)
	T.near(ll, sl, 1e-6, "the bottom ends at the left too")
	T.near(lh, fh, 1e-6, "top and bottom the same stroke")
	local gap = (ft - lt) * px
	T.near(gap, math.floor(gap + 0.5), 1e-6, "a whole number of pixels apart: both meet the grid alike")
	T.near(st - ft, (lt - lh) - (st - sh), 1e-6, "inset alike at the top and the bottom")
	T.ok(st - ft >= 0 and st - ft < 0.5 / px + 1e-6, "under half a pixel")
	local slanted = 0
	for i = 1, Y.dashN do
		local _, _, w, hh = rect(Y.dash[i])
		if math.abs(w - fh) > 1e-3 and math.abs(hh - fh) > 1e-3 then
			slanted = slanted + 1
		end
	end
	T.eq(slanted, 0, "square corners: every piece level or upright")
	-- the right end's stroke covers each corner's outer square: it reaches the top dash's outer edge
	local rl, rt, rw, rh = rect(Y.dash[3])
	T.near(rt, ft, 1e-6, "the right end from the top stroke's outer edge")
	T.near(rt - rh, lt - lh, 1e-6, "to the bottom stroke's outer edge")
	T.near(rl + rw, sl + (o.ol.s1 - o.ol.s0) * ns.U(1) - (st - ft), 1e-6, "flush with the part's right end, inset alike")
	local u0 = first._calls.SetTexCoord[1]
	WOW.Advance(0.575)
	T.near((u0 - first._calls.SetTexCoord[1]) % 1, 0.25, 1e-6, "a quarter of a period in 0.575 s, along the path")
	T.ok(Y.fx:GetScript("OnUpdate") ~= nil, "the motion runs while the bar shows")
	-- square ends (the intervals round, 13 Dec): the ghost fill a plain box to the part's end, no cap art
	T.eq(Y.ghostR:IsShown(), false, "no rounded cap")
	local _, _, gw = rect(Y.ghost)
	T.near(gw / ns.U(1), o.ol.s1 - o.ol.s0, 1e-6, "the ghost fill the whole part")
	T.ok(Y.hit:IsVisible() and Y.readyHit:IsVisible(), "the bar's hit areas take the mouse")
	T.eq(ns.F.xp.bar:IsVisible(), false, "classic's old bar stays hidden")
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
		T.ok(Y.purple:IsShown(), xp .. " XP: the purple shows")
		T.near(rel(Y.purple, ns.frame), P.x, 1e-6, "from the frame's left edge")
		local _, _, w = rel(Y.purple, ns.frame)
		return w
	end
	T.near(width(1), px, 1e-6, "1 XP: one screen pixel (it was half the fill's height)")
	T.near(width(2), px, 1e-6, "2 XP: still the one pixel")
	local max = WOW.player.max
	local w = width(math.floor(max / 100))
	T.near(w, Y.bw * math.floor(max / 100) / max, 1e-6, "1 %: its own share of the bar")
	T.ok(width(math.floor(max / 50)) > w, "and more XP draws more")
end)

T.test("the bar live: ready to level lights the crest; the hand-in and level-up clear it", function()
	local ns = open()
	local Y = ns.F.xpf
	local ready = {}
	for _, q in ipairs(ns.M.quests) do
		if q.ready then
			ready[#ready + 1] = q.id
		end
	end
	T.ok(#ready > 0, "the mock log has ready quests")
	-- the selected quest (6184) is ready too: its XP stays in the blue (its dashes lie on it), so selecting it or
	-- another quest changes nothing but the dashes (the user, 12 Dec)
	local sel = ns.M.byId[ns.S.sel]
	T.eq(sel.ready, true)
	local r0 = Y.d.r
	T.eq(Y.d.R, ns.M.readyXP, "every ready quest in the blue")
	-- select a quest not yet done: first only it would level you: the crest stays unlit; its diamond's dashes go round with the
	-- bar's (green) and its fill breathes on their beat (the user's pick, 12 Dec)
	for _, q in ipairs(ns.M.quests) do
		if not q.ready and (q.xp or 0) > 0 then
			sel = q
			break
		end
	end
	ns.S.sel = sel.id
	ns.RenderXPF()
	T.eq(Y.d.r, r0, "the blue where it was")
	T.eq(Y.dia.n, 0, "no diamond while the quest would not level you")
	WOW.player.xp = WOW.player.max - ns.M.readyXP - math.floor(sel.xp * 0.7)
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Advance(2)
	T.eq(Y.d.levelUp, false, "ready XP alone does not")
	T.eq(Y.d.ghostLevel, true, "the selected quest would")
	T.eq(Y.crest:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_crest_off")
	T.ok(Y.diamondFill:IsShown(), "the diamond's fill")
	T.ok(Y.dia.n >= 4, "its dashes: four sides and their rounded corners")
	local X = ns.Layout.xpf
	local g = ns.C.xpfDashGreen
	local r, gg, b = Y.dia[1]:GetVertexColor()
	T.same({ r, gg, b }, { g[1], g[2], g[3] }, "green, as the bar's dashes")
	T.eq(Y.dia[1]:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_dash")
	local u0 = Y.dia[1]._calls.SetTexCoord[1]
	local function alpha()
		return select(4, Y.diamondFill:GetVertexColor()) / ns.C.xpfDiamond[4]
	end
	local t0 = GetTime() % 2.3
	WOW.Advance(2.3 - t0) -- the start of a beat: faintest
	T.near(alpha(), X.breath[1], 1e-6, "the fill at its faintest")
	T.near((u0 - Y.dia[1]._calls.SetTexCoord[1]) % 1, (2.3 - t0) / 2.3, 1e-6, "the dashes flow on the same beat")
	WOW.Advance(1.15)
	T.near(alpha(), X.breath[2], 1e-6, "mid-beat: at its fullest")
	WOW.player.xp = WOW.player.max - ns.M.readyXP + 100
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Advance(2)
	local o = Y.d
	T.eq(o.levelUp, true, "ready XP levels you")
	T.eq(Y.crest:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_crest_on")
	T.ok(Y.halo:IsShown() and Y.core:IsShown(), "halo and core")
	T.eq(Y.dia.n, 0, "the lit crest: no diamond")
	T.eq(Y.diamondFill:IsShown() or Y.dia[1]:IsShown(), false)
	T.eq(Y.blue:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_fill_g", "the ready fill turns green")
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
	T.eq(Y.crest:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_crest_off", "crest unlit")
	T.eq(Y.halo:IsShown(), false, "halo cleared")
	T.eq(Y.core:IsShown(), false, "core cleared")
	T.eq(Y.blue:IsShown(), false, "no ready fill")
	T.eq(Y.readyHit:IsShown(), false, "no ready hit area")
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
	T.eq(F.ring:GetFrameLevel(), L0 + 13)
	T.eq(F.ringMetal:GetFrameLevel(), L0 + 14, "the corner over the book")
	T.ok(F.listHead:GetFrameLevel() < F.ring:GetFrameLevel(), "the header under them")
	T.ok(F.seams:GetFrameLevel() > F.ringMetal:GetFrameLevel(), "the seams still over everything but the art")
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

T.test("the headers: one centre line for every item, tabs from the top, 6.67 in from each end", function()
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
			{ F.all.label, F.listHead }, { F.all.count, F.listHead }, { F.ready.icon, F.listHead },
			{ F.ready.label, F.listHead }, { F.search, F.listHead }, { F.searchBtn, F.listHead }, { F.fold, F.listHead },
			{ F.pageHead.zone, F.pageHead }, { F.pageHead.level, F.pageHead }, { F.mapBtn.label, F.pageHead },
			{ F.mapBtn.icon, F.pageHead }, { F.wingHead.zone, F.wingHead },
			{ F.wingHead.world.label, F.wingHead },
		}
		for i, it in ipairs(items) do
			T.near(mid(it[1], it[2]), want, 0.01, what .. ": item " .. i .. " on the line")
		end
		for _, b in ipairs({ { F.all, F.listHead }, { F.ready, F.listHead }, { F.mapBtn, F.pageHead } }) do
			local _, bt = WOW.AbsRect(b[1])
			local _, ht = WOW.AbsRect(b[2])
			T.near(bt, ht, 0.001, what .. ": a tab hangs from the header's top (its underline on the foot line)")
		end
	end
	T.ok(ns.DrawerIsOpen(), "the pane open")
	check(H.mid, "Classic")
	-- the same inset at both ends of every header
	local function inset(region, head, side)
		local hl, _, hr = WOW.AbsRect(head)
		local l, _, r = WOW.AbsRect(region)
		return (side == "left" and (l - hl) or (hr - r)) / L.k
	end
	T.near(inset(F.pageHead.zone, F.pageHead, "left"), 6.67, 0.01, "the zone")
	T.near(inset(F.mapBtn, F.pageHead, "right"), 0, 0.01, "the Map tab flush to C2 (the user, 12 Dec: as the mock's B1)")
	T.near(inset(F.fold, F.listHead, "right"), 6.67, 0.01, "the fold button")
	T.near(inset(F.wingHead.zone, F.wingHead, "left"), 6.67, 0.01, "the pane's zone (no icon before it: build C)")
	T.eq(F.wingHead.icon, nil, "no map icon in the pane's header")
	T.near(inset(F.wingHead.world.label, F.wingHead, "right"), 6.67, 0.01, "World map")
end)
