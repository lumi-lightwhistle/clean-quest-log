-- chainrows (round 49, the approved pictures, docs/decisions/chain-panel.md): the chain panel's steps by place: where the
-- strip, places, rows and the line go, their colours and hovers, the second line, the party and XP, the settings for them,
-- picking a step or a place, and scrolling. The folded steps: test_chainfold.lua. Sizes in the picture's pixels (1.8 a unit).
local X = 1.8 -- the picture's pixels a unit

local function open(sel, db)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true }, db = db or { chainRows = "open", chainXP = false } })
	ns.Show()
	return ns
end

-- A region's box in window units: x, y (down), w, h.
local box = T.box

-- A region's box in the picture's pixels, from the panel's corner.
local function px(ns, r)
	local b = box(ns, r, ns.F.drawer)
	return { x = b.x * X, y = b.y * X, w = b.w * X, h = b.h * X }
end

local function rgb(fs)
	local r, g, b = fs:GetTextColor()
	return { r, g, b }
end

local function sameRGB(got, want, what)
	for i = 1, 3 do
		T.near(got[i], want[i], 1e-6, what)
	end
end

local function rows(ns)
	local out = {}
	for _, row in ipairs(ns.F.chainRows) do
		if row:IsShown() then
			out[#out + 1] = row
		end
	end
	return out
end

local function shown(list)
	local n = 0
	for _, r in ipairs(list) do
		n = n + (r:IsShown() and 1 or 0)
	end
	return n
end

T.test("the panel as drawn in the approved picture: Quest chain | Rewards, places edge to edge, rows, all names one size", function()
	local ns = open(6184)
	local F, C = ns.F, ns.C
	local W = px(ns, F.drawerBody).w
	local steps, rewards = F.chainTabs.tabs[1], F.chainTabs.tabs[2]
	T.near(px(ns, steps).y, 0, 0.01)
	T.near(px(ns, steps).h, 52, 0.01, "the strip as high as the page's chain header")
	T.near(px(ns, steps).w, W / 2, 0.01, "two even halves")
	T.near(px(ns, rewards).x, W / 2, 0.01, "that meet: no dead gap")
	T.eq(steps.label:GetText() .. " | " .. rewards.label:GetText(), "Quest chain | Rewards")
	local mid = px(ns, steps.label)
	T.near(mid.x + mid.w / 2, W / 4, 0.6, "the words in the middle of their half")
	sameRGB(rgb(steps.label), C.chainTabOn, "the view shown")
	sameRGB(rgb(rewards.label), C.chainTab, "the other")
	local list, heads = rows(ns), F.chainHeads
	T.eq(#list, 6, "the whole chain")
	T.eq(shown(heads), 3, "three stretches: Stormwind City, Western Plaguelands, Stormwind City")
	T.eq(heads[2].name:GetText(), "Western Plaguelands")
	for i, w in ipairs({ { 60, "done" }, { 168, "cur" }, { 322, "ahead" } }) do
		local h = px(ns, heads[i])
		T.near(h.y, w[1], 0.05, "place " .. i)
		T.near(h.h, 34, 0.01)
		T.near(h.x, 0, 0.01)
		T.near(h.w, W, 0.01, "edge to edge")
		T.near(px(ns, heads[i].name).x, 45, 0.01, "its name over the steps'")
		sameRGB(rgb(heads[i].name), C.placeName[w[2]], "place " .. i .. "'s name")
	end
	local want = { -- y, height, the step's title, its second line
		{ 100, 30, "[60] The First and the Last" },
		{ 130, 30, "[60] Honor the Dead" },
		{ 208, 53, "[60] Flint Shadowmore", true },
		{ 261, 53, "[60] The Eastern Plagues", true },
		{ 362, 53, "[60] The Blightcaller Cometh", true },
		{ 415, 53, "[60] Order Must Be Restored", true },
	}
	for k, w in ipairs(want) do
		local row = list[k]
		local b = px(ns, row)
		T.near(b.x, 0, 0.01, "row " .. k)
		T.near(b.w, W, 0.01, "edge to edge")
		T.near(b.y, w[1], 0.05, "row " .. k .. " y")
		T.near(b.h, w[2], 0.05, "row " .. k .. " height")
		T.eq((row.title:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), w[3])
		T.eq(row.sub:IsShown(), w[4] == true, "row " .. k .. ": a second line until it is done")
		T.near(px(ns, row.title).x, 45, 0.01)
		sameRGB(rgb(row.title), C.rowTitle[k < 3 and "done" or k == 3 and "current" or "ahead"], "row " .. k .. "'s title")
		T.eq(row.title:GetText():sub(1, 10), ns.DrawerKit.Code(C.rowLevel[k < 3 and "done" or k == 3 and "current" or "ahead"]),
			"its level quieter")
		local _, size = row.title:GetFont()
		T.eq(size, ns.Type.body, "every step a size over its second line, yours too (the user, 23 Dec 2026: \"A\")")
		T.eq(select(2, row.sub:GetFont()), ns.Type.small)
	end
	T.eq(list[3].sub:GetText(), "Ready to turn in", "your step, its goals met")
	sameRGB(rgb(list[3].sub), C.done, "in the turn-in green")
	T.near(px(ns, F.drawer).h, 415 + 53 + 10 + 60, 0.1, "the panel as tall as its content, with its foot")
end)

T.test("what to do stands under its step's name, past the level; a soft light behind yours alone, going out to the right", function()
	local ns = open(6184)
	local C, H = ns.C, ns.Layout.chainRow.here
	local W, list = px(ns, ns.F.drawerBody).w, rows(ns)
	local row = list[3]
	local all = row.title:GetStringWidth()
	row.title:SetText("Flint Shadowmore")
	local level = (all - row.title:GetStringWidth()) * X / ns.Layout.k
	T.ok(level > 10, "the level takes room: " .. level)
	for k = 3, 6 do
		T.near(px(ns, list[k].sub).x, 45 + level, 0.6, "row " .. k .. ": in line with the name")
	end
	T.near(list[4].sub:GetWidth() * X / ns.Layout.k, W - 45 - level - 20, 0.6, "to the same right edge")
	local at = 0
	for i, t in ipairs(row.here) do
		local b, g = px(ns, t), t._calls.SetGradient
		T.near(b.x, at, 0.01, "one light, no gap")
		T.near(b.h, 53, 0.01, "as high as the step")
		sameRGB({ g[2].r, g[2].g, g[2].b }, C.rowLight, "the rows' own light")
		T.near(g[2].a, H.a[i], 1e-6)
		T.near(g[3].a, H.a[i + 1] or 0, 1e-6)
		at = b.x + b.w
	end
	T.near(at, W, 0.01, "gone at the right edge")
	for k, r in ipairs(list) do
		T.eq(r.here ~= nil and r.here[1]:IsShown(), k == 3, "row " .. k)
	end
end)

T.test("one light under the pointer, edge to edge, gone with it; the step on the page lit between two lines", function()
	local ns = open(6184)
	local C, R = ns.C, ns.Layout.chainRow
	local list = rows(ns)
	local function look(row)
		local n = 0
		for _, t in ipairs(row.edges) do
			n = n + (t:IsShown() and 1 or 0)
		end
		return (row.light:IsShown() and tostring(row.light._colorTex[4]) or "-") .. " " .. n
	end
	local function lit(c)
		return { math.min(1, c[1] * R.lit), math.min(1, c[2] * R.lit), math.min(1, c[3] * R.lit) }
	end
	for k, row in ipairs(list) do
		T.eq(look(row), "- 0", "row " .. k .. " at rest")
	end
	for _, k in ipairs({ 1, 3, 4 }) do -- yours too
		WOW.RunScript(list[k], "OnEnter")
		T.eq(look(list[k]), R.hot .. " 0", "row " .. k .. " under the pointer")
		T.near(px(ns, list[k].light).w, px(ns, list[k]).w, 0.01, "all of it")
		sameRGB(rgb(list[k].title), lit(C.rowTitle[k == 1 and "done" or k == 3 and "current" or "ahead"]), "its words light up")
		WOW.RunScript(list[k], "OnLeave")
		T.eq(look(list[k]), "- 0")
		sameRGB(rgb(list[k].title), C.rowTitle[k == 1 and "done" or k == 3 and "current" or "ahead"], "and go back")
	end
	list[5]:Click()
	WOW.Advance(1)
	list = rows(ns)
	T.eq(look(list[5]), R.pick .. " 2", "the step on the page")
	T.eq(look(list[3]), "- 0", "yours as it is: the line marks it")
	sameRGB(rgb(list[5].title), lit(C.rowTitle.ahead), "the picked title")
	list[5]:Click()
	T.eq(look(rows(ns)[5]), "- 0", "let go")
end)

-- The pieces of the line down the steps: { top, foot } each, in the picture's pixels, from the top down (each art has 1 clear round
-- it).
local function pieces(ns, g)
	local out = {}
	for i = 1, g.n do
		local y0, y1
		for _, t in ipairs(g.steps[i]) do
			if t:IsShown() then
				local b = px(ns, t)
				y0, y1 = math.min(y0 or b.y, b.y), math.max(y1 or 0, b.y + b.h)
			end
		end
		out[i] = { y0 + 1, y1 - 1, g.steps[i][2]._calls.SetGradient }
	end
	table.sort(out, function(a, b)
		return a[1] < b[1]
	end)
	return out
end

-- A gradient's middle is colour c's, lit `gloss` to one side.
local function drawnIn(g, c, gloss, what)
	for i, k in ipairs({ "r", "g", "b" }) do
		T.near(g[2][k] + g[3][k], math.min(1, c[i] * (1 + gloss)) + c[i] * (1 - gloss), 0.08, what)
	end
end

T.test("the line down the steps: one groove through the places, green down to yours, yours gold, faint after; a mark a step", function()
	local ns = open(6184)
	local F, C, N, G = ns.F, ns.C, ns.Layout.chainLine, ns.Layout.groove
	local bar = F.chainLine
	local list = rows(ns)
	local function mid(row)
		return px(ns, row).y + ns.Layout.chainRow.mid * X
	end
	local p = pieces(ns, bar.groove)
	T.eq(#p, 3)
	local y = mid(list[3])
	T.near(y, 208 + 15, 0.05, "your name in the middle of its row")
	T.near(mid(list[4]), 261 + 15, 0.05, "as another's")
	T.near(p[1][1], mid(list[1]) - 10, 1, "from 10 over the first step's middle")
	T.near(p[1][2], y - 11.5, 1, "green to 2 short of yours")
	drawnIn(p[1][3], C.chainDone, G.gloss, "green")
	T.near(p[2][1], y - 9.5, 1, "yours 19 long")
	T.near(p[2][2], y + 9.5, 1)
	drawnIn(p[2][3], C.chainYou, G.gloss, "gold")
	T.ok(bar.groove.light:IsShown(), "softly lit")
	T.near(p[3][2], mid(list[6]) + 10, 1, "to as much under the last")
	T.near(p[3][3][2].a, N.ahead, 1e-6, "faint")
	local slot = px(ns, bar.groove.rim[1])
	T.near(slot.x + slot.w / 2, 24, 1, "its middle 24 in")
	T.eq(shown(bar.marks), 6, "a mark at every step")
	for k, row in ipairs(list) do
		local m = px(ns, bar.marks[k])
		T.near(m.y + m.h / 2, mid(row), 0.05, "at step " .. k .. "'s name")
		T.ok(m.x > slot.x + slot.w / 2 and m.x + m.w < px(ns, row.title).x, "between the line and the name")
	end
	-- the last step handed in elsewhere: a chain with none in hand
	local out = {}
	for k, row in ipairs(list) do
		out[k] = { row.data, row.data.state }
		row.data.state = k < 5 and "done" or "next"
	end
	F.chainRowsKey = nil
	ns.RenderTray()
	p = pieces(ns, bar.groove)
	T.eq(#p .. " " .. tostring(bar.groove.light:IsShown()), "2 false", "none of it yours: no gold, no light")
	T.near(p[1][2], (mid(list[4]) + mid(list[5])) / 2, 1, "green to half way to the next")
	for _, o in ipairs(out) do
		o[1].state = o[2]
	end
end)

T.test("a place is a heading only: no click, no light, no tooltip (the user, 23 Dec 2026)", function()
	local ns = open(6184)
	local n = 0
	for _, h in ipairs(ns.F.chainHeads) do
		if h:IsShown() then
			n = n + 1
			T.eq(h:GetObjectType(), "Frame", "no button")
			T.eq(h:IsMouseEnabled(), false, "the pointer goes through it")
			T.eq(h:GetScript("OnEnter"), nil)
		end
	end
	T.eq(n, 3)
end)

T.test("Logic.ChainParts: a stretch each time the place changes; an unknown place joins the steps before, else after", function()
	local ns = T.Load()
	local function part(rows, places)
		local out = {}
		for i, p in ipairs(ns.Logic.ChainParts(rows, function(r)
			return places[r.id]
		end)) do
			out[i] = ("%s %d-%d %s k%d z%s [%s]"):format(p.name or "-", p.first, p.last, p.state, p.k, tostring(p.z),
				table.concat(p.steps, ","))
		end
		return table.concat(out, " | ")
	end
	local function row(id, step, state, zone)
		return { id = id, step = step, state = state, zone = zone }
	end
	local A, B = { at = { name = "Ashenvale", k = 0, z = 331 } }, { at = { name = "Blackrock Spire", k = 1, z = 1583 } }
	T.eq(part({ row(1, 1, "done"), row(2, 2, "done"), row(3, 3, "current"), row(4, 4, "next"), row(5, 5, "future") },
		{ A, A, B, B, A }), "Ashenvale 1-2 done k0 z331 [1,2] | Blackrock Spire 3-4 cur k1 z1583 [3,4] | "
		.. "Ashenvale 5-5 ahead k0 z331 [5]")
	T.eq(part({ row(1, 1, "done"), row(2, 2, "current"), row(3, 3, "next") }, { {}, A, {} }),
		"Ashenvale 1-3 cur k0 z331 [1,2,3]", "unknown: the first with the next, the last with the one before")
	T.eq(part({ row(1, 1, "current"), row(2, 2, "next") }, {}), "- 1-2 cur k0 znil [1,2]", "nothing known: one, no name")
	T.eq(part({ row(1, 1, "current", "Durotar"), row(2, 2, "next", "Durotar") }, {}),
		"Durotar 1-2 cur k0 znil [1,2]", "the quest's own zone when Questie has no place")
	T.eq(part({ row(1, 4, "done"), row(2, 4, "done"), row(3, 999, "current") }, { A, A, A }),
		"Ashenvale 1-3 cur k0 z331 [4,3]", "two quests on one step count once; no number: the row's")
end)

T.test("the whole chain, scrolled to your step whenever it comes into view; an ordinary redraw leaves the scroll", function()
	local ns = open(3509)
	local F, S = ns.F, ns.S
	local V = ns.DrawerKit.StepsView
	ns.TurnChainFold() -- its finished steps slid out (test_chainfold.lua)
	WOW.Advance(1)
	T.eq(#rows(ns), 19, "all 19 quests of 3509's chain, done ones and same-titled steps too")
	T.ok(F.drawerThumb:IsShown(), "a long chain scrolls")
	local cur
	for k, row in ipairs(rows(ns)) do
		T.eq(row.index, k)
		cur = row.data.state == "current" and k or cur
	end
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	local H = ns.DrawerKit.ChainAreaH()
	local want = math.min(F.chainPlan.rows[cur].y - ns.Layout.wing.jump, V.total - H)
	want = math.max(0, want)
	local function back(what)
		T.near(S.drawerOff, want, 1e-6, what)
		ns.ScrollDrawer(5)
		T.ok(S.drawerOff ~= want, "fixture: scrolled")
	end
	back("your step in view, the steps before it over it")
	ns.Hide()
	ns.Show()
	back("the window shown again")
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	back("the panel opened again")
	ns.SelectQuest(3566)
	T.ok(S.drawerOff <= math.max(0, V.total - ns.DrawerKit.ChainAreaH()) + 1e-6, "a short chain: held at its end")
	ns.SelectQuest(3509)
	back("another quest and back")
	local off = S.drawerOff
	ns.RenderDrawer()
	T.eq(S.drawerOff, off, "an ordinary redraw leaves your scroll alone")
end)

T.test("scrolling: the panel at the map's height, the slim hover bar, its drag, the wheel, the soft ends", function()
	local ns = open(3509)
	local F, L = ns.F, ns.Layout
	local V = ns.DrawerKit.StepsView
	ns.TurnChainFold() -- the finished steps out: more than the soft end's height to scroll
	WOW.Advance(1)
	T.near(box(ns, F.drawerBody).h, L.mmBox.map.h, 0.01, "the long chain's panel as tall as the map")
	local grip = F.drawerGrip
	T.ok(F.drawerThumb.grip == grip and grip:IsShown() and grip:IsMouseEnabled(), "a grip over the bar")
	local top, foot = F.chainFades.steps[1], F.chainFades.steps[2]
	ns.ScrollDrawer(-10000)
	T.ok(not top:IsShown() and foot:IsShown(), "at the top: only the foot fades")
	T.eq(foot:GetAlpha(), 1)
	T.ok(box(ns, foot).h > L.chainPlace.h, "it reaches a line of text wherever the view cuts the steps")
	T.ok(foot:GetFrameLevel() > rows(ns)[1]:GetFrameLevel() and foot:GetFrameLevel() > F.chainLine.on:GetFrameLevel(),
		"over the rows and their line")
	do -- the bar drags (ns.ThumbDrag), directly, then goes back to the top
		local H, total = ns.DrawerKit.ChainAreaH(), V.total
		local th = math.max(L.thumb.minH, H * H / total)
		local scale = F.drawerArea:GetEffectiveScale()
		WOW.cursorY = 1000
		WOW.RunScript(grip, "OnMouseDown", "LeftButton")
		WOW.cursorY = 1000 - ns.U(4) * scale
		WOW.NextFrame()
		T.near(ns.S.drawerOff, math.min(total - H, 4 * (total - H) / (H - th)), 0.001, "4 down the track")
		WOW.cursorY = 1000
		WOW.NextFrame()
		T.eq(ns.S.drawerOff, 0, "back to the top")
		WOW.RunScript(grip, "OnMouseUp", "LeftButton")
	end
	do -- beside their words
		local tb, ab = box(ns, F.drawerThumb), box(ns, F.drawerArea)
		local rr = box(ns, rows(ns)[1])
		T.near(ab.x + ab.w - (tb.x + tb.w), L.lbar.r, 0.01, "lbar.r in from the edge")
		T.ok(rr.x + rr.w - ns.U(L.chainRow.r) <= tb.x + 1e-6, "in the room at the rows' right")
		WOW.Advance(0.1)
		T.eq(F.drawerThumb:GetAlpha(), 0, "hidden at rest")
		WOW.mouseOver[F.drawerBody] = true
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), 1, "shown with the pointer on the chain")
		WOW.mouseOver[F.drawerBody] = nil
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), 0, "gone when it leaves")
	end
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(ns.S.drawerOff, math.min(L.wing.wheel, V.total - ns.DrawerKit.ChainAreaH()), 0.01, "one wheel step")
	T.ok(top:IsShown(), "the top fades too")
	ns.ScrollDrawer(10000)
	T.eq(foot:IsShown(), false, "at the end the foot is clear")
	ns.ScrollDrawer(-L.chainPlace.after - L.chainRow.foot)
	T.eq(foot:IsShown(), false, "clear too with only the empty end left under it")
	ns.ScrollDrawer(-L.chainFade.full)
	T.near(foot:GetAlpha(), 1, 1e-6, "full over a row still to come")
end)

