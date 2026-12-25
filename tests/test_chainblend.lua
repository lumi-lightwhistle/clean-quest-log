-- chainblend: a choice about the chain's second lines tried in the settings (UI/Drawer/Chain/ChainBlend.lua; the user, 24 Dec 2026: "only
-- the thing that changes", docs/decisions/settings-feel.md): what stays the same never fades; a line's words go over into the other
-- ones, new lines open between the steps, those under them move along and the panel's foot with them; sent elsewhere on the way it goes
-- on from what is on the screen; and in the end it is the chain drawn afresh.
local SOON = 0.6
local ZONES = { ui = { [28] = 1422, [139] = 1423 }, dungeons = { [2017] = { "Stratholme", { { 139, 31, 16 } } } } }

-- The log open; on Settings > Quest chain (the example), or with `own` in Edit mode on quest 3509's (19 steps, folded).
local function open(db, own)
	T.MockLog()
	T.FakeQuestie({ zones = ZONES })
	for _, ui in ipairs({ 1422, 1423 }) do
		WOW.mapArt[ui] = { layer = { layerWidth = 1004, layerHeight = 669, tileWidth = 1004, tileHeight = 669 }, tiles = { ui } }
	end
	WOW.mapInfo = { [1422] = { name = "Western Plaguelands" }, [1423] = { name = "Eastern Plaguelands" } }
	db = db or {}
	db.schema = 3
	local ns = T.Load({ db = db, cdb = { selected = own and 3509 or 6184 } })
	ns.Show()
	WOW.Advance(1)
	if own then
		ns.F.editSwitch:Click()
		WOW.Advance(0.1)
		ns.Edit.Show("steps")
	else
		ns.F.cog:Click()
		for i, P in ipairs(ns.OPTION_PAGES) do
			if P.name == "Quest chain" then
				ns.F.options.nav[i]:Click()
			end
		end
	end
	WOW.Advance(1)
	T.ok(ns.DrawerIsOpen() and (own ~= nil) == (ns.ExampleChain() == nil), "a chain is there")
	return ns
end

-- How much of f shows, all it stands on counted.
local function shows(f)
	local a = 1
	while f and f ~= UIParent do
		if not f:IsShown() then
			return 0
		end
		a, f = a * f:GetAlpha(), f:GetParent()
	end
	return a
end

local function top(ns, f)
	local _, t = WOW.AbsRect(f)
	local _, at = WOW.AbsRect(ns.F.drawer)
	return (at - t) / ns.F.drawer:GetEffectiveScale()
end

-- What is on the screen: { rows = { [k] = { y, h, name, lines = { [words] = how much shows } } }, heads = { { y, name } }, high }.
local function screen(ns)
	local F, out = ns.F, { rows = {}, heads = {}, high = ns.F.drawer:GetHeight() }
	for k, row in ipairs(F.chainRows) do
		if row:IsShown() and row.data then
			local r = { y = top(ns, row), h = row:GetHeight(), name = shows(row.title), lines = {} }
			for _, fs in ipairs({ row:GetRegions() }) do
				if fs:GetObjectType() == "FontString" and fs ~= row.title and fs:GetText() and shows(fs) > 0 then
					r.lines[fs:GetText()] = (r.lines[fs:GetText()] or 0) + shows(fs)
				end
			end
			out.rows[k] = r
		end
	end
	for i, h in ipairs(F.chainHeads) do
		if h:IsShown() then
			out.heads[i] = { y = top(ns, h), name = shows(h.name) }
		end
	end
	return out
end

