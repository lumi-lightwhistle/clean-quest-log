-- Clean Quest Log: the map behind the quest page's title (round 61, 23 Dec 2026, docs/decisions/page-head.md): a slice of the
-- zone's own map round where the quest takes you, in the page's brown, a dungeon's or raid's big painting likewise. Its own
-- colours come in once the quest is complete: already there on a page opened later, spreading from that place, once, when it
-- is completed as you look at it. A failed quest's stays brown; a battleground, or a place with no map, has none. Its pieces
-- are laid as the list's headings lay theirs (UI/List/HeadMap.lua: ns.HeadArt); sizes: L.pageMap.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local U = ns.U
local K = ns.PageKit
local A = ns.HeadArt
local max, min, sqrt = math.max, math.min, math.sqrt

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- Which place
----------------------------------------
-- Zone z's: { ui, pt } its map and the spot on it (of 100), { pic } a dungeon's or raid's painting; one with none: its
-- entrance's map, at the door. Or nil.
local function inZone(z, pt)
	local pic = z and L.headPlace.at[z]
	if not z or pic and pic.big then
		return z and { pic = pic } or nil
	end
	local ui, _, door = ns.ZoneMap(z)
	return ui and { ui = ui, pt = door and { door.x, door.y } or pt } or nil
end

-- What the page shows: where the quest's first goal with a known place is, else (nothing to do on the way) whom it goes to,
-- else its zone. The same before and after it is complete. pl: ns.QuestPlaces.
local function placeOf(ctx, pl)
	local q, at = ctx.q, ctx.step and (ns.Questie.StepPlaces(ctx.step) or {}).at
	local zone = ctx.step and (at and at.name or ctx.step.zone) or q.zone
	local p = zone and ns.HeadPlace(zone)
	if p and p.pic then
		return p.pic.big and { pic = p.pic } or p.k ~= 3 and inZone(ns.QuestZone(q)) or nil
	end
	for _, o in ipairs(pl.objs) do
		if o.pts or o.why then
			return inZone(o.z, o.pts and Logic.MidSpot(o.pts))
		end
	end
	local e = pl["end"]
	if e and #Logic.GoalsTold(q.goals, ctx.e.obj) == 0 then
		return inZone(e.z, e.x and e.y and { e.x, e.y })
	end
	return p and { ui = p.ui } or nil
end

