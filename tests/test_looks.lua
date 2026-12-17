-- looks (MM3, CQL-session-prompts/29-map-mode/site/mm.js listHTML, pageInner, rewardsBlock, pageBlock): Map mode's
-- four looks (the settings window): the list as Blizzard's bars (zone bars, POI buttons, the tick, goal rows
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

local rel = T.box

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

T.test("the settings window: List style, Page style, Rewards style, Keep in view; the list redrawn at once", function()
	local ns = open()
	local function texts(label)
		local out = {}
		for _, s in ipairs(T.Setting(ns, label).segs) do
			out[#out + 1] = s.label:GetText()
		end
		return table.concat(out, " | ")
	end
	T.eq(texts("List style"), "Clean | Blizzard")
	T.eq(texts("Page style"), "Clean | Blizzard")
	T.eq(texts("Rewards style"), "Clean | Blizzard | With chain")
	local list = T.Setting(ns, "List style")
	T.ok(T.Choice(list, "Clean").fill:IsShown(), "ours by default")
	T.Choice(list, "Blizzard"):Click()
	T.eq(CleanQuestLogDB.mapList, "bz")
	T.eq(ns.rows[3].kind, "goal", "the list redrawn at once")
	local pin = T.Setting(ns, "Keep in view")
	T.eq(pin.blocker, nil, "never greyed: ours and Blizzard's block alike")
	T.ok(pin.spec.get(), "pinned by default")
	pin:Click()
	T.eq(CleanQuestLogDB.mapRwPin, "flow")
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
-- The page cut to h high, its foot kept (L.page and its scroll area), then drawn: the pin's rules in a shorter room.
-- The page has the whole panel since 17 Dec 2026 ("Under the list" went), so only a tall block meets them in game;
-- L.SetSwap("page") puts the whole panel back.
local function shortPage(ns, h)
	local L = ns.Layout
	local d = L.page.h - h
	L.page.y, L.page.h = L.page.y + d, h
	L.ps.y, L.ps.h = L.ps.y + d, L.ps.h - d
	ns.Relayout()
end

T.test("pinned: the block at the page's foot, the scroll area shorter by it; too short a page falls back to the flow", function()
	local ns = open({ mapRewards = "bz", mapRwPin = "pin" }, 92069, rewards)
	ns.OpenSwap() -- the quest's page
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
	-- pinned again, then too short a page: the flow
	ns.SetMapRwPin("pin")
	T.eq(f:GetParent(), F.page)
	shortPage(ns, h + L.bz.rw.minPage - 10)
	T.ok(L.page.h - h < L.bz.rw.minPage, "a short page")
	T.eq(f:GetParent(), F.pageContent, "the fallback: in the flow")
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL)
	-- ours pins its own block instead
	L.SetSwap("page")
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

T.test("ours pinned (the default): at the page's foot on the plate, the text above shorter; it steps down", function()
	local ns = open(nil, 92069, rewards)
	ns.OpenSwap() -- the quest's page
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
		-- on the plate (the user, 15 Dec 2026: "Plate", filling the page left, right and to its foot)
		local pl, pg = rel(ns, f.plate), rel(ns, F.page)
		T.ok(f.plate:IsShown() and f.plate:GetParent() == F.page, what .. ": on the plate, drawn on the page")
		T.near(pl.x, pg.x, TOL, what .. ": no gap left")
		T.near(pl.w, pg.w, TOL, what .. ": nor right")
		T.near(pl.y, b.y, TOL, what .. ": from the block's top")
		T.near(pl.y + pl.h, foot, TOL, what .. ": to the page's foot")
		return b
	end
	-- a page 260 high (about the old default's, under the list): the full block is too tall, so the compact strip
	-- (icons, names in tooltips)
	shortPage(ns, 260)
	local b = check("compact", "a shorter page")
	-- the plate over the parchment and its burn (BACKGROUND), under the inner line and the corner guards (OVERLAY); its
	-- gold edge and the shadow it casts up in a strip over the text's fade
	local C, PL = ns.C, PN.plate
	T.eq(f.plate:GetDrawLayer(), "BORDER", "over the parchment")
	T.eq(F.corners[3]:GetDrawLayer(), "OVERLAY", "under the corner guards")
	local e, pl = f.edge, rel(ns, f.plate)
	T.ok(e:IsShown() and e:GetFrameLevel() > F.pageFadeFrame:GetFrameLevel(), "the edge over the text's fade")
	local g1, g4 = rel(ns, e.gold[1]), rel(ns, e.gold[4])
	T.near(g1.x, pl.x, TOL, "the gold edge from the plate's left")
	T.near(g4.x + g4.w, pl.x + pl.w, TOL, "to its right")
	T.near(g1.y, pl.y - PL.up, TOL, "half a unit over the plate's top")
	T.near(g1.h, PL.edge, TOL)
	local function ends(t)
		local g = t._calls.SetGradient
		return g[2].a .. " " .. g[3].a
	end
	T.eq(ends(e.gold[1]) .. " | " .. ends(e.gold[2]) .. " | " .. ends(e.gold[4]), "0 1 | 1 1 | 1 0", "clear at its ends")
	T.near(e.gold[2]._calls.SetGradient[3].g, C.rwPlateEdgeMid[2], TOL, "lighter at the middle")
	local cast = rel(ns, e.cast)
	T.near(cast.y + cast.h, pl.y, TOL, "its shadow cast up on the page, down to the plate")
	T.near(cast.h, PL.cast, TOL)
	-- the writing light, with the game's dark shadow: Rewards, the figures, the small caps (their "1 of N" softer)
	local function ink(fs)
		local r, g, b = fs:GetTextColor()
		return string.format("%.3f %.3f %.3f", r, g, b)
	end
	local function hue(c)
		return string.format("%.3f %.3f %.3f", c[1], c[2], c[3])
	end
	T.eq(ink(f.head), hue(C.rwPlateText), "Rewards light")
	T.eq(f.head._calls.SetShadowOffset[1], 1, "with a shadow")
	T.eq(ink(f.B.medals[1].text), hue(C.rwPlateText), "the figures")
	T.eq(f.B.medals[1].text._calls.SetShadowOffset[1], 1)
	T.eq(ink(f.B.caps[1]), hue(C.rwPlateCap), "the small caps gold")
	T.ok(f.B.caps[1]:GetText():find("|cff" .. ns.PageKit.Hex(C.rwPlateSoft), 1, true), "their 1 of N softer")
	T.near(f.div[1]._calls.SetGradient[3].r, C.rwPlateDiv[1], TOL, "the strip's divider the caps' gold")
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
	-- a page 344 high: still the strip for these three items (the full block needs 178: at most half)
	L.SetSwap("page")
	shortPage(ns, 344)
	check("compact", "a page 344 high")
	-- the whole panel (the page's own box) gives it its most: the full block, the hollow and the ink rows
	L.SetSwap("page")
	ns.Relayout()
	local bf = check("full", "page at its most")
	local well = f.B.wells[1]
	T.ok(well:IsShown() and not (f.B.hollows[1] and f.B.hollows[1]:IsShown()), "the choices in a gold-edged well")
	local wr, edge = rel(ns, well), rel(ns, well.edges[1])
	T.near(wr.x - bf.x, L.ps.padL, TOL, "flush with the column")
	T.near(edge.w, wr.w, TOL, "its gold edge along its top")
	T.eq(ink(f.B.inks[1].name), hue(C.qualityLite[3]), "a blue item's name in the game's bright blue")
	T.eq(ink(f.B.inks[3].name), hue(C.qualityLite[1]), "a white one's light")
	T.eq(shown(f.B.inks, function(i)
		return i.name:GetText()
	end), "Claw Gloves | Tusk Belt | Hide Scrap")
	T.eq(shown(f.B.rwIcons, function()
		return "i"
	end), "", "no strip")
	-- a page 150 high: only the medallions stay; the items go to the text's end under a heading
	shortPage(ns, 150)
	check("medals", "a page 150 high")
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
	T.ok(not f.plate:IsShown() and not f.inner:IsShown() and not f.edge:IsShown(), "no plate in the flow")
	T.near(rel(ns, F.pageArea).h, L.ps.h, TOL, "the whole scroll area")
	T.eq(figures(F.pageBlocks.medals), ns.Logic.Fmt(12400) .. " | 1g 23s 45c", "the medallions in the flow")
	T.eq(ink(F.pageBlocks.inks[1].name), hue(C.qualityInk[3]), "on the parchment: the names in quality ink")
	T.eq(F.pageBlocks.inks[1].name._calls.SetShadowOffset[1], 0, "no shadow")
	T.ok(F.pageBlocks.hollows[1]:IsShown(), "the choices in the soft hollow")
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
