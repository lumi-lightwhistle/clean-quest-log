-- tray: the selection panel (the design round's P3 "Card", dr.js P3() and panel(); it replaced build 2's rewards tray
-- and build 3's "Where to go"): its box (133 high on the drawer's foot, the chain's scroll area ending a seam above
-- it), its lines at the mock's places, each state
-- (the chain's rewards, a picked step, a picked objective, the turn-in, the quest with no chain), the XP icon and white
-- number, the dungeon and group chips, item buttons (quality borders, a divider before the rest, tooltips) from
-- the item index built a slice per frame or a final details read, money and reputation, a picked step's objective,
-- no "Leads to" (gone 12 Dec 2026), and the panel growing only when its lines need it. Since the chain overview round
-- (13 Dec 2026) the chain's own state is drawn as tabs (test_overview); its model is still checked here.
local REP = {
	[6182] = { reputationReward = { { 72, 50 } } },
	[6186] = { reputationReward = { { 72, 25 }, { 47, 10 } } },
	[6187] = { reputationReward = { { 47, 100 } } },
}
local FACTIONS = { [72] = "Stormwind", [47] = "Ironforge" }
local DOT = " \194\183 "

local function open(sel, opts)
	T.MockLog()
	opts = opts or {}
	opts.extra = opts.extra or REP
	T.FakeQuestie(opts)
	GetFactionInfoByID = function(id)
		return FACTIONS[id]
	end
	local ns = T.Load({ cdb = { selected = sel or 6184, drawerWant = true } })
	ns.Show()
	return ns
end

local box = T.box

-- The drawer's foot (units down the window): the panel sits on it.
local function foot(ns)
	local d = box(ns, ns.F.drawerBody)
	return d.y + d.h
end

local SEAM = 3.4 -- Layout tray.seam: the gap between the chain's rows and the panel

local function text(ns, key)
	local fs = ns.F.trayText[key]
	return fs:IsShown() and fs:GetText() or nil
end

local function sameRGB(fs, want, what)
	local r, g, b = fs:GetTextColor()
	T.near(r, want[1], 1e-6, what)
	T.near(g, want[2], 1e-6, what)
	T.near(b, want[3], 1e-6, what)
end

local function shown(list)
	local out = {}
	for _, b in ipairs(list) do
		if b:IsShown() then
			out[#out + 1] = b
		end
	end
	return out
end

local function icons(ns)
	return shown(ns.F.trayIcons)
end

-- Picks the chain's last step: the card shows the last row's items (the chain's own state is the tabs since 13 Dec
-- 2026), after the motion.
local function pickLast(ns)
	ns.S.pick = #ns.SelectedChain().rows
	ns.RenderDrawer()
	WOW.Advance(1)
end

-- Picks the turn-in with the chain open: S.obj "end", as the page's turn-in line leaves it (ns.PickTurnin) once the
-- chain is opened again. The pick's X (F.trayClose) lets it go.
local function pickEnd(ns)
	ns.S.pick, ns.S.obj = nil, "end"
	ns.RenderDrawer()
end

-- A line's top in the card (units).
local function top(ns, key)
	return box(ns, ns.F.trayText[key], ns.F.trayCard).y
end

T.test("the panel's box: fitted to the Overview on the drawer's foot, on the plate; the chain scrolls above it", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	T.ok(F.tray:IsShown())
	local b = box(ns, F.tray)
	local H = F.tabsH -- no reward known: the lead line and the strip (Logic.TabsH; the user, 14 Dec 2026)
	T.near(H, 27 + 2 + 13.5 + 13.5 + 1.111 + 2 * 9.5 + 19.3 + 0.8, 0.01, "the tab strip, the line, the strip's lead, rule, gaps and a foot line")
	T.near(b.x, L.wing.x, 0.01)
	T.near(b.y, foot(ns) - H, 0.01)
	T.near(b.w, L.wing.w, 0.01)
	T.near(b.h, H, 0.01)
	T.eq(F.trayPlate:GetTexture(), ns.MEDIA .. "SectionPlate")
	local a = box(ns, F.drawerArea)
	T.near(a.y + a.h, foot(ns) - H - SEAM, 0.01, "the chain's scroll area ends a seam above it")
	T.near(F.trayLift, H + SEAM, 0.01, "the panel and its seam")
	T.eq(F.placesHead:IsShown(), false, "a chain: no objectives over the card")
	ns.SetDrawer(false)
	T.eq(F.tray:IsShown(), false)
	T.eq(L.tray.h, 133)
end)

T.test("the chain's model (Logic.Tray) is the bare chain state, drawn as tabs", function()
	local ns = open()
	local F = ns.F
	T.eq(F.trayState, "chain")
	T.same(F.trayModel, { state = "chain" })
	-- since the chain overview round (13 Dec 2026) the chain's state is the tabs (UI/Drawer/Panel/TrayTabs.lua, test_overview):
	-- the card's own lines are all hidden
	T.ok(F.trayTabs:IsShown())
	for key, fs in pairs(F.trayText) do
		T.eq(fs:IsShown(), false, key .. " hidden")
	end
	T.eq(F.trayXPIcon:IsShown(), false)
	T.eq(#shown(F.trayChips), 0)
	T.eq(#icons(ns), 0)
	T.eq(F.trayRepLines[1] and F.trayRepLines[1]:IsShown() or false, false)
end)

T.test("Logic.ChainRewards: every row's quest counts", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local chain = { total = 4, rows = {
		{ xp = 100, id = 1 }, { xp = 200, id = 2 }, { id = 3 }, { id = 4 }, { xp = nil, id = 5 },
	} }
	local rep = { [1] = { { id = 9, amount = 10, name = "B" } }, [3] = { { id = 9, amount = 5, name = "B" },
		{ id = 8, amount = 15, name = "A" } }, [5] = { { id = 7, amount = -15, name = "C" } },
		[2] = { { id = 6, amount = 15, name = "D" }, { id = 6, amount = -15, name = "D" } } }
	local out = Logic.ChainRewards(chain, function(id)
		return rep[id]
	end)
	T.eq(out.xp, 300)
	T.eq(out.steps, 4)
	local got = {}
	for _, e in ipairs(out.rep) do
		got[#got + 1] = e.name .. ":" .. e.amount
	end
	T.eq(table.concat(got, " "), "A:15 B:15 C:-15", "summed, zero sums left out, ties by faction ID")
	T.eq(Logic.RepText(out.rep), "+15 A, +15 B, -15 C")
	out = Logic.ChainRewards(chain, function()
		return nil
	end)
	T.eq(#out.rep, 0, "reputation unknown: none")
end)


-- Counts calls to ns[name] from now on (the add-on looks its ns functions up at call time).
local function counter(ns, name)
	local n, real = { 0 }, ns[name]
	ns[name] = function(...)
		n[1] = n[1] + 1
		return real(...)
	end
	return n
end

T.test("the item index built, or an item's name come, while the window is shut: no redraw; shown: the panel", function()
	local items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187, 6186 } } }
	local ns = open(6184, { items = items })
	T.eq(ns.Questie.ItemsState(), "building")
	ns.Hide()
	local tray = counter(ns, "RenderTray")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready")
	T.eq(tray[1], 0, "the index built while shut: no panel drawn")
	ns.Show()
	pickLast(ns)
	T.eq(#icons(ns), 2, "the last step's two items")
	ns.Hide()
	local n = tray[1]
	WOW.LoadItem(5001)
	T.eq(tray[1], n, "an item's name while shut: no panel drawn")
	ns.Show()
	n = tray[1]
	WOW.LoadItem(5002)
	T.eq(tray[1], n + 1, "an item's name while shown: the panel once")
end)

T.test("items from the index (the last step picked): buttons 30 square, 4 apart, \"one or more of\"; any step's own; names later", function()
	local ns = open(6184, { items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187, 6186 } },
		[5003] = { questRewards = { 6186 } } } })
	T.eq(#icons(ns), 0, "the index is building: no icons yet")
	T.eq(ns.Questie.ItemsState(), "building")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready")
	pickLast(ns)
	local list = icons(ns)
	T.eq(#list, 2, "the last step's two items")
	T.eq(ns.F.trayModel.label, "This step gives one or more of", "the index can't tell a choice (the user, 13 Dec 2026)")
	T.eq(ns.F.trayItemDiv:IsShown(), false, "no divider: nothing known to split")
	local p = ns.Logic.TrayLayout(ns.F.trayModel, ns.Layout.tray)
	for i, b in ipairs(list) do
		local bb = box(ns, b, ns.F.trayCard)
		T.near(bb.x, 10 + (i - 1) * 34, 0.01, "item " .. i .. " x: no \"or\", 4 apart")
		T.near(bb.y, p.items, 0.01)
		T.near(bb.w, 30, 0.01)
		T.near(bb.h, 30, 0.01)
	end
	T.eq(text(ns, "plain"), nil)
	T.eq(list[1].item.itemID, 5001)
	T.eq(list[1].item.name, nil, "not loaded yet")
	T.ok(list[1].icon:GetTexture() ~= nil, "an icon before the name arrives")
	WOW.items[5001] = { name = "Shadowmore's Ring", quality = 3, icon = 133345 }
	WOW.LoadItem(5001)
	list = icons(ns)
	T.eq(list[1].item.name, "Shadowmore's Ring", "drawn again when the item arrives")
	T.eq(list[1].icon:GetTexture(), 133345)
	T.eq(list[1].border:GetTexture(), "Interface\\Common\\WhiteIconFrame")
	local q, c = ITEM_QUALITY_COLORS[3], list[1].border._vertex or { list[1].border:GetVertexColor() }
	T.near(c[1], q.r, 1e-6, "the quality border")
	T.near(c[2], q.g, 1e-6)
	T.near(c[3], q.b, 1e-6)
	WOW.RunScript(list[1], "OnEnter")
	T.ok(GameTooltip:IsOwned(list[1]), "the game's item tooltip on hover")
	WOW.RunScript(list[1], "OnLeave")
	-- any step picked shows its own items (the user, 13 Dec 2026), not only the last
	ns.S.pick = 5
	ns.RenderDrawer()
	WOW.Advance(1)
	T.eq(ns.F.trayState, "step")
	list = icons(ns)
	T.eq(#list, 2, "step 5's own two items")
	T.eq(list[1].item.itemID, 5002)
	T.eq(list[2].item.itemID, 5003)
	T.eq(text(ns, "label"), "This step gives one or more of")
	ns.S.pick = 2
	ns.RenderDrawer()
	WOW.Advance(1)
	T.eq(#icons(ns), 0, "a step with no items: none")
end)

T.test("the index works through its IDs a few milliseconds per frame", function()
	local items = {}
	for id = 1, 3000 do
		items[100000 + id] = { questRewards = { 6187 } }
	end
	local ns = open(6184, { items = items })
	local calls = 0
	debugprofilestop = function()
		calls = calls + 1
		return calls * 0.1 -- 0.1 ms each time it is read: 2 ms after twenty reads
	end
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "building", "not done in one frame")
	T.eq(#icons(ns), 0)
	for _ = 1, 5 do
		WOW.NextFrame()
	end
	T.eq(ns.Questie.ItemsState(), "ready")
	pickLast(ns)
	T.eq(#icons(ns), #ns.Questie.ItemsFor(6187), "every item of the last step")
end)


T.test("a final details read of the last step: its choices (one of), what it gives besides past a divider", function()
	local ns = open()
	pickLast(ns)
	local D = ns.Snapshot.Details
	D.cache[6187] = { id = 6187, final = true, rewards = {}, choices = {
		{ itemID = 9001, name = "A", texture = 1, quality = 2, kind = "choice", index = 1 },
		{ itemID = 9002, name = "B", texture = 2, quality = 3, kind = "choice", index = 2, count = 5 } } }
	ns.RenderTray()
	local list = icons(ns)
	T.eq(#list, 2)
	T.eq(ns.F.trayModel.label, "This step gives one of")
	local b1, b2 = box(ns, list[1], ns.F.trayCard), box(ns, list[2], ns.F.trayCard)
	T.near(b2.x, b1.x + 30 + 4, 0.01, "4 apart")
	T.eq(ns.F.trayItemDiv:IsShown(), false)
	T.eq(list[2].count:GetText(), "5", "a stack's count")
	T.eq(list[1].count:GetText(), "")
	T.eq(list[1].item.questID, 6187, "the game's tooltip from the log's entry")
	D.cache[6187].rewards = { { itemID = 9003, name = "C", texture = 3, quality = 2, kind = "reward", index = 1 } }
	ns.RenderTray()
	list = icons(ns)
	T.eq(#list, 3, "the choices, then what it gives besides")
	T.eq(list[3].item.itemID, 9003)
	T.eq(ns.F.trayModel.label, "This step gives one of 2, plus 1")
	local d = box(ns, ns.F.trayItemDiv, ns.F.trayCard)
	local right2, left3 = box(ns, list[2], ns.F.trayCard).x + 30, box(ns, list[3], ns.F.trayCard).x
	T.near(left3 - right2, 12, 0.01, "a wider gap before it")
	T.near(d.x - right2, right2 + 12 - (d.x + d.w), 0.01, "the divider centred: even each side")
	T.near(d.w, 0.556, 0.01, "one pixel")
	T.near(d.y + d.h / 2, box(ns, list[3], ns.F.trayCard).y + 15, 0.01, "centred on the icons")
	D.cache[6187] = { id = 6187, final = true, choices = {}, rewards = { { name = "Cloak", texture = 3, quality = 2 } } }
	ns.RenderTray()
	T.eq(#icons(ns), 1)
	T.eq(ns.F.trayItemDiv:IsShown(), false)
	local b = icons(ns)[1]
	T.eq(b.item.itemID, nil, "a reward with no item ID keeps its name and icon")
	WOW.RunScript(b, "OnEnter")
	T.ok(GameTooltip:IsOwned(b), "a name tooltip")
end)

T.test("From for a step Questie knows no giver of (the user, 13 Dec 2026): an item's, else Hand in to on the left", function()
	local ns = open()
	local C, F = ns.C, ns.F
	F.chainRows[4]:Click()
	WOW.Advance(1)
	local r = F.drawerChain.rows[4]
	r.start = nil
	r.rec = { startedBy = { nil, nil, { 18987 } } }
	ns.RenderTray()
	T.eq(text(ns, "fromKey"), "FROM")
	T.eq(text(ns, "from"), "An item", "started from an item")
	sameRGB(F.trayText.from, C.traySub, "dim, as The same person")
	T.eq(text(ns, "fromZone"), r.zone, "the quest's zone")
	r.rec = {}
	ns.RenderTray()
	T.eq(text(ns, "fromKey"), nil, "no giver at all: no From")
	T.eq(text(ns, "toKey"), "HAND IN TO")
	T.near(box(ns, F.trayText.toKey, F.trayCard).x, 10, 0.01, "Hand in to on the left: no gap beside it")
	T.near(box(ns, F.trayText.to, F.trayCard).x, 10, 0.01)
end)

T.test("a picked step (From | To): Step N of M and Level N, its title, From and Hand in to, XP; the last step's items", function()
	local ns = open()
	local C, F = ns.C, ns.F
	F.chainRows[4]:Click()
	WOW.Advance(1) -- the panel's glide and fade (UI/Drawer/Panel/TrayMotion.lua)
	T.eq(F.trayState, "step")
	T.eq(text(ns, "badge"), "STEP 4 OF 6")
	T.eq(text(ns, "status"), nil, "no status word")
	T.eq(text(ns, "title"), "The Eastern Plagues", "no [lvl]: the level has its own line")
	sameRGB(F.trayText.title, C.trayTitle.next, "next")
	T.eq(text(ns, "level"), "Level 60", "Level N, nothing else")
	local lb = box(ns, F.trayText.level, F.trayCard)
	T.near(lb.x + lb.w, ns.Layout.wing.w - 10 - 15 - 6, 0.01, "at the badge line's right, 6 left of the X")
	T.ok(F.trayClose:IsShown(), "a pick's X (the user, 13 Dec 2026)")
	local xb = box(ns, F.trayClose, F.trayCard)
	T.near(xb.x + xb.w, ns.Layout.wing.w - 10, 0.01, "the X at the right")
	T.near(xb.w, 15, 0.01)
	T.near(xb.h, 15, 0.01)
	T.near(xb.y + xb.h / 2, 8 + 10.5 / 2, 0.01, "centred on the level's line")
	T.near(lb.y, 8, 0.01, "the level (10.5) on the line's top")
	T.near(top(ns, "badge"), 8 + 1.5 * 0.8, 0.01, "the badge (9) on its baseline")
	T.eq(text(ns, "sub"), nil, "no who \194\183 where")
	T.eq(text(ns, "fromKey"), "FROM")
	sameRGB(F.trayText.fromKey, C.trayLabel, "the caps label dim")
	T.eq(text(ns, "from"), "Flint Shadowmore")
	T.eq(text(ns, "fromZone"), "Western Plaguelands")
	sameRGB(F.trayText.fromZone, C.traySub, "the zone in the second line's colour")
	T.eq(text(ns, "toKey"), "HAND IN TO")
	T.eq(text(ns, "to"), "The same person", "the giver takes it back")
	sameRGB(F.trayText.to, C.traySub, "dim")
	T.eq(text(ns, "toZone"), nil)
	T.near(top(ns, "fromKey"), 40.5, 0.01)
	T.near(top(ns, "from"), 51.5, 0.01)
	T.near(top(ns, "fromZone"), 64.5, 0.01)
	local col = (ns.Layout.wing.w - 10 - 10 - 8) / 2 -- two columns, 8 apart (113.3 in the mock's pane)
	T.near(box(ns, F.trayText.toKey, F.trayCard).x, 10 + col + 8, 0.01, "the second column")
	T.eq(text(ns, "label"), "This step gives")
	T.eq(text(ns, "xp"), "8,300")
	T.eq(#shown(F.trayChips), 0, "no chips for a step")
	T.eq(#icons(ns), 0, "no items but the last step's")
	T.eq(text(ns, "after"), nil, "no Leads to")
	T.eq(text(ns, "goal"), nil, "not in your log: no progress")
	F.chainRows[1]:Click()
	WOW.Advance(1)
	T.eq(text(ns, "status"), nil)
	sameRGB(F.trayText.title, C.trayTitle.done, "completed in green")
	F.chainRows[3]:Click()
	WOW.Advance(1)
	T.eq(text(ns, "goal"), "Ready to turn in", "yours, ready: said in green, no bar")
	sameRGB(F.trayText.goal, C.trayTitle.done, "green")
	local q = ns.M.byId[F.drawerChain.rows[3].id]
	q.ready, q.goals = false, { { name = "SI:7 Insignia", have = 2, need = 5 } }
	ns.RenderTray()
	T.eq(text(ns, "goal"), "SI:7 Insignia", "not yet: the goal")
	T.eq(text(ns, "goalN"), "2/5", "and its count at the right")
	local nb = box(ns, F.trayText.goalN, F.trayCard)
	T.near(nb.x + nb.w, ns.Layout.wing.w - 10, 0.01)
	F.chainRows[6]:Click()
	WOW.Advance(1)
	sameRGB(F.trayText.title, C.trayTitle.future, "later")
	T.eq(text(ns, "after"), nil, "the last step: no \"Last step of the chain\" either")
end)

T.test("a picked step's party (pick A): the rows' icon and count left of the level, names on hover", function()
	local ns = open()
	local C, F, Pa = ns.C, ns.F, ns.Layout.tray.party
	F.chainRows[4]:Click()
	WOW.Advance(1)
	T.eq(text(ns, "party"), nil, "out of a group: nothing")
	T.eq(F.trayPartyIcon:IsShown(), false)
	T.eq(F.trayPartyHit:IsShown(), false)
	ns.Party.fake = 2
	ns.RenderTray()
	T.eq(text(ns, "party"), "2", "two others on the step")
	sameRGB(F.trayText.party, C.party, "the rows' badge colour")
	local lb, pb = box(ns, F.trayText.level, F.trayCard), box(ns, F.trayText.party, F.trayCard)
	T.near(pb.x + pb.w, lb.x - Pa.before, 0.01, "left of the level")
	T.near(pb.y, lb.y, 0.01, "on the badge line")
	T.ok(F.trayPartyIcon:IsShown(), "the icon")
	T.eq(F.trayPartyIcon:GetPoint(1), "RIGHT", "just left of the count")
	T.ok(F.trayPartyHit:IsShown() and F.trayPartyHit:IsMouseEnabled(), "a hover box")
	WOW.RunScript(F.trayPartyHit, "OnEnter")
	T.ok(GameTooltip:IsOwned(F.trayPartyHit), "its tooltip")
	local lines = {}
	for _, l in ipairs(WOW.tooltip.lines) do
		lines[#lines + 1] = l.text
	end
	T.eq(lines[1], "On this step")
	T.eq(lines[2], "Party member 1")
	T.eq(lines[4], "2 of 4 in your party")
	WOW.RunScript(F.trayPartyHit, "OnLeave")
	ns.Party.fake = 4
	ns.RenderTray()
	sameRGB(F.trayText.party, C.partyFull, "the whole party: the lighter shade")
	F.chainRows[4]:Click() -- let go: the chain's rewards, no count
	WOW.Advance(1)
	T.eq(text(ns, "party"), nil)
	T.eq(F.trayPartyHit:IsShown(), false)
	ns.Party.fake = nil
end)

T.test("a picked step's objective: \"Do\" and Questie's words cut short under the columns; the rule moves down", function()
	local ns = open()
	local C, F = ns.C, ns.F
	F.chainRows[4]:Click()
	WOW.Advance(1)
	local r = F.drawerChain.rows[4]
	T.ok(r.obj and r.obj ~= "", "Questie's objectivesText[1] on the row (Logic.Chain's r.obj)")
	local lab = ("|cff%02x%02x%02xDo|r  "):format(C.trayLabel[1] * 255, C.trayLabel[2] * 255, C.trayLabel[3] * 255)
	T.eq(text(ns, "obj"), lab .. ns.Logic.ShortObjective(r.obj))
	sameRGB(F.trayText.obj, C.trayText, "its words in the card's text colour")
	T.near(top(ns, "obj"), 80 + 1, 0.01, "1 under the columns")
	T.near(box(ns, F.trayText.obj, F.trayCard).w, ns.Layout.wing.w - 10 - 10, 0.01, "wrapped across the card")
	local n = F.trayModel.objLines
	T.ok(n >= 1 and n <= 3, "one to three lines")
	T.near(box(ns, F.trayRule.m, F.trayCard).y, 81 + 13 * n + 2.5 + 3, 0.01, "the rule under it")
	F.chainRows[4]:Click() -- let go: the chain's rewards, no objective
	WOW.Advance(1)
	T.eq(text(ns, "obj"), nil)
	r.obj = nil -- a step Questie has no words for: no line
	F.chainRows[4]:Click()
	WOW.Advance(1)
	T.eq(text(ns, "obj"), nil)
	T.near(box(ns, F.trayRule.m, F.trayCard).y, 83, 0.01)
end)

T.test("Logic.Tray: the quest with no chain, and the turn-in picked (also on a chained quest)", function()
	local Logic = T.Load().Logic
	local q = { title = "Q", level = 12, xp = 1200, ready = true, zone = "Elwynn Forest" }
	local info = { turnin = { name = "Marshal Dughan", zone = "Elwynn Forest", x = 42.15, y = 65.1 },
		quest = { money = 250, choose = { { itemID = 1 }, { itemID = 2 } }, fixed = { { itemID = 3 } },
			rep = { { name = "Stormwind", amount = 75 } } } }
	local t = Logic.Tray(q, nil, nil, info)
	T.eq(t.state, "quest")
	T.eq(t.badge, "This quest")
	T.eq(t.title[1], "[12] Q")
	T.eq(t.title[2], "diff", "its difficulty colour")
	T.eq(t.sub[1], "Marshal Dughan" .. DOT .. "Elwynn Forest")
	T.eq(t.status[1], "Ready")
	T.eq(t.label, "Turning it in gives one of 2, plus 1")
	T.eq(t.xp, 1200)
	T.eq(t.money, 250)
	T.eq(t.rep, "+75 Stormwind")
	T.eq(#t.choose, 2)
	T.eq(#t.fixed, 1)
	T.eq(t.leads, nil, "no Leads to")
	T.eq(t.after, nil)
	t = Logic.Tray(q, nil, nil, info, "end")
	T.eq(t.state, "turnin")
	T.eq(t.badge, "Turn in")
	T.eq(t.title[1], "Marshal Dughan")
	T.eq(t.sub[1], "Elwynn Forest" .. DOT .. "42.1, 65.1")
	T.eq(t.status[2], "trayTitle.done")
	local chain = { total = 3, current = 2, rows = { { state = "done" }, { state = "current" },
		{ state = "next", title = "After", level = 13 } } }
	t = Logic.Tray(q, chain, nil, info, "end")
	T.eq(t.state, "turnin", "the turn-in picked on a chained quest")
	T.eq(t.leads, nil, "no Leads to on a chained quest either")
	T.eq(t.after, nil)
	T.eq(Logic.Tray(q, chain, nil, info).state, "chain", "nothing picked: the chain's rewards")
	q.ready, q.xp = false, 0
	t = Logic.Tray(q, nil, nil, {}, "end")
	T.eq(t.title[1], "?")
	T.eq(t.sub[1], "Elwynn Forest")
	T.eq(t.status[1], "Not done yet")
	T.eq(t.xp, nil, "no XP: none shown")
	T.eq(t.money, nil)
	T.eq(t.rep, nil)
	T.eq(Logic.Tray(q, nil, nil, {}).status, nil, "not ready: no status")
end)

T.test("Logic.Tray: an objective picked on the map: its name, n/m and bar, verb and zone; then turn in", function()
	local Logic = T.Load().Logic
	local q = { title = "Q", xp = 1200, zone = "Westfall" }
	local o = { name = "Defias Trapper", kind = "slay", pts = { { 40, 50 } }, goal = { have = 3, need = 8,
		text = "Defias Trapper slain: 3/8" } }
	local info = { turnin = { name = "Gryan Stoutmantle" } }
	local t = Logic.Tray(q, nil, nil, info, Logic.ObjTray(o, "Westfall"))
	T.eq(t.state, "objective")
	T.eq(t.badge, "Objective")
	T.eq(t.title[1], "Defias Trapper")
	T.eq(t.count, "3/8")
	T.eq(t.sub[1], "Kill" .. DOT .. "Westfall")
	T.eq(t.sub[2], "traySub")
	T.eq(t.label, "Turning it in gives")
	T.eq(t.after.text, "Then turn in to Gryan Stoutmantle", "the turn-in after an objective stays")
	T.eq(t.after.colour, "traySub")
	-- a step picked wins over the objective
	local chain = { total = 1, rows = { { title = "Step", state = "current" } } }
	T.eq(Logic.Tray(q, chain, 1, {}, Logic.ObjTray(o, "Westfall")).state, "step")
	-- no places, inside a dungeon, the verbs
	local none = Logic.ObjTray({ name = "Gem", kind = "loot" }, "Westfall")
	T.eq(none.line, "Collect" .. DOT .. "Questie knows no places")
	T.eq(Logic.Tray(q, nil, nil, {}, none).sub[2], "trayLabel", "dim when Questie knows no places")
	T.eq(Logic.ObjTray({ name = "Gem", kind = "loot", why = "inside" }, "The Deadmines").line,
		"Collect" .. DOT .. "Inside The Deadmines")
	T.eq(Logic.ObjTray({ name = "Box", kind = "object", pts = {} }, "Elwynn Forest").line, "Use" .. DOT .. "Elwynn Forest")
	T.eq(Logic.ObjTray({ name = "Box", kind = "object", pts = {}, goal = { have = 0, need = 1,
		text = "Box destroyed" } }, "X").line, "Destroy" .. DOT .. "X")
	T.eq(Logic.ObjTray({ name = "Gem", kind = "loot" }).count, nil, "no goal: no count")
end)

T.test("Logic.TrayLayout: each line's place; 133 unless the lines need more (a dungeon chain with items)", function()
	local ns = T.Load()
	local Logic, T0 = ns.Logic, ns.Layout.tray
	local t = { sub = {}, chips = {}, choose = {}, fixed = {} }
	local p = Logic.TrayLayout(t, T0)
	T.eq(p.badge, 8)
	T.eq(p.title, 21)
	T.eq(p.sub, 39.5)
	T.eq(p.rule, 56)
	T.eq(p.gives, 63)
	T.eq(p.h, 120, "at least 120")
	t = { sub = {}, chips = { {} }, choose = { {}, {} }, fixed = {} }
	p = Logic.TrayLayout(t, T0)
	T.eq(p.chips, 54)
	T.eq(p.rule, 74)
	T.eq(p.items, 95)
	T.eq(p.h, 135, "a dungeon chain with items: 2 more than 133 (the mock grows too)")
	t.after = {}
	p = Logic.TrayLayout(t, T0)
	T.eq(p.chips, 54)
	T.eq(p.after, 132)
	T.eq(p.h, 148.5, "its turn-in line: 148.5 (no bar under an objective's count since 13 Dec 2026)")
	t = { sub = {}, chips = {}, choose = {}, fixed = {}, money = 25 }
	T.eq(Logic.TrayLayout(t, T0).plain, 63 + 14, "money on one line")
	t = { sub = {}, chips = {}, choose = {}, fixed = {}, money = 25, reps = { "a", "b" }, after = {} }
	T.eq(Logic.TrayLayout(t, T0).after, 77 + 27 + 3, "money and the first reputation, then a line for the second")
	t = { sub = {}, chips = {}, choose = { {} }, fixed = {}, money = 25, reps = { "a" }, after = {} }
	T.eq(Logic.TrayLayout(t, T0).after, 77 + 34 + 3, "two lines right of the items: no more room")
	t.reps = { "a", "b" }
	T.eq(Logic.TrayLayout(t, T0).after, 77 + 34 + 14.5 + 3, "a third line: 14.5 more")
	-- a picked step's objective: 1 under "who · where", 13 a line (at most 3), 2.5 before the rule
	t = { sub = {}, chips = {}, choose = {}, fixed = {}, objText = "Kill 10" }
	p = Logic.TrayLayout(t, T0)
	T.eq(p.obj, 54)
	T.eq(p.rule, 54 + 13 + 2.5 + 3)
	t.objLines = 2
	T.eq(Logic.TrayLayout(t, T0).rule, 54 + 26 + 2.5 + 3)
	t.objLines = 9
	T.eq(Logic.TrayLayout(t, T0).rule, 54 + 39 + 2.5 + 3, "never more than three lines")
	-- a picked step (From | To): no "who · where", Level on the badge line; the columns 1 + 39.5, the short objective,
	-- your goal 1 + 13 (no bar: the user, 13 Dec 2026)
	t = { chips = {}, choose = {}, fixed = {}, level = {}, cols = {}, objText = "Kill 10", goal = { have = 0, need = 1 } }
	p = Logic.TrayLayout(t, T0)
	T.eq(p.sub, nil)
	T.eq(p.level, nil, "no line of its own")
	T.eq(p.cols, 40.5)
	T.eq(p.obj, 81)
	T.eq(p.goal, 97.5)
	T.eq(p.rule, 113.5)
	T.eq(p.h, 140.5)
	t.goal = { ready = true }
	p = Logic.TrayLayout(t, T0)
	T.eq(p.rule, 113.5, "ready: the same")
end)

T.test("the card grows when its lines need more: the chain's scroll area moves up with it", function()
	local ns = open()
	local F = ns.F
	ns.M.byId[6184].tag = "Dungeon"
	ns.Snapshot.Details.cache[6187] = { id = 6187, final = true, rewards = {}, choices = {
		{ itemID = 9001, name = "A", texture = 1, quality = 2 }, { itemID = 9002, name = "B", texture = 2, quality = 3 } } }
	ns.RenderDrawer()
	pickEnd(ns)
	local t = F.trayModel
	T.eq(t.state, "turnin")
	ns.Snapshot.Details.cache[6184] = { id = 6184, final = true, money = 0, rewards = {}, choices = {
		{ itemID = 9001, name = "A", texture = 1, quality = 2 }, { itemID = 9002, name = "B", texture = 2, quality = 3 } } }
	ns.RenderTray()
	WOW.Advance(1)
	local chips = shown(F.trayChips)
	T.eq(chips[1].text:GetText(), "Dungeon" .. DOT .. "Western Plaguelands", "the dungeon chip with its instance")
	T.eq(chips[1].icon:GetAtlas(), "Dungeon", "the game's swirl (13 Dec 2026)")
	T.near(chips[1].icon:GetWidth() / ns.Layout.k, 10.5 * 1.4, 0.01, "1.4 x the chip's icon box")
	T.eq(#icons(ns), 2, "the quest's own choices")
	T.eq(F.trayModel.label, "Turning it in gives one of")
	local b = box(ns, F.tray)
	T.near(b.h, 135, 0.01, "chips and items: 135")
	T.near(b.y + b.h, foot(ns), 0.01, "still on the drawer's foot")
	T.near(F.trayLift, 135 + SEAM, 0.01)
	local a = box(ns, F.drawerArea)
	T.near(a.y + a.h, foot(ns) - 135 - SEAM, 0.01, "and the chain's scroll area")
	ns.Snapshot.Details.cache[6187] = nil
	F.trayClose:Click() -- let go: the chain's tabs, fitted to the Overview again
	WOW.Advance(1)
	T.near(box(ns, F.tray).h, F.tabsH, 0.01)
	T.near(F.trayLift, F.tabsH + SEAM, 0.01)
end)

T.test("the left part gives way: cut to the room the right part leaves; the right part is never cut", function()
	local long = { reputationReward = { { 72, 50 }, { 47, 40 }, { 54, 30 }, { 69, 20 }, { 930, 10 } } }
	local ns = open(6184, { extra = { [6182] = long } })
	FACTIONS[54], FACTIONS[69], FACTIONS[930] = "Gnomeregan Exiles", "Darnassus", "Exodar"
	ns.RenderTray()
	local pl = ns.F.trayText.plain
	T.ok(pl:GetWidth() <= ns.Layout.wing.w - 21 + 1e-6, "cut to the row")
	ns.F.chainRows[5]:Click()
	WOW.Advance(1)
	local xp = box(ns, ns.F.trayText.xp, ns.F.trayCard)
	local ic = box(ns, ns.F.trayXPIcon, ns.F.trayCard)
	local lb = box(ns, ns.F.trayText.label, ns.F.trayCard)
	T.ok(lb.x + lb.w <= ic.x - 6 + 1e-6, "the label stops 6 before the XP icon")
	T.near(xp.w, ns.F.trayText.xp:GetStringWidth(), 0.01, "the XP whole")
end)

T.test("the motion (the user's pick, 13 Dec 2026): a pick glides the panel's top and fades its words out, then in", function()
	local ns = open()
	local F, M = ns.F, ns.Layout.tray.motion
	local before = text(ns, "badge")
	local H = F.tabsH -- the tabs, fitted to the Overview
	T.near(box(ns, F.tray).h, H, 0.01)
	F.chainRows[4]:Click()
	T.near(box(ns, F.tray).h, H, 0.01, "at first where it was")
	T.eq(text(ns, "badge"), before, "the old words, still on")
	T.near(F.trayLift, 152.5 + SEAM, 0.01, "the scroll range takes the new height at once")
	WOW.Advance(0.05) -- a quarter of the way
	local e = 1 - (1 - 0.25) ^ 3
	T.near(box(ns, F.tray).h, H + (152.5 - H) * e, 0.01, "easing up")
	T.near(F.trayCard:GetAlpha(), 1 - 0.05 / M.fadeOut, 0.01, "the old words fading")
	T.eq(text(ns, "badge"), before)
	local a = box(ns, F.drawerArea)
	T.near(a.y + a.h, foot(ns) - box(ns, F.tray).h - SEAM, 0.01, "the chain's scroll area ends at the moving seam")
	WOW.Advance(0.03) -- past `fadeOut`: the new words, fading in, in place
	T.eq(text(ns, "badge"), "STEP 4 OF 6")
	local q = (0.08 - M.fadeOut) / M.fadeIn
	T.near(F.trayCard:GetAlpha(), q * q * (3 - 2 * q), 0.01)
	T.near(box(ns, F.trayCard, F.tray).y, 0, 0.01, "the words never move")
	WOW.Advance(0.15) -- the box is there; the words still fading in
	T.near(box(ns, F.tray).h, 152.5, 0.01)
	T.ok(F.trayCard:GetAlpha() < 1, "the fade in runs on past the box")
	WOW.Advance(0.2)
	T.near(F.trayCard:GetAlpha(), 1, 0.001)
	T.near(box(ns, F.trayCard, F.tray).y, 0, 0.01)
	F.chainRows[4]:Click() -- let go, and pick another mid-way: the run goes on from where the panel is
	WOW.Advance(0.05)
	local h = box(ns, F.tray).h
	T.ok(h < 152.5 and h > H, "on its way down")
	F.chainRows[1]:Click()
	T.near(box(ns, F.tray).h, h, 0.01, "no jump")
	WOW.Advance(1)
	T.eq(text(ns, "badge"), "STEP 1 OF 6")
	T.near(F.trayCard:GetAlpha(), 1, 0.001)
end)

T.test("a pick's X lets the step or the place go; none on the chain's tabs or a quest with nothing picked", function()
	local ns = open()
	local F = ns.F
	T.eq(F.trayState, "chain")
	T.eq(F.trayClose:IsShown(), false, "nothing picked: no X")
	F.chainRows[4]:Click()
	WOW.Advance(1)
	T.ok(F.trayClose:IsShown())
	F.trayClose:Click()
	WOW.Advance(1)
	T.eq(ns.S.pick, nil, "the X lets the step go")
	T.eq(F.trayState, "chain", "back to the chain's tabs")
	T.eq(F.trayClose:IsShown(), false)
	pickEnd(ns)
	WOW.Advance(1)
	T.ok(F.trayClose:IsShown(), "a picked place has one too")
	F.trayClose:Click()
	WOW.Advance(1)
	T.eq(ns.S.obj, nil, "and it lets the place go")
	T.eq(F.trayClose:IsShown(), false)
end)

T.test("the turn-in picked: every reputation the quest gives, a line each, named by the game's C_Reputation", function()
	local NAMES = { [72] = "Stormwind", [47] = "Ironforge", [54] = "Gnomeregan Exiles" }
	C_Reputation = { GetFactionDataByID = function(id) -- no GetFactionInfoByID (WoW Forever)
		return NAMES[id] and { name = NAMES[id], reaction = 5 } or nil
	end }
	local function load(items)
		WOW.Reset()
		T.MockLog()
		T.FakeQuestie({ extra = { [6184] = { reputationReward = { { 72, 50 }, { 47, 25 }, { 54, 10 } } } } })
		WOW.quests[6184].money = 1200
		if items then
			WOW.quests[6184].choices = { 3001, 3002 }
			WOW.items[3001] = { name = "Claw Gloves", cached = true, icon = 1, quality = 2 }
			WOW.items[3002] = { name = "Tusk Belt", cached = true, icon = 2, quality = 3 }
		end
		WOW.rewardData[6184] = true
		local ns = T.Load({ cdb = { selected = 6184, drawerWant = true } })
		ns.Show()
		pickEnd(ns) -- the turn-in: the quest's own rewards
		WOW.Advance(0.6) -- the panel's words fade out and in
		return ns
	end
	local ns = load()
	local F, TL = ns.F, ns.Layout.tray
	local lines = F.trayRepLines
	T.ok(F.trayText.plain:GetText():find("+50 Stormwind", 1, true), "no items: the first on the money's line")
	local plain = box(ns, F.trayText.plain, F.trayCard)
	for i, want in ipairs({ "+25 Ironforge", "+10 Gnomeregan Exiles" }) do
		local b = box(ns, lines[i], F.trayCard)
		T.eq(lines[i]:IsShown() and lines[i]:GetText(), want, "the rest a line each")
		T.near(b.x, TL.padL, 0.01, "from the left")
		T.near(b.y, plain.y + i * TL.plain.adv, 0.01, "one under another")
	end
	T.eq(lines[3] and lines[3]:IsShown() or false, false, "no more")
	ns = load(true)
	F = ns.F
	lines = F.trayRepLines
	local I = ns.Layout.tray.item
	T.eq(F.trayText.rep:GetText(), "+50 Stormwind", "with items: the first under the money, right of the buttons")
	local rep = box(ns, F.trayText.rep, F.trayCard)
	for i, want in ipairs({ "+25 Ironforge", "+10 Gnomeregan Exiles" }) do
		local b = box(ns, lines[i], F.trayCard)
		T.eq(lines[i]:IsShown() and lines[i]:GetText(), want, "with items: the rest a line each")
		T.near(b.x + b.w, rep.x + rep.w, 0.01, "flush right")
		T.near(b.y, rep.y + i * (I.font + I.lineGap), 0.01, "under the first")
	end
end)
