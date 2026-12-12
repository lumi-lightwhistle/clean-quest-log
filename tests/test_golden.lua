-- golden: the frame tree, byte for byte (RESTRUCTURE-PLAN.md 5.1). Eight states (the mock's four quests, the abandon
-- popup, every idea off, a search with no match, the drawer closed) are each built at a fixed clock (1000, then 2 s
-- on), one-shot animations finished, and every object the stub holds is written one line each in creation order
-- (tests/golden/<state>.txt). A restructure step must leave every file identical; `python tools/golden.py` shows the
-- differences and `--update` rewrites the files (only for a deliberate new baseline). Also here: the frozen names keep
-- their R2 Lua types (tools/names-frozen.txt), and the in-game /run probes in docs/testing.md run on the stub.
GOLDEN = { order = {}, build = {} }

------------------------------------------------------------------------------------------------------------------------
-- The dump: one line per object, fields at their defaults left out; numbers rounded to 3 decimals by hand (the same
-- on every platform); other objects as #index (creation order, the stub's own frames first).
------------------------------------------------------------------------------------------------------------------------
local REGION = { Texture = true, FontString = true, MaskTexture = true, Line = true }
local NOT_FRAME = { Texture = true, FontString = true, MaskTexture = true, Line = true, AnimationGroup = true,
	Font = true, Animation = true, Alpha = true, Translation = true, Scale = true, Rotation = true, Path = true,
	LineScale = true, TextureCoordTranslation = true, FlipBook = true, VertexColor = true }

local function num(v)
	if v ~= v then
		return "nan"
	elseif v == math.huge or v == -math.huge then
		return v > 0 and "inf" or "-inf"
	end
	local n = math.floor(v * 1000 + 0.5)
	local sign = n < 0 and "-" or ""
	n = math.abs(n)
	local whole, frac = math.floor(n / 1000), n % 1000
	local s = sign .. ("%.0f"):format(whole)
	if frac ~= 0 then
		s = s .. "." .. (("%03d"):format(frac):gsub("0+$", ""))
	end
	return s
end

local function quote(s)
	return '"' .. s:gsub('[%c"\\]', function(c)
		if c == "\n" then
			return "\\n"
		elseif c == '"' or c == "\\" then
			return "\\" .. c
		end
		return ("\\%03d"):format(c:byte())
	end) .. '"'
end

local index

