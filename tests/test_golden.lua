-- golden: the frame tree, byte for byte. Nine states (the mock's four quests, the abandon popup, a search with no match,
-- the drawer closed, the chain's rewards and a picked step) are each built at a fixed clock (1000, then 2 s on), the
-- quest's page opened as a pick opens it (the search stays on the list), one-shot animations finished, and every object
-- the stub holds is written one line each to tests/golden/<state>.txt: the first state whole, each other as what differs
-- from it. A change that isn't meant to touch the window leaves every file as it is; `python tools/golden.py` shows what
-- differs and `--update` rewrites the files (only for a deliberate new baseline: `git diff` then says what it did).
-- Also here: the frozen names keep their R2 Lua types (tools/names-frozen.txt), and the in-game /run probes in
-- docs/probes.md run on the stub.
GOLDEN = { order = {}, build = {} }

----------------------------------------
-- The names: a part goes by its key in ns.F (F.cog), a frame with a global name by that, a part in one of F's lists by its
-- place there (F.rows[3]), any other by its parent's name, its kind and its place among its parent's of that kind
-- (F.cog/Texture2, the second one made). So a new part is one new line, not a new number for every part after it.
----------------------------------------
local names, own -- of the objects being written: their names; the names that aren't made from the parent's

-- Every object the stub holds, each after its parent, in the order they were made; names and own filled.
local function nameParts()
	local F, listed, kids, order = T.ns.F, {}, {}, {}
	names, own = {}, {}
	local function give(t, f, name)
		if type(f) == "table" and f._kind and not (t[f] and t[f] < name) then
			t[f] = name
		end
	end
	for k, v in pairs(F) do
		give(own, v, "F." .. k)
		for i, f in pairs(type(v) == "table" and not v._kind and v or {}) do
			if type(i) ~= "table" then
				give(listed, f, "F." .. k .. (type(i) == "number" and "[" .. i .. "]" or "." .. tostring(i)))
			end
		end
	end
	for _, f in ipairs(WOW.frames) do
		own[f] = own[f] or f._name or listed[f]
		local p = f._parent or WOW
		kids[p] = kids[p] or {}
		table.insert(kids[p], f)
	end
	local taken = {}
	local function walk(p, path)
		local n = {}
		for _, f in ipairs(kids[p] or {}) do
			if not own[f] then
				n[f._kind] = (n[f._kind] or 0) + 1
			end
			local name = own[f] or path .. f._kind .. n[f._kind]
			T.ok(not taken[name], "two parts go by the name " .. name)
			names[f], taken[name], order[#order + 1] = name, true, f
			walk(f, name .. "/")
		end
	end
	walk(WOW, "")
	return order
end

----------------------------------------
-- The dump: one line per object, fields at their defaults left out; numbers rounded to 3 decimals by hand (the same
-- on every platform); other objects by their names, "^" the object's own parent
----------------------------------------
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

local parent -- of the object being written

local function val(v)
	local t = type(v)
	if t == "number" then
		return num(v)
	elseif t == "string" then
		return quote(v)
	elseif t == "table" then
		if names[v] then
			return v == parent and "^" or names[v]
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

local function line(f)
	parent = f._parent
	local out = { names[f], own[f] and f._kind } -- (a name made from the parent's says the kind)
	local function add(s)
		out[#out + 1] = s
	end
	if f._name then
		add("name=" .. f._name)
	end
	if parent and own[f] then
		add("parent=" .. names[parent])
	end
	if not f._shown then
		add("hidden")
	end
	if f._alpha ~= (f._vertex and f._vertex[4] or 1) then -- (its colour's own: said there)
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

-- Every object the stub holds, a line each.
function GOLDEN.Dump()
	local out, I = {}, CleanQuestLog._internal.Input
	for _, f in ipairs(nameParts()) do
		if not (I.holder and (f == I.holder or f:GetParent() == I.holder) or I.zone and (f == I.zone or f:GetParent() == I.zone)) then
			out[#out + 1] = line(f) -- (not the clear frames that keep the pictures: tests/test_window.lua has them)
		end
	end
	return table.concat(out, "\n") .. "\n"
end

-- One object's line with a "#" for every object in it, its own name too (tests/test_colours.lua compares two sessions').
local NONE = setmetatable({}, { __index = function(_, v)
	return v._kind and "#"
end })
function GOLDEN.Bare(f)
	names, own = NONE, NONE
	return line(f)
end

local function lines(s)
	local out = {}
	for l in s:gmatch("([^\n]*)\n") do
		out[#out + 1] = l
	end
	return out
end

-- The parts of a dump that differ from another's: "- NAME" for one that is only in the other (nothing under it is here
-- either), else the part's own line.
local function differences(other, dump)
	local there, here, out, gone = {}, {}, {}, nil
	for _, l in ipairs(lines(other)) do
		there[l:match("^%S+")] = l
	end
	for _, l in ipairs(lines(dump)) do
		here[l:match("^%S+")] = l
	end
	for _, l in ipairs(lines(other)) do
		local name = l:match("^%S+")
		if not here[name] and not (gone and name:sub(1, #gone + 1) == gone .. "/") then
			gone, out[#out + 1] = name, "- " .. name
		end
	end
	for _, l in ipairs(lines(dump)) do
		if there[l:match("^%S+")] ~= l then
			out[#out + 1] = l
		end
	end
	return table.concat(out, "\n") .. "\n"
end

----------------------------------------
-- The nine states
----------------------------------------
local function item(id, name)
	WOW.items[id] = { name = name, cached = true, icon = 134400, quality = 3 }
end

-- The window as the player opens it: the mock's log, Questie's chains, the saved quest and drawer wish; then its page
-- opened, as a pick does (opts.list: the list left showing).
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
	if not opts.list then
		ns.OpenSwap()
	end
	return ns
end

local function state(name, build)
	GOLDEN.order[#GOLDEN.order + 1] = name
	GOLDEN.build[name] = function()
		local ns = build()
		WOW.Advance(2)
		WOW.FinishAnimations()
		return ns
	end
end

state("6184-drawer-open", function()
	return open(6184)
end)
-- 92069 seeded as test_details.lua seeds it (T.MockLog leaves rewards empty), so the rewards grid is in the tree.
state("92069-rewards", function()
	return open(92069, { prep = function()
		local q = WOW.quests[92069]
		q.choices, q.rewards, q.money = { 3001, 3002 }, { 3003 }, 12345
		item(3001, "Claw Gloves")
		item(3002, "Tusk Belt")
		item(3003, "Hide Scrap")
		WOW.rewardData[92069] = true
	end })
end)
state("2741", function()
	return open(2741)
end)
state("3509", function()
	return open(3509)
end)
state("abandon-popup", function()
	local ns = open(6184)
	ns.F.abandon:Click()
	return ns
end)
state("search-no-match", function()
	local ns = open(6184, { list = true })
	ns.F.search:SetText("Zzz")
	ns.DrawUnseen(true) -- the page under the list too
	return ns
end)
state("drawer-closed", function()
	return open(6184, { drawer = false })
end)
-- The chain's rewards: reputation and the last step's items (the index built, one item loaded) on the Rewards view, and
-- a step on the page with the final reward on the panel's foot (round 44 part 2; the names from build 2's tray).
local TRAY = { extra = { [6182] = { reputationReward = { { 72, 50 } } }, [6187] = { reputationReward = { { 72, 25 },
	{ 47, 100 } } } }, items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187 } } } }
state("tray-rewards", function()
	local ns = open(6184, { questie = TRAY, prep = function()
		item(5001, "Shadowmore's Ring")
	end })
	WOW.NextFrame()
	ns.SetChainView("rewards")
	return ns
end)
state("tray-step", function()
	local ns = open(6184, { questie = TRAY })
	WOW.NextFrame()
	ns.ShowChain() -- (test_colours opens this state so too)
	ns.F.chainRows[4]:Click()
	return ns
end)

-- Builds a state and returns its file's text, given the first state's (tools/golden.py calls this too).
function GOLDEN.Record(name, first)
	GOLDEN.build[name]()
	local dump = GOLDEN.Dump()
	if name == GOLDEN.order[1] then
		return dump
	end
	return "# What differs from " .. GOLDEN.order[1] .. "; - NAME: not here, nor what is under it\n" .. differences(first, dump)
end

local readFile = T.readFile

local function cut(s)
	return #s > 400 and (s:sub(1, 400) .. " ...") or s
end

for _, name in ipairs(GOLDEN.order) do
	T.test("frame tree: " .. name, function()
		local first = name ~= GOLDEN.order[1] and readFile(CQL_ROOT .. "/tests/golden/" .. GOLDEN.order[1] .. ".txt")
		T.Kept(name .. ".txt", GOLDEN.Record(name, first), name)
	end)
end
-- a colour token one step off
T.catches('C.zone, C.count = hex("f4e8cb")', 'C.zone, C.count = hex("f4e8cc")')
-- every gradient's two ends swapped (ns.Gradient)
T.catches(", orient, first, last", ", orient, last, first")
-- the title bar's arrow and X built with the lights of a button that can be on (A.TitleArt)
T.catches("lights and rimLights(b, lights, size) or {}", "rimLights(b, glyph, size)")

----------------------------------------
-- Frozen names (tools/names-frozen.txt): each keeps its R2 Lua type, checked at the moment the list names
----------------------------------------
local MOMENTS = { load = true, show = true, error = true }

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

T.test("frozen names keep their R2 Lua types: load, show, error", function()
	local names, wrong = frozen(), {}
	T.ok(#names > 100, "tools/names-frozen.txt lists today's names (" .. #names .. " read)")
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

	ns.Show()
	WOW.Advance(2)
	checkMoment(names, "show", now, wrong)
	T.eq(type(ns.M), "table", "ns.M after show")
	for _, q in ipairs(D.quests) do
		T.ok(ns.M.byId[q.id], "ns.M holds the mock's quest " .. q.id)
	end
	T.eq(#ns.M.quests, #D.quests, "ns.M holds every quest of the mock's log, no more")

	T.ExpectErrors() -- the forced failure below is kept
	T.eq(ns.Snapshot.WithSelected(6184, function()
		error("forced failure")
	end), false, "WithSelected returns false when its callback fails")
	T.ok(tostring(ns.lastError):find("forced failure", 1, true), "ns.lastError holds the error: " ..
		tostring(ns.lastError))
	checkMoment(names, "error", now, wrong)
	noWrong(wrong)
	for _, n in ipairs(names) do
		T.ok(n.checked, n.name .. " was not checked")
	end
end)

----------------------------------------
-- The in-game probes (docs/probes.md, "In-game pixel check"): every line there that starts with /run is under 255
-- characters (WoW drops a longer line silently) and runs on the stub, in the order written
----------------------------------------
T.test("the in-game /run probes in docs/probes.md run on the stub", function()
	local probes = {}
	for l in (readFile(CQL_ROOT .. "/docs/probes.md") or ""):gmatch("[^\n]+") do
		l = l:gsub("\r$", "")
		if l:match("^/run ") then
			probes[#probes + 1] = l
		end
	end
	T.ok(#probes >= 10, "docs/probes.md lists the probes (" .. #probes .. " found)")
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
	for _, name in ipairs({ "window", "pane", "steps", "xp", "popup" }) do
		T.ok(seen[name], name .. " measured, shown, at least once")
	end
	T.eq(out[#out], "nil", "the last probe prints lastError: nil")
end)