-- The other members of the party: Ana is on 6184 (the current step) by the game's own API; Bo by Questie's sync.
local function party(ns, boOn)
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = { [6184] = true } },
		{ name = "Bo", full = "Bo-Other", quests = {} } }
	WOW.addons.Questie = true
	local old = QuestieLoader.ImportModule
	local comms = { GetQuest = function(_, id)
		return boOn[id] and { ["Bo-Other"] = {} } or nil
	end }
	QuestieLoader.ImportModule = function(self, name)
		if name == "QuestieComms" then
			return comms
		end
		return old(self, name)
	end
end

T.test("the party on each step: the quest list's pill on its name's line, the names under the pointer", function()
	local ns = open(6184, { chainRows = "open", chainXP = true })
	local F, L = ns.F, ns.Layout
	for _, row in ipairs(rows(ns)) do
		T.eq(row.party, nil, "out of a group: nothing made")
	end
	F.drawerChain.rows[4].title = "The Eastern Plagues, and What Came After Them"
	party(ns, { [F.drawerChain.rows[4].id] = true })
	ns.CheckChainParty() -- the watchdog: the party changed, the panel is drawn again
	local list = rows(ns)
	local cur, nxt = list[3], list[4]
	T.eq(cur.party.label:GetText(), "1", "Ana on your step (the game's API)")
	T.eq(cur.party.icon:GetTexture(), ns.MEDIA .. "PartyIcon")
	T.eq(nxt.party.label:GetText(), "1", "Bo on the next step: Questie's sync sees steps you aren't on")
	T.eq(list[1].party, nil, "nobody on a done step")
	local pb, xb = px(ns, nxt.party), px(ns, nxt.xpIcon)
	T.near(pb.w, 44, 0.05, "as wide as the list's")
	T.near(pb.x + pb.w, xb.x - L.chainRow.clear * X, 0.05, "left of the XP")
	T.near(pb.y + pb.h / 2, px(ns, nxt).y + 15, 0.05, "on its name's middle")
	T.ok(px(ns, nxt.title).x + px(ns, nxt.title).w <= pb.x - L.chainRow.clear * X + 1e-6, "the title cut short of it")
	ns.SetChainXP(false)
	T.near(px(ns, nxt.party).x + 44, px(ns, nxt).w - 20, 0.05, "with no XP at the right")
	ns.SetChainXP(true)
	local function names(row)
		WOW.RunScript(row.party, "OnEnter")
		local out = {}
		for i, l in ipairs(WOW.tooltip.lines) do
			out[i] = l.text
		end
		return table.concat(out, " | ")
	end
	T.eq(names(cur), "On this step | Ana | 1 of 2 in your party")
	T.ok(cur.over and cur.light:IsShown(), "the row stays lit under it")
	WOW.RunScript(cur.party, "OnLeave")
	T.eq(cur.over, nil)
	-- another member, the same count: the names follow within a second
	WOW.party[1].quests[6184], WOW.party[2].quests[6184] = nil, true
	WOW.Advance(1.05)
	T.eq(cur.party.label:GetText(), "1")
	T.eq(names(cur), "On this step | Bo | 1 of 2 in your party")
	WOW.party[1].quests[6184] = true
	ns.CheckChainParty()
	T.eq(cur.party.label:GetText(), "2")
	T.eq(names(cur), "On this step | Ana | Bo | The whole party")
	nxt.party:Click()
	T.eq(ns.S.pick, 4, "a click there picks the step")
	WOW.inGroup = false
	ns.CheckChainParty()
	T.eq(rows(ns)[3].party:IsShown(), false, "left the group: gone")
end)

