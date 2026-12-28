-- questpage: the quest page of the approved "Quest log polish" picture (round 44 part 3, 22 Dec 2026,
-- docs/decisions/page.md and page-rewards.md): the line under the title; the goals under their own heading, each with
-- the map's icon, the finished ones folding from six on; what a turn-in's mark says before the quest is done; the
-- rewards' slots. The pinned block's gaps are in test_looks.lua, the mark on the map in test_marks.lua.
local ID, AZ, AZ_UI = 92069, 16, 1447
local TOL = 0.01
local SLAY, TALK = "Interface\\Icons\\stub_slay", "Interface\\Icons\\stub_talk"

-- 92069 with `goals` ({ name, have, need }); Questie knows where the wolves are, and its icon for a kill.
local function open(goals, prep, o)
	T.MockLog()
	local Fx = T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } },
		extra = { [ID] = { name = "Claws That Rend, Tusks that Gore", questLevel = 56, zoneOrSort = AZ, startedBy = { {}, {}, {} },
			finishedBy = { {}, {}, {} }, objectives = { { { 90001, "Plague Wolf", (o or {}).icon } }, {}, {} } } } })
	Fx.npcs[90001] = { name = "Plague Wolf", zoneID = AZ, spawns = { [AZ] = { { 40, 50 }, { 41, 51 } } } }
	Questie.ICON_TYPE_SLAY, Questie.usedIcons = 7, { [7] = SLAY, [5] = TALK }
	local q = WOW.quests[ID]
	q.obj = "Thin the pack."
	q.objectives = goals or q.objectives
	if prep then
		prep(q)
	end
	local ns = T.Load({ db = (o or {}).db, cdb = { selected = ID } })
	ns.Show()
	ns.OpenSwap()
	return ns, q
end

