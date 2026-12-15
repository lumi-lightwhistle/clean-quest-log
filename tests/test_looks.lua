-- looks (MM3, CQL-session-prompts/29-map-mode/site/mm.js listHTML, pageInner, rewardsBlock, pageBlock): Map mode's
-- four looks in the cog's "Look" group: the list as Blizzard's bars (zone bars, POI buttons, the tick, goal rows
-- under each quest that Up / Down skip and a click selects through), the page as Blizzard's details (no drop cap, no
-- ink rules), the rewards as Blizzard's block (and with the chain's end), and the block pinned at the page's foot or
-- in its flow (the fallback when the page would be too short). Each saved, validated and switched live.
local TOL = 0.01

local function open(db, sel, prep)
	T.MockLog()
	if prep then
		prep()
	end
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184 } })
	ns.Show()
	return ns
end

local function rel(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

-- The pooled row frame drawing list row n (nil while it is scrolled out).
local function rowFrame(ns, n)
	for _, row in ipairs(ns.F.rows) do
		if row.data == ns.rows[n] and row:IsShown() then
			return row
		end
	end
end

-- The list rows' index of quest id (its quest row).
local function questRow(ns, id)
	for n, r in ipairs(ns.rows) do
		if r.kind == "quest" and r.q.id == id then
			return n
		end
	end
end

-- 92069's rewards: two choices, an item, money (as test_details).
local function rewards()
	local Q = WOW.quests[92069]
	Q.obj = "Gather claws and tusks."
	Q.choices, Q.rewards, Q.money = { 3001, 3002 }, { 3003 }, 12345
	WOW.items[3001] = { name = "Claw Gloves", cached = true, icon = 134400, quality = 3 }
	WOW.items[3002] = { name = "Tusk Belt", cached = true, icon = 134400, quality = 2 }
	WOW.items[3003] = { name = "Hide Scrap", cached = true, icon = 134400, quality = 1 }
	WOW.rewardData[92069] = true
end

local function shown(list, read)
	local out = {}
	for _, x in ipairs(list) do
		if x:IsShown() then
			out[#out + 1] = read(x)
		end
	end
	return table.concat(out, " | ")
end

local function labels(ns)
	return shown(ns.F.rwBz.labs, function(fs)
		return fs:GetText()
	end)
end

local function slots(ns)
	return shown(ns.F.rwBz.slots, function(b)
		return b.text:GetText()
	end)
end

----------------------------------------
-- The settings
----------------------------------------
T.test("the four looks: saved, validated at load, unknown values dropped to the default", function()
	local ns = open({ mapList = "bz", mapPage = "fancy", mapRewards = "bzc", mapRwPin = "pin" })
	local db = CleanQuestLogDB
	T.eq(db.mapList, "bz")
	T.eq(db.mapPage, nil, "an unknown value dropped")
	T.eq(db.mapRewards, "bzc")
	T.eq(db.mapRwPin, "pin")
	T.eq(ns.MapList(), "bz")
	T.eq(ns.MapPage(), "cql", "the default")
	T.eq(ns.MapRewards(), "bzc")
	T.eq(ns.MapRwPin(), "pin")
	ns.SetMapList("nonsense")
	T.eq(db.mapList, "cql", "a setter saves the default for an unknown value")
	ns.SetMapRewards("bz")
	T.eq(db.mapRewards, "bz")
	local ns2 = open({ mapList = 3, mapRewards = "chain", mapRwPin = "top" })
	T.eq(CleanQuestLogDB.mapList, nil)
	T.eq(CleanQuestLogDB.mapRewards, nil)
	T.eq(CleanQuestLogDB.mapRwPin, nil)
	T.eq(ns2.MapRwPin(), "pin", "pinned by default (the pinned-rewards round, 14 Dec 2026)")
	open({ mapRwPin = "flow" })
	T.eq(CleanQuestLogDB.mapRwPin, "flow", "a chosen flow kept")
end)

T.test("the cog: Look > Quest list, Quest page, Rewards, Pin rewards to the bottom; they keep the menu open", function()
	local m = T.FakeMenu()
	local ns = open()
	ns.OpenIdeaMenu(ns.F.cog) -- the old menu, kept (the cog opens the settings window)
	local look = m.Find(m.items, "Look").items
	local function texts(title)
		local out = {}
		for _, it in ipairs(m.Block(look, title)) do
			out[#out + 1] = it.text
		end
		return table.concat(out, " | ")
	end
	T.eq(texts("Quest list"), "Clean | Blizzard")
	T.eq(texts("Quest page"), "Clean | Blizzard")
	T.eq(texts("Rewards"), "Clean | Blizzard | Blizzard + chain's end | Pin rewards to the bottom",
		"the pin for ours and Blizzard's block alike")
	local list = m.Block(look, "Quest list")
	T.ok(list[1].isSel(), "ours by default")
	T.eq(list[2].setSel(), MenuResponse.Refresh, "the menu stays open")
	T.eq(CleanQuestLogDB.mapList, "bz")
	T.eq(ns.rows[3].kind, "goal", "the list redrawn at once")
	local pin = m.Find(look, "Pin rewards to the bottom")
	T.eq(pin.kind, "checkbox")
	T.eq(pin.enabled, nil, "live with our rewards too")
	T.ok(pin.isSel(), "pinned by default")
	T.eq(pin.setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapRwPin, "flow")
	MenuUtil, MenuResponse = nil, nil
end)

----------------------------------------
-- Blizzard's bars
----------------------------------------
T.test("Blizzard's bars: zone bars, POI buttons, the ready bang, the tick, goal rows under each quest", function()
	local ns = open({ mapList = "bz" }, 6805)
	ns.ToggleTrack(6805)
	WOW.RunTimers()
	ns.RenderList(true)
	local rows = ns.rows
	-- the rows: zone, quest, its goal rows; ours has none
	T.eq(rows[1].kind, "zone")
	T.eq(rows[2].kind .. ":" .. rows[2].q.id, "quest:7261")
	T.eq(rows[3].kind, "goal", "goal rows under each quest")
	T.eq(rows[3].text, "Ready for turn-in")
	local n = questRow(ns, 6805)
	T.eq(rows[n + 1].kind, "goal")
	T.eq(rows[n + 1].text, "- 3/8 Thundering Charge")
	T.eq(rows[n + 1].last, true)
	T.eq(rows[n].goals, 1)
	-- the zone bar: Options_ListExpand's three pieces, the open cap, the name
	local z = rowFrame(ns, 4) -- Azshara
	T.ok(z and z.bz and z.bz:IsShown(), "a bz row")
	T.eq(z.bz.barL:GetAtlas(), "Options_ListExpand_Left")
	T.eq(z.bz.barM:GetAtlas(), "_Options_ListExpand_Middle")
	T.eq(z.bz.barR:GetAtlas(), "Options_ListExpand_Right_Expanded", "open")
	T.eq(z.bz.name:GetText(), "Azshara")
	T.eq(z.name:IsShown(), false, "our zone row's parts hidden")
	T.near(rel(ns, z.bz.barL).h, ns.Layout.bz.list.bar.h, TOL)
	-- quests: the POI button, the bang when ready, gold title (white when selected), the chain link, the tick
	local ready = rowFrame(ns, questRow(ns, 6804))
	T.eq(ready.bz.poi:GetAtlas(), "UI-QuestPoi-QuestBangTurnIn", "ready: the bang")
	T.eq(ready.bz.title:GetText(), "[" .. ns.M.byId[6804].level .. "] Poisoned Water")
	T.eq(ready.bz.check:IsShown(), false, "not tracked")
	local q = rowFrame(ns, n)
	T.eq(q.bz.poi:GetAtlas(), "UI-QuestPoi-QuestNumber")
	T.eq(q.bz.check:GetAtlas(), "questlog-icon-checkmark-yellow")
	T.ok(q.bz.check:IsShown(), "tracked: the tick")
	T.same({ q.bz.title:GetTextColor() }, { 1, 1, 1 }, "selected: white")
	T.same({ ready.bz.title:GetTextColor() }, { ns.C.gold[1], ns.C.gold[2], ns.C.gold[3] }, "gold")
	T.ok(rowFrame(ns, 2).bz.chain:IsShown(), "a chained quest's link")
	T.eq(rowFrame(ns, 2).bz.tag:GetText(), "(PvP)")
	-- the selected quest's band: the top edge on its row, the bottom on its last goal row
	T.ok(q.bz.band.fill:IsShown() and q.bz.band.top:IsShown())
	T.eq(q.bz.band.bottom:IsShown(), false)
	local g = rowFrame(ns, n + 1)
	T.ok(g.bz.band.fill:IsShown() and g.bz.band.bottom:IsShown(), "the band closes under the last goal")
	T.eq(g.bz.goal:GetText(), "- 3/8 Thundering Charge")
	T.eq(ready.bz.band.fill:IsShown(), false)
	-- the uniform pitch
	T.near(rel(ns, g).y - rel(ns, q).y, ns.Layout.row.h, TOL)
	-- a zone folds as ours does: the cap shows +
	z:GetScript("OnClick")(z, "LeftButton")
	T.eq(ns.cdb.closed.Azshara, true)
	T.eq(rowFrame(ns, 4).bz.barR:GetAtlas(), "Options_ListExpand_Right", "shut")
	-- back to ours: no goal rows, our parts
	ns.SetMapList("cql")
	for _, r in ipairs(ns.rows) do
		T.ok(r.kind ~= "goal", "ours has no goal rows")
	end
	T.eq(rowFrame(ns, 4).bz:IsShown(), false, "the bz parts hidden")
	T.ok(rowFrame(ns, 4).name:IsShown())
end)

T.test("Blizzard's bars: Up / Down skip the goal rows; a click on a goal row selects its quest", function()
	local ns = open({ mapList = "bz" }, 6804)
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 6805, "past 6804's goal row")
	ns.MoveSelection(1)
	T.eq(ns.S.sel, 3509, "past 6805's")
	ns.MoveSelection(-1)
	T.eq(ns.S.sel, 6805)
	local n = questRow(ns, 6804)
	local g = rowFrame(ns, n + 1)
	T.eq(g.data.kind, "goal")
	g:GetScript("OnClick")(g, "LeftButton")
	T.eq(ns.S.sel, 6804, "the goal row's quest")
	-- reveal keeps the goal rows in view with their quest
	local last = questRow(ns, 4842)
	ns.SelectQuest(4842)
	T.ok(rowFrame(ns, last) and rowFrame(ns, last + 1), "the quest and its goal row both shown")
end)

----------------------------------------
-- Blizzard's details
----------------------------------------
T.test("Blizzard's details: no drop cap, no ink rules; the rest as ours", function()
	local ns = open({ mapPage = "bz" }, 92069, rewards)
	local B = ns.F.pageBlocks
	T.eq(B.cap:IsShown(), false, "no drop cap")
	T.ok(B.objective:IsShown(), "the objective a plain paragraph")
	T.eq(B.objective:GetText(), "Gather claws and tusks.")
	for k, t in pairs(B.rule) do
		T.eq(t:IsShown(), false, "no title rule: " .. k)
	end
	T.eq(shown(B.headRules, function()
		return "rule"
	end), "", "no heading rules")
	ns.SetMapPage("cql")
	T.ok(B.cap:IsShown(), "ours: the drop cap back")
	T.ok(B.rule.line:IsShown(), "and the rule")
end)

----------------------------------------
-- Blizzard's block
----------------------------------------
T.test("Blizzard's block: the band, You will receive (XP, money, items), Choose one of these", function()
	local ns = open({ mapRewards = "bz", mapRwPin = "flow" }, 92069, rewards)
	local f = ns.F.rwBz
	T.ok(f and f:IsShown(), "the block")
	T.eq(f:GetParent(), ns.F.pageContent, "in the page's flow")
	T.eq(f.title:GetText(), "Rewards")
	T.eq(f.band:GetAtlas(), "questlog-reward-header-top")
	T.eq(f.ground:GetAtlas(), "questlog-reward-tile-vertical")
	T.eq(labels(ns), "You will receive: | Choose one of these:")
	T.eq(slots(ns), ns.Logic.Fmt(12400) .. " | 1g 23s 45c | Hide Scrap | Claw Gloves | Tusk Belt")
	T.eq(f.slots[1].icon:GetTexture(), "Interface\\Icons\\XP_Icon")
	T.eq(f.slots[2].icon:GetTexture(), "Interface\\Icons\\INV_Misc_Coin_01")
	T.same({ f.slots[4].text:GetTextColor() }, { ns.C.itemName[3][1], ns.C.itemName[3][2], ns.C.itemName[3][3] },
		"a choice's name in its quality")
	-- two columns
	local a, b = rel(ns, f.slots[1]), rel(ns, f.slots[2])
	T.near(a.y, b.y, TOL, "XP and money side by side")
	T.ok(b.x > a.x)
	T.near(rel(ns, f.slots[3]).y, a.y + 19 + 3, TOL, "the next row")
	-- ours left the page
	T.eq(shown(ns.F.pageBlocks.medals, function()
		return "m"
	end), "", "no medallions of ours")
	T.eq(shown(ns.F.pageBlocks.inks, function()
		return "i"
	end), "", "no ink rows of ours")
	-- the page's foot: the block ends the page
	local last = ns.F.pageStack[#ns.F.pageStack]
	T.eq(last.kind, "bzRewards")
	T.near(ns.F.pageHeight, last.top + last.h, TOL, "the page ends with the block")
	ns.SetMapRewards("cql")
	T.eq(f:IsShown(), false, "ours again")
	T.ok(ns.F.pageBlocks.medals[1]:IsShown(), "our medallions (in the flow)")
end)

T.test("Blizzard's, with the chain's end: the last step's items, else its XP; on the last step, the whole chain", function()
	local ns = open({ mapRewards = "bzc" }, 6184)
	local xp = ns.Logic.Fmt(ns.Logic.ChainXP(ns.Questie.Chain(6184)))
	T.ok(labels(ns):find("At the chain's end |cffffd100\194\183 " .. xp .. " XP|r", 1, true), "step 3 of 6: XP")
	T.ok(ns.F.rwBz.line:IsShown(), "under its rule")
	-- the last step's items when known
	local real = ns.Questie.PanelItems
	ns.Questie.PanelItems = function(id)
		if id == 6187 then
			return { items = { { itemID = 3004, name = "Shadowforge Ring", quality = 3, texture = 1 } } }
		end
		return real(id)
	end
	ns.RenderPage()
	T.ok(labels(ns):find("At the chain's end |cffffd100\194\183 step 6|r \194\183 you're on 3", 1, true), "the end's step")
	T.ok(slots(ns):find("Shadowforge Ring", 1, true), "its item")
	ns.Questie.PanelItems = real
	-- on the chain's last step
	ns.SelectQuest(4263)
	local all = ns.Logic.Fmt(ns.Logic.ChainXP(ns.Questie.Chain(4263)))
	T.ok(labels(ns):find("Last step of the chain |cffffd100\194\183 " .. all .. " XP|r in all", 1, true), "the last step")
	-- the pure rule: nothing without a chain
	T.eq(ns.Logic.BzChainEnd(nil), nil)
	T.eq(ns.Logic.BzChainEnd({ rows = {}, total = 0 }), nil)
	ns.SetMapRewards("bz")
	T.eq(ns.F.rwBz.line:IsShown(), false, "plain Blizzard's block: no chain's end")
end)

----------------------------------------
-- Pinned or in the flow
----------------------------------------
T.test("pinned: the block at the page's foot, the scroll area shorter by it; too short a page falls back to the flow", function()
	local ns = open({ mapRewards = "bz", mapRwPin = "pin" }, 92069, rewards)
	local F, L = ns.F, ns.Layout
	local f = F.rwBz
	local h = f:GetHeight() / L.k
	T.eq(f:GetParent(), F.page, "pinned under the scroll area")
	local foot = L.page.y + L.page.h
	local area, b = rel(ns, F.pageArea), rel(ns, f)
	T.near(b.y + b.h, foot, TOL, "on the strip's seam")
	T.near(area.y + area.h, b.y, TOL, "the scroll area ends at its top")
	T.near(area.h, L.ps.h - (h - (foot - L.ps.y - L.ps.h)), TOL, "shorter by the block")
	T.ok(f.fade:IsShown(), "the seam's fade")
	T.eq(shown(F.pageBlocks.heads, function(fs)
		return fs:GetText()
	end):find("Rewards", 1, true), nil, "no Rewards heading in the flow")
	-- flow: the whole scroll area again
	ns.SetMapRwPin("flow")
	T.eq(f:GetParent(), F.pageContent)
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL, "the whole scroll area")
	T.eq(f.fade:IsShown(), false)
	-- pinned again, then the grip leaves the page too short: the flow
	ns.SetMapRwPin("pin")
	T.eq(f:GetParent(), F.page)
	L.SetSplit(0.9)
	ns.Relayout()
	T.ok(L.page.h - h < L.bz.rw.minPage, "a short page")
	T.eq(f:GetParent(), F.pageContent, "the fallback: in the flow")
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL)
	-- ours pins its own block instead
	L.SetSplit(0.4)
	ns.Relayout()
	ns.SetMapRewards("cql")
	T.eq(f:IsShown(), false)
	T.ok(F.rwPin:IsShown(), "ours pinned")
end)

-- The medallions' figures shown in a pool, in order.
local function figures(list)
	return shown(list, function(m)
		return m.text:GetText()
	end)
end

T.test("ours pinned (the default): at the page's foot under a hairline, the text above shorter; it steps down", function()
	local ns = open(nil, 92069, rewards)
	local F, L = ns.F, ns.Layout
	local f, PN = F.rwPin, L.rw.pin
	local function check(kind, what)
		T.ok(f:IsShown(), what .. ": pinned")
		T.eq(f.kind, kind, what)
		local foot = L.page.y + L.page.h
		local b, area = rel(ns, f), rel(ns, F.pageArea)
		T.near(b.y + b.h, foot, TOL, what .. ": on the page's foot")
		T.near(area.y + area.h, b.y, TOL, what .. ": the text ends at its top")
		local room = foot - L.ps.y
		T.ok(b.h <= math.min(room * PN.share, room - PN.keep) + TOL, what .. ": at most half, four lines kept")
		local j = rel(ns, f.join)
		T.near(j.y, b.y, TOL, what .. ": the groove at its top")
		T.near(j.x - b.x, PN.gx, TOL, what .. ": the groove 6 in from each side")
		T.near(j.w, L.ps.w - 2 * PN.gx, TOL, what)
		T.near(j.h, PN.gw + PN.lip, TOL, what .. ": the dark line and its lip")
		return b
	end
	-- the default split: the full block is too tall, so the compact strip (icons, names in tooltips)
	local b = check("compact", "default split")
	-- the groove: each line soft (the user, 15 Dec 2026: every divider on the page): two even halves, clear at the ends,
	-- full only at the middle; the lip a lighter shade of the groove's own brown, not near-white
	for n, ln in ipairs(f.join.lines) do
		local l, r = rel(ns, ln.rule[1]), rel(ns, ln.rule[2])
		local jw = L.ps.w - 2 * PN.gx
		T.near(l.w, jw / 2, TOL, "line " .. n .. ": its left half")
		T.near(r.x, l.x + l.w, TOL, "then its right half")
		T.near(r.x + r.w - l.x, jw, TOL, "to its right end")
		T.near(l.y - b.y, n == 1 and 0 or PN.gw, TOL, "the lip under the line")
		local c = n == 1 and ns.C.rwGroove or ns.C.rwLip
		local g1, g2 = ln.rule[1]._calls.SetGradient, ln.rule[2]._calls.SetGradient
		T.eq(table.concat({ g1[2].a, g1[3].a, g2[2].a, g2[3].a }, " "), "0 " .. c[4] .. " " .. c[4] .. " 0",
			"line " .. n .. ": clear, full at the middle, clear")
	end
	local function hsl(c)
		local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
		local l = (hi + lo) / 2
		return 60 * (c[2] - c[3]) / (hi - lo), (hi - lo) / (1 - math.abs(2 * l - 1)), l -- (red the largest: these browns)
	end
	local gh, gs, gl = hsl(ns.C.rwGroove)
	local lh, ls, ll = hsl(ns.C.rwLip)
	T.near(lh, gh, 1, "the lip the groove's hue")
	T.near(ls, gs, 0.02, "and its saturation")
	T.ok(ll > gl + 0.4 and ll < 0.85, "lighter, not near-white")
	-- Swap's slide moves the pinned block with the page's text, and puts it back
	ns.ShiftPin(30)
	T.near(rel(ns, f).x - b.x, 30, TOL, "slid with the page")
	T.near(rel(ns, f.clip).x, b.x, TOL, "inside a clip that stays put (nothing past the page's edge)")
	T.eq(f.clip:GetParent(), F.page)
	ns.Relayout()
	T.near(rel(ns, f).x - b.x, 30, TOL, "still, after a draw mid-motion")
	ns.ShiftPin(0)
	T.near(rel(ns, f).x, b.x, TOL, "back in place")
	T.eq(figures(f.B.medals), ns.Logic.Fmt(12400) .. " | 1g 23s 45c", "XP and money pinned")
	T.eq(figures(F.pageBlocks.medals), "", "none in the flow")
	T.eq(shown(f.B.rwIcons, function(i)
		return i.item.name
	end), "Claw Gloves | Tusk Belt | Hide Scrap", "the choices, then the fixed item")
	T.ok(f.div:IsShown(), "a divider between them")
	T.eq(shown(f.B.caps, function(c)
		return (c:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	end), "CHOOSE ONE \194\183 1 of 2  \194\183  ALSO 1")
	WOW.RunScript(f.B.rwIcons[1], "OnEnter")
	T.ok(#WOW.tooltip.lines > 0, "a name in its tooltip")
	-- "Rewards" beside the medallions, right-aligned, the rule under the line
	local hd, m1 = rel(ns, f.head), rel(ns, f.B.medals[1])
	T.ok(f.head:IsShown() and f.rule:IsShown(), "the heading and its rule")
	T.near(hd.x - b.x, L.ps.padL, TOL, "Rewards at the column's left")
	T.ok(m1.x > hd.x + hd.w, "the medallions on its line")
	T.near(m1.y - b.y, PN.top + (math.max(ns.PageText.head.lh, L.rw.medal.d) - L.rw.medal.d) / 2, TOL, "centred on it")
	T.eq(shown(F.pageBlocks.heads, function(fs)
		return fs:GetText()
	end):find("Rewards", 1, true), nil, "no Rewards heading in the flow")
	-- the grip at the top: still the strip for these three items (the full block needs 178 of the page's 344 since the
	-- headers went level, 15 Dec 2026: at most half)
	L.SetSplit(0.1)
	ns.Relayout()
	check("compact", "grip at the top")
	-- the page alone (Swap's view) gives it its most: the full block, the hollow and the ink rows
	L.SetSwap("page")
	ns.Relayout()
	check("full", "page at its most")
	T.ok(f.B.hollows[1]:IsShown(), "the hollow")
	T.eq(shown(f.B.inks, function(i)
		return i.name:GetText()
	end), "Claw Gloves | Tusk Belt | Hide Scrap")
	T.eq(shown(f.B.rwIcons, function()
		return "i"
	end), "", "no strip")
	-- the page at its least: only the medallions stay; the items go to the text's end under a heading
	L.SetSwap(nil, 0.9)
	ns.Relayout()
	check("medals", "page at its least")
	T.eq(f.head:IsShown() or f.rule:IsShown(), false, "the medallions alone: the heading stays with the items")
	T.near(rel(ns, f.B.medals[1]).x - rel(ns, f).x, L.ps.padL, TOL, "the medallions at the column's left")
	T.eq(figures(f.B.medals), ns.Logic.Fmt(12400) .. " | 1g 23s 45c")
	T.eq(figures(F.pageBlocks.medals), "", "not repeated in the flow")
	T.eq(shown(F.pageBlocks.inks, function(i)
		return i.name:GetText()
	end), "Claw Gloves | Tusk Belt | Hide Scrap", "the items in the flow")
	local _, heads = shown(F.pageBlocks.heads, function(fs)
		return fs:GetText()
	end):gsub("Rewards", "")
	T.eq(heads, 1, "under their own heading, one in all")
	-- the flow: the whole block in the page, the whole scroll area
	ns.SetMapRwPin("flow")
	T.eq(f:IsShown(), false)
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL, "the whole scroll area")
	T.eq(figures(F.pageBlocks.medals), ns.Logic.Fmt(12400) .. " | 1g 23s 45c", "the medallions in the flow")
end)

T.test("ours pinned: the Rewards rule clears a reputation count's badge (the user, 15 Dec 2026: it ran through it)",
	function()
	T.MockLog()
	local q = WOW.quests[6184]
	q.choices, q.rewards, q.money = { 3001, 3002 }, { 3003 }, 0 -- XP and reputation: they fit on Rewards' line
	for id, name in pairs({ [3001] = "Claw Gloves", [3002] = "Tusk Belt", [3003] = "Hide Scrap" }) do
		WOW.items[id] = { name = name, cached = true, icon = 134400, quality = 2 }
	end
	WOW.rewardData[6184] = true
	T.FakeQuestie({ extra = { [6184] = { reputationReward = { { 72, 250 }, { 47, 100 } } } } })
	local ns = T.Load({ db = {}, cdb = { selected = 6184 } })
	ns.Show()
	local F, L = ns.F, ns.Layout
	local f = F.rwPin
	local function repMedal()
		for _, m in ipairs(f.B.medals) do
			if m:IsShown() and m.rep then
				return m
			end
		end
	end
	local m = repMedal()
	T.ok(m and m.badge:IsShown(), "two factions: a count on the badge")
	local hd, mb = rel(ns, f.head), rel(ns, m)
	T.ok(mb.x > hd.x + hd.w and math.abs((mb.y + mb.h / 2) - (hd.y + hd.h / 2)) < 1, "the medallions on Rewards' line")
	local badge, rule = rel(ns, m.badge), rel(ns, f.rule[1])
	T.ok(f.rule:IsShown(), "the rule (items follow)")
	T.near(rule.y, badge.y + badge.h + L.rules.head.gap, TOL, "the rule a heading's gap under the badge")
	local h = rel(ns, f).h
	-- the medallion turned off: no badge, the rule back under the line
	ns.SetRepMedal(false)
	T.eq(repMedal(), nil, "the medallion turned off")
	T.near(rel(ns, f.rule[1]).y - rel(ns, f).y, L.rw.pin.top + L.rw.medal.d + L.rules.head.gap, TOL,
		"no badge: the rule under the line again")
	T.ok(rel(ns, f).h < h, "and the block shorter")
end)

T.test("the pin's rules: at most half, four lines kept; the step-down; rows of boxes", function()
	local ns = open()
	local Logic = ns.Logic
	T.near(Logic.RwPinMax(260, 0.5, 66), 130, TOL, "half")
	T.near(Logic.RwPinMax(130, 0.5, 66), 64, TOL, "four lines kept on a short page")
	T.eq(Logic.RwPinPick({ full = 100, compact = 60, medals = 40 }, 120), "full")
	T.eq(Logic.RwPinPick({ full = 100, compact = 60, medals = 40 }, 70), "compact")
	T.eq(Logic.RwPinPick({ full = 100, compact = 60, medals = 40 }, 50), "medals")
	T.eq(Logic.RwPinPick({ full = 100, compact = 60, medals = 40 }, 30), nil, "none fits: the flow")
	T.eq(Logic.RwPinPick({ full = 100 }, 70), nil, "no items, no strip")
	T.eq(Logic.RwWrapH({}, 100, 4, 24, 4), 0)
	T.eq(Logic.RwWrapH({ 24, 24, 24 }, 100, 4, 24, 4), 24, "one row")
	T.eq(Logic.RwWrapH({ 24, 24, 24, 24 }, 100, 4, 24, 4), 52, "a second row")
end)