T.test("the step XP setting: off by default, no icon or number, the title runs to the edge; on, the next step's; saved", function()
	local ns = open(6184, {})
	local R, W = ns.Layout.chainRow, ns.Layout.wing.w
	T.eq(ns.ChainXP(), false, "off by default")
	local function none()
		for k, row in ipairs(rows(ns)) do
			T.ok(not row.xp:IsShown() and not row.xpIcon:IsShown(), "row " .. k .. " no XP")
			T.ok(row.title:GetWidth() <= W - R.x - R.r + 1e-6, "row " .. k .. " title room")
		end
	end
	none()
	ns.SetChainXP(true)
	T.eq(ns.db.chainXP, true, "saved")
	local list = rows(ns)
	T.ok(list[4].xp:IsShown() and list[4].xpIcon:IsShown(), "the next step shows its XP")
	T.eq(list[4].xp:GetText(), "8,300")
	T.eq(list[1].xp:IsShown(), false, "none on a done step")
	T.ok(box(ns, list[4].title).x + box(ns, list[4].title).w <= box(ns, list[4].xpIcon).x - R.clear + 1e-6)
	ns.LoadSettings()
	T.eq(ns.db.chainXP, true, "kept over a reload")
	ns.SetChainXP(false)
	none()
	ns.db.chainXP = nil
	ns.LoadSettings()
	T.eq(ns.db.chainXP, false, "a save without it: off")
end)