local function rows(ns)
	local out = {}
	for _, b in ipairs(ns.F.pageBlocks.goals) do
		if b:IsShown() then
			out[#out + 1] = b
		end
	end
	return out
end

local function words(ns)
	local out = {}
	for i, b in ipairs(rows(ns)) do
		out[i] = b.text:GetText()
	end
	return table.concat(out, " | ")
end

local function rgb(c)
	return ("%.3f %.3f %.3f"):format(c[1], c[2], c[3])
end

----------------------------------------
-- The rules
----------------------------------------
T.test("GoalRows: from six goals on two or more done ones fold; fewer, or a lone done one, stay in their place", function()
	local Logic = T.Load().Logic
	local function goals(n, done)
		local out = {}
		for i = 1, n do
			out[i] = { name = "g" .. i, have = i <= done and 1 or 0, need = 1 }
		end
		return out
	end
	local r, d, n = Logic.GoalRows(goals(6, 2), 6, 2)
	T.eq(#r .. " " .. #d .. " " .. n, "4 2 2", "six, two done: folded")
	r, d, n = Logic.GoalRows(goals(5, 4), 6, 2)
	T.eq(#r .. " " .. tostring(d) .. " " .. n, "5 nil 4", "five: none folded")
	r, d = Logic.GoalRows(goals(6, 1), 6, 2)
	T.eq(#r .. " " .. tostring(d), "6 nil", "one done: a fold would save nothing")
	T.eq(Logic.GoalDone({ need = 0, have = 0, finished = true }), true, "a goal with no count, finished")
	T.eq(Logic.GoalDone({ need = 0, have = 0 }), false, "no count is not a full one")
end)
-- one finished goal folds away under a row of its own
T.catches("from and #done >= least ", "from ")

T.test("TurninNote: how far an unfinished quest is, so its mark never passes for one to hand in", function()
	local note = T.Load().Logic.TurninNote
	local function is(q, text, kind)
		local a, b = note(q)
		T.eq(a, text)
		T.eq(b, kind, text)
	end
	is({ goals = { { have = 7, need = 12 } } }, "Not finished: 7/12", "not")
	is({ goals = { { have = 2, need = 2 }, { have = 0, need = 1 }, { have = 0, need = 1 } } }, "Not finished: 1 of 3 goals", "not")
	is({ goals = {} }, "Not finished", "not")
	is({ goals = { { have = 1, need = 1 } } }, "Not finished", "not") -- every count full, the game not done with it yet
	is({ ready = true, goals = {} }, "Ready to turn in", "ready")
	is({ failed = true, goals = { { have = 7, need = 12 } } }, "Failed. Abandon it and start again", "failed")
	local two = { goals = { { name = "Thin the pack", have = 0, need = 1 }, { name = "Wolf", have = 3, need = 10 } } }
	T.eq((note(two, "Thin the pack.")), "Not finished: 3/10", "a goal that only repeats the objective: not counted, as on the page")
end)
-- a quest the game doesn't call done yet: "Not finished: 1/1"
T.catches("if n == #goals then -", "if false then -")
-- the turn-in's note counts a goal the page leaves out
T.catches("Logic.GoalsTold(q.goals, obj)", "q.goals or {}")

T.test("RwStrip: each side in the columns that keep it lowest, never narrower than its label", function()
	local ns = T.Load()
	local RW, strip = ns.Layout.rw, ns.Logic.RwStrip
	local S = RW.strip
	local function is(p, a, b, n, msg)
		T.eq(p.a .. " " .. p.b .. " " .. p.rows, a .. " " .. b .. " " .. n, msg)
		T.near(p.h, RW.label.h + S.label + n * S.icon + (n - 1) * S.gap, 1e-9, msg .. ": its height")
	end
	local W = ns.Layout.ps.contentW
	local step = S.icon + S.gap
	is(strip(2, 1, 0, 0, W, RW), 2, 1, 1, "two and one")
	T.near(strip(2, 1, 0, 0, W, RW).x, 2 * step - S.gap + 2 * S.side + S.line, 1e-9, "the second side after the line")
	T.near(strip(2, 1, 90, 0, W, RW).x, 90 + 2 * S.side + S.line, 1e-9, "past a label wider than its icons")
	local w = 8 * step - S.gap + 2 * S.side + S.line -- room for seven icons and a line's gap more
	is(strip(10, 2, 0, 0, w, RW), 6, 2, 2, "ten and two in room for eight: the two beside each other")
	is(strip(10, 4, 0, 0, w, RW), 5, 3, 2, "ten and four: two rows each")
	is(strip(3, 0, 0, 0, w, RW), 3, 1, 1, "choices alone")
	is(strip(0, 20, 0, 0, 9 * step - S.gap, RW), 1, 9, 3, "a wrap")
	T.eq(strip(2, 2, 60, 60, 80, RW), nil, "no room for both labels: no strip")
end)
-- the strip stacks what you always get in one column
T.catches("p.rows <= best.rows)", "p.rows < best.rows)")

----------------------------------------
-- The line under the title
----------------------------------------
T.test("the line under the title: the level, a rule on from it; Complete or Failed after its words; nothing to say, no word", function()
	local ns, q = open(nil, function(q)
		q.tag, q.elite = nil, nil
	end)
	local B, L = ns.F.pageBlocks, ns.Layout
	T.ok(B.level:GetText():find("^Level %d+$"), B.level:GetText())
	T.eq(B.levelKind:IsShown() or B.levelIcon:IsShown(), false, "outdoors: nothing more")
	T.eq(B.levelState:IsShown(), false, "under way: no word")
	local t, s = T.box(ns, B.title), T.box(ns, B.level)
	T.ok(s.y >= t.y + t.h, "under the title")
	local function run() -- the rule's two halves as one, from its left
		local a, b = T.box(ns, B.rule.line[1]), T.box(ns, B.rule.line[2])
		return a.x, b.x + b.w
	end
	local from, to = run()
	T.near(from, s.x + s.w + L.level.run.gap, TOL, "the rule its gap after the words")
	T.near(to, t.x + L.ps.contentW, TOL, "to the text's right end")
	q.complete = true
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(T.StateWord(B.levelState), "Complete")
	T.eq(rgb({ B.levelState:GetTextColor() }), rgb(ns.C.stepDone), "in the page's green")
	local w = T.box(ns, B.levelState)
	T.near(w.x, s.x + s.w, TOL, "straight after the level")
	from, to = run()
	T.near(from, w.x + w.w + L.level.run.gap, TOL, "the rule on from it")
	T.near(to, t.x + L.ps.contentW, TOL, "to the text's right end still")
	q.complete, q.failed = nil, true
	local real = C_QuestLog.IsFailed
	C_QuestLog.IsFailed = function(id)
		return id == ID and q.failed or false
	end
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	local state, color = T.StateWord(B.levelState), rgb({ B.levelState:GetTextColor() })
	C_QuestLog.IsFailed = real
	T.eq(state, "Failed")
	T.eq(color, rgb(ns.C.goalFailed), "in red")
end)

----------------------------------------
-- The goals
----------------------------------------
T.test("goals: their heading and count; the map's icon, a dot with no place known, a tick once done; the picture's gaps", function()
	local ns = open({ { "Plague Wolf slain", 3, 10 }, { "Tusk found", 0, 1 }, { "Claw found", 4, 4 } })
	local L, C = ns.Layout, ns.C
	local B, G, r = ns.F.pageBlocks, L.goals, rows(ns)
	T.eq(words(ns), "Plague Wolf slain: 3/10 | Tusk found: 0/1 | Claw found", "in the game's order and wording, a done one's name alone")
	T.eq(B.heads[1]:GetText(), "Objectives")
	T.eq(B.headCount:GetText(), "1 of 3")
	T.eq(r[1].mark:GetTexture(), SLAY, "Questie's own icon for it")
	T.eq(r[2].mark:IsShown(), false)
	T.ok(r[2].dot and r[2].dot.shown, "no place known: a dot")
	T.ok(r[3].mark:IsShown() and r[3].mark:GetTexture() ~= SLAY, "done: the tick")
	T.eq(rgb({ r[3].text:GetTextColor() }), rgb(C.goalDone))
	T.near(T.box(ns, r[2]).y - T.box(ns, r[1]).y, G.row + G.gap, TOL, "a row and its gap")
	T.near(G.gap, 4 / 1.8, 1e-9)
	local by = {}
	for _, b in ipairs(ns.F.pageStack) do
		by[b.kind] = by[b.kind] or b
	end
	local above = by.objective
	T.near(by.heading.top - (above.top + above.h), 22 / 1.8, TOL, "22 over the heading")
	local after
	for i, b in ipairs(ns.F.pageStack) do
		after = b == by.goals and ns.F.pageStack[i + 1] or after
	end
	T.near(after.top - (by.goals.top + by.goals.h), 20 / 1.8, TOL, "20 under the goals")
end)

T.test("a goal Questie marks with an icon of its own (someone to talk to) has that one", function()
	local ns = open({ { "Plague Wolf spoken to", 0, 1 } }, nil, { icon = 5 })
	T.eq(rows(ns)[1].mark:GetTexture(), TALK)
end)
-- someone to talk to has the kill's icon
T.catches("icon and rawget(icons, icon) or ", "")

T.test("the line under the title: a dungeon, raid or PvP quest by its icon and word, elite, class; never a place's name", function()
	local ns = open()
	local q, B = ns.M.byId[ID], ns.F.pageBlocks
	local function line(zone, tag, elite)
		q.zone, q.tag, q.elite = zone, tag, elite
		ns.RenderPage()
		local s = B.level:GetText() .. (B.levelIcon:IsShown() and " [" .. tostring(B.levelIcon:GetAtlas()) .. "]" or "")
			.. (B.levelKind:IsShown() and " " .. B.levelKind:GetText() or "")
		return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\194\183", "-"):gsub("^Level %d+", "L"))
	end
	T.eq(line("Uldaman", "Dungeon"), "L - [Dungeon] Dungeon")
	T.eq(line("Uldaman", "Dungeon", true), "L - Elite - [Dungeon] Dungeon")
	T.eq(line("Tanaris", "Raid"), "L - [Raid] Raid")
	T.eq(line("Silithus", nil, true), "L - [nameplates-icon-elite-gold] Elite")
	T.eq(line("Silithus", "Class"), "L - Class")
	T.eq(line("Silithus"), "L")
	T.ok(line("Alterac Valley", "PvP"):find("PvP$"))
	T.ok(B.levelIcon._calls.SetTexCoord[2] < 1, "the crest cut out of its file")
	line("Uldaman", "Dungeon")
	T.eq(table.concat({ unpack(B.levelIcon._calls.SetTexCoord) }, " "), "0 1 0 1", "the next icon whole")
	line("Uldaman", ("Legendary "):rep(20), true)
	local p, page = T.box(ns, B.levelKind), ns.Layout.ps
	T.near(p.x + p.w, T.box(ns, B.title).x + page.contentW, TOL, "too long: cut at the text's right end")
	T.eq(B.rule.line:IsShown(), false, "and no rule after it")
	line("Uldaman", "Dungeon")
	T.ok(B.rule.line:IsShown())
	local icon, name = T.box(ns, B.levelIcon), T.box(ns, B.levelKind)
	T.near(icon.y + icon.h / 2, name.y + name.h / 2, TOL, "the icon and the word on one middle")
end)
-- the line under the title names the place
T.catches("icon = icon, kind = ", "icon = icon, kind = icon and q.zone or ")
-- a dungeon's icon cut off after a PvP quest's page
T.catches("tex:SetTexCoord(0, 1, 0, 1) ", "")

T.test("one goal: \"Objective\", no count", function()
	local ns = open({ { "Plague Wolf slain", 3, 10 } })
	T.eq(ns.F.pageBlocks.heads[1]:GetText(), "Objective")
	T.eq(ns.F.pageBlocks.headCount:IsShown(), false)
end)

T.test("a goal under the pointer lights edge to edge and says where; none for a goal with no place; never picked", function()
	local ns = open({ { "Plague Wolf slain", 3, 10 }, { "Tusk found", 0, 1 } })
	local B, r = ns.F.pageBlocks, rows(ns)
	T.eq(r[2]:IsMouseEnabled(), false, "no place known: the pointer passes through")
	T.ok(r[1]:IsMouseEnabled())
	WOW.RunScript(r[1], "OnEnter")
	T.eq(B.goalHot.row, r[1], "lit")
	local a, z, b = T.box(ns, B.goalHot[1]), T.box(ns, B.goalHot[9]), T.box(ns, r[1])
	T.near(a.x, b.x, TOL, "from its edge")
	T.near(z.x + z.w, b.x + b.w, TOL, "to its other")
	T.near(z.y + z.h, b.y + b.h, TOL, "its whole height")
	T.eq(WOW.tooltip.lines[1].text, "Plague Wolf slain")
	T.eq(WOW.tooltip.lines[2].text, WOW.areaNames[AZ] or ns.Questie.ZoneName(AZ), "where")
	local obj, pick = ns.S.panel.obj, ns.S.panel.pick
	r[1]:Click()
	T.eq(ns.S.panel.obj, obj, "a click picks nothing")
	T.eq(ns.S.panel.pick, pick)
	WOW.RunScript(r[1], "OnLeave")
	T.eq(B.goalHot.row, nil)
	T.eq(B.goalHot.shown, nil, "the light gone")
end)
-- a goal with no known place takes the pointer
T.catches("(where or fold) ~= nil", "true")

T.test("seven goals, three done: the finished fold under \"3 finished\"; a click opens and shuts them; a new page folded", function()
	local goals = {}
	for i = 1, 7 do
		goals[i] = { "Goal " .. i, i % 2 == 0 and 1 or 0, 1 }
	end
	local ns = open(goals)
	local folded = "Goal 1: 0/1 | Goal 3: 0/1 | Goal 5: 0/1 | Goal 7: 0/1 | 3 finished"
	T.eq(words(ns), folded)
	T.eq(ns.F.pageBlocks.headCount:GetText(), "3 of 7", "counted all the same")
	local fold = rows(ns)[5]
	T.ok(fold.arrow:IsShown() and fold:IsMouseEnabled(), "its arrow")
	fold:Click()
	T.eq(words(ns), folded .. " | Goal 2 | Goal 4 | Goal 6", "open")
	T.eq(fold.arrow._calls.SetRotation[1], -math.pi / 2, "the arrow down")
	rows(ns)[5]:Click()
	T.eq(words(ns), folded, "shut again")
	rows(ns)[5]:Click()
	ns.SelectQuest(6184)
	ns.SelectQuest(ID)
	T.eq(words(ns), folded, "a page opens folded")
	for _, b in ipairs(rows(ns)) do
		T.eq((b.arrow and b.arrow:IsShown()) or false, b.fold == true, "an arrow on the fold's row alone")
	end
end)
-- the finished goals stay unfolded on the next page
T.catches("S.goalsOpen = as and as.goals or nil --", "--")

----------------------------------------
-- The rewards' slots
----------------------------------------
local function rewards(q)
	q.choices, q.rewards = { 3001, 3002 }, { 3003 }
	WOW.items[3001] = { name = "Claw Gloves", cached = true, icon = 134400, quality = 3 }
	WOW.items[3002] = { name = "Tusk Belt", cached = true, icon = 134400, quality = 2, usable = false }
	WOW.items[3003] = { name = "Hide Scrap", cached = true, icon = 134400, quality = 1 }
	WOW.rewardData[ID] = true
end

T.test("a slot: the icon rounded in its quality's ring, a glow from green on; an item you can't use red, its name too", function()
	local ns = open({}, rewards)
	local f, C, S = ns.F.rwPin, ns.C, ns.Layout.rw.slot
	T.eq(f.kind, "full")
	local s = f.B.slots
	local function tint(t)
		return rgb({ t:GetVertexColor() })
	end
	T.eq(tint(s[1].ring), rgb(C.rwRing[3]), "a blue ring")
	T.ok(s[1].glow:IsShown(), "its glow")
	T.eq(tint(s[3].ring), rgb(C.rwRing[1]), "a common item's ring")
	T.eq(s[3].glow:IsShown(), false, "and no glow")
	T.eq(tint(s[1].icon), "1.000 1.000 1.000")
	s[2].item.usable = false
	ns.RenderPage()
	T.eq(tint(s[2].ring), rgb(C.rwNo.ring), "can't use it: a red ring")
	T.eq(tint(s[2].icon), rgb(C.rwCantUse), "a red icon")
	T.eq(rgb({ s[2].name:GetTextColor() }), rgb(C.rwNo.name), "a red name")
	T.eq(#s[1].icon._masks, 1, "rounded by the game's mask")
	T.eq(s[1].icon._masks[1]:GetTexture(), "Interface\\Common\\common-iconmask")
	local i, r, b = T.box(ns, s[1].icon), T.box(ns, s[1].ring), T.box(ns, s[1])
	T.near(i.x - r.x, S.ring, TOL, "the ring round it")
	T.near(i.x - b.x, S.x, TOL)
	T.near(i.y - b.y, (S.h - S.icon) / 2, TOL, "in the middle of the slot")
end)
-- an item you can't use has a common one's ring
T.catches("\t\treturn C.rwNo.ring\n", "\t\treturn C.rwRing[1]\n")

T.test("one item to \"choose\" is one you get: no box, no label", function()
	local ns = open({}, function(q)
		rewards(q)
		q.choices = { 3001 }
	end)
	local B = ns.F.rwPin.B
	T.ok(B.slots[1]:IsShown() and B.slots[2]:IsShown())
	T.eq(B.slots[1].name:GetText() .. ", " .. B.slots[2].name:GetText(), "Claw Gloves, Hide Scrap")
	T.eq(B.groups[1], nil)
	T.ok(not (B.caps[1] and B.caps[1]:IsShown()))
	T.eq(B.slots[1].item.kind, "choice", "its tooltip still the quest log's own choice")
end)
-- one item alone asks you to choose it
T.catches("#choices == 1 and not e.some", "false")

T.test("an item better than legendary: its name and ring in its own colour, not a common one's", function()
	local C = T.Load().C
	for q = 0, 7 do
		T.ok(C.qualityLite[q] and C.qualityInk[q], "quality " .. q)
	end
end)

T.test("a look worn while the page is open: the box and its label follow at once", function()
	local ns = open({}, rewards)
	local f, C = ns.F.rwPin, ns.C
	local rim = f.B.groups[1].rim
	local function now()
		return rgb({ rim[4]._calls.SetGradient[2].r, rim[4]._calls.SetGradient[2].g, rim[4]._calls.SetGradient[2].b })
	end
	local before = now()
	T.eq(before, rgb(C.rwGroup.edge))
	local label = f.B.caps[1]
	T.eq(rgb({ label:GetTextColor() }), rgb(C.rwPlateCap), "the label light on the plate")
	ns.WearLook(ns.Logic.LookPicks("slate"))
	ns.PaintAll() -- the box without a draw
	T.ok(now() ~= before, "another gold")
	ns.Repaint()
	T.eq(rgb({ label:GetTextColor() }), rgb(C.rwPlateCap), "the label the look's")
	T.eq(now(), rgb(C.rwGroup.edge), "the look's")
	ns.WearLook(ns.Logic.LookPicks(ns.Logic.LOOK_DEFAULT))
	ns.Repaint()
	T.eq(now(), before, "and back")
end)
-- the choices' box keeps the look the window was built in
T.catches("ns.Paint(function()\n\t\tns.ShadeRound(g.back, function(at)", 'ns.Try("", function()\n\t\tns.ShadeRound(g.back, function(at)')

-- What the pointer is on isn't taken down by a draw and put up again (6-8 of the full read): a kill, a late item name.
T.test("a draw goes over what is there: a reward's tooltip and a press on it go on; what the page no longer has goes, and its tip", function()
	local ns, q = open({}, rewards)
	local F, gone = ns.F, 0
	local s, tip = F.rwPin.B.slots, GameTooltip
	for _, f in ipairs({ s[1], s[3], F.rwPin, F.pageBlocks.title }) do
		hooksecurefunc(f, "Hide", function()
			gone = gone + 1
		end)
	end
	WOW.RunScript(s[1], "OnEnter")
	T.ok(tip:IsShown() and tip:IsOwned(s[1]), "fixture: a reward's tooltip")
	WOW.RunScript(s[1], "OnMouseDown", "RightButton")
	T.ok(F.pagePress:IsShown(), "fixture: the right button held on it")
	ns.RenderPage()
	T.eq(gone, 0, "nothing of it taken down")
	T.ok(tip:IsShown() and tip:IsOwned(s[1]), "its tooltip still there")
	T.ok(F.pagePress:IsShown() and F.swapBack.down, "still pressed")
	WOW.mouseOver[s[1]] = true
	WOW.RunScript(s[1], "OnMouseUp", "RightButton")
	WOW.mouseOver[s[1]] = nil
	T.eq(ns.SwapView(), "list", "let go: Back")
	ns.OpenSwap()
	-- one reward less, then none: the third slot and its tooltip go; then all of the pinned block, plate and all
	WOW.RunScript(s[3], "OnEnter")
	T.ok(tip:IsOwned(s[3]), "fixture: the last one's")
	q.rewards = {}
	ns.RenderPage(true)
	T.eq(s[3]:IsShown(), false, "gone from the page")
	T.eq(tip:IsShown(), false, "its tooltip with it")
	T.ok(F.rwPin:IsShown() and F.rwPin.edge:IsShown(), "the others stay")
	q.choices, q.money, q.xp = {}, 0, 0
	WOW.Say("QUEST_LOG_UPDATE")
	ns.db.questGives = nil -- (a list of choices gone short is filled up from it: this one is to give none)
	WOW.Fire("QUEST_DATA_LOAD_RESULT", ns.S.sel, true)
	ns.RenderPage(true)
	T.ok(not F.rwPin:IsShown() and not F.rwPin.edge:IsShown() and not F.rwPin.inner:IsShown(), "no rewards: no block, no plate")
	-- no quest at all: nothing of a page
	ns.S.sel = nil
	ns.RenderPage(true)
	local B = F.pageBlocks
	for _, t in ipairs({ B.title, B.level, B.objective, B.cap, B.capLines[1], B.capRest, B.rule.line, B.headCount }) do
		T.eq(t:IsShown(), false, "no quest: an empty page")
	end
end)
-- the page taken down before each draw, as it was
T.catches("\twipe(used)\n", "\twipe(used)\n\tK.HidePin()\n")
-- what a draw didn't use left there
T.catches("\t\tif not used[part] then\n\t\t\tpart:Hide()\n\t\tend\n", "")
-- the pinned block of the quest before
T.catches("\tif not ctx.pinH then\n\t\tK.HidePin()\n\tend\n", "")
