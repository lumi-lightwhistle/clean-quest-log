-- Clean Quest Log: the world path over the map (World, the continent, the zone), cut in the header's stone (rounds 44 and 71,
-- docs/decisions/path.md): a pointed groove after each step, World from the frame's edge and under the book; the place
-- the map shows lit from its foot, a step under the pointer too, whiter. While Blizzard's map is docked its own nav bar
-- lies clear over these for as long as they show (ns.HoldNav), step on step: every click and menu stays the game's,
-- nothing of it hooked, a menu's button only made to reach as far as its step is drawn (fitMenu), and ns.SyncPath
-- follows its buttons. While the map isn't here the path is a label of where it would be (ns.RenderPath).
-- The box: ns.PlacePath (UI/Frame/Mode.lua); sizes: L.mm.path; art: tools/make_art.py.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local U = ns.U

-- The steps drawn, kept: { first (at the band's edge), here (the place shown), left, right, text, menu, hot, over, open,
-- its regions }
local steps = {}

----------------------------------------
-- A step
----------------------------------------
local function make(path)
	local s = {}
	local function art(key, layer, sub, media, u0, u1)
		local t = path:CreateTexture(nil, layer, nil, sub)
		ns.Media(t, media)
		t:SetTexCoord(u0 or 0, u1 or 1, 0, 1)
		s[key] = t
		return t
	end
	local cut = L.mm.path.cut -- the light's art: its notch, a slice of its middle, its point
	art("notch", "BACKGROUND", 1, "PathArrow", 0, cut)
	art("body", "BACKGROUND", 1, "PathArrow", 0.45, 0.55)
	art("point", "BACKGROUND", 1, "PathArrow", 1 - cut, 1)
	art("groove", "ARTWORK", 0, "PathCut")
	art("shade", "ARTWORK", 1, "FoldArrow")
	art("arrow", "ARTWORK", 2, "FoldArrow")
	s.name = ns.Text(path, L.mm.path.font)
	return s
end

-- Its light and colours: the place shown always lit, any step under the pointer (`hot`: its name white; `over`: the pointer
-- on its menu's arrow) or with its menu open (its name white).
local function colour(s)
	local P, on = L.mm.path, s.hot or s.over or s.open
	local c, a = C.white, on and P.light.on or 0
	if s.here then
		c, a = C.pathHere, on and P.light.hot or P.light.here
	end
	s.notch:SetVertexColor(c[1], c[2], c[3], a)
	s.body:SetVertexColor(c[1], c[2], c[3], a)
	s.point:SetVertexColor(c[1], c[2], c[3], a)
	c = (s.hot or s.open) and C.white or s.here and C.pathHereName or C.pathName
	ns.Ink(s.name, c)
	c = on and C.pathArrowHot or C.pathArrow
	s.arrow:SetVertexColor(c[1], c[2], c[3], on and 1 or P.menu.a)
	s.shade:SetVertexColor(0, 0, 0, P.menu.shadeA)
end

-- Its boxes: from `left` to `right` in the band's units (the first from the band's edge), its point past the end, its light
-- from the groove before it to its own, its name where the nav bar has it (World's in the middle of what you see of it),
-- its menu's arrow over the game's.
local function place(s)
	local path, P = F.mmPath, L.mm.path
	local h, n, tip = path.h, P.notch, s.right + P.past - P.notch
	local from, first = s.left + P.past - n + P.lip, s.first
	local x = first and 0 or from + n
	s.notch:SetShown(not first)
	ns.Place(s.notch, path, from, 0, n, h)
	ns.Place(s.body, path, x, 0, tip - x, h)
	ns.Place(s.point, path, tip, 0, n, h)
	ns.Place(s.groove, path, s.right + P.groove.x, 0, P.groove.w, h)
	s.name:ClearAllPoints()
	if first then
		s.name:SetPoint("CENTER", path, "TOPLEFT", U((path.from + s.right) / 2), -U(h / 2))
	else
		s.name:SetPoint("LEFT", path, "TOPLEFT", U(s.left + P.bar.text * path.s), -U(h / 2))
	end
	local M = P.menu
	local mx, my = s.right - P.bar.menu * path.s - M.size / 2, (h - M.size) / 2
	ns.Place(s.arrow, path, mx, my, M.size, M.size)
	ns.Place(s.shade, path, mx, my + M.shade, M.size, M.size)
	s.arrow:SetShown(s.menu)
	s.shade:SetShown(s.menu)
end

local function show(s, on)
	if s.on == on then
		return
	end
	s.on = on
	for _, key in ipairs({ "notch", "body", "point", "groove", "shade", "arrow", "name" }) do
		s[key]:SetShown(on)
	end
	if s.click and not on then
		s.click:Hide()
	end
	s.left = nil -- placed afresh when it shows again: some of its parts don't
end

-- Step n of the path as given, only what changed.
local function draw(n, first, here, text, left, right, menu, hot, over, open)
	local s = steps[n]
	if not s then
		s = make(F.mmPath)
		steps[n] = s
	end
	show(s, true)
	if s.text ~= text then
		s.text = text
		s.name:SetText(text)
	end
	local moved = s.left ~= left or s.right ~= right or s.first ~= first or s.menu ~= menu or s.key ~= F.mmPath.key
	local lit = s.hot ~= hot or s.over ~= over or s.open ~= open or s.here ~= here
	if s.open ~= open then
		s.arrow:SetRotation(open and math.pi or 0)
		s.shade:SetRotation(open and math.pi or 0)
	end
	s.first, s.here, s.left, s.right, s.menu, s.hot, s.over, s.open = first, here, left, right, menu, hot, over, open
	if moved then
		s.key = F.mmPath.key
		place(s)
	end
	if lit then
		colour(s)
	end
end

-- The bar hidden by another add-on (Leatrix Maps' simple map frame): its buttons take no clicks, so a button of ours lies on each step that goes
-- somewhere, over the map's own frame. The lists of its menus are the game's alone: no arrow then.
local function clicker(n, left, right, ui)
	local s = steps[n]
	local b = s.click
	if not ui then
		if b then
			b:Hide()
		end
		return
	end
	if not b then
		b = CreateFrame("Button", nil, F.mmOver)
		s.click = b
		b:SetScript("OnClick", function(self)
			ns.MapDock.Focus({ ui = self.ui })
		end)
		ns.LevelMapOver()
	end
	b.ui = ui
	ns.Place(b, F.mmPath, left, 0, right + L.mm.path.past - left, F.mmPath.h)
	b:Show()
end

local function finish(n, map)
	F.mmPath.map = map -- the docked map these steps are of; none: read afresh by the next ns.SyncPath
	for i = n + 1, #steps do
		show(steps[i], false)
	end
	F.mmPath:SetShown(n > 0)
end

----------------------------------------
-- Blizzard's docked nav bar (each frame: UI/Map/MapDockWatch.lua)
----------------------------------------
-- the docked bar and what it had: { nav, alpha, ends = its first buttons' own hit insets, menus = by menu button:
-- { own = its own, left, key = what they are fitted to } }
local held
local FIRST = { "homeButton", "overflowButton" } -- World's, or the one that lists the hidden steps

-- The bar clear over our path, or seen again: as the path comes and goes, so it is never clear with nothing drawn for
-- it, also while a fight holds the docked map after the window has left.
local function navClear(on)
	if held then
		held.nav:SetAlpha(on and 0 or held.alpha)
	end
end

-- Its first button reaches over the next one: its clicks end where our step's point does.
local function fitEnds()
	local past = L.mm.path.past / F.mmPath.s
	for key in pairs(held.ends) do
		local b = held.nav[key]
		b:SetHitRectInsets(0, math.max(0, -(b.xoffset or 0) - past), 0, 0)
	end
end

-- A menu's button is small (B.hit), our step isn't (the user, 22 Dec 2026): on the place shown, whose name does
-- nothing in the game, all of it opens the list; on a step before it, all from the name's end on, as its name
-- goes to that map. As high as the band, to the step's point. Its clicks alone reach out: its list hangs where it did.
local function fitMenu(m, here, width)
	local path, P = F.mmPath, L.mm.path
	local B, s = P.bar, path.s
	local reach = here and width - P.past / s or B.step - B.text -- back from the step's end
	local left = B.menu + B.hit.w / 2 - reach
	local fit = held.menus[m]
	if not fit then
		fit = { own = { m:GetHitRectInsets() } }
		held.menus[m] = fit
	end
	if fit.left ~= left or fit.key ~= path.key then -- the bar's buttons are reused, for another place or step
		fit.left, fit.key = left, path.key
		local tall = (B.hit.h - path.h / s) / 2
		m:SetHitRectInsets(left, B.hit.w / 2 - B.menu - P.past / s, tall, tall)
	end
end

-- True while the pointer is on the button itself: not on another window over it, where the client can say.
local function pointed(b)
	if b.IsMouseMotionFocus then
		return b:IsMouseMotionFocus()
	end
	return b:IsMouseOver()
end

local function menuOpen(b)
	return b and b.IsMenuOpen and b:IsMenuOpen() or false
end

-- Where a step goes: its own map; World's to the topmost the game has over the one shown (Azeroth's parent, 946, isn't in Forever: MapDockWant.lua); the one that lists the hidden steps to the one before the next.
local WORLD_MAP = 1 -- Enum.UIMapType.World

local function goes(b, i, list, map)
	if i == 1 then
		return (ns.MapAbove(map, function(_, info)
			return info ~= nil and (info.mapType == WORLD_MAP or not ns.MapInfo(info.parentMapID))
		end))
	elseif i > 1 then
		return b.data and b.data.id
	end
	for _, next in ipairs(list) do
		if next:IsShown() then
			local info = next.data and next.data.id and ns.MapInfo(next.data.id)
			return info and info.parentMapID
		end
	end
end

-- One of its buttons as step n, starting at `left`; returns where the next one starts. A step's menu hangs from its
-- arrow; the button that lists the hidden steps is its own.
-- mine: the map it goes to, for a button of our own (false: to none; nil: the bar's own are there).
local function button(n, b, first, here, text, left, mine)
	local path, m = F.mmPath, b.MenuArrowButton
	local width = b:GetWidth()
	local right = left + (width + (b.xoffset or 0)) * path.s
	local menu = mine == nil and m ~= nil and m:IsShown()
	if menu and held then
		fitMenu(m, here, width)
	end
	local over = menu and pointed(m) or false
	local open = menu and menuOpen(m) or menuOpen(b)
	path.live = path.live or open
	local by = b
	if mine ~= nil then
		by = mine and steps[n] and steps[n].click
	end
	local hot = over and here or by and b:IsEnabled() and pointed(by) or false -- the place shown: its name is its menu's too
	draw(n, first, here, text, left, right, menu, hot, over, open)
	clicker(n, left, right, mine)
	return right
end

-- The path as the bar has it: a bar too short for all of it hides the first ones behind a button that lists them, here
-- the first one, "...". The last is the place shown, World too when it is alone. `map`: the map's ID; its buttons are read when that changes, while
-- the pointer is on the path (and as it leaves) or a menu is open, and else twice a second.
local EVERY = 0.5
function ns.SyncPath(nav, map)
	local path = F.mmPath
	local list = nav and nav.navList
	if not (path and path.h) then
		return
	elseif not list then -- nothing to follow: the bar shows itself
		finish(0)
		return
	end
	local over, now = path:IsMouseOver() and true or false, GetTime()
	if map and map == path.map and not (over or path.live) and now < path.due then
		return
	end
	path.live, path.due = over, now + EVERY
	local x, n = path.x, 0
	local gone = map and not nav:IsVisible()
	local function mine(b, i, here)
		if gone then
			return not here and goes(b, i, list, map) or false
		end
	end
	local more = nav.overflowButton
	if more and more:IsShown() then
		n, x = 1, button(1, more, true, false, "...", x, mine(more, 0))
	end
	for i, b in ipairs(list) do
		if b:IsShown() then
			n = n + 1
			x = button(n, b, i == 1, i == #list, b:GetText(), x, mine(b, i, i == #list))
		end
	end
	finish(n, map)
	if held and held.key ~= path.key then
		held.key = path.key
		fitEnds()
	end
end

-- The map docked (UI/Map/MapDock.lua), or let go: its bar as it was.
function ns.HoldNav(nav)
	ns.FreeNav()
	if not nav then
		return
	end
	held = { nav = nav, alpha = nav:GetAlpha(), ends = {}, menus = {} }
	for _, key in ipairs(FIRST) do
		held.ends[key] = nav[key] and { nav[key]:GetHitRectInsets() }
	end
	ns.SyncPath(nav)
	navClear(F.mmPath:IsVisible())
end

function ns.FreeNav()
	if held then
		navClear(false)
		for key, e in pairs(held.ends) do
			held.nav[key]:SetHitRectInsets(unpack(e))
		end
		for m, fit in pairs(held.menus) do
			m:SetHitRectInsets(unpack(fit.own))
		end
		held = nil
	end
end

----------------------------------------
-- The path with no map docked, and its box
----------------------------------------
-- The names after World, each as wide as the bar would have it: a label, so no menus.
function ns.RenderPath(names)
	local path, B = F.mmPath, L.mm.path.bar
	if not (path and path.h) then
		return
	end
	local function width(text)
		path.ruler:SetText(text)
		return path.ruler:GetStringWidth() / L.k
	end
	local s = path.s
	local x = path.x + math.min(B.homeMax * s, width(HOME) + B.home * s) + B.homeX * s
	draw(1, true, #names == 0, WORLD, path.x, x, false, false, false, false)
	clicker(1)
	for i, name in ipairs(names) do
		local right = x + width(name) + B.step * s
		draw(i + 1, false, i == #names, name, x, right, false, false, false, false)
		clicker(i + 1)
		x = right
	end
	finish(#names + 1)
end

function ns.HidePath()
	finish(0)
end

-- The path's frame on the band, under the docked map; the shade the book's ring casts on it.
function ns.BuildPath(band)
	local path = CreateFrame("Frame", nil, band)
	F.mmPath = path
	path:SetPoint("TOPLEFT", band, "TOPLEFT", 0, 0)
	path:Hide()
	local function follow() -- as it is now: said late, it may have come or gone again since
		navClear(path:IsVisible())
	end
	path:SetScript("OnShow", follow)
	path:SetScript("OnHide", follow)
	path.book = path:CreateTexture(nil, "BACKGROUND", nil, 2)
	ns.Media(path.book, "PathShade")
	path.ruler = ns.Text(path, L.mm.path.font) -- measures a name; never shown
	path.ruler:SetAlpha(0)
	path.ruler:SetPoint("TOPLEFT")
	ns.Paint(function()
		for _, s in ipairs(steps) do
			if s.left then
				colour(s)
			end
		end
	end)
end

-- Its box: the band's fill, w x h; the nav bar's start at x; ring: the book's ring is over its left end.
function ns.PlacePath(w, h, x, ring)
	local path, B = F.mmPath, L.mm.path.book
	path.h, path.x, path.s = h, x, L.mm.crumb.scale / L.k
	path.from = ring and B.x + B.r or 0 -- where what you see of it starts
	path.key = table.concat({ h, x, ring and 1 or 0, L.k }, "/")
	path.map = nil
	path:SetSize(U(w), U(h))
	path.book:SetShown(ring)
	if ring then -- the part of the disc on the band
		local R = B.shade
		local left, top = B.x - R, B.y - R
		ns.Place(path.book, path, 0, 0, B.x + R, h)
		path.book:SetTexCoord(-left / (2 * R), 1, -top / (2 * R), (h - top) / (2 * R))
	end
end