local function val(v)
	local t = type(v)
	if t == "number" then
		return num(v)
	elseif t == "string" then
		return quote(v)
	elseif t == "table" then
		if index[v] then
			return "#" .. index[v]
		end
		local keys, out = {}, {}
		for k in pairs(v) do
			if type(k) ~= "number" then
				keys[#keys + 1] = tostring(k)
			end
		end
		table.sort(keys)
		for i = 1, #v do
			out[#out + 1] = val(v[i])
		end
		for _, k in ipairs(keys) do
			out[#out + 1] = k .. "=" .. val(v[k])
		end
		return "{" .. table.concat(out, ",") .. "}"
	elseif t == "function" then
		return "fn"
	end
	return tostring(v)
end

-- The arguments a call kept ({ n = count, ... }), nils included.
local function args(a)
	local out = {}
	for i = 1, a.n or #a do
		out[i] = val(a[i])
	end
	return table.concat(out, ",")
end

local function list(t, n)
	local out = {}
	for i = 1, n or #t do
		out[i] = val(t[i])
	end
	return table.concat(out, ",")
end

local function sortedKeys(t)
	local keys = {}
	for k in pairs(t or {}) do
		keys[#keys + 1] = k
	end
	table.sort(keys)
	return keys
end

local function line(i, f)
	local out = { tostring(i), f._kind }
	local function add(s)
		out[#out + 1] = s
	end
	if f._name then
		add("name=" .. f._name)
	end
	if f._parent then
		add("parent=" .. val(f._parent))
	end
	if not f._shown then
		add("hidden")
	end
	if f._alpha ~= 1 then
		add("alpha=" .. num(f._alpha))
	end
	if f._scale ~= 1 then
		add("scale=" .. num(f._scale))
	end
	if not NOT_FRAME[f._kind] then
		add("level=" .. num(f:GetFrameLevel()))
	end
	if f._useParentLevel then
		add("parentlevel")
	end
	if f._strata then
		add("strata=" .. f._strata)
	end
	if REGION[f._kind] then
		add("layer=" .. tostring(f._layer or "ARTWORK") .. ":" .. num(f._sublevel or 0))
	end
	if f._inherits then
		add("inherits=" .. val(f._inherits))
	end
	if f._secure then
		add("secure")
	end
	if f._mouse then
		add("mouse")
	end
	if not f._enabled then
		add("disabled")
	end
	if f._checked then
		add("checked")
	end
	if WOW.focus == f then
		add("focus")
	end
	if f._id then
		add("id=" .. val(f._id))
	end
	if f._w or f._h then
		add("size=" .. (f._w and num(f._w) or "-") .. "x" .. (f._h and num(f._h) or "-"))
	end
	if #f._points > 0 then
		local pts = {}
		for _, p in ipairs(f._points) do
			pts[#pts + 1] = ("%s@%s.%s(%s,%s)"):format(p[1], p[2] and val(p[2]) or "-", tostring(p[3]), num(p[4]),
				num(p[5]))
		end
		table.sort(pts)
		add("points=" .. table.concat(pts, ";"))
	end
	if f._vscroll then
		add("vscroll=" .. num(f._vscroll))
	end
	if f._text ~= nil then
		add("text=" .. val(f._text))
	end
	if f._fontString then
		add("fontstring=" .. val(f._fontString))
	end
	if f._font then
		add("font=" .. list(f._font, 3))
	end
	if f._color then
		add("color=" .. list(f._color))
	end
	if f._vertex then
		add("vertex=" .. list(f._vertex))
	end
	if f._colorTex then
		add("colortex=" .. list(f._colorTex))
	end
	if f._texture ~= nil then
		add("texture=" .. val(f._texture) .. (f._texArgs and ("(" .. args(f._texArgs) .. ")") or ""))
	end
	if f._atlas ~= nil then
		add("atlas=" .. val(f._atlas) .. (f._atlasArgs and ("(" .. args(f._atlasArgs) .. ")") or ""))
	end
	if f._masks and #f._masks > 0 then
		add("masks=" .. list(f._masks))
	end
	if f._loop then
		add("loop=" .. f._loop)
	end
	if f._playing then
		add("playing")
	end
	for _, name in ipairs(sortedKeys(rawget(f, "_calls"))) do
		add(name .. "(" .. args(f._calls[name]) .. ")")
	end
	local scripts = sortedKeys(f._scripts)
	if #scripts > 0 then
		add("scripts=" .. table.concat(scripts, ","))
	end
	local events = sortedKeys(f._events)
	if #events > 0 then
		add("events=" .. table.concat(events, ","))
	end
	for _, k in ipairs(sortedKeys(f._attrs)) do
		add("attr." .. tostring(k) .. "=" .. val(f._attrs[k]))
	end
	return table.concat(out, " ")
end

-- Every object the stub holds, in creation order.
function GOLDEN.Dump(title)
	index = {}
	for i, f in ipairs(WOW.frames) do
		index[f] = i
	end
	local out = { "# " .. title .. " (tests/test_golden.lua; " .. #WOW.frames .. " objects)" }
	for i, f in ipairs(WOW.frames) do
		out[#out + 1] = line(i, f)
	end
	return table.concat(out, "\n") .. "\n"
end

------------------------------------------------------------------------------------------------------------------------
-- The twelve states (eight from R2, two painted from T1, two of the rewards tray from build 2)
------------------------------------------------------------------------------------------------------------------------
local function item(id, name)
	WOW.items[id] = { name = name, cached = true, icon = 134400, quality = 3 }
end

-- The window as the player opens it: the mock's log, Questie's chains, the saved quest and drawer wish.
local function open(sel, opts)
	opts = opts or {}
	WOW.now = 1000
	T.MockLog()
	if opts.prep then
		opts.prep()
	end
	T.FakeQuestie(opts.questie)
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ db = opts.db, cdb = { selected = sel, drawerWant = opts.drawer ~= false } })
	ns.Show()
	return ns
end

local function state(name, shimmer, build)
	GOLDEN.order[#GOLDEN.order + 1] = name
	GOLDEN.build[name] = function()
		local ns = build()
		WOW.Advance(2)
		WOW.FinishAnimations()
		return ns, shimmer
	end
end

state("6184-drawer-open", true, function()
	return open(6184)
end)
-- 92069 seeded as test_details.lua seeds it (T.MockLog leaves rewards empty), so the rewards grid is in the tree.
state("92069-rewards", true, function()
	return open(92069, { prep = function()
		local q = WOW.quests[92069]
		q.choices, q.rewards, q.money = { 3001, 3002 }, { 3003 }, 12345
		item(3001, "Claw Gloves")
		item(3002, "Tusk Belt")
		item(3003, "Hide Scrap")
		WOW.rewardData[92069] = true
	end })
end)
state("2741", true, function()
	return open(2741)
end)
state("3509", true, function()
	return open(3509)
end)
state("abandon-popup", true, function()
	local ns = open(6184)
	ns.F.abandon:Click()
	return ns
end)
-- Every idea off in the saved variables (the 19 keys, PLAN.md 4.10), as after a /reload with all of them switched off.
state("ideas-off", false, function()
	local ideas = {}
	for key in ([[spark caps shimmer light icons rules dropcap burn path seal trim tidy search badge warm shade edges
		gild knots]]):gmatch("%S+") do
		ideas[key] = false
	end
	return open(6184, { db = { ideas = ideas } })
end)
state("search-no-match", true, function()
	local ns = open(6184)
	ns.F.search:SetText("Zzz")
	return ns
end)
state("drawer-closed", true, function()
	return open(6184, { drawer = false })
end)
-- The painted Default theme (THEMES-PLAN.md 8.5): Full with the drawer open, Trimmed with it closed; its bar has
-- no shimmer (XP bar FINAL).
state("default-full", false, function()
	return open(6184, { db = { theme = "default", themeDetail = "full" } })
end)
state("default-trimmed", false, function()
	return open(6184, { db = { theme = "default", themeDetail = "trimmed" }, drawer = false })
end)
-- Build 2's rewards tray: the chain's rewards with reputation and the last step's items (the index built, one item
-- loaded), and a picked step.
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }
state("tray-rewards", true, function()
	local ns = open(6184, { questie = TRAY, prep = function()
		item(5001, "Shadowmore's Ring")
	end })
	WOW.NextFrame()
	return ns
end)
state("tray-step", true, function()
	local ns = open(6184, { questie = TRAY })
	ns.F.chainRows[4]:Click()
	return ns
end)

-- Builds a state and returns its dump (tools/golden.py calls this too).
function GOLDEN.Build(name)
	local ns, shimmer = GOLDEN.build[name]()
	return GOLDEN.Dump(name), ns, shimmer
end

local function readFile(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local s = f:read("*a")
	f:close()
	return s
end

local function lines(s)
	local out = {}
	for l in (s .. ""):gmatch("([^\n]*)\n") do
		out[#out + 1] = l
	end
	return out
end

local function cut(s)
	return #s > 400 and (s:sub(1, 400) .. " ...") or s
end

for _, name in ipairs(GOLDEN.order) do
	T.test("frame tree: " .. name, function()
		local got, ns, shimmer = GOLDEN.Build(name)
		T.eq(ns.F.xp.anim:IsPlaying(), shimmer, "the shimmer (a looping group) after the one-shot animations finish")
		local path = "tests/golden/" .. name .. ".txt"
		local want = readFile(CQL_ROOT .. "/" .. path)
		if not want then
			T.fail(("frame tree differs from tests/golden/: %s is missing (python tools/golden.py --update)"):format(
				path))
		end
		if got ~= want then
			local a, b = lines(want), lines(got)
			local i = 1
			while a[i] == b[i] and (a[i] or b[i]) do
				i = i + 1
			end
			T.fail(("frame tree differs from tests/golden/: %s line %d (%d lines kept, %d now)\n want: %s\n got:  %s\n"
				.. "(python tools/golden.py %s shows every difference)"):format(path, i, #a, #b, cut(a[i] or "(end)"),
				cut(b[i] or "(end)"), name))
		end
	end)
end

------------------------------------------------------------------------------------------------------------------------
-- Frozen names (tools/names-frozen.txt): each keeps its R2 Lua type, checked at the moment the list names
------------------------------------------------------------------------------------------------------------------------
local MOMENTS = { load = true, show = true, opening = true, toast = true, error = true, fallback = true }

local function frozen()
	local out, removed = {}, {}
	-- Names the user had removed with their feature (tools/names-removed.txt) are skipped.
	for l in (readFile(CQL_ROOT .. "/tools/names-removed.txt") or ""):gmatch("[^\n]+") do
		local name = l:match("^([%a_][%w_.]*)%s")
		if name then
			removed[name] = true
		end
	end
	for l in (readFile(CQL_ROOT .. "/tools/names-frozen.txt") or ""):gmatch("[^\n]+") do
		local tab, key, kind, moment = l:match("^(%a+)%.([%a_][%w_]*)%s+(%a+)%s+(%a+)")
		if tab and not removed[tab .. "." .. key] then
			out[#out + 1] = { name = tab .. "." .. key, tab = tab, key = key, kind = kind, moment = moment }
		end
	end
	return out
end

local function typeIn(ns, n)
	local t = n.tab == "ns" and ns or ns.Logic
	return type(t and t[n.key])
end

-- Checks every name of one moment; typeOf(n) gives the type it holds now.
local function checkMoment(names, moment, typeOf, wrong)
	for _, n in ipairs(names) do
		if n.moment == moment then
			n.checked = true
			local have = typeOf(n)
			if have ~= n.kind then
				wrong[#wrong + 1] = ("%s is %s, not %s (%s)"):format(n.name, tostring(have), n.kind, moment)
			end
		end
	end
end

local function noWrong(wrong)
	if #wrong > 0 then
		T.fail("frozen names lost their R2 Lua type (tools/names-frozen.txt):\n  " .. table.concat(wrong, "\n  "))
	end
end

T.test("frozen names keep their R2 Lua types: load, show, opening, toast, error", function()
	local names, wrong = frozen(), {}
	T.ok(#names > 150, "tools/names-frozen.txt lists today's names (" .. #names .. " read)")
	for _, n in ipairs(names) do
		T.ok(MOMENTS[n.moment], n.name .. ": unknown moment " .. n.moment)
	end
	WOW.now = 1000
	local D = T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
	local function now(n)
		return typeIn(ns, n)
	end
	checkMoment(names, "load", now, wrong)

	-- The show sets ns.pageOpening and the RenderAll it leads to clears it: read it as RenderAll starts.
	local real, opening = ns.RenderAll, {}
	ns.RenderAll = function(...)
		ns.RenderAll = real
		for _, n in ipairs(names) do
			if n.moment == "opening" then
				opening[n.name] = typeIn(ns, n)
			end
		end
		return real(...)
	end
	ns.Show()
	WOW.Advance(2)
	ns.RenderAll = real
	checkMoment(names, "opening", function(n)
		return opening[n.name] or "nil (no ns.RenderAll call on show)"
	end, wrong)
	checkMoment(names, "show", now, wrong)
	T.eq(type(ns.M), "table", "ns.M after show")
	for _, q in ipairs(D.quests) do
		T.ok(ns.M.byId[q.id], "ns.M holds the mock's quest " .. q.id)
	end
	T.eq(#ns.M.quests, #D.quests, "ns.M holds every quest of the mock's log, no more")

	ns.Toast("probe")
	checkMoment(names, "toast", now, wrong)

	T.eq(ns.Snapshot.WithSelected(6184, function()
		error("forced failure")
	end), false, "WithSelected returns false when its callback fails")
	T.ok(tostring(ns.lastError):find("forced failure", 1, true), "ns.lastError holds the error: " ..
		tostring(ns.lastError))
	checkMoment(names, "error", now, wrong)
	noWrong(wrong)
	for _, n in ipairs(names) do
		T.ok(n.checked or n.moment == "fallback", n.name .. " was not checked")
	end
end)

T.test("frozen names keep their R2 Lua types: fallback (loaded without the red button atlases)", function()
	local names, wrong = frozen(), {}
	T.MockLog()
	for _, a in ipairs({ "128-RedButton-Left", "_128-RedButton-Center", "128-RedButton-Right" }) do
		WOW.missingAtlas[a] = true
	end
	local ns = T.Load({ cdb = { selected = 6184 } })
	checkMoment(names, "fallback", function(n)
		return typeIn(ns, n)
	end, wrong)
	noWrong(wrong)
	local any = false
	for _, n in ipairs(names) do
		any = any or n.moment == "fallback"
	end
	T.ok(any, "tools/names-frozen.txt names the fallback flag")
end)

------------------------------------------------------------------------------------------------------------------------
-- The in-game probes (docs/testing.md, "In-game pixel check"): every line there that starts with /run is under 255
-- characters (WoW drops a longer line silently) and runs on the stub, in the order written
------------------------------------------------------------------------------------------------------------------------
T.test("the in-game /run probes in docs/testing.md run on the stub", function()
	local probes = {}
	for l in (readFile(CQL_ROOT .. "/docs/testing.md") or ""):gmatch("[^\n]+") do
		l = l:gsub("\r$", "")
		if l:match("^/run ") then
			probes[#probes + 1] = l
		end
	end
	T.ok(#probes >= 10, "docs/testing.md lists the probes (" .. #probes .. " found)")
	local ns = open(6184)
	WOW.Advance(2)
	local out, shots = {}, 0
	local realPrint, realShot = print, Screenshot
	print = function(...)
		local t = {}
		for i = 1, select("#", ...) do
			t[i] = tostring((select(i, ...)))
		end
		out[#out + 1] = table.concat(t, " ")
	end
	Screenshot = function()
		shots = shots + 1
	end
	local failed
	for i, p in ipairs(probes) do
		if #p >= 255 then
			failed = failed or ("probe %d is %d characters (WoW drops 255 or more): %s"):format(i, #p, cut(p))
		end
		local f, err = loadstring(p:sub(6))
		local ok = f and true
		if f then
			ok, err = pcall(f)
		end
		if not ok then
			failed = failed or ("probe %d fails on the stub: %s\n  %s"):format(i, tostring(err), cut(p))
		elseif p:find("anim:Stop()", 1, true) and ns.F.xp.anim:IsPlaying() then
			failed = failed or ("probe %d leaves the shimmer playing"):format(i)
		elseif p:find("RenderXP()", 1, true) and not ns.F.xp.anim:IsPlaying() then
			failed = failed or ("probe %d doesn't restart the shimmer"):format(i)
		end
	end
	print, Screenshot = realPrint, realShot
	if failed then
		T.fail(failed)
	end
	T.eq(shots, 1, "one probe takes the screenshot")
	-- The converter's lines: name, shown or "hidden", then left top right bottom in screen pixels from the top-left.
	local seen = {}
	for _, l in ipairs(out) do
		local name, vis, a, b, c, d = l:match("^(%S+)%s+(%S+)%s+([%d.-]+)%s+([%d.-]+)%s+([%d.-]+)%s+([%d.-]+)$")
		if name then
			a, b, c, d = tonumber(a), tonumber(b), tonumber(c), tonumber(d)
			T.ok(a < c and b < d, "a sane rect for " .. l)
			seen[name] = seen[name] or vis ~= "hidden"
		end
	end
	for _, name in ipairs({ "window", "pane", "tray", "xp", "popup" }) do -- the chain pane and its tray: build 2
		T.ok(seen[name], name .. " measured, shown, at least once")
	end
	T.eq(out[#out], "nil", "the last probe prints lastError: nil")
end)
