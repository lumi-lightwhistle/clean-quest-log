-- Clean Quest Log: the picture of the log at the top of Settings > Textures (the textures round, 23 Dec 2026,
-- docs/decisions/panel-texture.md): the log and an open quest side by side, small, wearing what they wear now, each part to
-- click; the parts' names beside it with what each has picked. The part picked or pointed at is edged on the picture, lit in
-- the list and lit on the log itself (K.Light). The controls under it: OptionsTextures.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt
local P = O.plan
local Logic = ns.Logic

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- The two windows' boxes, in the picture's units
----------------------------------------
-- Where each part lies: { part, x, y, w, h }, the one on top last. The map is on the far side from the list.
local function boxes()
	local k, e, b = P.k, P.edge, P.bar
	local function size(panel)
		return O.panel[panel][1] * k, O.panel[panel][2] * k
	end
	local lw, lh = size("list")
	local cw = size("chain")
	local inW = P.map + cw + lw
	local top = e + 2 * b + 2
	local left = ns.MapSide() == "left"
	local lx = left and e or e + P.map + cw
	local cx = left and e + lw or e + P.map
	local mx = left and e + lw + cw or e
	local W, H = inW + 2 * e, top + lh + e
	local pw, ph = size("plate")
	local X = W + P.gap
	local plateY = top + lh - ph
	return { w = X + pw + 2 * e, h = H, map = { mx, top, P.map, lh }, list = { lx, top, lw, lh }, chain = { cx, top, cw, lh },
		log = { 0, 0, W, H }, page = { X, 0, pw + 2 * e, H }, sheet = { X + e, top, pw, lh - ph }, plate = { X + e, plateY, pw, ph },
		title = { e, e, inW, b }, path = { e, e + b + 1, inW, b }, title2 = { X + e, e, pw, b }, path2 = { X + e, e + b + 1, pw, b },
		heads = { { lx, top + 6, lw, 7 }, { lx, top + 52, lw, 7 } }, open = { lx, top + 13, lw, 37 }, choose = { X + e + 5, plateY + 22, pw - 10, 32 },
		listFoot = { lx, top + lh - 40, lw, 40 }, chainFoot = { cx, top + lh - 28, cw, 28 } }
end

----------------------------------------
-- Drawing the picture
----------------------------------------
local function block(on, layer, sub, b, c, a)
	local t = on:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(WHITE)
	if b then
		ns.Place(t, on, b[1], b[2], b[3], b[4])
	end
	if c then
		t:SetVertexColor(c[1], c[2], c[3], a or 1)
	end
	return t
end

-- A real panel, shrunk: what it wears follows the log's.
local function panel(on, name)
	local f = CreateFrame("Frame", nil, on)
	f:SetScale(P.k)
	local W, H = O.panel[name][1], O.panel[name][2]
	f:SetSize(U(W), U(H))
	f.surf = ns.Surface(f, "BACKGROUND", -8, name)
	f.surf.still = true
	ns.PlaceSurface(f.surf, W, H)
	function f.At(b)
		f:SetPoint("TOPLEFT", on, "TOPLEFT", U(b[1] / P.k), -U(b[2] / P.k))
	end
	return f
end

-- Lines of words: { y under the top, width, inset }; the quests', the steps', the page's.
local QUESTS = { { 17, 62 }, { 25, 74 }, { 33, 54 }, { 41, 68 }, { 63, 70 }, { 71, 58 }, { 79, 76 } }
local STEPS = { { 14, 40 }, { 24, 50 }, { 34, 44 }, { 46, 52 }, { 58, 38 }, { 70, 47 } }
local WORDS = { { 8, 58 }, { 19, 92 }, { 26, 86 }, { 33, 60 }, { 46, 90 }, { 53, 72 } }

local function lines(on, list, h)
	local out = {}
	for i, l in ipairs(list) do
		out[i] = { t = block(on, "ARTWORK", 0), y = l[1], w = l[2], h = h }
	end
	return out
