-- chainrows (build 2, quest-chain option C round 4, the mock's chainHTML): the drawer's sub-header, the rows (bead,
-- "[lvl] Title", "+XP", the step line on your step's row and the picked one, one-line rows for the rest, colours,
-- the current row's band), the whole chain (a row per quest, scrolled to the current one), the party on each step,
-- the threads, picking a step, scrolling, and the rows' draw order.
local SELBAND = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function open(sel)
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = sel, drawerWant = true } })
	ns.Show()
	return ns
end

-- A region's box in window units: x, y (down), w, h.
local box = T.box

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

T.test("6184: the header, the sub-header and six rows; only your step's has the step line", function()
	local ns = open(6184)
	ns.SetChainBeads("num") -- the numbered beads (plain is the default; its own test below)
	local F, L, C = ns.F, ns.Layout, ns.C
	T.eq(F.wingHead, nil, "no pane header (Map mode: the drawer over the map)")
	local db = box(ns, F.drawerBody)
	T.near(db.w, L.wing.w, 0.01)
	T.ok(F.chainSub:IsShown())
	T.eq(F.chainSub.label:GetText(), "Quest chain")
	T.eq(F.chainSub.step:GetText(), "Step 3 of 6")
	local sb = box(ns, F.chainSub)
	T.near(sb.y, db.y, 0.01, "the sub-header at the drawer's top")
	T.near(sb.h, 22, 0.01, "22 high (the user, 14 Dec 2026)")
	local _, s1 = F.chainSub.label:GetFont()
	local _, s2 = F.chainSub.step:GetFont()
	T.eq(s1, ns.Type.body, "Quest chain at body, as the rows' titles")
	T.eq(s2, ns.Type.small, "Step N of M a size down (the user, 14 Dec 2026)")
	T.ok(F.chainSub.ruleL:IsShown() and F.chainSub.ruleR:IsShown(), "the hairline under it, in two fading halves")
	local list = rows(ns)
	T.eq(#list, 6)
	local want = { -- the step line: what to do, the objective cut short ("... in the Western Plaguelands and meet ...")
		{ "done", "[60] The First and the Last", nil, nil },
		{ "done", "[60] Honor the Dead", nil, nil },
		{ "current", "[60] Flint Shadowmore", "Travel to Chillwind Camp", "4,950" },
		{ "next", "[60] The Eastern Plagues", nil, "8,300" },
		{ "future", "[60] The Blightcaller Cometh", nil, "6,600" },
		{ "future", "[60] Order Must Be Restored", nil, "9,950" },
	}
	local y = 3
	-- the numbered beads (the default, the beads round 13 Dec 2026): three states, "next" drawn as ahead
	local BEAD = { done = "BeadNumDone", current = "BeadNumCurrent", next = "BeadNumLater", future = "BeadNumLater" }
	for k, row in ipairs(list) do
		local w = want[k]
		local b = box(ns, row, F.drawerContent)
		T.near(b.x, 4, 0.01, "row " .. k .. " 4 in")
		T.near(b.y, y, 0.01, "row " .. k .. " y")
		T.near(b.w, L.wing.w - 8, 0.01, "row " .. k .. " w: six rows fit, no thumb")
		T.near(b.h, w[3] and 31 or 19, 0.01, "row " .. k .. ": 31 with the step line, else 19 (titles at body)")
		y = y + b.h
		T.eq(row.title:GetText(), w[2])
		T.eq(row.sub:IsShown(), w[3] ~= nil, "row " .. k .. ": the step line only on your step")
		if w[3] then
			T.eq(row.sub:GetText(), w[3])
			sameRGB(rgb(row.sub), C.rowSub, "row " .. k .. " sub colour")
		end
		sameRGB(rgb(row.title), C.rowTitle[w[1]], "row " .. k .. " title colour")
		T.eq(row.xp:IsShown(), w[4] ~= nil, "row " .. k .. " XP only on steps not done")
		if w[4] then
			T.eq(row.xp:GetText(), w[4], "row " .. k .. " XP: a number, no '+'")
			sameRGB(rgb(row.xp), C.xpWhite, "XP white")
			T.eq(row.xpIcon:GetTexture(), "Interface\\Icons\\XP_Icon", "the game's XP icon")
			local xb, nb = box(ns, row.xpIcon, row), box(ns, row.xp, row)
			T.near(xb.w, 12, 0.01, "XP icon 12")
			T.near(xb.h, 12, 0.01)
			T.near(xb.x + xb.w + 2.5, nb.x, 0.01, "2.5 before the number")
			T.near(nb.x + nb.w, b.w - 6, 0.01, "the number 6 from the right")
		end
		T.eq(row.xpIcon:IsShown(), w[4] ~= nil, "row " .. k .. " XP icon with its number")
		T.eq(row.bead:GetTexture(), ns.MEDIA .. BEAD[w[1]], "row " .. k .. " bead")
		local bb = box(ns, row.bead, row)
		local sq = w[1] == "current" and 19.2 or 14.4 -- the texture's square (yours: room for the halo)
		T.near(bb.x, 10 - sq / 2, 0.01, "centred on 10")
		T.near(bb.y, 9 - sq / 2, 0.01, "and 9")
		T.near(bb.w, sq, 0.01)
		T.eq(row.num:GetText(), tostring(k), "row " .. k .. ": its step's number")
		T.ok(row.num:IsShown())
		T.eq(select(2, row.num:GetFont()), 7.5)
		T.eq(row.band:IsShown(), false, "row " .. k .. ": no band until a step is picked (the user, 13 Dec 2026)")
		local tb = box(ns, row.title, row)
		T.near(tb.x, 21, 0.01)
		T.near(tb.y, 3.2, 0.01)
		if w[3] then
			local ub = box(ns, row.sub, row)
			T.near(ub.x, 21, 0.01)
			T.near(ub.y, 17.6, 0.01)
		end
	end
	local cur = list[3]
	T.eq(cur.band:GetTexture(), SELBAND)
	local r, g, b = ns.QuestRGB(60)
	local vr, vg, vb = cur.band:GetVertexColor()
	T.near(vr, r, 1e-6, "with light: the quest's colour")
	T.near(vg, g, 1e-6)
	T.near(vb, b, 1e-6)
	ns.SetIdea("light", false)
	vr, vg, vb = cur.band:GetVertexColor()
	T.near(vr, 1, 1e-6, "without light: the orange band")
	T.near(vg, 0.5, 1e-6)
	T.near(vb, 0.25, 1e-6)
	ns.SetIdea("light", true)
	cur:Click()
	T.ok(rows(ns)[3].band:IsShown(), "picked: the band")
	T.eq(rows(ns)[2].band:IsShown(), false, "only there")
	rows(ns)[4]:Click()
	T.eq(rows(ns)[3].band:IsShown(), false, "another pick moves it")
	T.ok(rows(ns)[4].band:IsShown())
	rows(ns)[4]:Click()
	T.eq(rows(ns)[4].band:IsShown(), false, "a second click lets it go")
end)

T.test("titles are cut to leave 52 for the XP (6 on done rows); the sub line to 6 from the right", function()
	local ns = open(6184)
	local list = rows(ns)
	for k, row in ipairs(list) do
		local room = row.data.state == "done" and 6 or 52
		T.ok(row.title:GetWidth() <= 246.6 - 21 - room + 1e-6, "row " .. k .. " title room")
		T.ok(not row.sub:IsShown() or row.sub:GetWidth() <= 246.6 - 21 - 6 + 1e-6, "row " .. k .. " sub room")
	end
end)

T.test("the whole chain, a row per quest, scrolled to the quest you are on whenever it comes into view", function()
	local ns = open(3509)
	local F, S, R = ns.F, ns.S, ns.Layout.chainRow
	local list = rows(ns)
	T.eq(#list, 19, "all 19 quests of 3509's chain, done ones and same-titled steps too")
	T.eq(#F.drawerChain.rows, 19)
	local cur
	for k, row in ipairs(list) do
		T.eq(row.index, k)
		if row.data.state == "current" then
			cur = k
		end
	end
	T.eq(F.drawerTotal, R.y0 + 18 * R.h1 + R.h + R.foot, "one-line rows but your step's")
	T.ok(F.drawerThumb:IsShown(), "a long chain scrolls")
	local H = ns.DrawerKit.ChainAreaH()
	local want = math.min((cur - 1) * R.h1, F.drawerTotal - H)
	T.ok(want > 0, "fixture: the current quest is below the first screen")
	T.near(S.drawerOff, want, 1e-6, "the current quest's row at the top")
	ns.ScrollDrawer(-1000)
	T.eq(S.drawerOff, 0, "scrolled away")
	ns.Hide()
	ns.Show()
	T.near(S.drawerOff, want, 1e-6, "the window shown again: back on the current quest")
	ns.ScrollDrawer(-1000)
	ns.SetDrawer(false)
	ns.SetDrawer(true)
	T.near(S.drawerOff, want, 1e-6, "the pane opened again: the same")
	ns.ScrollDrawer(-1000)
	ns.SelectQuest(3566)
	ns.SelectQuest(3509)
	T.near(S.drawerOff, want, 1e-6, "another quest and back: the same")
	ns.ScrollDrawer(-1000)
	ns.RenderDrawer()
	T.eq(S.drawerOff, 0, "an ordinary redraw leaves your scroll alone")
	ns.SelectQuest(3566) -- a short chain: the offset held at the content's end
	T.ok(S.drawerOff <= math.max(0, F.drawerTotal - ns.DrawerKit.ChainAreaH()) + 1e-6)
	ns.db.fullChain = true -- the switch's old save is dropped
	ns.LoadSettings()
	T.eq(ns.db.fullChain, nil)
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

T.test("the party on each step: CQT's icon and a count (step line's right, else left of the XP), as CQT reads it", function()
	local ns = open(6184)
	local F, C, L = ns.F, ns.C, ns.Layout
	for _, row in ipairs(rows(ns)) do
		T.eq(row.party:IsShown(), false, "out of a group: no count")
	end
	local nextId = F.drawerChain.rows[4].id
	party(ns, { [nextId] = true })
	ns.CheckChainParty() -- the watchdog: the party changed, the pane is drawn again
	local list = rows(ns)
	local cur, nxt = list[3], list[4]
	T.eq(cur.party:GetText(), "1", "Ana on the current step (the game's API)")
	T.ok(cur.partyIcon:IsShown())
	T.eq(cur.partyIcon:GetTexture(), ns.MEDIA .. "PartyIcon")
	sameRGB(rgb(cur.party), C.party, "CQT's badge colour")
	T.eq(nxt.party:GetText(), "1", "Bo on the next step: Questie's sync sees steps you aren't on")
	T.eq(list[1].party:IsShown(), false, "nobody on a done step")
	local P = L.chainRow.party
	local rb, pb, ib = box(ns, cur), box(ns, cur.party), box(ns, cur.partyIcon)
	T.near(pb.x + pb.w, rb.x + rb.w - P.r, 0.01, "6 from the row's right")
	T.near(pb.y, rb.y + L.chainRow.sub.y, 0.01, "on the sub line")
	T.near(ib.w, P.icon, 0.01)
	T.near(ib.x + ib.w + P.gap, pb.x, 0.01, "the icon just before the number")
	T.ok(box(ns, cur.sub).x + box(ns, cur.sub).w <= ib.x - P.clear + 1e-6, "the sub line cut short of the icon")
	local nb, nib, xb = box(ns, nxt.party), box(ns, nxt.partyIcon), box(ns, nxt.xpIcon)
	T.near(nb.y, box(ns, nxt).y + L.chainRow.xp.y, 0.01, "a one-line row: on the title's line")
	T.near(nb.x + nb.w, xb.x - P.clear, 0.01, "left of the XP's icon")
	T.ok(box(ns, nxt.title).x + box(ns, nxt.title).w <= nib.x - P.clear + 1e-6, "the title cut short of it")
	WOW.party[2].quests[6184] = true
	ns.CheckChainParty()
	T.eq(cur.party:GetText(), "2")
	sameRGB(rgb(cur.party), C.partyFull, "the whole party on it: the lighter shade")
	WOW.inGroup = false
	ns.CheckChainParty()
	T.eq(cur.party:IsShown(), false, "left the group: gone")
end)

T.test("the step XP setting: on by default; off, no icon or number, the title runs to the edge; saved", function()
	local ns = open(6184)
	local R = ns.Layout.chainRow
	T.eq(ns.ChainXP(), true, "on by default")
	T.eq(ns.db.chainXP, true, "saved as true")
	local list = rows(ns)
	local nxt = list[4]
	T.ok(nxt.xp:IsShown() and nxt.xpIcon:IsShown(), "the next step shows its XP")
	local ty = box(ns, nxt.title).y
	ns.SetChainXP(false)
	T.eq(ns.db.chainXP, false, "saved")
	for k, row in ipairs(rows(ns)) do
		T.eq(row.xp:IsShown(), false, "row " .. k .. " no XP")
		T.eq(row.xpIcon:IsShown(), false, "row " .. k .. " no icon")
		T.ok(row.title:GetWidth() <= 246.6 - 21 - R.title.rest + 1e-6, "row " .. k .. " title room")
	end
	T.near(box(ns, nxt.title).y, ty, 1e-6, "the title stays where it was")
	party(ns, { [ns.F.drawerChain.rows[4].id] = true })
	ns.CheckChainParty()
	local rb, pb = box(ns, nxt), box(ns, nxt.party)
	T.near(pb.x + pb.w, rb.x + rb.w - R.party.r, 0.01, "the party count takes the XP's place at the right")
	ns.LoadSettings()
	T.eq(ns.db.chainXP, false, "kept over a reload")
	ns.SetChainXP(true)
	T.ok(rows(ns)[4].xp:IsShown(), "back on")
	ns.db.chainXP = nil
	ns.LoadSettings()
	T.eq(ns.db.chainXP, true, "an old save without it: on")
end)

T.test("threads (the beads round): dim green behind you, whole dashes from yours on; numbered and plain; path off: none", function()
	local ns = open(6184)
	local C = ns.C
	-- look: rail width, x, how far each state's bead stops it (yours: the halo), the colour ahead
	local LOOKS = {
		{ "num", 1.5, 14 - 0.75, { done = 6, current = 8.5, next = 6, future = 6 }, C.rail.dim },
		{ "flat", 1.5, 14 - 0.75, { done = 5.5, current = 7.9, next = 5.5, future = 5.5 }, C.rail.ahead },
	}
	for _, look in ipairs(LOOKS) do
		ns.SetChainBeads(look[1])
		local list = rows(ns)
		for k, row in ipairs(list) do
			local t = row.thread
			T.eq(t:IsShown(), k < #list, "row " .. k .. ": a thread unless last")
			if k < #list then
				local what = look[1] .. " row " .. k
				local b = box(ns, t, ns.F.drawerContent)
				T.near(b.x, look[3], 0.01, what .. " x")
				T.near(b.w, look[2], 0.01)
				local rb = box(ns, row, ns.F.drawerContent)
				local state, nextState = row.data.state, list[k + 1].data.state
				T.near(b.y, rb.y + ns.Layout.chainRow.bead.cy + look[4][state], 0.01, what .. " from the bead")
				T.near(b.h, rb.h - look[4][state] - look[4][nextState], 0.01, what .. " to the next bead")
				local want = state == "done" and C.rail.done or look[5]
				local r, g, bb = t:GetVertexColor()
				sameRGB({ r, g, bb }, want, what .. " colour")
				T.eq(t:GetTexture() == WHITE, state == "done", what .. ": solid only after a done step")
				if state ~= "done" then
					T.eq(t:GetTexture(), ns.MEDIA .. "PathDash")
					T.near(t._calls.SetTexCoord[4], ns.Logic.DashFit(b.h, 3, 2), 1e-9, what .. " whole dashes")
				end
			end
		end
	end
	ns.SetIdea("path", false)
	for k, row in ipairs(rows(ns)) do
		T.eq(row.thread:IsShown(), false, "row " .. k .. " no thread")
	end
end)

T.test("a click picks a step, a second lets it go; a new quest clears the pick; the tray follows", function()
	local ns = open(6184)
	local F = ns.F
	local list = rows(ns)
	T.eq(F.trayState, "chain")
	list[4]:Click()
	T.eq(ns.S.pick, 4)
	T.ok(list[4].pickA:IsShown() and list[4].pickEdge:IsShown(), "the picked look")
	T.near(box(ns, list[4].pickEdge, list[4]).w, 1.2, 0.01, "the gold edge")
	T.eq(list[3].pickA:IsShown(), false)
	T.eq(F.trayState, "step")
	list[4]:Click()
	T.eq(ns.S.pick, nil)
	T.eq(F.trayState, "chain")
	list[5]:Click()
	T.eq(ns.S.pick, 5)
	ns.SelectQuest(3509)
	T.eq(ns.S.pick, nil, "a new selected quest lets the pick go")
	ns.S.pick = 99 -- a pick the chain no longer has (the log changed)
	ns.RenderDrawer()
	T.eq(ns.S.pick, nil)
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

T.test("each pick through ns.SetPick: a click lets the place and zone go; new rows, the step only; the X, step and place",
	function()
		local ns = open(6184)
		local F = ns.F
		local list = rows(ns)
		local got = picks(ns)
		ns.S.obj, ns.S.mapZ = "end", 28 -- a picked place and its zone
		list[4]:Click()
		T.same(got[1], { 4 }, "a row's click: its step; the place and zone let go")
		ns.S.obj, ns.S.mapZ = "end", 28
		local n = #got
		F.drawerChainSig = "the rows before" -- the chain's rows changed (compared by ranges and titles)
		ns.RenderDrawer()
		T.same(got[n + 1], { nil, "end", 28 }, "new rows: the step goes, the place and zone stay")
		list[4]:Click()
		ns.S.obj, ns.S.mapZ = 2, 28
		n = #got
		F.trayClose:Click()
		T.same(got[n + 1], { nil, nil, 28 }, "the panel's X: the step and the place go, the zone stays")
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

T.test("the step line: your step's row and the picked one; what to do or where (Step detail); the panel's From", function()
	local ns = open(6184)
	local F, R = ns.F, ns.Layout.chainRow
	local list = rows(ns)
	T.eq(ns.ChainLine(), "todo", "what to do by default")
	list[1]:Click()
	T.eq(list[1].sub:IsShown(), true, "the picked row has the step line")
	T.near(box(ns, list[1]).h, R.h, 0.01, "and is two lines high")
	T.eq(list[1].sub:GetText(), "Speak with Mathias Shaw")
	T.near(box(ns, list[2], F.drawerContent).y, R.y0 + R.h, 0.01, "the rows below move down")
	WOW.Advance(1) -- the panel's glide and fade (UI/Drawer/Panel/TrayMotion.lua)
	T.eq(F.trayText.from:GetText(), "Highlord Bolvar Fordragon", "the panel's From keeps the NPC")
	list[1]:Click()
	T.eq(list[1].sub:IsShown(), false, "let go: one line again")
	ns.SetChainLine("where")
	T.eq(ns.db.chainLine, "where")
	T.eq(list[3].sub:GetText(), "Stormwind City to Western Plaguelands", "where: the hand-in's zone when another")
	list[4]:Click()
	T.eq(list[4].sub:GetText(), "Western Plaguelands")
	ns.SetChainLine("nonsense")
	T.eq(ns.ChainLine(), "todo")
	ns.db.chainLine = 7
	ns.LoadSettings()
	T.eq(ns.db.chainLine, "todo", "a bad save: what to do")
end)

T.test("which rows have the step line (Show it on): yours and the picked one, steps not completed, every step", function()
	local ns = open(6184)
	local F, R = ns.F, ns.Layout.chainRow
	local list = rows(ns)
	local chain = F.drawerChain
	T.eq(ns.ChainRows(), "mine", "yours and the picked one by default")
	local function lines()
		local out = {}
		for k, row in ipairs(list) do
			out[#out + 1] = (row.sub:IsShown() and "2" or "1") .. chain.rows[k].state:sub(1, 1)
		end
		return table.concat(out, " ")
	end
	T.eq(lines(), "1d 1d 2c 1n 1f 1f")
	ns.SetChainRows("open")
	T.eq(ns.db.chainRows, "open")
	T.eq(lines(), "1d 1d 2c 2n 2f 2f", "not completed: yours and every step after it")
	T.near(box(ns, list[4]).h, R.h, 0.01, "two lines high")
	T.eq(list[4].sub:GetText(), ns.Logic.StepLine(chain.rows[4], "todo"))
	list[1]:Click()
	T.eq(list[1].sub:IsShown(), true, "a picked completed step still has it")
	list[1]:Click()
	ns.SetChainRows("all")
	T.eq(lines(), "2d 2d 2c 2n 2f 2f", "every step")
	ns.SetChainRows("nonsense")
	T.eq(ns.ChainRows(), "mine")
	ns.db.chainRows = 7
	ns.LoadSettings()
	T.eq(ns.db.chainRows, "mine", "a bad save: yours and the picked one")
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

T.test("hover: a white light over the row", function()
	local ns = open(6184)
	local row = rows(ns)[2]
	WOW.RunScript(row, "OnEnter")
	T.ok(row.hover:IsShown())
	WOW.RunScript(row, "OnLeave")
	T.eq(row.hover:IsShown(), false)
end)

T.test("scrolling on overflow: the drawer at the map's height, the slim hover thumb, its drag, the wheel", function()
	local ns = open(3509)
	local F, L = ns.F, ns.Layout
	T.near(box(ns, F.drawerBody).h, L.mmBox.map.h, 0.01, "the long chain's drawer as tall as the map")
	T.ok(F.drawerThumb:IsShown(), "its rows overflow: the thumb shows")
	local grip = F.drawerGrip
	T.ok(F.drawerThumb.grip == grip and grip:IsShown() and grip:IsMouseEnabled(), "a grip over the thumb")
	T.eq(grip:GetFrameLevel(), F.drawerArea:GetFrameLevel() + 4, "above the chain's rows")
	ns.S.drawerOff = 0 -- the long chain opens scrolled to your step: from the top
	ns.RenderDrawer()
	do -- the thumb drags (ns.ThumbDrag), directly, then goes back to the top
		local H, total = ns.DrawerKit.ChainAreaH(), F.drawerTotal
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
	do -- the bar: slim as the list's, lbar.r in from the pane's edge, the rows stopping lbar.gap before it; shown only
		-- with the pointer on the pane
		local tb, ab = box(ns, F.drawerThumb), box(ns, F.drawerArea)
		T.near(tb.w, L.lbar.w, 0.01, "slim")
		T.near(ab.x + ab.w - (tb.x + tb.w), L.lbar.r, 0.01, "lbar.r in from the edge")
		local rr = box(ns, rows(ns)[1])
		T.near(tb.x - (rr.x + rr.w), L.lbar.gap, 0.01, "the rows stop lbar.gap before the bar")
		WOW.Advance(0.1)
		T.eq(F.drawerThumb:GetAlpha(), 0, "hidden at rest")
		WOW.mouseOver[F.drawerBody] = true
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), 1, "shown with the pointer on the chain")
		WOW.mouseOver[F.drawerBody] = nil
		WOW.Advance(1)
		T.eq(F.drawerThumb:GetAlpha(), 0, "gone when it leaves")
	end
	local y0 = box(ns, rows(ns)[1]).y
	WOW.RunScript(F.drawerBody, "OnMouseWheel", -1)
	WOW.Advance(1)
	T.near(box(ns, rows(ns)[1]).y, y0 - math.min(62, F.drawerTotal - ns.DrawerKit.ChainAreaH()), 0.01,
		"one wheel step: 62, held at the end")
end)

T.test("draw order: rows above the plate, under the seams and the face's chrome, after a raise too", function()
	local ns = open(3509)
	local F = ns.F
	local function check()
		local body = F.drawerBody:GetFrameLevel()
		T.eq(F.drawerArea:GetFrameLevel(), body + 1, "the scroll area above the plate")
		T.eq(F.drawerContent:GetFrameLevel(), body + 2)
		for i, row in ipairs(F.chainRows) do
			T.eq(row:GetFrameLevel(), body + 3, "row " .. i .. " on the content")
			T.ok(row:GetFrameLevel() < F.seams:GetFrameLevel(), "row " .. i .. " under the seams")
		end
	end
	check()
	ns.frame:SetFrameLevel(40)
	WOW.Advance(0.1)
	check()
	ns.SelectQuest(6184)
	ns.SelectQuest(4726) -- more rows made after ApplyLevels follow the same rule
	check()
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
	T.eq(ns.F.trayState, "chain")
end)

T.test("a pick near the bottom is kept in view as the panel grows (the user, 13 Dec 2026); other draws keep the scroll", function()
	local ns = open(4726)
	local F, R = ns.F, ns.Layout.chainRow
	local list = rows(ns)
	local last = list[#list]
	local function seam()
		local a = box(ns, F.drawerArea)
		return a.y + a.h
	end
	local function bottom(row)
		local b = box(ns, row)
		return b.y + b.h
	end
	ns.ScrollDrawer(10000) -- to the end: the last row just above the seam
	T.ok(bottom(last) <= seam() + 0.01)
	last:Click()
	WOW.Advance(0.1)
	T.ok(bottom(last) <= seam() + R.foot + 0.01, "mid-way: riding up with the seam, never under it")
	WOW.Advance(1)
	T.near(bottom(last) + R.foot, seam(), 0.01, "the picked row, foot clear of the panel's seam")
	ns.ScrollDrawer(-10000)
	ns.RenderDrawer() -- the same pick drawn again (a kill credit): the scroll stays where you put it
	WOW.Advance(1)
	T.eq(ns.S.drawerOff, 0)
	list[1]:Click() -- a pick in view: no scroll
	WOW.Advance(1)
	T.eq(ns.S.drawerOff, 0)
end)

T.test("Logic.DashFit: a whole number of 3 / 2 dashes, a full dash at each end; one dash when only one fits", function()
	local ns = open(6184)
	local F = ns.Logic.DashFit
	T.near(F(8, 3, 2), 1.6, 1e-9, "8: two dashes and the gap between (3 + 2 + 3)")
	T.near(F(7, 3, 2), 1.6, 1e-9, "7: two, stretched to fit")
	T.near(F(20, 3, 2), 3.6, 1e-9, "20: four")
	T.near(F(3, 3, 2), 0.6, 1e-9, "3: one dash, the gap's length")
	T.near(F(6.2, 3, 2), 0.6, 1e-9, "6.2: two would leave a 0.2 gap, so one")
end)

T.test("the beads (the beads round, 13 Dec 2026): plain by default: 8, a tick when done, yours haloed; numbered", function()
	local ns = open(6184)
	T.eq(ns.ChainBeads(), "flat", "plain by default (the user, 13 Dec 2026)")
	T.eq(rows(ns)[1].bead:GetTexture(), ns.MEDIA .. "BeadDoneTick")
	ns.SetChainBeads("num")
	local C = ns.C
	local list = rows(ns)
	list[2].data.step = 1 -- a quest on the same step as the one before (Drakefire's two Great Masquerades)
	ns.RenderDrawer()
	T.eq(rows(ns)[2].num:GetText(), "1", "the step's number, shared, not the row's")
	list[2].data.step = 2
	ns.RenderDrawer()
	local function digit(row, want, what)
		local r, g, b = row.num:GetTextColor()
		sameRGB({ r, g, b }, want, what)
	end
	digit(list[1], C.beadDigit.done, "done: dark green")
	digit(list[3], C.beadDigit.cur, "yours: dark on gold")
	digit(list[4], C.beadDigit.ahead, "next: as ahead")
	ns.SetChainBeads("flat")
	T.eq(ns.db.chainBeads, "flat", "saved")
	list = rows(ns)
	local want = { "BeadDoneTick", "BeadDoneTick", "BeadCurrentHalo", "BeadLater", "BeadLater", "BeadLater" }
	for k, row in ipairs(list) do
		T.eq(row.bead:GetTexture(), ns.MEDIA .. want[k], "plain row " .. k)
		T.eq(row.num:IsShown(), false, "no number")
		local bb = box(ns, row.bead, row)
		local sq = k == 3 and 14.4 or 9.6
		T.near(bb.x, 10 - sq / 2, 0.01)
		T.near(bb.w, sq, 0.01, "8 and its rim; yours with the halo")
	end
	T.near(box(ns, list[1].title, list[1]).x, 21, 0.01, "titles still at 21")
	ns.SetChainBeads("bogus")
	T.eq(ns.ChainBeads(), "flat", "anything else: plain")
	ns.db.chainBeads = nil
	T.eq(ns.ChainBeads(), "flat")
end)

T.test("the same number in the party on a step, another member: the panel's names follow within a second", function()
	local ns = open(6184)
	local F = ns.F
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = { [6184] = true } },
		{ name = "Bo", full = "Bo-Other", quests = {} } }
	F.chainRows[3]:Click() -- your step, picked: the panel lists who is on it
	WOW.Advance(0.3)
	local function names()
		WOW.RunScript(F.trayPartyHit, "OnEnter")
		local out = {}
		for i, l in ipairs(WOW.tooltip.lines) do
			out[i] = l.text
		end
		WOW.RunScript(F.trayPartyHit, "OnLeave")
		return table.concat(out, " | ")
	end
	T.eq(F.chainRows[3].party:GetText(), "1")
	T.eq(names(), "On this step | Ana | 1 of 2 in your party")
	WOW.party[1].quests[6184], WOW.party[2].quests[6184] = nil, true -- Ana drops it, Bo takes it: still one of two
	WOW.Advance(1.05) -- the watchdog's once-a-second look
	T.eq(F.chainRows[3].party:GetText(), "1", "the count is the same")
	T.eq(names(), "On this step | Bo | 1 of 2 in your party", "the panel names Bo, not Ana")
end)

-- ns.Text draws one line (SetWordWrap(false)): the stub's GetStringHeight wraps a long text, so it counts one high.
local function lineBox(ns, r)
	local b = box(ns, r)
	local calls = rawget(r, "_calls")
	if r:GetObjectType() == "FontString" and calls and calls.SetWordWrap and calls.SetWordWrap[1] == false then
		local _, size = r:GetFont()
		b.h = size * 1.15 * r:GetEffectiveScale()
	end
	return b
end

local PARTS = { "bead", "num", "title", "xpIcon", "xp", "sub", "partyIcon", "party" }

-- What overflows or overlaps in the chain pane: rows out of the pane or on the row above, parts out of their row or
-- on one another (the number sits in its bead). Empty: nothing.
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
			if r:IsVisible() and not (r.GetText and (r:GetText() or "") == "") then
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
				if pair ~= "bead and num" and math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x) > 1e-6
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
	T.eq(crowding(ns), "", "plain beads, the step line on yours")
	ns.SetChainBeads("num")
	ns.SetChainRows("all")
	WOW.inGroup = true
	WOW.party = { { name = "Ana", full = "Ana-Realm", quests = {} }, { name = "Bo", full = "Bo-Other", quests = {} } }
	for _, r in ipairs(ns.F.drawerChain.rows) do
		WOW.party[1].quests[r.id], WOW.party[2].quests[r.id] = true, true
	end
	ns.CheckChainParty()
	T.eq(rows(ns)[1].party:GetText(), "2", "fixture: the party on every step")
	T.eq(crowding(ns), "", "numbered, every row two lines, the party's count on each")
	ns.SetChainRows("mine")
	T.eq(crowding(ns), "", "one-line rows: the count left of the XP")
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