T.test("which rows have the second line, and what it says (the settings Show it on and Step detail)", function()
	local ns = open(6184, {})
	local chain = ns.F.drawerChain
	T.eq(ns.ChainRows(), "mine", "yours and the picked one by default")
	T.eq(ns.ChainLine(), "todo", "what to do by default")
	local function lines()
		local out = {}
		for k, row in ipairs(rows(ns)) do
			out[k] = (row.sub:IsShown() and "2" or "1") .. chain.rows[k].state:sub(1, 1)
		end
		return table.concat(out, " ")
	end
	T.eq(lines(), "1d 1d 2c 1n 1f 1f")
	rows(ns)[1]:Click()
	T.eq(lines(), "2d 1d 2c 1n 1f 1f", "a picked one has it, done or not")
	T.eq(rows(ns)[1].sub:GetText(), "Speak with Mathias Shaw")
	rows(ns)[1]:Click()
	ns.SetChainRows("open")
	T.eq(ns.db.chainRows, "open")
	T.eq(lines(), "1d 1d 2c 2n 2f 2f", "not completed: yours and every step after it")
	T.eq(rows(ns)[4].sub:GetText(), ns.Logic.StepLine(chain.rows[4], "todo"))
	ns.SetChainRows("all")
	T.eq(lines(), "2d 2d 2c 2n 2f 2f", "every step")
	ns.SetChainLine("where")
	T.eq(ns.db.chainLine, "where")
	T.eq(rows(ns)[4].sub:GetText(), "Western Plaguelands", "where")
	ns.db.chainRows, ns.db.chainLine = 7, 7
	ns.LoadSettings()
	T.eq(ns.db.chainRows .. " " .. ns.db.chainLine, "mine todo", "a bad save: the defaults")
end)