end

local function placeLines(on, list, box, inset)
	for _, l in ipairs(list) do
		ns.Place(l.t, on, box[1] + inset, box[2] + l.y, l.w, l.h)
	end
end

-- Everything on the picture `f`: made once, placed by f.Lay (the list on the other side of the map: again).
local function draw(f)
	local under = CreateFrame("Frame", nil, f) -- the panels' level; what lies over them on `over`
	under:SetAllPoints()
	local over = CreateFrame("Frame", nil, f)
	over.raise = 4
	over:SetAllPoints()
	local frames = { block(under, "BACKGROUND", -8), block(under, "BACKGROUND", -8) }
	local map = block(under, "BACKGROUND", 0)
	local sheet = block(under, "BACKGROUND", 0, nil, C.planPage)
	local real = { list = panel(under, "list"), chain = panel(under, "chain"), plate = panel(under, "plate") }
	local bars = {}
	for _, key in ipairs({ "title", "path", "title2", "path2" }) do
		local on = CreateFrame("Frame", nil, under)
		bars[key] = { on = on, base = block(on, "BACKGROUND", 0), art = ns.BarPicture(on, (key:gsub("2", ""))) }
		bars[key].base:SetAllPoints()
	end
	local quests, steps, words = lines(over, QUESTS, 3), lines(over, STEPS, 3), lines(over, WORDS, 2.5)
	local heads = {}
	for i = 1, 2 do
		heads[i] = { name = block(over, "ARTWORK", 0), line = block(over, "BACKGROUND", 1), map = block(over, "BACKGROUND", 0) }
	end
	local bed = { block(over, "BACKGROUND", -2, nil, { 0, 0, 0 }), block(over, "BACKGROUND", -1) }
	local box = ns.ChooseBoxPicture(over)
	local slots = { block(over, "ARTWORK", 0, nil, C.rwRing[2], 0.7), block(over, "ARTWORK", 0, nil, C.rwRing[3], 0.7) }
	local caps = { K.Text(f, O.font.small, OC.note), K.Text(f, O.font.small, OC.note), K.Text(over, O.font.small, OC.text) }
	caps[1]:SetText("Your quests")
	caps[2]:SetText("An open quest")
	caps[3]:SetText("Map")

	ns.Paint(function()
		for _, t in ipairs(frames) do
			t:SetVertexColor(C.seam[1] * P.dim.frame, C.seam[2] * P.dim.frame, C.seam[3] * P.dim.frame)
		end
		ns.SetGradient(map, C.planMap[1], C.planMap[2])
		for key, b in pairs(bars) do
			if key:find("title") then
				b.base:SetVertexColor(ns.TitleMetal())
			else
				b.base:SetVertexColor(C.headTop[1], C.headTop[2], C.headTop[3])
			end
		end
		for i, l in ipairs(quests) do
			local c = i == 3 and C.ice or C.gold
			l.t:SetVertexColor(c[1], c[2], c[3], P.dim.quest)
		end
		for i, l in ipairs(steps) do
			local c, a = i == 4 and C.gold or C.zone, i < 4 and P.dim.done or P.dim.step
			l.t:SetVertexColor(c[1], c[2], c[3], a)
		end
		for _, l in ipairs(words) do
			l.t:SetVertexColor(C.planInk[1], C.planInk[2], C.planInk[3], P.dim.word)
		end
		for _, h in ipairs(heads) do
			h.name:SetVertexColor(C.zone[1], C.zone[2], C.zone[3], P.dim.head)
		end
	end)

	-- the two headings, each as a slice of a map or a thin line
	function f.DrawHeads()
		local look, k = ns.Tex("heads", "look"), ns.Tex("heads", "strong") / 100
		local g, m, maps = C.zoneRule, look == "paper" and C.planMap[1] or C.planLand, look ~= "line"
		for _, h in ipairs(heads) do
			h.map:SetShown(maps)
			ns.Gradient(h.map, "HORIZONTAL", m[1], m[2], m[3], 0, m[1], m[2], m[3], k)
			h.line:SetShown(not maps)
			ns.Gradient(h.line, "HORIZONTAL", g[1], g[2], g[3], 0.7, g[1], g[2], g[3], 0.15)
		end
	end

	-- behind the first one's quests: its darker ground, its map
	function f.DrawBed()
		local m = C.planLand
		bed[1]:SetAlpha(Logic.OpenDark(L.openZone.deep, ns.Tex("open", "dark")))
		bed[2]:SetShown(Logic.TexDraws(ns.Tex("open", "look")))
		ns.Gradient(bed[2], "HORIZONTAL", m[1], m[2], m[3], 0, m[1], m[2], m[3], P.dim.bed * ns.Tex("open", "strong") / 100)
	end

	function f.Lay(B)
		ns.Place(frames[1], under, B.log[1], B.log[2], B.log[3], B.log[4])
		ns.Place(frames[2], under, B.page[1], B.page[2], B.page[3], B.page[4])
		ns.Place(map, under, B.map[1], B.map[2], B.map[3], B.map[4])
		caps[3]:SetPoint("CENTER", f, "TOPLEFT", U(B.map[1] + B.map[3] / 2), -U(B.map[2] + B.map[4] / 2))
		ns.Place(sheet, under, B.sheet[1], B.sheet[2], B.sheet[3], B.sheet[4])
		for name, p in pairs(real) do
			p.At(B[name])
		end
		for key, b in pairs(bars) do
			ns.Place(b.on, f, B[key][1], B[key][2], B[key][3], B[key][4])
		end
		placeLines(over, quests, B.list, 14)
		placeLines(over, steps, B.chain, 12)
		placeLines(over, words, B.sheet, 9)
		for i, h in ipairs(heads) do
			local b = B.heads[i]
			ns.Place(h.map, over, b[1] + b[3] * 0.3, b[2], b[3] * 0.7, b[4])
			ns.Place(h.name, over, b[1] + 7, b[2] + 2, 34, 3)
			ns.Place(h.line, over, b[1] + 46, b[2] + 3, b[3] - 54, 1)
		end
		for _, t in ipairs(bed) do
			ns.Place(t, over, B.open[1], B.open[2], B.open[3], B.open[4])
		end
		local c = B.choose
		ns.PlaceRound(box.back, over, c[1], c[2], c[3], c[4], 3)
		ns.PlaceRound(box.rim, over, c[1], c[2], c[3], c[4], 3)
		ns.Place(slots[1], over, c[1] + 5, c[2] + 13, 13, 13)
		ns.Place(slots[2], over, c[1] + c[3] / 2 + 3, c[2] + 13, 13, 13)
		caps[1]:SetPoint("CENTER", f, "TOPLEFT", U(B.log[3] / 2), -U(B.h + P.words / 2))
		caps[2]:SetPoint("CENTER", f, "TOPLEFT", U(B.page[1] + B.page[3] / 2), -U(B.h + P.words / 2))
	end

	function f.Draw(B)
		for key, b in pairs(bars) do
			b.art:Draw(B[key][3], B[key][4])
		end
		f.DrawHeads()
		f.DrawBed()
	end