----------------------------------------
-- Its picture: { w, h, pieces (units, from its top left), k (their size), masks, edge (the torn edge's mask), look }
----------------------------------------
-- What a zone is known by, where its heading's slice was picked to lie (L.headMap.at), or its middle.
local function known(ui)
	local at, M, S = L.headMap.at[ui], L.headMap, L.pageMap.known
	return at and { (at[1] + S[1]) / M.px * 100, (at[2] + S[2]) / S.high * 100 } or { 50, 50 }
end

local function mapArt(p)
	local M, files, mw, mh = L.pageMap, ns.MapFiles(p.ui)
	if not files then
		return nil
	end
	local k, pt, light = M.map / mw, p.pt or known(p.ui), L.headMap.at[p.ui]
	local x, y = pt[1] / 100 * mw - M.at[1] * M.w / k, pt[2] / 100 * mh - M.at[2] * M.h / k
	local torn = L.headMap.torn * mw / L.headMap.px
	light = light and light[3] or L.headMap.light
	return { w = M.w, h = M.h, k = k, pieces = Logic.CutMap(files, x, y, M.w / k, M.h / k), ink = "PageMapInk", light = "PageMapLight",
		edge = { (torn - x) * k, (torn - y) * k, (mw - 2 * torn) * k, (mh - 2 * torn) * k },
		brown = M.brown.lit / light, bright = min(M.colour.most, M.colour.lit / light), a = M.brown.a, over = M.colour.a }
end

local function paintArt(pic)
	local M, big, file = L.pageMap.paint, pic.big, L.headPlace.big.art
	local k = M.w / M.across
	local v = file[2] + max(0, big.y - M.up)
	return { w = M.w, h = M.h, k = k, ink = "PageMapPaint", light = "PageMapPaint",
		pieces = { { file = big.file, sub = 0, x = 0, y = 0, w = M.across, h = M.h / k, u0 = M.from / file[5],
			u1 = (M.from + M.across) / file[5], v0 = v / file[6], v1 = (v + M.h / k) / file[6] } },
		brown = M.brown.lit * big.low, bright = min(M.colour.most, M.colour.lit * big.low), a = M.brown.a, over = M.colour.a }
end

----------------------------------------
-- Drawing it: two sheets of pieces behind the words, the brown and its own colours over that, each in its own soft masks
----------------------------------------
local brown, colour -- { row, pool, n, x, top, lift (its sublevels), shape, edge (masks), disc (the colours': how far they reach) }

local function mask(s, file)
	local m = s.row:CreateMaskTexture()
	m:SetTexture(file, "CLAMP", "CLAMP")
	return m
end

local function sheet(lift)
	local s = { row = F.pageContent, pool = {}, n = 0, lift = lift }
	s.shape, s.edge = mask(s, WHITE), mask(s, WHITE)
	return s
end

local function put(s, m, file, x, y, w, h)
	m:SetTexture(file, "CLAMP", "CLAMP")
	m:SetPoint("TOPLEFT", s.row, "TOPLEFT", U(s.x + x), U(s.top - y))
	m:SetSize(U(w), U(h))
end

-- Picture `art` on sheet s in colour c, `a` strong in all; past whole, each piece once more over itself, adding the rest. What
-- you explored lies over the bare map, as strong together as the one.
local function lay(s, art, shape, c, a, grey)
	s.n, s.x, s.top = 0, L.ps.padL + L.ps.contentW + L.pageMap.right - art.w, L.pageMap.up
	a = Logic.Explored(art.pieces) and 1 - sqrt(1 - a) or a
	local passes, k = max(1, math.ceil(max(c[1], c[2], c[3]) - 0.02)), art.k
	for _, p in ipairs(art.pieces) do
		for i = 1, passes do
			local t = A.piece(s, p.file, (p.sub > 0 and 2 or 0) + (i > 1 and 1 or 0), p.x * k, p.y * k, p.w * k, p.h * k, p.u0, p.u1, p.v0,
				p.v1, nil, grey, i > 1)
			A.across(t, { max(0, c[1] - i + 1), max(0, c[2] - i + 1), max(0, c[3] - i + 1) }, 1, a, a)
			if not t.masked then
				t.masked = true
				t:AddMaskTexture(s.shape)
				t:AddMaskTexture(s.edge)
				if s.disc then
					t:AddMaskTexture(s.disc)
				end
			end
		end
	end
	put(s, s.shape, ns.MEDIA .. shape, 0, 0, art.w, art.h)
	local e = art.edge
	if e then
		put(s, s.edge, ns.MEDIA .. "PageMapEdge", e[1], e[2], e[3], e[4])
	else
		put(s, s.edge, WHITE, 0, 0, art.w, art.h)
	end
end

local function rest(s) -- its unused pieces away
	for i = s and s.n + 1 or 1, s and #s.pool or 0 do
		A.up(s.pool[i], false)
	end
end

----------------------------------------
-- The colours spreading
----------------------------------------
local driver, since

-- The colours reach `share` of their way out from the quest's place.
local function reach(share)
	local r = U(L.pageMap.spread.r) * share
	colour.disc:SetSize(2 * r, 2 * r)
end

local function settle()
	if since then
		since = nil
		driver:SetScript("OnUpdate", nil)
	end
	if colour then
		reach(1)
	end
end

local run = ns.Guard("page map", function(_, el)
	since = since + el
	local t = since / L.pageMap.spread.secs
	if t >= 1 then
		settle()
	else
		reach(max(0.001, t * t * (3 - 2 * t)))
	end
end, settle)

local function spread()
	settle()
	driver, since = driver or CreateFrame("Frame"), 0
	reach(0.001)
	driver:SetScript("OnUpdate", run)
end

----------------------------------------
-- On the page
----------------------------------------
local now = {} -- what it shows: { id (F.pageFor), key, p (its place, worked out from q and pl), done }

local function draw()
	local p, M = now.p, L.pageMap
	local art = p and (p.pic and paintArt(p.pic) or p.ui and mapArt(p)) or nil
	brown = brown or art and sheet(-8)
	if brown then
		brown.n = 0
	end
	if colour then
		colour.n = 0
	end
	if art then
		local c, b = M.tone, art.brown
		lay(brown, art, art.ink, { c[1] * b, c[2] * b, c[3] * b }, art.a, 1)
		if now.done then
			if not colour then
				colour = sheet(-4)
				colour.disc = mask(colour, ns.MEDIA .. "PageMapSpread")
			end
			lay(colour, art, art.light, { art.bright, art.bright, art.bright }, art.over)
			colour.disc:SetPoint("CENTER", colour.row, "TOPLEFT", U(colour.x + M.at[1] * art.w), U(colour.top - M.at[2] * art.h))
		end
	end
	rest(brown)
	rest(colour)
end

-- The page drawn for ctx (nil: no quest); reset: opened just now. Drawn again only for another place, or the quest done.
function K.PlaceMap(ctx, reset)
	local q, pl, p = ctx and ctx.q, ctx and ns.QuestPlaces(ctx.q), now.at
	if now.q ~= q or now.pl ~= pl or now.id ~= F.pageFor then
		p = ctx and placeOf(ctx, pl)
		now.q, now.pl, now.at = q, pl, p
	end
	local pt = p and p.pt
	local key = p and table.concat({ p.ui or p.pic.big.file, pt and pt[1] or "", pt and pt[2] or "", L.k }, ":")
	local done = ctx ~= nil and (ctx.q.ready or ctx.step and ctx.step.state == "done") and true or false
	local seen = not reset and now.id == F.pageFor and now.key == key and done and not now.done and F.page:IsVisible()
	if now.key ~= key or now.done ~= done then
		now.p, now.key, now.done = p, key, done
		draw()
		settle()
	end
	now.id = F.pageFor
	if seen and colour and colour.n > 0 then
		spread()
	end
end

ns.On("MAP_EXPLORATION_UPDATED", function() -- more of it to show, now or the next time the page is drawn
	if not now.p then
		return
	elseif F.page:IsVisible() then
		draw()
	else
		now.key = false
	end
end)