-- Everything the panel shows, as one text: every region's kind, place, strength and words.
local function all(ns)
	local out = {}
	local function walk(f)
		for _, list in ipairs({ { f:GetRegions() }, { f:GetChildren() } }) do
			for _, r in ipairs(list) do
				if r:IsShown() then
					local l, t, right, b = WOW.AbsRect(r)
					local text = r:GetObjectType() == "FontString" and r:GetText() or ""
					local c = r._gradient and T.dump and T.dump(r._gradient) or ""
					out[#out + 1] = ("%s %.2f %.2f %.2f %.2f %.3f %s%s"):format(r:GetObjectType(), l or 0, t or 0, right or 0, b or 0, r:GetAlpha(), text, c)
					if r.GetRegions then
						walk(r)
					end
				end
			end
		end
	end
	walk(ns.F.drawer)
	return table.concat(out, "\n")
end

-- Nothing on its way, and the same as when it is all drawn afresh.
local function settled(ns, what)
	T.ok(ns.Resting(), what .. ": nothing runs")
	local was = all(ns)
	ns.F.chainRowsKey = nil
	for _, h in ipairs(ns.F.chainHeads) do
		h.key, h.shadeKey, h.ruleKey = nil, nil, nil
	end
	ns.RenderDrawer()
	T.ok(#was > 1000 and was == all(ns), what .. ": as drawn afresh")
	T.eq(#ns.errors, 0)
end

-- fn(screen before, screen now, frame) every hundredth of a second from now on, until nothing moves; the last screen.
local function watch(ns, fn)
	local was, n = screen(ns), 0
	repeat
		WOW.Advance(0.01)
		n = n + 1
		local now = screen(ns)
		fn(was, now, n)
		was = now
	until ns.Resting() or n > 60
	T.ok(n > 3 and n < 40, "there soon, on its way for a few frames: " .. n)
	return was
end

-- What no frame may do, whatever changes: a step's name or a place's faded, a step off the one before it.
local function whole(ns, now, n)
	local at = "frame " .. n .. ": "
	for k, r in pairs(now.rows) do
		T.near(r.name, 1, 1e-6, at .. "step " .. k .. "'s name whole")
		local nxt = now.rows[k + 1]
		if nxt and math.abs(nxt.y - r.y) < 60 then
			T.ok(nxt.y >= r.y + r.h - 0.6, at .. "step " .. k + 1 .. " under the one before it")
		end
	end
	for i, h in ipairs(now.heads) do
		T.near(h.name, 1, 1e-6, at .. "place " .. i .. "'s name whole")
	end
	T.near(shows(ns.F.drawerContent), 1, 1e-6, at .. "the steps never go")
end

local function try(ns, values)
	values.autoChain = true
	ns.TrySettings(values)
end

T.test("Step details tried: that one line goes over into the other words; nothing else moves or fades", function()
	local ns = open()
	local before = screen(ns)
	local mine = ns.ExampleChain().current
	local todo = next(before.rows[mine].lines)
	try(ns, { chainLine = "where" })
	local both, zone = false, 0
	local function same(was, now, n)
		whole(ns, now, n)
		T.near(now.high, before.high, 1e-6, "the panel as high")
		for k, r in pairs(now.rows) do
			T.near(r.y, before.rows[k].y, 1e-6, "step " .. k .. " where it was")
			T.eq(next(r.lines) ~= nil, k == mine, "step " .. k .. "'s second line")
		end
		for i, h in ipairs(now.heads) do
			T.near(h.y, before.heads[i].y, 1e-6)
		end
		return now.rows[mine].lines
	end
	local after = watch(ns, function(was, now, n)
		local l = same(was, now, n)
		local a, b = l[todo] or 0, l["Eastern Plaguelands"] or 0
		T.near(a + b, 1, 0.02, "frame " .. n .. ": never a gap, never twice as strong")
		T.ok(b >= zone - 1e-6, "coming only")
		both, zone = both or a > 0.05 and b > 0.05, b
	end)
	T.ok(both, "the one goes over into the other")
	T.same(after.rows[mine].lines, { ["Eastern Plaguelands"] = 1 })
	settled(ns, "Zone tried")
	-- off it, and back half way: on from what shows
	try(ns, {})
	WOW.Advance(0.02)
	local half = screen(ns).rows[mine].lines["Eastern Plaguelands"]
	T.ok(half and half < 1, "going again")
	try(ns, { chainLine = "where" })
	T.near(screen(ns).rows[mine].lines["Eastern Plaguelands"], half, 0.2, "from what shows")
	watch(ns, function(was, now, n)
		same(was, now, n)
	end)
	settled(ns, "back on Zone")
end)
-- a choice about the second lines takes the whole chain away and back
T.catches("\t\tns.BlendSteps(redraw)\n", '\t\tthrough("chain", redraw)\n')
-- the old words go at once
T.catches("old and row:IsShown() and row.data", "false")

-- Every step goes to where it is to be with no way back and no jump; the panel's foot with them.
local function glides(ns, from, to, was, now, n)
	whole(ns, now, n)
	local function along(a, b, x0, x1, what)
		if math.abs(b - a) < 0.5 then
			T.near(x1, b, 0.6, what .. " holds still")
			return
		end
		local way = (x1 - x0) / (b - a)
		T.ok(way > -0.01 and way < 0.5, ("frame %d: %s goes there, no jump (%.2f of the way)"):format(n, what, way))
	end
	along(from.high, to.high, was.high, now.high, "the panel's foot")
	for k, r in pairs(now.rows) do
		local a, b = from.rows[k], to.rows[k]
		along(a.y, b.y, was.rows[k].y, r.y, "step " .. k)
		if math.abs(a.h - b.h) > 1 then -- a line that comes or goes: seen only where there is room for it
			local room, line = (r.h - math.min(a.h, b.h)) / math.abs(a.h - b.h), 0
			for _, v in pairs(r.lines) do
				line = line + v
			end
			T.ok(line <= math.max(0, (room - 0.3) / 0.7) + 0.05, ("frame %d: step %d's line %.2f there, %.2f of its room"):format(n, k, line, room))
		end
		for words in pairs(to.rows[k].lines) do
			if from.rows[k].lines[words] then
				T.near(r.lines[words] or 0, 1, 1e-6, "a line there before and after is whole")
			else
				T.ok((r.lines[words] or 0) - (was.rows[k].lines[words] or 0) < 0.6, "a new line comes in")
			end
		end
	end
end

local WAYS = { { "mine", "open" }, { "mine", "all" }, { "open", "all" }, { "all", "open" }, { "all", "mine" }, { "open", "mine" } }

T.test("Steps with details tried: the new lines open between the steps, which move along with the panel's foot; both sides, two sizes", function()
	for _, side in ipairs({ "near", "far" }) do
		for _, size in ipairs({ 100, 80 }) do
			local ns, there = open({ mapChain = side, scale = size }), {}
			for _, m in ipairs({ "mine", "open", "all" }) do
				ns.KeepSettings({ chainRows = m })
				WOW.Advance(SOON)
				there[m] = screen(ns)
			end
			for _, w in ipairs(WAYS) do
				ns.KeepSettings({ chainRows = w[1] })
				WOW.Advance(SOON)
				try(ns, { chainRows = w[2] })
				local a, b = there[w[1]], there[w[2]]
				T.ok(math.abs(a.high - b.high) > 10, "another height")
				glides(ns, a, b, a, screen(ns), 0) -- the pointer's own frame
				watch(ns, function(was, now, n)
					glides(ns, a, b, was, now, n)
				end)
				settled(ns, side .. " " .. size .. ": " .. w[1] .. " to " .. w[2])
				try(ns, {})
				WOW.Advance(SOON)
				settled(ns, "off it again")
			end
		end
	end
end)
-- the steps jump to make room
T.catches("mix(a.rows[i].y, r.y, k)", "r.y")
-- the panel's foot jumps
T.catches("mix(a.need, b.need, k)", "b.need")
-- a new line comes in over the next step's name
T.catches("\t\tif q.alone then\n", "\t\tif false then\n")

T.test("sent elsewhere on the way: on from where it is, no jump; a fast pointer over all the choices ends on the last", function()
	local ns = open()
	try(ns, { chainRows = "all" })
	WOW.Advance(0.04)
	local seen = screen(ns)
	for _, v in ipairs({ { chainRows = "open" }, { chainLine = "where" }, { chainRows = "all", chainLine = "where" }, {}, { chainRows = "all" } }) do
		try(ns, v)
		local sent = screen(ns)
		for k, r in pairs(sent.rows) do
			T.near(r.y, seen.rows[k].y, 0.6, "step " .. k .. " where it was as it is sent")
		end
		T.near(sent.high, seen.high, 0.6, "the panel's foot too")
		for _ = 1, 3 do
			WOW.Advance(0.01)
			local now = screen(ns)
			whole(ns, now, 0)
			for k, r in pairs(now.rows) do
				T.ok(math.abs(r.y - seen.rows[k].y) < 40, "step " .. k .. ": no jump")
			end
			T.ok(math.abs(now.high - seen.high) < 40, "nor the panel's foot")
			seen = now
		end
	end
	WOW.Advance(SOON)
	settled(ns, "the last one")
	T.eq(ns.Setting("chainRows") .. ns.Setting("chainLine"), "alltodo")
end)
-- another choice on the way starts from the end of the last
T.catches("(run and run.now or F.chainPlan)", "F.chainPlan")

T.test("the chain on its way to the map's other side as the lines change: there, with them", function()
	local ns = open()
	local l = WOW.AbsRect(ns.F.drawer)
	try(ns, { mapChain = "far" })
	WOW.Advance(0.02)
	T.near((WOW.AbsRect(ns.F.drawer)), l, 0.01, "still going")
	try(ns, { mapChain = "far", chainLine = "where" })
	T.near((WOW.AbsRect(ns.F.drawer)), l, 0.01, "not moved in plain sight")
	WOW.Advance(SOON)
	T.ok((WOW.AbsRect(ns.F.drawer)) < l - 50, "on the other side")
	T.same(screen(ns).rows[2].lines, { ["Eastern Plaguelands"] = 1 })
	settled(ns, "both")
end)
-- the chain stays on its side when the lines change too
T.catches("\t\t\tchain()\n", "")

T.test("anything else on the way: a draw, the chain shut, another page, the log shut: all of it there first", function()
	for i, fn in ipairs({
		function(ns)
			ns.RenderChainPanel()
		end,
		function(ns)
			ns.RenderDrawer()
		end,
		function(ns)
			ns.LandBlend()
		end,
		function(ns)
			ns.F.cog:Click()
		end,
		function(ns)
			ns.Hide()
			ns.Show()
		end,
		function(ns)
			WOW.EnterCombat()
		end,
	}) do
		local ns = open()
		try(ns, { chainRows = "all", chainLine = "where" })
		WOW.Advance(0.03)
		T.ok(not ns.Resting(), i .. ": on its way")
		fn(ns)
		if i <= 3 then
			settled(ns, i .. ": at once")
		end
		WOW.Advance(1)
		T.eq(#ns.errors, 0)
		if i > 3 then
			ns.ShowChain()
			WOW.Advance(1)
			if ns.DrawerIsOpen() then
				settled(ns, i .. ": opened after")
			end
		end
	end
end)
-- a draw on the way leaves two lines on a step
T.catches("K.EndFold() -- drawn mid-slide: where it was going\n\tK.EndBlend()\n", "K.EndFold() -- drawn mid-slide: where it was going\n")
-- the log moves with the steps still on their way
T.catches("ns.LandSteps()\n\tfor part", "for part")

T.test("a long chain of your own, its finished steps folded or not, scrolled: the same; its Rewards view stays as it is", function()
	for _, how in ipairs({ "folded", "open", "scrolled" }) do
		local ns = open(nil, true)
		T.ok(ns.F.chainFold.row:IsVisible(), "folded")
		if how == "open" then
			ns.TurnChainFold()
			WOW.Advance(1)
		elseif how == "scrolled" then
			ns.ScrollDrawer(60)
		end
		for _, v in ipairs({ { chainRows = "all" }, { chainRows = "open", chainLine = "where" }, {} }) do
			try(ns, v)
			watch(ns, function(_, now, n)
				whole(ns, now, n)
			end)
			settled(ns, how)
		end
		ns.SetChainView("rewards")
		WOW.Advance(1)
		ns.RenderDrawer() -- (its first draw lays an item's box a hair lower than the next ones)
		local was = all(ns)
		try(ns, { chainLine = "where" })
		for _ = 1, 20 do
			WOW.Advance(0.01)
			T.ok(all(ns) == was, how .. ": Rewards holds still")
		end
	end
end)
-- the chain jumps to another choice
T.catches("\t\tns.BlendSteps(redraw)\n", "\t\tredraw()\n")
