-- Test harness: registers tests, loads the add-on in TOC order on the stand-in API (tests/wow.lua), and provides the
-- assertions. tools/runtests.py runs every test in a fresh Lua 5.1 state: wow.lua, this file, the suite, the test.
-- Globals set by the runner: CQL_ROOT (the add-on folder, forward slashes).
T = { order = {}, tests = {} }

function T.test(name, fn)
	T.order[#T.order + 1] = name
	T.tests[name] = fn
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
	CleanQuestLogDB = opts.db
	CleanQuestLogCharDB = opts.cdb
	local ns = opts.ns or {}
	for _, file in ipairs(T.TocFiles()) do
		local chunk = assert(loadfile(CQL_ROOT .. "/" .. file))
		chunk("CleanQuestLog", ns)
	end
	T.ns = ns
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
	-- The suites check the mock's geometry: the window at the mock's pane widths, unless opts.widths asks for the
	-- add-on's own default (the pane-size round, 13 Dec 2026: tests/test_widths.lua).
	if not opts.widths and ns.Layout then
		ns.Layout.DEFAULT_WIDTHS = ns.Layout.MOCK_WIDTHS
	end
	-- The window's height (M4, the corner grip): the mock's 558, unless opts.height asks for another default
	-- (tests/test_height.lua).
	if ns.Layout and ns.Layout.MOCK_HEIGHT then
		ns.Layout.DEFAULT_HEIGHT = opts.height or ns.Layout.MOCK_HEIGHT
	end
	WOW.Fire("ADDON_LOADED", "CleanQuestLog")
	if not opts.noLogin then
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

function T.raises(fn, msg)
	if pcall(fn) then
		error((msg or "expected an error") .. " (none raised)", 2)
	end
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
