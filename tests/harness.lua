-- Test harness: registers tests, loads the add-on in TOC order on the stand-in API (tests/wow.lua), and provides the
-- assertions. tools/runtests.py runs every test in a fresh Lua 5.1 state: wow.lua, this file, the suite, the test.
-- Globals set by the runner: CQL_ROOT (the add-on folder, forward slashes).
T = { order = {}, tests = {}, loaded = {} }

function T.test(name, fn)
	T.order[#T.order + 1] = name
	T.tests[name] = fn
end

-- Run by tools/runtests.py after each test that passed: an error a guard caught and kept (ns.errors, Core/Core.lua's
-- ns.Record) fails it, as an error out of the test would, unless the test said it expects errors.
function T.AfterTest()
	if T.errorsExpected then
		return
	end
	for _, ns in ipairs(T.loaded) do
		local e = ns.errors and ns.errors[1]
		if e then
			error(("%d error(s) kept, the newest %s: %s"):format(#ns.errors, e.area, e.msg), 0)
		end
	end
end

-- A test that makes errors on purpose: they don't fail it (it checks them itself).
function T.ExpectErrors()
	T.errorsExpected = true
end

-- The .toc's Lua files in load order.
function T.TocFiles()
	local out = {}
	local f = assert(io.open(CQL_ROOT .. "/CleanQuestLog.toc", "rb"))
	for line in f:read("*a"):gmatch("[^\r\n]+") do
		if not line:match("^#") and line:match("%.lua%s*$") then
			out[#out + 1] = (line:gsub("%s+$", ""):gsub("\\", "/"))
		end
	end
	f:close()
	return out
end

-- Loads the add-on: every file with ("CleanQuestLog", ns), then ADDON_LOADED and PLAYER_LOGIN (unless opts.noLogin).
-- opts.db / opts.cdb seed the saved variables; opts.ns is the namespace table to load into (test_dispatch.lua passes
-- one that records ns.On's registrations).
function T.Load(opts)
	opts = opts or {}
	-- The map-icons question (App/MapChoice.lua) waits for its own suite (opts.ask): elsewhere the account has answered
	if not opts.ask then
		opts.db = opts.db or {}
		if opts.db.mapChoice == nil and opts.db.mapAsked == nil then
			opts.db.mapAsked = true
		end
	end
	CleanQuestLogDB = opts.db
	CleanQuestLogCharDB = opts.cdb
	local ns = opts.ns or {}
	for _, file in ipairs(T.TocFiles()) do
		local chunk = assert(loadfile(CQL_ROOT .. "/" .. file))
		chunk("CleanQuestLog", ns)
	end
	T.ns = ns
	T.loaded[#T.loaded + 1] = ns
	-- ns.Place skips a repeat of its last arguments: check the region really is still where that put it (a region
	-- moved by other code would be left stale by the skip).
	ns.Checks.Place = function(r, parent, x, y, w, h)
		local p = r._points
		local ok = #p == 1 and p[1][1] == "TOPLEFT" and p[1][2] == parent and p[1][3] == "TOPLEFT"
			and math.abs(p[1][4] - x) < 1e-6 and math.abs(p[1][5] - y) < 1e-6
			and (not w or math.abs((r._w or -1) - w) < 1e-6) and (not h or math.abs((r._h or -1) - h) < 1e-6)
		if not ok then
			error("ns.Place skipped a region that other code moved", 2)
		end
	end
	ns.Checks.Anchor = function(r, point, rel, relPoint, x, y)
		local p = r._points
		if not (#p == 1 and p[1][1] == point and p[1][2] == rel and p[1][3] == relPoint
			and math.abs(p[1][4] - x) < 1e-6 and math.abs(p[1][5] - y) < 1e-6) then
			error("ns.Anchor skipped a region that other code moved", 2)
		end
	end
	-- K.PlaceText skips a repeat too: the text, anchor, width, colour and size must still be what it set.
	ns.Checks.Text = function(fs, m)
		local p, k = fs._points, ns.Layout.k
		local c, col, font = m.c, fs._color or {}, fs._font or {}
		local ok = #p == 1 and p[1][1] == m.point and p[1][2] == m.anchor and math.abs(p[1][4] - m.x) < 1e-6
			and math.abs(p[1][5] - m.y) < 1e-6 and fs._text == (m.text ~= nil and tostring(m.text) or nil)
			and math.abs((fs._w or -1) - m.w * k) < 1e-6 and col[1] == c[1] and col[2] == c[2] and col[3] == c[3]
			and math.abs((font[2] or -1) - m.size * k) < 1e-6
		if not ok then
			error("K.PlaceText skipped a font string that other code changed", 2)
		end
	end
	-- The suites check the mock's geometry: the window at the mock's pane widths.
	if ns.Layout then
		ns.Layout.DEFAULT_WIDTHS = ns.Layout.MOCK_WIDTHS
	end
	WOW.Fire("ADDON_LOADED", "CleanQuestLog")
	if not opts.noLogin then
		WOW.Fire("VARIABLES_LOADED") -- the character's CVars in (App/MapChoice.lua waits for both)
		WOW.Fire("PLAYER_LOGIN")
	end
	return ns
end

-- A quest log from the mock's data.js (tests/fixtures/mockdata.lua): zones in data order, quests as WOW.quests.
function T.MockLog(filter)
	local D = dofile(CQL_ROOT .. "/tests/fixtures/mockdata.lua")
	local spec, byZone = {}, {}
	for _, q in ipairs(D.quests) do
		if not filter or filter(q) then
			local z = byZone[q.zone]
			if not z then
				z = { name = q.zone }
				byZone[q.zone] = z
			end
			local goals = {}
			for i, g in ipairs(q.goals or {}) do
				goals[i] = { g[1] or g.name, g[2] or g.have or 0, g[3] or g.need or 1 }
			end
			z[#z + 1] = { id = q.id, title = q.title, level = q.level, complete = q.state == "ready", xp = q.xp or 0,
				objectives = goals, tag = q.tag, elite = q.elite, desc = q.desc, obj = q.obj, pushable = true,
				sample = q.sample }
		end
	end
	for _, zone in ipairs(D.zones) do
		if byZone[zone] then
			spec[#spec + 1] = byZone[zone]
		end
	end
	WOW.SetLog(spec)
	WOW.player.level, WOW.player.xp, WOW.player.max = D.player.level, D.player.xp, D.player.max
	WOW.maxQuests = D.maxQuests or 25
	return D
end

----------------------------------------
-- Assertions
----------------------------------------
local function show(v)
	if type(v) == "string" then
		return ("%q"):format(v)
	end
	return tostring(v)
end

function T.fail(msg)
	error(msg, 3)
end

function T.ok(v, msg)
	if not v then
		error((msg or "expected a true value") .. " (got " .. show(v) .. ")", 2)
	end
end

function T.eq(a, b, msg)
	if a ~= b then
		error((msg and (msg .. ": ") or "") .. "expected " .. show(b) .. ", got " .. show(a), 2)
	end
end

function T.near(a, b, tol, msg)
	tol = tol or 1e-6
	if type(a) ~= "number" or math.abs(a - b) > tol then
		error((msg and (msg .. ": ") or "") .. ("expected %s (+/- %s), got %s"):format(show(b), tol, show(a)), 2)
	end
end

-- Deep equality for plain tables.
local function same(a, b, path)
	if type(a) ~= type(b) then
		return false, path .. ": " .. show(a) .. " vs " .. show(b)
	end
	if type(a) ~= "table" then
		if a ~= b then
			return false, path .. ": " .. show(a) .. " vs " .. show(b)
		end
		return true
	end
	for k, v in pairs(a) do
		local ok, why = same(v, b[k], path .. "." .. tostring(k))
		if not ok then
			return false, why
		end
	end
	for k, v in pairs(b) do
		if a[k] == nil then
			return false, path .. "." .. tostring(k) .. ": missing (want " .. show(v) .. ")"
		end
	end
	return true
end

function T.same(a, b, msg)
	local ok, why = same(a, b, "value")
	if not ok then
		error((msg and (msg .. ": ") or "") .. why, 2)
	end
end

-- The word the line under the page's title ends in ("Complete", "Failed"; a step's "Done", "Not yet"), its dot left out.
function T.StateWord(fs)
	return (fs:GetText():gsub("^.*|r ", ""))
end

-- Helpers the suites share: a region's box in UIParent units from the window's top-left (or `of`'s), y down; the
-- shown list row drawing a quest; a file's bytes (nil if it is missing).
function T.box(ns, region, of)
	local wl, wt = WOW.AbsRect(of or ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

function T.rowFor(ns, id)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id == id then
			return row
		end
	end
end

-- The last line in chat, its colours off; nil when nothing was said.
function T.Chat()
	local line = WOW.printed[#WOW.printed]
	return line and (line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function T.readFile(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local s = f:read("*a")
	f:close()
	return s
end

-- The settings window (UI/Options/) as the user drives it: T.Setting(ns, label) opens it with the cog when it is
-- shut and gives the row with that label (a toggle's r:Click() flips it); T.Choice(r, text), a choice row's
-- segment with those words (s:Click() picks it, s.fill shows while it is the one picked).
function T.Setting(ns, label)
	if not (ns.F.options and ns.F.options:IsShown()) then
		ns.F.cog:Click()
	end
	return T.SettingRow(ns, label) or T.fail("no setting " .. label)
end

-- The settings' page of that name (the window must be open), and its part of that name; returns what is on show.
function T.SettingsPage(ns, name, part)
	local box = ns.Opt.Win.body.box
	for i, P in ipairs(ns.OPTION_PAGES) do
		if P.name == name then
			ns.F.options.nav[i]:Click()
			WOW.Advance(0.6)
			local page = box.leaves[i]
			for n, d in ipairs(part and page.box.defs or {}) do
				if d.name == part then
					page.parts[n]:Click()
					WOW.Advance(0.6)
					return page.box.leaves[n]
				end
			end
			return part == nil and page or T.fail("no part " .. tostring(part))
		end
	end
	T.fail("no page " .. name)
end

-- The built control with that label (spec.label) or that field (spec.field: two parts have a "Darkness"); a page is built on its first
-- visit, a part of one too, so one not yet shown is reached as the user does: their names clicked (the window must be open). nil when
-- no page has it.
function T.SettingRow(ns, label)
	local function built()
		for _, r in ipairs(ns.Opt.controls) do
			if r.spec and (r.spec.label == label or r.spec.field == label) then
				return r
			end
		end
	end
	local r = built()
	for i in ipairs(ns.OPTION_PAGES) do
		if not r then
			T.ok(ns.F.options and ns.F.options:IsShown(), "the settings window open to reach " .. label)
			ns.F.options.nav[i]:Click()
			r = built()
			local page = ns.Opt.Win.body.box.leaves[i]
			for _, b in ipairs(page.parts or {}) do
				if not r then
					b:Click()
					r = built()
				end
			end
		end
	end
	return r
end

function T.Choice(r, text)
	for _, s in ipairs(r.segs or {}) do
		if s.label:GetText() == text then
			return s
		end
	end
	T.fail("no choice " .. text)
end

-- The XP bar's one tooltip owner (ns.XPHover): the pointer walked across the ready segment's box on the bar's hit
-- frame. Over the box the ready tooltip; 1 unit past its end still the ready one, 2 past the bar's; back 1 past
-- still the bar's, half a unit inside the ready one; leaving hides it. which(): what the shown tooltip is, "ready" or
-- "bar" (default: classic's two tooltips, by their titles).
function T.HoverXP(ns, hit, ready, which)
	local function at(x, from)
		local edge = from == "left" and ready:GetLeft() or ready:GetRight()
		WOW.cursorX = (edge + ns.U(x)) * hit:GetEffectiveScale()
	end
	local function tip()
		if not GameTooltip:IsShown() then
			return nil
		end
		if which then
			return which()
		end
		local t = WOW.tooltip.lines[1].text
		return t == "Ready to turn in" and "ready" or ((t or ""):find("^Level") and "bar" or t)
	end
	at(1, "left")
	WOW.RunScript(hit, "OnEnter")
	T.eq(tip(), "ready", "over the ready segment: its tooltip")
	at(1, "right")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "ready", "1 past its right end: still the ready tooltip, no flicker")
	at(2, "right")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "bar", "2 past: the bar's tooltip")
	at(1, "right")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "bar", "back to 1 past: still the bar's")
	at(-0.5, "right")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "ready", "inside again: the ready tooltip")
	at(-1, "left")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "ready", "1 before its left end: still the ready tooltip")
	at(-2, "left")
	WOW.RunScript(hit, "OnUpdate", 0.01)
	T.eq(tip(), "bar", "2 before: the bar's")
	WOW.RunScript(hit, "OnLeave")
	T.eq(GameTooltip:IsShown(), false, "leaving the bar hides it")
	T.eq(hit:GetScript("OnUpdate"), nil, "and stops following")
	WOW.cursorX = nil
end

----------------------------------------
-- A MenuUtil stand-in that records the menus a generator builds (Blizzard_Menu's root description), and
-- MenuResponse. m.items: { kind ("title", "button", "checkbox", "radio", "divider"), text, isSel, setSel, data,
-- enabled (SetEnabled's argument: a boolean or a function the menu polls), items (a button's submenu) }, rebuilt on
-- each open (m.opened, m.owner). m.Find(list, text, ...): the item by text, walking submenus; m.Block(list, title):
-- the items after that title up to the next title or divider; m.Shape(list): "t:Title | b:Button | c:Box | r:Radio |
-- --", one level.
----------------------------------------
function T.FakeMenu()
	local m = { items = {}, opened = 0 }
	local function root(list)
		local r = {}
		local function add(it)
			list[#list + 1] = it
			return { SetEnabled = function(_, e)
				it.enabled = e
			end }
		end
		function r:CreateTitle(t)
			add({ kind = "title", text = t })
		end
		function r:CreateDivider()
			add({ kind = "divider" })
		end
		function r:CreateCheckbox(t, isSel, setSel, data)
			return add({ kind = "checkbox", text = t, isSel = isSel, setSel = setSel, data = data })
		end
		function r:CreateRadio(t, isSel, setSel, data)
			return add({ kind = "radio", text = t, isSel = isSel, setSel = setSel, data = data })
		end
		function r:CreateButton(t, fn)
			local it = { kind = "button", text = t, fn = fn, items = {} }
			list[#list + 1] = it
			local sub = root(it.items)
			function sub.SetEnabled(_, e)
				it.enabled = e
			end
			return sub
		end
		return r
	end
	MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		m.opened = m.opened + 1
		m.owner = owner
		m.items = {}
		gen(owner, root(m.items))
		return {}
	end }
	function m.Find(list, text, ...)
		for _, it in ipairs(list) do
			if it.text == text then
				if select("#", ...) == 0 then
					return it
				end
				return it.items and m.Find(it.items, ...)
			end
		end
		return nil
	end
	function m.Block(list, title)
		local out, on = {}, false
		for _, it in ipairs(list) do
			if on and (it.kind == "title" or it.kind == "divider") then
				break
			end
			if on then
				out[#out + 1] = it
			end
			on = on or (it.kind == "title" and it.text == title)
		end
		return out
	end
	function m.Shape(list)
		local out = {}
		for _, it in ipairs(list) do
			out[#out + 1] = it.kind == "divider" and "--" or (it.kind:sub(1, 1) .. ":" .. it.text)
		end
		return table.concat(out, " | ")
	end
	return m
end

----------------------------------------
-- A WorldMapFrame stand-in for Map mode's docked map (UI/Frame/MapDock.lua). C_Map.OpenWorldMap queues the game's
-- WORLD_MAP_OPEN; w.deliver() runs it as the game does on the next frame (shows the map windowed or maximised by
-- miniWorldMap, its quest panel by questLogOpen, sets the map and resets the zoom). test_mapmode.lua and
-- tests/profile.lua (the docked-map session) use it.
----------------------------------------
function T.FakeMap()
	local w = CreateFrame("Frame", "WorldMapFrame", UIParent)
	w:Hide()
	w:SetSize(702, 534)
	w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
	w.mapID, w.maxed, w.opens, w.zooms, w.queue = 1453, false, {}, {}, {}
	w.minimizedWidth, w.minimizedHeight = 702, 534 -- WorldMapMixin's windowed size (Blizzard_WorldMap.lua)
	function w.GetMapID(self)
		return self.mapID
	end
	function w.IsMaximized(self)
		return self.maxed
	end
	function w.GetHitRectInsets()
		return 0, 0, 0, 0
	end
	-- The game's view (Blizzard_MapCanvas's scroll container, forever branch). The canvas: the frame less its insets
	-- (2, 67, 3, 2) and the quest panel's width while it shows (the spacer). Zoom levels are made at the canvas's size
	-- when the map or its art changes (CreateZoomLevels); the view is reset on every show and after a rebuild
	-- (ResetZoom: the lerp from the last scroll by the scale ratio, clamped to the scroll extents at the size then);
	-- a size change alone makes nothing. The scroll is kept as the game keeps it: an offset for the width it was set at.
	local sc = CreateFrame("Frame", nil, w)
	w.ScrollContainer, w.expandedMapInsetsByMapID = sc, {}
	w:SetIsFrameBuffer(true) -- Blizzard_WorldMap.xml's frameBuffer="true"
	-- The game's PlayerMovementFrameFader (Blizzard_FrameXMLBase): the map's OnShow joins it, its OnHide leaves it (alpha
	-- 1); w.walk(moving): the fader's alpha while the player moves (50% with mapFade on) or stands. The add-on never
	-- calls it: each of its functions is an error.
	local function never()
		error("PlayerMovementFrameFader called by the add-on", 2)
	end
	PlayerMovementFrameFader = { AddFrame = never, AddDeferredFrame = never, RemoveFrame = never }
	WOW.cvars.mapFade = "1"
	w:SetScript("OnShow", function()
		w.fading = true
	end)
	function w.walk(moving)
		if w.fading then
			w:SetAlpha(moving and GetCVar("mapFade") == "1" and 0.5 or 1)
		end
	end
	w:SetScript("OnHide", function() -- the scroll container's OnHide (it hides with the map); the fader left
		sc.currentScale, sc.currentScrollX, sc.currentScrollY = nil, nil, nil
		w.fading = nil
		w:SetAlpha(1)
	end)
	local gameSize = w.SetSize -- the game's own sizing, past any test's guard
	function sc.GetWidth()
		return w:GetWidth() - 2 - 3 - (QuestMapFrame:IsShown() and (w.questLogWidth or 0) or 0)
	end
	function sc.GetHeight()
		return w:GetHeight() - 67 - 2
	end
	local function clamp(v, lo, hi)
		return math.max(lo, math.min(hi, v))
	end
	local function place(s, x, y) -- InstantPanAndZoom's end: the scale, the target scroll and its offsets
		local W, H = sc:GetWidth(), sc:GetHeight()
		local ex, ey = math.min(W * .5 / s / sc.lw, .5), math.min(H * .5 / s / sc.lh, .5)
		sc.currentScale, sc.targetScale = s, s
		sc.targetScrollX, sc.targetScrollY = clamp(x, ex, 1 - ex), clamp(y, ey, 1 - ey)
		sc.currentScrollX, sc.currentScrollY = sc.targetScrollX, sc.targetScrollY
		sc.hs, sc.vs = sc.targetScrollX * sc.lw - W / (2 * s), sc.targetScrollY * sc.lh - H / (2 * s)
	end
	function sc.reset() -- ResetZoom
		local s = sc.zoomLevels[1].scale
		local r = sc:GetCanvasScale() / s
		place(s, .5 + ((sc.currentScrollX or sc.targetScrollX or .5) - .5) * r, .5 + ((sc.currentScrollY or sc.targetScrollY or .5) - .5) * r)
	end
	function sc.make(ui) -- the scroll container's SetMapID: CreateZoomLevels at the canvas's size now, then ResetZoom
		local a = C_Map.GetMapArtLayers(ui)[1] or { layerWidth = 1000, layerHeight = 667 }
		sc.lw, sc.lh, sc.art = a.layerWidth, a.layerHeight, C_Map.GetMapArtID and C_Map.GetMapArtID(ui)
		sc.baseScale = math.min(sc:GetWidth() / sc.lw, sc:GetHeight() / sc.lh)
		local lo, hi = a.minScale or 1, a.maxScale or 1 -- one layer's levels, as CreateZoomLevels makes them
		local n = hi > lo and 2 + (a.additionalZoomSteps or 0) or 1
		sc.zoomLevels = {}
		local cur = 0
		for i = 0, n - 1 do
			cur = math.max(lo + (n > 1 and (hi - lo) / (n - 1) or 1) * i, cur + 0.01)
			sc.zoomLevels[#sc.zoomLevels + 1] = { scale = cur * sc.baseScale }
		end
		sc.reset()
	end
	function sc.GetCanvasScale()
		return sc.currentScale or sc.targetScale or 1
	end
	function sc.GetScaleForMinZoom()
		return sc.zoomLevels[1].scale
	end
	function sc.GetScaleForMaxZoom()
		return sc.zoomLevels[#sc.zoomLevels].scale
	end
	function sc.IsAtMinZoom()
		return sc:GetCanvasScale() == sc:GetScaleForMinZoom()
	end
	function sc.GetNormalizedHorizontalScroll()
		local s = sc:GetCanvasScale()
		return (2 * sc.hs * s + sc:GetWidth()) / (2 * sc.lw * s)
	end
	function sc.GetNormalizedVerticalScroll()
		local s = sc:GetCanvasScale()
		return (2 * sc.vs * s + sc:GetHeight()) / (2 * sc.lh * s)
	end
	-- the map set by the game (MapCanvasMixin:SetMapID): rebuilt only when the map or its art changes
	local function setMap(ui)
		local art = C_Map.GetMapArtID and C_Map.GetMapArtID(ui)
		if ui ~= w.mapID or art ~= sc.art or not sc.zoomLevels then
			w.mapID, w.mapArtID, w.expandedMapInsetsByMapID = ui, art, {}
			sc.make(ui)
		end
	end
	w.setMap = setMap
	-- the user's own zoom and pan (the game's doing: not ours, not counted)
	function w.userView(s, x, y)
		place(s, x, y)
	end
	function w.InstantPanAndZoom(self, s, x, y)
		self.zooms[#self.zooms + 1] = { s = s, x = x, y = y, combat = WOW.lockdown }
	end
	function w.HandleUserActionMaximizeSelf(self)
		self.maxed = true
	end
	w.NavBar = CreateFrame("Frame", nil, w)
	w.NavBar:SetPoint("TOPLEFT", w, "TOPLEFT", 66, -25)
	for _, key in ipairs({ "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderBottom", "InsetBorderLeft",
		"InsetBorderRight" }) do
		w.NavBar[key] = w.NavBar:CreateTexture(nil, "BORDER")
	end
	w.NavBar.bg = w.NavBar:CreateTexture(nil, "BACKGROUND") -- NavBarTemplate's tiled background (no key in the game)
	w.NavBar.overlay = CreateFrame("Frame", nil, w.NavBar)
	-- its buttons as the game's NavBar_AddButton lays them: { name, menu }, World's first (127 wide, the next 15 over
	-- it), a step's its name + 30, + 53 with a menu (whose button is 27 x 31), reused last one first; the last is the place shown, Disabled. `hidden`: how many of the
	-- first the bar has no room for, behind the button that lists them: 44 wide, the next 18 over it, its own menu
	function w.NavBar.fill(list, hidden)
		local bar = w.NavBar
		local function button(xoffset)
			local b = CreateFrame("Button", nil, bar)
			b.xoffset = xoffset
			b.text = b:CreateFontString()
			b.text:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
			b.GetText = function()
				return b.text:GetText()
			end
			return b
		end
		local function menu(b)
			function b:IsMenuOpen()
				return self.open or false
			end
			return b
		end
		bar.homeButton = bar.homeButton or button(-15)
		bar.overflowButton = bar.overflowButton or menu(button(-18))
		bar.overflowButton:SetWidth(44)
		bar.overflowButton:SetShown((hidden or 0) > 0)
		bar.freeButtons = bar.freeButtons or {}
		for i, b in ipairs(bar.navList or {}) do
			b:Hide()
			if i > 1 then
				table.insert(bar.freeButtons, b)
			end
		end
		bar.navList = {}
		for i, t in ipairs(list) do
			local b = i == 1 and bar.homeButton or table.remove(bar.freeButtons) or button()
			b.text:SetText(t[1])
			b.MenuArrowButton = b.MenuArrowButton or menu(CreateFrame("Button", nil, b))
			b.MenuArrowButton:SetSize(27, 31)
			b.MenuArrowButton:SetPoint("RIGHT", b, "TOPRIGHT", -2, -15)
			b.MenuArrowButton:SetShown(t[2] or false)
			b:SetWidth(i == 1 and 127 or b.text:GetStringWidth() + (t[2] and 53 or 30))
			b.on = i < #list
			b.IsEnabled = function()
				return b.on
			end
			b:SetShown(i > (hidden or 0))
			bar.navList[i] = b
		end
	end
	w.NavBar.fill({ { "World" }, { "Kalimdor" }, { "Azshara", true } })
	w.BorderFrame = CreateFrame("Frame", nil, w)
	w.BorderFrame.Bg = w:CreateTexture(nil, "BACKGROUND")
	w.SidePanelToggle = CreateFrame("Button", nil, w)
	w.BlackoutFrame = CreateFrame("Frame", nil, w)
	QuestMapFrame = CreateFrame("Frame", "QuestMapFrame", w)
	QuestMapFrame:Hide()
	SetCVar = function(k, v)
		WOW.cvars[k] = v ~= nil and tostring(v) or nil
	end
	WOW.cvars.miniWorldMap, WOW.cvars.questLogOpen = "0", "1"
	C_Map.OpenWorldMap = function(ui)
		if WOW.lockdown then -- refused from add-on code in combat, as the game does (taint.log, 21 Dec 2026)
			w.refused = (w.refused or 0) + 1
			return
		end
		w.opens[#w.opens + 1] = { ui = ui, mini = GetCVar("miniWorldMap"), log = GetCVar("questLogOpen") }
		w.queue[#w.queue + 1] = ui or false
	end
	function w.deliver()
		local q = w.queue
		w.queue = {}
		for _, ui in ipairs(q) do
			if not w:IsShown() then
				-- this client (in game 16 Dec 2026): the requested map is set first, then the map's deferred OnShow sets the
				-- player's map and resets the view; w.showFirst: the other order (OnShow, then the requested map)
				if ui and not w.showFirst then
					setMap(ui)
				end
				local first = not w.shownOnce
				if first then -- the first show after a login reads the CVars; later ones keep the last state
					w.shownOnce = true
					w.maxed = GetCVar("miniWorldMap") ~= "1"
					QuestMapFrame:SetShown(GetCVar("questLogOpen") == "1")
					if not w.maxed then
						gameSize(w, 702, 534) -- the game's Minimize: its windowed size (its own call: never refused)
					end
				end
				w.BlackoutFrame:SetShown(w.maxed)
				w:Show()
				if first then
					sc.make(w.mapID) -- Minimize's OnFrameSizeChanged
				end
				if WOW.playerMap then -- OnShow: the player's map, then ResetZoom
					setMap(WOW.playerMap)
				end
				sc.reset()
				if ui and w.showFirst then
					setMap(ui)
				end
			elseif ui then
				setMap(ui)
			end
			WOW.Fire("WORLD_MAP_OPEN", ui or nil)
		end
		if w.afterShow then -- the same frame as the game's show, before our take (a test's hook)
			w.afterShow()
		end
		WOW.NextFrame()
	end
	return w
end

----------------------------------------
-- A Questie stand-in over tests/fixtures/chains.lua (the QuestieDB graph the mock's chains came from). Like the real
-- install it offers both QuestieDB's public API (LibQuestieDB.Quest / .Npc / .Object with .Get, RequireContract) and
-- Questie's internal module (QuestieLoader "QuestieDB"). opts.api = "both" (default), "public" or "internal";
-- opts.contract / opts.minContract = the installed QuestieDB's supported range (default 1..5). opts.extra = { [questID] =
-- { field = value } } laid over the fixture's quests (reputationReward, build 2); opts.items = { [itemID] = { field =
-- value } } offers LibQuestieDB.Item (with GetAllIds) for the tray's item index (and QuestieDB.QueryItemSingle for the
-- map's item drops); opts.ready = false: Questie loading. opts.zones = { ui = { [areaID] = uiMapID }, dungeons =
-- { [areaID] = { name, { { zoneID, x, y } } } } } offers Questie's ZoneDB (the map, build 3).
----------------------------------------
function T.FakeQuestie(opts)
	opts = opts or {}
	local F = dofile(CQL_ROOT .. "/tests/fixtures/chains.lua")
	T.chains = F
	local quests = opts.quests or F.quests
	if opts.extra then
		local base = quests
		quests = setmetatable({}, { __index = function(_, id)
			local q, x = base[id], opts.extra[id]
			if not x then
				return q
			end
			local out = {}
			for k, v in pairs(q or {}) do
				out[k] = v
			end
			for k, v in pairs(x) do
				out[k] = v
			end
			return out
		end })
	end
	local api = opts.api or "both"
	T.reads = { public = 0, internal = 0 }
	local function row(t, id)
		local r = t[id]
		if not r then
			return nil
		end
		return { name = r.name, zoneID = r.zoneID, spawns = r.spawns }
	end
	local db = {}
	function db.QueryQuestSingle(id, field)
		T.reads.internal = T.reads.internal + 1
		local q = quests[id]
		if not q then
			return nil
		end
		return q[field]
	end
	function db:GetNPC(id)
		T.reads.internal = T.reads.internal + 1
		return row(F.npcs, id)
	end
	function db:GetObject(id)
		T.reads.internal = T.reads.internal + 1
		return row(F.objects, id)
	end
	local function entity(t)
		return { Get = function(id, key)
			T.reads.public = T.reads.public + 1
			local r = t[id]
			return r and r[key]
		end }
	end
	if api ~= "internal" then
		local hi, lo = opts.contract or 5, opts.minContract or 1
		LibQuestieDB = {
			RequireContract = function(n)
				return n >= lo and n <= hi
			end,
			Quest = entity(quests), Npc = entity(F.npcs), Object = entity(F.objects),
		}
		if opts.items then
			local items = entity(opts.items)
			function items.GetAllIds()
				local ids = {}
				for id in pairs(opts.items) do
					ids[#ids + 1] = id
				end
				table.sort(ids)
				return ids
			end
			LibQuestieDB.Item = items
		end
	end
	if opts.items then
		function db.QueryItemSingle(id, field)
			T.reads.internal = T.reads.internal + 1
			local it = opts.items[id]
			return it and it[field]
		end
	end
	local zdb
	if opts.zones then
		local Z = opts.zones
		zdb = {}
		function zdb.IsDungeonZone(zid)
			return (Z.dungeons or {})[zid] ~= nil
		end
		function zdb:GetUiMapIdByAreaId(zid)
			return (Z.ui or {})[zid]
		end
		function zdb:GetParentZoneId(zid)
			return (Z.parents or {})[zid]
		end
		function zdb:GetDungeonLocation(zid)
			local d = (Z.dungeons or {})[zid]
			return d and d[2]
		end
		function zdb:GetLocalizedDungeonName(zid)
			local d = (Z.dungeons or {})[zid]
			return d and d[1]
		end
	end
	local xp = {}
	function xp:GetQuestLogRewardXP(id)
		local q = quests[id]
		return q and q.xp or 0
	end
	local mods = { QuestieDB = (api ~= "public") and db or nil, QuestXP = xp, ZoneDB = zdb }
	QuestieLoader = { ImportModule = function(_, name)
		return mods[name]
	end }
	Questie = { API = { isReady = opts.ready ~= false } }
	WOW.areaNames = F.zones
	return F
end
