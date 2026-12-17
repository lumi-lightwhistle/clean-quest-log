-- looks (MM3, CQL-session-prompts/29-map-mode/site/mm.js listHTML, pageBlock): Map mode's look (the settings window):
-- the list as Blizzard's bars (zone bars, POI buttons, the tick, goal rows under each quest that Up / Down skip and a
-- click selects through), saved, validated and switched live; and our rewards, always pinned at the page's foot (in its
-- flow only when no step fits). The page as Blizzard's details went 17 Dec 2026 (an old save: the drop cap off), and
-- so did Blizzard's rewards block, With chain and Keep in view (old saves: dropped).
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

----------------------------------------
-- The settings
----------------------------------------
T.test("the list look: saved, validated at load, unknown values dropped; the rewards' old style and pin dropped", function()
	local ns = open({ mapList = "bz", mapPage = "fancy", mapRewards = "bzc", mapRwPin = "flow" }, 92069, rewards)
	local db = CleanQuestLogDB
	T.eq(db.mapList, "bz")
	T.eq(ns.MapList(), "bz")
	T.eq(db.mapPage, nil, "Page style gone: dropped")
	-- Rewards style (Blizzard, With chain) and Keep in view went 17 Dec 2026 (the user): ours, always pinned
	T.eq(db.mapRewards, nil, "Rewards style gone: dropped")
	T.eq(db.mapRwPin, nil, "Keep in view gone: dropped")
	for _, k in ipairs({ "MapRewards", "SetMapRewards", "MapRwPin", "SetMapRwPin" }) do
		T.eq(ns[k], nil, k .. " gone")
	end
	ns.OpenSwap() -- the quest's page
	T.ok(ns.F.rwPin:IsShown(), "an old Blizzard and flow save: ours, pinned")
	ns.SetMapList("nonsense")
	T.eq(db.mapList, "cql", "a setter saves the default for an unknown value")
	open({ mapList = 3, mapRewards = "bz", mapRwPin = "pin" })
	T.eq(CleanQuestLogDB.mapList, nil)
	T.eq(CleanQuestLogDB.mapRewards, nil)
	T.eq(CleanQuestLogDB.mapRwPin, nil)
end)

T.test("the settings window: List style, the list redrawn at once; no reward style or pin rows", function()
	local ns = open()
	local function texts(label)
		local out = {}
		for _, s in ipairs(T.Setting(ns, label).segs) do
			out[#out + 1] = s.label:GetText()
		end
		return table.concat(out, " | ")
	end
	T.eq(texts("List style"), "Clean | Blizzard")
	local list = T.Setting(ns, "List style")
	T.ok(T.Choice(list, "Clean").fill:IsShown(), "ours by default")
	T.Choice(list, "Blizzard"):Click()
	T.eq(CleanQuestLogDB.mapList, "bz")
	T.eq(ns.rows[3].kind, "goal", "the list redrawn at once")
	T.eq(T.SettingRow(ns, "Rewards style"), nil, "Rewards style gone (17 Dec 2026)")
	T.eq(T.SettingRow(ns, "Keep in view"), nil, "Keep in view gone")
	T.ok(T.SettingRow(ns, "Reputation medallion"), "the Rewards group keeps its medallion switch")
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
T.test("an old save's Blizzard details (Page style gone, 17 Dec 2026): no drop cap, the ink rules drawn", function()
	local ns = open({ mapPage = "bz" }, 92069, rewards)
	local B = ns.F.pageBlocks
	T.eq(B.cap:IsShown(), false, "no drop cap")
	T.ok(B.objective:IsShown(), "the objective a plain paragraph")
	T.eq(B.objective:GetText(), "Gather claws and tusks.")
	T.ok(B.rule.line:IsShown(), "the title rule")
	T.ok(B.headRules[1] and B.headRules[1].line:IsShown(), "a heading's rule")
	ns.SetIdea("dropcap", true)
	T.ok(B.cap:IsShown(), "the drop cap back with its switch")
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
	-- a page 336 high: still the strip for these three items (the full block needs about 169: at most half)
	L.SetSwap("page")
	shortPage(ns, 336)
	check("compact", "a page 336 high")
	-- the whole panel (the page's own box) gives it its most: the full block, the hollow and the ink rows
	L.SetSwap("page")
	ns.Relayout()
	local bf = check("full", "page at its most")
	local well = f.B.wells[1]
	T.ok(well:IsShown() and not (f.B.hollows[1] and f.B.hollows[1]:IsShown()), "the choices in a gold-edged well")
	local wr, tl, mid = rel(ns, well), rel(ns, well.parts[1]), rel(ns, well.parts[5])
	T.near(wr.x - bf.x, L.ps.padL, TOL, "flush with the column")
	-- its corners rounded 4 (the user's pick, 17 Dec 2026): nine pieces of the baked well, its corners at the art's scale
	T.eq(well.parts[1]:GetTexture(), ns.MEDIA .. "RewardWell")
	T.eq(#well.parts, 9, "nine pieces")
	T.near(tl.w, 12 / 1.8, TOL, "a corner: the art's 12 px at 1.8 px a unit")
	T.same({ tl.x, tl.y }, { wr.x, wr.y }, "the top-left corner at the well's own")
	T.near(mid.w, wr.w - 2 * 12 / 1.8, TOL, "the middle stretched across")
	T.near(mid.h, wr.h - 2 * 12 / 1.8, TOL, "and down")
	-- the gaps (the user's picks, 17 Dec 2026): the divider 8.5 over the well, 9 inside its top, the room below as above
	local rl, cp, last = rel(ns, f.rule[1]), rel(ns, f.B.caps[1]), rel(ns, f.B.inks[3])
	T.near(wr.y - (rl.y + rl.h), PN.loot, TOL, "the well its gap under the divider")
	T.near(cp.y - wr.y, PN.well.top + (L.rw.cap - L.type.tag) / 2, TOL, "CHOOSE ONE's line its gap inside the well's top")
	T.near(bf.y + bf.h - (last.y + last.h), PN.foot, TOL, "the room below the last row")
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
	-- a page too short for any step: the whole block in the page's flow, the whole scroll area
	shortPage(ns, 100)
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
	local ns = T.Load({ db = { repMedal = true }, cdb = { selected = 6184 } })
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
	T.near(rule.y, badge.y + badge.h + L.rw.pin.rule, TOL, "the rule its gap under the badge")
	local h = rel(ns, f).h
	-- the medallion turned off: no badge, the rule back under the line
	ns.SetRepMedal(false)
	T.eq(repMedal(), nil, "the medallion turned off")
	T.near(rel(ns, f.rule[1]).y - rel(ns, f).y, L.rw.pin.top + L.rw.medal.d + L.rw.pin.rule, TOL,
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
