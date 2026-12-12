-- tray (build 2, BUILD-BRIEF section 5, the review mock's trayHTML): the rewards tray under the chain pane: its box
-- and plate, the chain's rewards (XP, reputation summed per faction, the last step's items with "Choose one" / "Item"
-- / "Items"), a picked step, the turn-in state (Logic.Tray), the right part never cut, the baselines, the item index
-- built a slice per frame and item names arriving later.
local REP = {
	[6182] = { reputationReward = { { 72, 50 } } },
	[6186] = { reputationReward = { { 72, 25 }, { 47, 10 } } },
	[6187] = { reputationReward = { { 47, 100 } } },
}
local FACTIONS = { [72] = "Stormwind", [47] = "Ironforge" }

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

local function box(ns, region, of)
	local wl, wt = WOW.AbsRect(of or ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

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

local function icons(ns)
	local out = {}
	for _, b in ipairs(ns.F.trayIcons) do
		if b:IsShown() then
			out[#out + 1] = b
		end
	end
	return out
end

T.test("the tray's box: under the pane, on the frame plate, shown only while the pane is open", function()
	local ns = open()
	local F = ns.F
	T.ok(F.tray:IsShown())
	local b = box(ns, F.tray)
	T.near(b.x, 831.6, 0.01)
	T.near(b.y, 506.2, 0.01)
	T.near(b.w, 254.6, 0.01)
	T.near(b.h, 46, 0.01)
	T.eq(F.trayPlate:GetTexture(), ns.MEDIA .. "SectionPlate")
	ns.SetDrawer(false)
	T.eq(F.tray:IsShown(), false)
end)

T.test("the chain's rewards: steps, the XP of every row, reputation summed per faction, largest first", function()
	local ns = open()
	local C = ns.C
	T.eq(ns.F.trayState, "chain")
	T.eq(text(ns, "l1a"), "Chain rewards")
	sameRGB(ns.F.trayText.l1a, C.gold, "gold")
	T.eq(text(ns, "l1b"), " \194\183 6 steps")
	sameRGB(ns.F.trayText.l1b, C.traySub, "the steps")
	T.eq(text(ns, "r1"), "+31,120 XP")
	sameRGB(ns.F.trayText.r1, C.ice, "XP ice")
	T.eq(text(ns, "l2a"), "+110 Ironforge, +75 Stormwind")
	sameRGB(ns.F.trayText.l2a, C.trayRep, "reputation")
	T.eq(text(ns, "r2"), nil, "no items: no label")
	T.eq(#icons(ns), 0)
	-- the boxes: row 1 at 4.75, row 2 at 25.25; the smaller XP shares row 1's baseline
	local b1 = box(ns, ns.F.trayText.l1a, ns.F.tray)
	T.near(b1.x, 9, 0.01)
	T.near(b1.y, 4.75, 0.01)
	local r1 = box(ns, ns.F.trayText.r1, ns.F.tray)
	T.near(r1.x + r1.w, 254.6 - 9, 0.01, "XP 9 from the right")
	T.near(r1.y, 4.75 + (12 - 11) * 0.8, 0.01, "XP on row 1's baseline")
	T.near(box(ns, ns.F.trayText.l2a, ns.F.tray).y, 25.25, 0.01)
end)

T.test("Logic.ChainRewards: a merged row's every member counts; items from the last row's last member", function()
	local ns = T.Load()
	local Logic = ns.Logic
	local chain = { total = 4, rows = {
		{ xp = 100, ids = { { id = 1 } } },
		{ xp = 200, ids = { { id = 2 }, { id = 3 } } },
		{ xp = nil, ids = { { id = 4 }, { id = 5 } } },
	} }
	local rep = { [1] = { { id = 9, amount = 10, name = "B" } }, [3] = { { id = 9, amount = 5, name = "B" },
		{ id = 8, amount = 15, name = "A" } }, [5] = { { id = 7, amount = -15, name = "C" } },
		[2] = { { id = 6, amount = 15, name = "D" }, { id = 6, amount = -15, name = "D" } } }
	local asked
	local out = Logic.ChainRewards(chain, function(id)
		return rep[id]
	end, function(id)
		asked = id
		return { items = { { itemID = 11 } }, choose = true }
	end)
	T.eq(out.xp, 300)
	T.eq(out.steps, 4)
	T.eq(asked, 5, "the last row's last member")
	T.eq(out.lastId, 5)
	T.eq(out.choose, true)
	local got = {}
	for _, e in ipairs(out.rep) do
		got[#got + 1] = e.name .. ":" .. e.amount
	end
	T.eq(table.concat(got, " "), "A:15 B:15 C:-15", "summed, zero sums left out, ties by faction ID")
	T.eq(Logic.RepText(out.rep), "+15 A, +15 B, -15 C")
	out = Logic.ChainRewards(chain, function()
		return nil
	end, function()
		return nil
	end)
	T.eq(#out.items, 0, "items unknown: none")
end)

T.test("items from the database's index: built a slice per frame, then drawn; names arrive later", function()
	local ns = open(6184, { items = { [5001] = { questRewards = { 6187 } }, [5002] = { questRewards = { 6187, 6186 } },
		[5003] = { questRewards = { 6186 } } } })
	T.eq(#icons(ns), 0, "the index is building: no icons yet")
	T.eq(ns.Questie.ItemsState(), "building")
	WOW.NextFrame()
	T.eq(ns.Questie.ItemsState(), "ready")
	local list = icons(ns)
	T.eq(#list, 2, "the last step's two items")
	T.eq(text(ns, "r2"), "Items", "the index can't tell a choice: Items")
	local I = ns.Layout.tray.icon
	local iw = 2 * I.size + I.gap
	for i, b in ipairs(list) do
		local bb = box(ns, b, ns.F.tray)
		T.near(bb.x, 254.6 - 9 - iw + (i - 1) * (I.size + I.gap), 0.01, "icon " .. i .. " x")
		T.near(bb.y, 23.25, 0.01)
		T.near(bb.w, 18, 0.01)
	end
	local lb = box(ns, ns.F.trayText.r2, ns.F.tray)
	T.near(lb.x + lb.w, 254.6 - 9 - iw - 5, 0.01, "the label 5 before the icons")
	T.eq(list[1].item.itemID, 5001)
	T.eq(list[1].item.name, nil, "not loaded yet")
	WOW.items[5001] = { name = "Shadowmore's Ring", quality = 3, icon = 133345 }
	WOW.LoadItem(5001)
	list = icons(ns)
	T.eq(list[1].item.name, "Shadowmore's Ring", "drawn again when the item arrives")
	T.eq(list[1].icon:GetTexture(), 133345)
	local q, rim = ITEM_QUALITY_COLORS[3], list[1].rim._colorTex
	T.near(rim[1], q.r, 1e-6, "the quality rim")
	T.near(rim[2], q.g, 1e-6)
	T.near(rim[3], q.b, 1e-6)
	WOW.RunScript(list[1], "OnEnter")
	T.ok(GameTooltip:IsOwned(list[1]), "a tooltip on hover")
	WOW.RunScript(list[1], "OnLeave")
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
	T.eq(#icons(ns), 3000 > 0 and #ns.Questie.ItemsFor(6187), "every item of the last step")
end)

T.test("a final details read of the last step: its choices (Choose one), else its rewards (Item)", function()
	local ns = open()
	local D = ns.Snapshot.Details
	D.cache[6187] = { id = 6187, final = true, rewards = {}, choices = {
		{ itemID = 9001, name = "A", texture = 1, quality = 2 }, { itemID = 9002, name = "B", texture = 2, quality = 3 } } }
	ns.RenderTray()
	T.eq(text(ns, "r2"), "Choose one")
	T.eq(#icons(ns), 2)
	D.cache[6187] = { id = 6187, final = true, choices = {}, rewards = { { name = "Cloak", texture = 3, quality = 2 } } }
	ns.RenderTray()
	T.eq(text(ns, "r2"), "Item")
	local b = icons(ns)[1]
	T.eq(b.item.itemID, nil, "a reward with no item ID keeps its name and icon")
	WOW.RunScript(b, "OnEnter")
	T.ok(GameTooltip:IsOwned(b), "a name tooltip")
end)

T.test("a picked step: its title, XP, giver and where it stands", function()
	local ns = open()
	local C = ns.C
	local row = ns.F.chainRows[4]
	row:Click()
	T.eq(ns.F.trayState, "step")
	T.eq(text(ns, "l1a"), "[60] The Eastern Plagues")
	sameRGB(ns.F.trayText.l1a, C.trayTitle.next, "next")
	T.eq(text(ns, "l1b"), nil)
	T.eq(text(ns, "r1"), "+8,300 XP")
	T.eq(text(ns, "l2a"), "Flint Shadowmore \194\183 Western Plaguelands")
	T.eq(text(ns, "r2"), "Next")
	sameRGB(ns.F.trayText.r2, C.trayLabel, "the word")
	T.eq(#icons(ns), 0, "no items for a step")
	ns.F.chainRows[1]:Click()
	T.eq(text(ns, "r2"), "Done")
	sameRGB(ns.F.trayText.r2, C.trayTitle.done, "Done in green")
	ns.F.chainRows[3]:Click()
	T.eq(text(ns, "r2"), "In your log")
	ns.F.chainRows[6]:Click()
	T.eq(text(ns, "r2"), "Later")
	sameRGB(ns.F.trayText.l1a, C.trayTitle.future, "later")
end)

T.test("Logic.Tray: a quest without a chain shows its turn-in; with \"end\" picked a chained quest does too", function()
	local Logic = T.Load().Logic
	local q = { title = "Q", xp = 1200, ready = true, zone = "Elwynn Forest" }
	local turnin = { turnin = { name = "Marshal Dughan", zone = "Elwynn Forest", x = 42.15, y = 65.1 } }
	local t = Logic.Tray(q, nil, nil, turnin)
	T.eq(t.state, "turnin")
	T.eq(t.l1[1][1], "Marshal Dughan")
	T.eq(t.r1[1], "+1,200 XP")
	T.eq(t.l2[1][1], "Turn in \194\183 Elwynn Forest \194\183 42.1, 65.1")
	T.eq(t.r2[1], "Ready")
	T.eq(t.r2[2], "trayTitle.done")
	local chain = { total = 3, rows = { {}, {}, {} } }
	T.eq(Logic.Tray(q, chain, nil, turnin, "end").state, "turnin", "the turn-in picked on a chained quest")
	T.eq(Logic.Tray(q, chain, nil, turnin).state, "chain", "nothing picked: the chain's rewards")
	q.ready, q.xp = false, 0
	t = Logic.Tray(q, nil, nil, {})
	T.eq(t.l1[1][1], "?")
	T.eq(t.l2[1][1], "Turn in \194\183 Elwynn Forest")
	T.eq(t.r1, nil)
	T.eq(t.r2, nil)
end)

T.test("Logic.Tray: an objective picked on the map: its name, n/m, and verb and zone", function()
	local Logic = T.Load().Logic
	local q = { title = "Q", xp = 1200, zone = "Westfall" }
	local o = { name = "Defias Trapper", kind = "slay", pts = { { 40, 50 } }, goal = { have = 3, need = 8,
		text = "Defias Trapper slain: 3/8" } }
	local t = Logic.Tray(q, nil, nil, {}, Logic.ObjTray(o, "Westfall"))
	T.eq(t.state, "objective")
	T.eq(t.l1[1][1], "Defias Trapper")
	T.eq(t.r1[1], "3/8")
	T.eq(t.l2[1][1], "Kill \194\183 Westfall")
	T.eq(t.r2, nil)
	-- a step picked wins over the objective
	local chain = { total = 1, rows = { { title = "Step", state = "current" } } }
	T.eq(Logic.Tray(q, chain, 1, {}, Logic.ObjTray(o, "Westfall")).state, "step")
	-- no places, inside a dungeon, the verbs
	T.eq(Logic.ObjTray({ name = "Gem", kind = "loot" }, "Westfall").line, "Collect \194\183 Questie knows no places")
	T.eq(Logic.ObjTray({ name = "Gem", kind = "loot", why = "inside" }, "The Deadmines").line,
		"Collect \194\183 inside The Deadmines")
	T.eq(Logic.ObjTray({ name = "Box", kind = "object", pts = {} }, "Elwynn Forest").line, "Use \194\183 Elwynn Forest")
	T.eq(Logic.ObjTray({ name = "Box", kind = "object", pts = {}, goal = { have = 0, need = 1,
		text = "Box destroyed" } }, "X").line, "Destroy \194\183 X")
	T.eq(Logic.ObjTray({ name = "Gem", kind = "loot" }).count, nil, "no goal: no count")
end)

T.test("the left part gives way: cut to the room the right part leaves; the right part is never cut", function()
	local long = { reputationReward = { { 72, 50 }, { 47, 40 }, { 54, 30 }, { 69, 20 }, { 930, 10 } } }
	local ns = open(6184, { extra = { [6182] = long } })
	FACTIONS[54], FACTIONS[69], FACTIONS[930] = "Gnomeregan Exiles", "Darnassus", "Exodar"
	ns.RenderTray()
	local l2 = ns.F.trayText.l2a
	T.ok(l2:GetWidth() <= 254.6 - 18 + 1e-6, "cut to the row")
	ns.F.chainRows[5]:Click()
	local r1 = box(ns, ns.F.trayText.r1, ns.F.tray)
	local l1 = box(ns, ns.F.trayText.l1a, ns.F.tray)
	T.ok(l1.x + l1.w <= r1.x - 8 + 1e-6, "the title stops 8 before the XP")
	T.near(r1.w, ns.F.trayText.r1:GetStringWidth(), 0.01, "the XP whole")
end)