T.test("the text the lines are measured in is never seen, a live colour change after it too", function()
	local ns = open()
	local all = { ns.F.chainMeasure, ns.F.chainMeasureLevel }
	for _, fs in ipairs(all) do
		T.ok(fs:GetText(), "in use")
		T.eq(fs:GetAlpha(), 0)
	end
	ns.WearLook(ns.Logic.LookPicks("midnight"))
	ns.Repaint()
	for _, fs in ipairs(all) do
		T.eq(fs:GetAlpha(), 0, "another look worn")
	end
end)

T.test("a long line: yours and the picked one's wrap to two, the others stay on one; the rows under move down", function()
	local ns = open(6184)
	local L = ns.Layout
	local two = L.chainRow.sub.lh
	local row = rows(ns)[4]
	local h, y = box(ns, row).h, box(ns, rows(ns)[5], ns.F.drawerContent).y
	row:Click()
	WOW.Advance(1)
	row = rows(ns)[4]
	T.near(box(ns, row).h, h + two, 0.01, "picked: a second line of it")
	T.near(box(ns, rows(ns)[5], ns.F.drawerContent).y, y + two, 0.01, "the next row under it")
	T.eq(row.sub._calls.SetMaxLines[1], 2)
end)

T.test("a pick is kept in view, clear of the soft ends; the same pick drawn again keeps the scroll", function()
	local ns = open(3509)
	local F, L = ns.F, ns.Layout
	ns.ScrollDrawer(-10000)
	local K, H = ns.DrawerKit, ns.DrawerKit.ChainAreaH()
	local k
	for i = #F.chainRows, 1, -1 do -- the first row the foot cuts
		local at = F.chainPlan.rows[i]
		k = at and at.y + at.h > H and i or k
	end
	F.chainRows[k]:Click()
	WOW.Advance(1)
	local at = F.chainPlan.rows[k]
	T.near(ns.S.drawerOff, math.min(at.y + at.h + L.chainFade.foot, K.StepsView.total) - K.ChainAreaH(), 0.01,
		"it glides up clear of the foot's fade")
	ns.ScrollDrawer(-10000)
	ns.RenderDrawer() -- the same pick drawn again (a kill credit)
	WOW.Advance(1)
	T.eq(ns.S.drawerOff, 0, "the scroll stays where you put it")
	rows(ns)[2]:Click()
	WOW.Advance(1)
	T.eq(ns.S.drawerOff, 0, "a pick in view: no scroll")
end)

