-- parts: what each area says it is made of (ns.ListParts, ns.PageParts, ns.ChainParts, ns.PathParts and their panes), which Edit mode
-- draws its lines round and takes its clicks on, and where each size of the list says it is (ns.ListSizeAt), which the settings light:
-- all of it, with its boxes, as tests/golden/parts.txt has it (python tools/golden.py parts shows the differences). A row, a block
-- or a step drawn another way, and not said so by its area, differs here.
T.Borrow("test_golden.lua")
PARTS = {}

----------------------------------------
-- What is written down
----------------------------------------
local function box(ns, a, b)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t = WOW.AbsRect(a)
	local _, _, r, f = WOW.AbsRect(b or a)
	return ("%.1f,%.1f %.1fx%.1f"):format(l - wl, wt - t, r - l, t - f)
end

-- One part: its key, which one, its pane, its box; then what is said of it besides.
local function part(ns, it)
	local out = { tostring(it.key), tostring(it.id), it.clip or "-", box(ns, it.a, it.b) }
	local function add(name, v)
		out[#out + 1] = v and name .. "=" .. v or nil
	end
	add("high", it.high)
	add("band", it.band and box(ns, it.band))
	add("left", it.left ~= 0 and ("%.1f"):format(it.left))
	add("grow", it.grow and ("%.1f/%.1f/%.1f"):format(unpack(it.grow)))
	add("wide", it.wide and ("%.1f"):format(it.wide))
	add("own", it.own and "yes")
	add("ink", it.ink and "yes")
	return table.concat(out, " ")
end

local function parts(ns, out)
	local items, n = ns.Edit.Read()
	local panes = {}
	for i = 1, n do
		out[#out + 1] = part(ns, items[i])
		panes[items[i].clip or false] = true
	end
	for _, name in ipairs({ "list", "held", "page", "chain" }) do
		out[#out + 1] = panes[name] and "pane " .. name .. " " .. box(ns, ns.Edit.Clip(name)) or nil
	end
	local from, last = ns.PathEnds()
	out[#out + 1] = ("the path from %.1f, its last step to %s"):format(from, box(ns, last))
end

-- The first three places of each size.
local function sizes(ns, out)
	for _, field in ipairs({ "headText", "questText", "headHeight", "zoneGap", "listGap", "questPad", "questIndent" }) do
		local n = 0
		ns.ListSizeAt(field)(function(on, x, y, w, h)
			n = n + 1
			out[#out + 1] = n < 4 and ("%s %.1f,%.1f %.1fx%.1f%s"):format(field, x, y, w, h, on == ns.F.list and "" or " not on the list") or nil
		end)
		out[#out + 1] = field .. ": " .. n
	end
end

----------------------------------------
-- The views it is written of
----------------------------------------
-- The list of a few zones, you in Burning Steppes; pos: scrolled so far.
local ZONES = { Azshara = true, ["Blackrock Depths"] = true, ["Burning Steppes"] = true, Winterspring = true }

local function list(db, pos)
	WOW.now, WOW.place = 1000, { real = "Burning Steppes" }
	T.MockLog(function(q)
		return ZONES[q.zone]
	end)
	T.FakeQuestie()
	db.schema, db.sortGroups = 3, "game"
	local ns = T.Load({ db = db, cdb = { selected = 6184, drawerWant = false } })
	ns.Show()
	WOW.Advance(2)
	ns.S.listPos = pos
	ns.DrawRows()
	return ns
end

local function quest(state)
	return GOLDEN.build[state]()
end

local VIEWS = { { "your zone held, the others scrolled under it, far apart", function()
	return list({ zoneFirst = true, listGap = 6, zoneGap = 10, questPad = 14, questIndent = 8 }, 10)
end, sizes }, { "Simple headings, your zone held no more, its name as the others'", function()
	local ns = list({ zoneFirst = true, texHeads = "line", zoneHigh = false, zoneGap = 6 }, 0)
	ns.KeepSettings({ zoneFirst = false })
	return ns
end, sizes }, { "a quest with a choice, its rewards pinned", function()
	return quest("92069-rewards")
end }, { "a chain's step", function()
	return quest("tray-step")
end }, { "a long page; a long chain, scrolled", function()
	local ns = quest("2741")
	WOW.quests[3509].desc = ("A long paragraph.\n\n"):rep(30)
	ns.PickQuest(3509)
	WOW.Advance(1)
	ns.TurnChainFold() -- the finished steps out
	WOW.Advance(1)
	ns.ScrollDrawer(40)
	return ns
end } }

-- tools/golden.py calls this too.
function PARTS.Record()
	local out = {}
	for _, v in ipairs(VIEWS) do
		out[#out + 1] = "== " .. v[1]
		local ns = v[2]()
		ns.F.editSwitch:Click()
		WOW.Advance(1)
		parts(ns, out)
		if v[3] then
			v[3](ns, out)
		end
		ns.Hide()
	end
	return table.concat(out, "\n") .. "\n"
end

----------------------------------------
-- The test
----------------------------------------
T.test("what the list, the page, the chain and the path say they are made of is where they draw it", function()
	T.Kept("parts.txt", PARTS.Record(), "parts")
end)
-- the held rows left out, or taken for scrolled ones
T.catches("fn(row, true, with)", "fn(row, false, with)")
-- the scrolled rows' pane from the list's top, over the held ones
T.catches("fadeH(F.listFade), K.heldH", "fadeH(F.listFade), 0")
-- a "Simple" heading as high as one with its map
T.catches("grow[3] = L.zone.over", "grow[3] = L.headMap.over")
-- the gap over a "Simple" heading where the other headings have it
T.catches("Z.h, Z.over, Z.gapUp = px(high), 0, 0", "Z.h, Z.over = px(high), 0")
-- the room over a "Simple" zone's first quest from where its heading's row ends, which is further down
T.catches("r.zone and L.zone.simple and (r.y0 + r.y1 + G.words) / 2 or r.y1", "r.y1")
-- a page's heading as wide as the page
T.catches("it.ink, it.wide = true, math.min(t:GetStringWidth(), t:GetWidth())", "it.ink = true")
-- the page's or the chain's soft end taken for more of it
T.catches("F.pageFadeFrame:IsShown() and L.ps.fade or 0, 0", "0, 0")
T.catches("steps.foot:IsShown() and A.foot or 0, 0", "0, 0")
-- World's line from under the book
T.catches("it.left, it.grow = from, start", "it.left = 0")
