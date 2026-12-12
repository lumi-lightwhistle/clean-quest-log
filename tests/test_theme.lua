-- theme: the painted frame themes (THEMES-PLAN.md section 8): the saved theme and detail with their fallbacks,
-- classic building nothing, Default's art (pieces, boxes, mirrors, levels) cold and switched live, the knots, the
-- frame's right side moving out with the wider window (build 2), the XP bar swapping with the theme, and the TGAs the art names.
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

-- Every piece where ThemeGeom says, with its texture and mirror.
local function checkArt(ns, detail)
	local g = ns.THEME_GEOM.default
	local set = g[detail]
	local wide = ns.IsWide() and set.wide or {}
	for _, key in ipairs(g.order) do
		local p, t = wide[key] or set[key], ns.F.themeParts[key]
		T.eq(t:GetTexture(), ns.MEDIA .. "Themes\\default\\" .. p.tex, key .. " texture")
		local x, y, w, h = rel(t, ns.frame)
		T.near(x, p.box[1], 0.01, detail .. " " .. key .. " u")
		T.near(y, p.box[2], 0.01, detail .. " " .. key .. " v")
		T.near(w, p.box[3], 0.01, detail .. " " .. key .. " w")
		T.near(h, p.box[4], 0.01, detail .. " " .. key .. " h")
		local tc = t._calls and t._calls.SetTexCoord
		T.same({ tc[1], tc[2] }, p.mirror and { 1, 0 } or { 0, 1 }, key .. " mirror")
	end
end

------------------------------------------------------------------------------------------------------------------------
T.test("the saved theme and detail fall back to classic / full", function()
	for _, case in ipairs({ { nil, nil }, { "nope", "huge" }, { "order", 3 }, { "default", "trimmed" } }) do
		local ns = open({ theme = case[1], themeDetail = case[2] })
		local id, detail = ns.Theme()
		if case[1] == "default" then
			T.eq(id, "default")
			T.eq(detail, "trimmed")
		else
			T.eq(id, "classic", tostring(case[1]))
			T.eq(detail, "full", tostring(case[2]))
			T.eq(ns.db.theme, "classic", "saved fallback")
			T.eq(ns.db.themeDetail, "full")
		end
	end
	local ns = open()
	ns.SetTheme("nope")
	T.eq(ns.db.theme, "classic", "an unknown id is refused")
	ns.SetThemeDetail("huge")
	T.eq(ns.db.themeDetail, "full")
end)

T.test("classic builds no theme objects and keeps the NineSlice, the knots and the classic bar", function()
	local ns = open()
	T.eq(ns.ThemeOn(), false)
	T.eq(ns.F.themeArt, nil, "no art frame")
	T.eq(ns.F.xpf, nil, "no painted bar")
	T.ok(ns.frame.NineSlice:IsShown())
	T.ok(knots(ns, true), "knots")
	T.ok(shown(ns.F.xp.bar), "classic bar")
end)