-- Records ns.SetPick's calls from now on (the pick's one setter, CO5): each { pick, obj, mapZ }.
local function picks(ns)
	local got, set = {}, ns.SetPick
	ns.SetPick = function(pick, obj, mapZ)
		got[#got + 1] = { pick, obj, mapZ }
		return set(pick, obj, mapZ)
	end
	return got
end

T.test("each pick through ns.SetPick: a click lets the zone go; new rows, the step only", function()
	local ns = open(6184)
	local F = ns.F
	local list = rows(ns)
	local got = picks(ns)
	ns.S.obj, ns.S.mapZ = "end", 28 -- a picked place and its zone
	list[4]:Click()
	T.same(got[1], { 4, "end" }, "a row's click: its step; the zone let go, the turn-in's mark kept")
	list[4]:Click()
	T.eq(ns.S.pick, nil, "the same step again: let go")
	list[3]:Click()
	T.eq(ns.S.pick, nil, "your own step is your quest's page")
	list[4]:Click()
	ns.S.obj, ns.S.mapZ = "end", 28
	local n = #got
	F.drawerChainSig = "the rows before" -- the chain's rows changed (compared by ranges and titles)
	ns.RenderDrawer()
	T.same(got[n + 1], { nil, "end", 28 }, "new rows: the step goes, the place and zone stay")
	list[5]:Click()
	ns.SelectQuest(3509)
	T.eq(ns.S.pick, nil, "a new selected quest lets the pick go")
end)

T.test("ns.SetPick on a redraw: a place or zone gone, or a step out of range, only that goes; a new quest, all", function()
	local ns = open(6184)
	local S, F = ns.S, ns.F
	T.ok(F.mapCtx, "the map's context")
	local got = picks(ns)
	local function redraw(pick, obj, mapZ)
		S.pick, S.obj, S.mapZ = pick, obj, mapZ
		local n = #got
		ns.RenderDrawer()
		return got[n + 1]
	end
	T.same(redraw(4, 99, 28), { 4, nil, 28 }, "a place the quest doesn't have: the step and zone kept")
	T.same(redraw(4, nil, 99999), { 4 }, "a zone the quest doesn't touch: the step kept")
	T.same(redraw(99, "end", 28), { nil, "end", 28 }, "a step the chain doesn't have: the place and zone kept")
	F.drawerFor = nil -- the pane last drew another quest
	T.same(redraw(4, "end", 28), {}, "a new quest: the step, the place and the zone go")
	S.pick, S.obj, S.mapZ = 4, "end", 28
	ns.ResetStep()
	T.same(got[#got], {}, "ResetStep: all three")
end)

T.test("Logic.ShortObjective: the first sentence, up to 'and bring ...', without the giver or an ending place; StepWhere", function()
	local ns = T.Load()
	local Lg = ns.Logic
	local cases = {
		{ "Fill the Jade Phial and bring it back to Corithras Moonrage in Dolanaar.", "Fill the Jade Phial" },
		{ "Bring the Partially Filled Vessel to Corithras Moonrage in Dolanaar.",
			"Bring the Partially Filled Vessel to Corithras Moonrage" },
		{ "Speak with Tenaron Stormgrip atop Aldrassil in Shadowglen.", "Speak with Tenaron Stormgrip" },
		{ "Bring the Drained Vessel to Lariia in the Temple of the Moon in Darnassus.", "Bring the Drained Vessel to Lariia" },
		{ "Bring 10 Webwood Venom Sacs to Gilshalan Windwalker at Aldrassil.",
			"Bring 10 Webwood Venom Sacs to Gilshalan Windwalker" },
		{ "Kill 8 Gnolls, then return to Marshal Dughan.", "Kill 8 Gnolls" },
		{ "Collect 5 gems in a hurry.", "Collect 5 gems in a hurry" },
		{ "In Darnassus, speak to Mathrengyl.", "In Darnassus, speak to Mathrengyl" },
		{ "Scour the Eastern Plaguelands for clues. If you find any, return them to Flint Shadowmore.",
			"Scour the Eastern Plaguelands for clues" },
		-- the giver's lead-in goes, the verb capitalised; "in the <anything>" is a place (the chain panel round, 14 Dec 2026)
		{ "Commander Althea Ebonlocke of Darkshire wants you to kill 8 Skeletal Warriors and 6 Skeletal Mages.",
			"Kill 8 Skeletal Warriors and 6 Skeletal Mages" },
		{ "Commander Althea Ebonlocke of Darkshire wants you to kill 20 Plague Spreaders in the eastern Raven Hill mausoleum.",
			"Kill 20 Plague Spreaders" },
		{ "Mayor Oakley would like you to speak with Smith Ott.", "Speak with Smith Ott" },
		{ "Tell her she wants you to stay.", "Tell her she wants you to stay" },
		{ "", nil },
	}
	for _, c in ipairs(cases) do
		T.eq(Lg.ShortObjective(c[1]), c[2], c[1])
	end
	T.eq(Lg.ShortObjective(nil), nil)
	T.eq(Lg.StepWhere({ start = { zone = "Teldrassil" }, ["end"] = { zone = "Darnassus" } }), "Teldrassil to Darnassus")
	T.eq(Lg.StepWhere({ zone = "Teldrassil", ["end"] = { zone = "Teldrassil" } }), "Teldrassil")
	T.eq(Lg.StepLine({ zone = "Duskwood" }, "todo"), "Duskwood", "no objective text: where")
end)

T.test("the selected quest leaving the log while a step is picked lets the pick go", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.pick, 4)
	WOW.RemoveQuest(6184)
	WOW.Advance(1)
	T.ok(ns.S.sel ~= 6184, "another quest is selected")
	T.eq(ns.S.pick, nil, "the pick went with it")
end)

T.test("the chain rebuilt for the same quest keeps the pick when its rows are the same, lets it go when not", function()
	local ns = open(6184)
	rows(ns)[4]:Click()
	T.eq(ns.S.pick, 4)
	ns.RenderDrawer()
	T.eq(ns.S.pick, 4, "the same chain keeps it")
	ns.Questie.Reset(true) -- every model rebuild resets the chain cache (a kill credit, build 3's review)
	ns.RenderDrawer()
	T.eq(ns.S.pick, 4, "a new table with the same rows keeps it")
	local Q = ns.Questie
	local keep = Q.Chain
	Q.Chain = function(id)
		local c = keep(id)
		local out = {}
		for k, v in pairs(c) do
			out[k] = v
		end
		out.rows = {}
		for i, r in ipairs(c.rows) do
			out.rows[i] = r
		end
		table.remove(out.rows, 1)
		return out
	end
	ns.RenderDrawer()
	Q.Chain = keep
	T.eq(ns.S.pick, nil, "rows that differ: the pick goes")
	T.eq(ns.F.pageStep, nil, "and your quest is on the page again")
end)

-- ns.Text draws one line (SetWordWrap(false)): the stub's GetStringHeight wraps a long text, so it counts one high.
local function lineBox(ns, r)
	local b = box(ns, r)
	local calls = rawget(r, "_calls")
	if r:GetObjectType() == "FontString" and calls and calls.SetWordWrap and calls.SetWordWrap[1] == false then
		local _, size = r:GetFont()
		local h = size * 1.15 * r:GetEffectiveScale()
		b.y, b.h = b.y + (b.h - h) / 2, h -- these hang by their middle
	end
	if calls and calls.SetMaxLines then -- the stub counts every line it would take
		local n, _, size = calls.SetMaxLines[1], r:GetFont()
		b.h = math.min(b.h, (n * size * 1.15 + (n - 1) * (calls.SetSpacing and calls.SetSpacing[1] or 0)) * r:GetEffectiveScale())
	end
	return b
end

local PARTS = { "title", "xpIcon", "xp", "sub", "party" }

-- What overflows or overlaps in the chain pane: rows out of the pane or on the row above, parts out of their row or
-- on one another. Empty: nothing.
local function crowding(ns)
	local pane, prev, out = box(ns, ns.F.drawerBody), nil, {}
	local function inside(b, of)
		return b.x >= of.x - 1e-6 and b.x + b.w <= of.x + of.w + 1e-6 and b.y >= of.y - 1e-6
			and b.y + b.h <= of.y + of.h + 1e-6
	end
	for k, row in ipairs(rows(ns)) do
		local rb = box(ns, row)
		if rb.x < pane.x - 1e-6 or rb.x + rb.w > pane.x + pane.w + 1e-6 then
			out[#out + 1] = "row " .. k .. " out of the pane"
		end
		if prev and prev.y + prev.h > rb.y + 1e-6 then
			out[#out + 1] = "row " .. k .. " on the row above"
		end
		prev = rb
		local parts = {}
		for _, key in ipairs(PARTS) do
			local r = row[key]
			if r and r:IsVisible() and not (r.GetText and (r:GetText() or "") == "") then
				local b = lineBox(ns, r)
				parts[#parts + 1] = { key, b }
				if not inside(b, rb) then
					out[#out + 1] = "row " .. k .. "'s " .. key .. " out of its row"
				end
			end
		end
		for i = 1, #parts do
			for j = i + 1, #parts do
				local a, b = parts[i][2], parts[j][2]
				local pair = parts[i][1] .. " and " .. parts[j][1]
				if math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x) > 1e-6
					and math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y) > 1e-6 then
					out[#out + 1] = "row " .. k .. "'s " .. pair .. " overlap"
				end
			end
		end
	end
	return table.concat(out, "; ")
end

T.test("at the game's widths the chain pane's rows and words stay in the pane, nothing on anything else", function()
	local g = { Layout = {} }
	assert(loadfile(CQL_ROOT .. "/Core/Widths.lua"))("CleanQuestLog", g) -- the game's widths, not the mock's
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ noLogin = true, cdb = { selected = 6184, drawerWant = true } })
	ns.Layout.DEFAULT_WIDTHS = g.Layout.DEFAULT_WIDTHS
	WOW.Fire("PLAYER_LOGIN")
	ns.Show()
	T.eq(#rows(ns), 6, "fixture: six steps drawn")
	T.near(box(ns, ns.F.drawerBody).w, ns.Layout.mm.chain.w, 0.01, "the drawer's own width, as at the mock's")
	T.eq(crowding(ns), "", "the second line on yours")
	ns.SetChainRows("all")
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = {} }, { name = "Bo", full = "Bo-Other", quests = {} } }
	for _, r in ipairs(ns.F.drawerChain.rows) do
		WOW.party[1].quests[r.id], WOW.party[2].quests[r.id] = true, true
	end
	ns.CheckChainParty()
	T.eq(rows(ns)[1].party.label:GetText(), "2", "fixture: the party on every step")
	T.eq(crowding(ns), "", "every row two lines, the party's pill on each")
	ns.SetChainRows("mine")
	T.eq(crowding(ns), "", "one-line rows: the pill left of the XP")
	for _, place in ipairs({ "tab", "far" }) do
		ns.SetMapChain(place)
		if place == "tab" then
			ns.OpenSwap() -- the quest's page, where the tabs are
			ns.F.mmTabs.chain:Click()
		end
		WOW.Advance(0.5)
		T.eq(ns.DrawerIsOpen(), true, place .. ": the chain shown")
		T.eq(crowding(ns), "", place)
	end
end)