end

----------------------------------------
-- The parts: on the picture and by name
----------------------------------------
-- The boxes of a part on the picture (a bar is on both windows, a heading is there twice).
local function boxesOf(B, part)
	if part == "heads" then
		return B.heads
	end
	return { B[part], B[part .. "2"] }
end

-- plan: the row's frame; pick(key) picks a part. parts: OptionsTextures.lua's, { key, name, light, small }.
local function spot(plan, part, i, pick)
	local s = CreateFrame("Button", nil, plan.pic)
	s.raise = 8 + (part.small and 4 or 0) -- what lies on a panel over the panel
	s.part = part
	s.fill = K.Solid(s, "BACKGROUND", OC.accent, A.planFill)
	s.fill:SetAllPoints()
	s.edges = K.Outline(s, OC.accent, 1, "OVERLAY", P.on)
	s:SetScript("OnClick", function()
		pick(part.key)
	end)
	s:SetScript("OnEnter", function()
		plan.Point(part)
	end)
	s:SetScript("OnLeave", function()
		plan.Point(nil)
	end)
	s.i = i
	return s
end

local function nameRow(plan, part, x, y, w, pick)
	local r = CreateFrame("Button", nil, plan)
	r.part = part
	ns.Place(r, plan, x, y, w, P.row)
	r.fill = r:CreateTexture(nil, "BACKGROUND")
	r.fill:SetAllPoints()
	K.Fade(r.fill, "HORIZONTAL", OC.accent, A.navFill, 0)
	r.accent = K.Solid(r, "ARTWORK", OC.accent)
	r.accent:SetPoint("TOPLEFT", 0, -U(O.nav.accentIn - 2))
	r.accent:SetPoint("BOTTOMLEFT", 0, U(O.nav.accentIn - 2))
	r.accent:SetWidth(U(O.nav.accent))
	r.name = K.Text(r, O.font.val, OC.text)
	r.name:SetPoint("LEFT", U(P.nameX), 0)
	r.name:SetText(part.name)
	r.now = K.Text(r, O.font.note, OC.note)
	r.now:SetPoint("RIGHT", -U(P.nowR), 0)
	r.now:SetJustifyH("RIGHT")
	r:SetScript("OnClick", function()
		pick(part.key)
	end)
	r:SetScript("OnEnter", function()
		plan.Point(part)
	end)
	r:SetScript("OnLeave", function()
		plan.Point(nil)
	end)
	return r