T.test("Default cold: art built and placed, NineSlice and knots hidden, levels, painted bar", function()
	local ns = open({ theme = "default" })
	local F, f = ns.F, ns.frame
	T.ok(shown(F.themeArt), "art shown")
	checkArt(ns, "full")
	T.eq(f.NineSlice:IsShown(), false, "NineSlice hidden")
	T.ok(knots(ns, false), "knots hidden")
	ns.RenderAll()
	T.ok(knots(ns, false), "RenderAll keeps the knots hidden")
	local L = f:GetFrameLevel()
	T.eq(F.themeArt:GetFrameLevel(), L + 21, "art over the seams")
	for _, fr in ipairs(ns.ThemeRaised()) do
		T.eq(fr:GetFrameLevel(), L + 22, "raised over the art")
	end
	T.ok(#ns.ThemeRaised() >= 5)
	T.eq(F.themeArt:IsMouseEnabled(), false, "the art takes no clicks")
	T.ok(shown(F.xpf.root), "painted bar")
	T.eq(shown(F.xp.bar), false, "classic bar hidden")
	local x, y, w, h = rel(F.xpf.rim, f)
	local r = ns.Layout.xpf.rim
	T.near(x, r.x, 0.01, "rim u")
	T.near(y, r.y, 0.01, "rim v")
	T.near(w, r.w, 0.01, "rim w")
	T.near(h, r.h, 0.01, "rim h")
end)

T.test("switching live: Classic -> Full -> Trimmed -> Full -> Classic, rects back where they were", function()
	local ns = open()
	local F, f = ns.F, ns.frame
	local function rects()
		local out = {}
		for _, r in ipairs({ F.list, F.page, F.footer, F.chrome, F.close, F.search, F.cog, F.drawer }) do
			out[#out + 1] = table.concat({ rel(r, f) }, ",")
		end
		return out
	end
	local before = rects()
	local levels = {}
	for _, fr in ipairs(ns.ThemeRaised()) do
		levels[#levels + 1] = fr:GetFrameLevel()
	end
	ns.SetTheme("default")
	checkArt(ns, "full")
	ns.SetThemeDetail("trimmed")
	checkArt(ns, "trimmed")
	ns.SetThemeDetail("full")
	checkArt(ns, "full")
	local art = F.themeArt
	ns.SetTheme("classic")
	T.eq(F.themeArt, art, "built once")
	T.eq(art:IsShown(), false, "art hidden")
	T.ok(f.NineSlice:IsShown(), "NineSlice back")
	T.ok(knots(ns, true), "knots back")
	T.ok(shown(F.xp.bar), "classic bar back")
	T.eq(shown(F.xpf.root), false, "painted bar hidden")
	T.same(rects(), before, "nothing else moved")
	for i, fr in ipairs(ns.ThemeRaised()) do
		T.eq(fr:GetFrameLevel(), levels[i], "levels back")
	end
	ns.SetTheme("default")
	T.eq(F.themeArt, art, "reused")
	checkArt(ns, "full")
end)

T.test("the wider window: the frame's right side moves out by 258, its top and bottom middles by 129", function()
	local ns = open(nil, { drawerWant = false })
	local F, f = ns.F, ns.frame
	local g = ns.THEME_GEOM.default
	ns.SetTheme("default")
	for _, detail in ipairs({ "full", "trimmed" }) do
		ns.SetThemeDetail(detail)
		ns.SetDrawer(true)
		T.eq(ns.IsWide(), true)
		checkArt(ns, detail)
		local set = g[detail]
		for key, dx in pairs({ rail_right = 258, corner_tr = 258, corner_br = 258, bottom_boss = 129,
			title_plaque = 129, title_crest = 129, corner_tl = 0, corner_bl = 0, rail_left = 0 }) do
			local x = rel(F.themeParts[key], f)
			T.near(x, set[key].box[1] + dx, 0.01, detail .. " " .. key .. " moved " .. dx)
		end
		T.eq(F.themeParts.rail_top:GetTexture(), ns.MEDIA .. "Themes\\default\\rail_top_wide_" .. detail)
		local _, _, w = rel(F.themeParts.rail_top, f)
		-- the long rail is baked on the art's pixel grid: 258 longer to within one art pixel (0.222 units)
		T.near(w, set.rail_top.box[3] + 258, 0.25, detail .. " the long top rail")
		ns.SetDrawer(false)
		checkArt(ns, detail)
	end
	-- switching the theme while open draws the wide pieces
	ns.SetDrawer(true)
	ns.SetTheme("classic")
	ns.SetTheme("default")
	checkArt(ns, "trimmed")
end)

T.test("the TGAs the art and the painted bar name exist and are powers of two", function()
	local ns = open({ theme = "default" })
	local names = {}
	for _, detail in ipairs({ "full", "trimmed" }) do
		for _, key in ipairs(ns.THEME_GEOM.default.order) do
			names[ns.THEME_GEOM.default[detail][key].tex] = true
		end
	end
	for _, n in ipairs({ "xp_rim", "xp_rim60", "xp_crest_off", "xp_crest_on", "xp_crest_s60", "xp_fill_p", "xp_fill_b",
		"xp_fill_g", "xp_div", "xp_stone60", "xp_halo", "xp_core", "xp_notch", "xp_diamond", "xp_diamond_fill" }) do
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

T.test("Default's bar: fills from the model, the hit areas and their tooltips, both bars after switching", function()
	local ns = open({ theme = "default" })
	local Y, P = ns.F.xpf, ns.Layout.xpf.fill
	local o = Y.d
	T.ok(o and not o.capped, "drawn from the model")
	local fl, ft = rect(ns.frame)
	local pl, pt, pw, ph = rect(Y.purple)
	T.near(pl - fl, P.x, 0.01, "purple from the fill's left")
	T.near(ft - pt, P.y, 0.01, "purple at the fill's top")
	T.near(pw, o.c, 0.01, "purple = current")
	T.near(ph, P.f, 0.01, "fill height")
	T.ok(Y.blue:IsShown() and o.r > o.c, "ready XP shown")
	local bl, bt, bw, bh = rect(Y.blue)
	local hl, ht, hw, hh = rect(Y.readyHit)
	T.ok(Y.readyHit:IsShown(), "the ready hit frame shows")
	T.near(hl, bl, 0.01, "hit x")
	T.near(ht, bt, 0.01, "hit y")
	T.near(hw, o.r - o.c, 0.01, "hit w")
	T.near(hh, bh, 0.01, "hit h")
	T.ok(Y.hit:GetFrameLevel() > Y.top:GetFrameLevel(), "the hit frame over the rim")
	T.eq(Y.readyHit:IsMouseEnabled(), false, "one owner: the ready segment is a box, the bar's hit frame takes the mouse")
	T.HoverXP(ns, Y.hit, Y.readyHit)
	T.ok(Y.text:GetText():find("7,802 / 187,900", 1, true), "centre text")
	-- switch to classic: only the classic bar takes the mouse; and back
	ns.SetTheme("classic")
	T.eq(Y.hit:IsVisible(), false, "painted hit area gone")
	T.ok(ns.F.xp.bar:IsVisible() and ns.F.xp.readyHit:IsVisible(), "classic hit areas back")
	ns.SetTheme("default")
	T.ok(Y.hit:IsVisible() and Y.readyHit:IsVisible(), "painted hit areas back")
	T.eq(ns.F.xp.bar:IsVisible(), false, "classic bar gone")
end)

T.test("Default's bar live: ready to level lights the crest; the hand-in and level-up clear it", function()
	local ns = open({ theme = "default" })
	local Y = ns.F.xpf
	local ready = {}
	for _, q in ipairs(ns.M.quests) do
		if q.ready then
			ready[#ready + 1] = q.id
		end
	end
	T.ok(#ready > 0, "the mock log has ready quests")
	-- the selected quest (6184) is ready too: the bar's blue leaves it out (it is the dashed part)
	local sel = ns.M.byId[ns.S.sel]
	T.eq(sel.ready, true)
	WOW.player.xp = WOW.player.max - (ns.M.readyXP - sel.xp) + 100
	WOW.Fire("PLAYER_XP_UPDATE", "player")
	WOW.Advance(2)
	local o = Y.d
	T.eq(o.levelUp, true, "ready XP levels you")
	T.eq(Y.crest:GetTexture(), ns.MEDIA .. "Themes\\default\\xp_crest_on")
	T.ok(Y.halo:IsShown() and Y.core:IsShown(), "halo and core")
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
T.test("the ring over the list's header: the book cut to the hole, Classic's corner and gild lifted, per frame", function()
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
	maskAt(L.ring.classic, "classic")
	T.ok(F.ringMetal:IsShown() and F.headTopLine:IsShown(), "classic: corner and top line")
	ns.SetTheme("default")
	maskAt(L.ring.full, "full")
	T.eq(F.ringMetal:IsShown(), false, "painted: its own ring")
	T.eq(F.headTopLine:IsShown(), false, "painted: its own line at 30.4")
	T.ok(F.ring:IsShown(), "the book still shows")
	ns.SetThemeDetail("trimmed")
	maskAt(L.ring.trimmed, "trimmed")
	ns.SetTheme("classic")
	maskAt(L.ring.classic, "classic again")
	T.ok(F.ringMetal:IsShown() and F.headTopLine:IsShown(), "classic again: corner and top line")
end)

T.test("the headers: one centre line per frame for every item, tabs from the top, 6.67 in from each end", function()
	local ns = open({ theme = "default", themeDetail = "trimmed" }, { drawerWant = true })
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
			{ F.ready.label, F.listHead }, { F.search, F.listHead }, { F.fold, F.listHead },
			{ F.pageHead.zone, F.pageHead }, { F.pageHead.level, F.pageHead }, { F.mapBtn.label, F.pageHead },
			{ F.mapBtn.icon, F.pageHead }, { F.wingHead.icon, F.wingHead }, { F.wingHead.zone, F.wingHead },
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
	check(H.mid.trimmed, "Trimmed")
	ns.SetThemeDetail("full")
	check(H.mid.full, "Full")
	ns.SetTheme("classic")
	check(H.mid.classic, "Classic")
	-- the same inset at both ends of every header
	local function inset(region, head, side)
		local hl, _, hr = WOW.AbsRect(head)
		local l, _, r = WOW.AbsRect(region)
		return (side == "left" and (l - hl) or (hr - r)) / L.k
	end
	T.near(inset(F.pageHead.zone, F.pageHead, "left"), 6.67, 0.01, "the zone")
	T.near(inset(F.mapBtn, F.pageHead, "right"), 6.67, 0.01, "the Map button")
	T.near(inset(F.fold, F.listHead, "right"), 6.67, 0.01, "the fold button")
	T.near(inset(F.wingHead.icon, F.wingHead, "left"), 6.67, 0.01, "the pane's icon")
	T.near(inset(F.wingHead.world.label, F.wingHead, "right"), 6.67, 0.01, "World map")
end)
