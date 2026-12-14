-- looks (MM3, CQL-session-prompts/29-map-mode/site/mm.js listHTML, pageInner, rewardsBlock, pageBlock): Map mode's
-- four looks in the cog's "Map mode options": the list as Blizzard's bars (zone bars, POI buttons, the tick, goal rows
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
	T.eq(ns2.MapRwPin(), "flow")
end)

T.test("the cog: Map mode options > Quest list, Quest page, Rewards, Rewards place; they keep the menu open", function()
	local items = {}
	local function root(list)
		local r = {}
		function r:CreateTitle(t)
			list[#list + 1] = { kind = "t", text = t }
		end
		function r:CreateDivider() end
		function r:CreateCheckbox() end
		function r:CreateButton(t)
			local sub = {}
			list[#list + 1] = { kind = "b", text = t, items = sub }
			return root(sub)
		end
		function r:CreateRadio(t, isSel, setSel)
			local it = { kind = "r", text = t, isSel = isSel, setSel = setSel }
			list[#list + 1] = it
			return { SetEnabled = function(_, e)
				it.enabled = e
			end }
		end
		return r
	end
	MenuResponse = { Refresh = 2, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		gen(owner, root(items))
	end }
	local ns = open()
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local function find(list, text)
		for _, it in ipairs(list) do
			if it.text == text then
				return it
			end
		end
	end
	local opts = find(items, "Map mode options").items
	local function texts(sub)
		local out = {}
		for _, it in ipairs(find(opts, sub).items) do
			out[#out + 1] = it.text
		end
		return table.concat(out, " | ")
	end
	T.eq(texts("Quest list"), "Ours | Blizzard's bars")
	T.eq(texts("Quest page"), "Ours | Blizzard's details")
	T.eq(texts("Rewards"), "Ours | Blizzard's block | Blizzard's, with the chain's end")
	T.eq(texts("Rewards place"), "End of the page | Pinned at the foot | (Blizzard's rewards only)",
		"the note while the rewards are ours")
	local list = find(opts, "Quest list").items
	T.ok(list[1].isSel(), "ours by default")
	T.eq(list[2].setSel(), MenuResponse.Refresh, "the menu stays open")
	T.eq(CleanQuestLogDB.mapList, "bz")
	T.eq(ns.rows[3].kind, "goal", "the list redrawn at once")
	local pin = find(opts, "Rewards place").items
	T.eq(type(pin[1].enabled), "function", "greyed by a function the menu polls")
	T.eq(pin[1].enabled(), false, "grey with our rewards")
	T.eq(pin[2].enabled(), false)
	find(opts, "Rewards").items[2].setSel()
	T.eq(CleanQuestLogDB.mapRewards, "bz")
	T.eq(pin[2].enabled(), true, "live with Blizzard's block")
	T.eq(pin[2].setSel(), MenuResponse.Refresh)
	T.eq(CleanQuestLogDB.mapRwPin, "pin")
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
	T.ok(B.rule.knot:IsShown(), "and the rule")
end)

----------------------------------------
-- Blizzard's block
----------------------------------------
T.test("Blizzard's block: the band, You will receive (XP, money, items), Choose one of these", function()
	local ns = open({ mapRewards = "bz" }, 92069, rewards)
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
	T.eq(shown(ns.F.pageBlocks.plates, function()
		return "p"
	end), "", "no XP plate of ours")
	T.eq(shown(ns.F.pageBlocks.cells, function()
		return "c"
	end), "", "no cells of ours")
	-- the page's foot: the block ends the page
	local last = ns.F.pageStack[#ns.F.pageStack]
	T.eq(last.kind, "bzRewards")
	T.near(ns.F.pageHeight, last.top + last.h, TOL, "the page ends with the block")
	ns.SetMapRewards("cql")
	T.eq(f:IsShown(), false, "ours again")
	T.ok(ns.F.pageBlocks.plates[1]:IsShown())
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
	-- ours: the place does nothing
	L.SetSplit(0.4)
	ns.Relayout()
	ns.SetMapRewards("cql")
	T.eq(f:IsShown(), false)
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL, "ours: the whole scroll area, pinned or not")
end)