end

-- The picture and the names on a page, from its page.y; now() is the part picked, pick(key) picks one.
function K.LogPlan(page, parts, now, pick)
	local plan = CreateFrame("Frame", nil, page)
	plan:SetPoint("TOPLEFT", 0, -U(page.y))
	plan:SetSize(U(K.pageW), U(P.h))
	local pic = CreateFrame("Frame", nil, plan)
	plan.pic = pic
	pic:SetPoint("TOPLEFT")
	draw(pic)
	local B = boxes()
	pic:SetSize(U(B.w), U(B.h))
	plan.spots, plan.names = {}, {}
	local x = B.w + P.gapList
	for i, part in ipairs(parts) do
		for n in ipairs(boxesOf(B, part.key)) do
			local s = spot(plan, part, n, pick)
			plan.spots[#plan.spots + 1] = s
		end
		plan.names[i] = nameRow(plan, part, x, (i - 1) * P.row, K.pageW - x, pick)
	end

	local hot
	local function dress()
		for _, s in ipairs(plan.spots) do
			local on, over = s.part.key == now(), hot == s.part
			s.fill:SetShown(over and not on) -- never over what is picked: its own shade shows
			K.Recolor(s.edges, OC.accent, on and 1 or over and A.planHot or 0)
		end
		for _, r in ipairs(plan.names) do
			local on, over = r.part.key == now(), hot == r.part
			r.fill:SetShown(on or over)
			r.accent:SetShown(on)
			local c = on and OC.accent or C.white
			r.name:SetTextColor(c[1], c[2], c[3], (on or over) and 1 or OC.navText)
			r.now:SetText(r.part.says())
		end
	end
	function plan.Point(part)
		hot = part
		dress()
		K.Light(part and part.light, true)
	end
	local side
	function plan:Refresh()
		if side ~= ns.MapSide() then
			side = ns.MapSide()
			B = boxes()
			pic.Lay(B)
			for _, s in ipairs(self.spots) do
				local b = boxesOf(B, s.part.key)[s.i]
				ns.Place(s, pic, b[1], b[2], b[3], b[4])
			end
		end
		pic.Draw(B)
		dress()
	end
	K.controls[#K.controls + 1] = plan
	page.y = page.y + P.h
	return plan
end
