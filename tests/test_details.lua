-- details: the page's text and rewards are final (cached) only when confirmed, named and read with the quest
-- selected; provisional reads show and fill in on the data events; reads happen when a page opens, never from
-- rebuilds; combat shows what the log gives and reads the rest afterwards.
local ID = 6184

local function setup(opts)
	opts = opts or {}
	T.MockLog()
	local q = WOW.quests[ID]
	q.desc = "Flint Shadowmore leads the Shadowforge.\n\nKill him."
	q.obj = "Kill Flint Shadowmore."
	q.choices, q.rewards, q.money = opts.choices, opts.rewards, opts.money
	-- the rewards in the page's flow, where a block goes that fits no pinned step (no room for the pin here): these
	-- tests read the details (the pinned block: tests/test_looks.lua)
	-- opts.rep: the reputation medallion turned on (off by default since 17 Dec 2026)
	-- opts.list: our own list of choices (Data/QuestChoices.lua)
	local ns = T.Load({ choices = opts.list, db = opts.db or opts.rep and { repMedal = true } or nil, cdb = { selected = opts.sel or ID } })
	ns.Layout.rw.pin.share = 0
	return ns, q
end

local function item(id, name, cached)
	WOW.items[id] = { name = name, cached = cached ~= false, icon = 134400, quality = 3 }
end

local function cells(ns)
	local out = {}
	for _, b in ipairs(ns.F.pageBlocks.slots) do
		if b:IsShown() then
			out[#out + 1] = b.name:GetText()
		end
	end
	return table.concat(out, ", ")
end

local function paras(ns)
	local out = {}
	for _, p in ipairs(ns.F.pageBlocks.paras) do
		if p:IsShown() then
			out[#out + 1] = p:GetText()
		end
	end
	return table.concat(out, " | ")
end

local function reads(id)
	local n = 0
	for _, x in ipairs(WOW.selectCalls) do
		if x == id then
			n = n + 1
		end
	end
	return n
end

T.test("a delayed reward stays provisional, isn't cached, and fills in while the page stays open", function()
	local ns, q = setup({})
	item(3001, "Shadowforge Blade", true)
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	T.eq(cells(ns), "", "first read: no reward")
	T.eq(D.cache[ID], nil, "not cached")
	T.eq(WOW.loadRequests[ID], 1, "a load requested")
	WOW.Advance(120) -- however late it comes
	q.choices = { 3001 }
	WOW.rewardData[ID] = true
	WOW.QuestData(ID)
	T.eq(cells(ns), "Shadowforge Blade", "filled in")
	T.ok(D.cache[ID] ~= nil and D.cache[ID].final, "now final and cached")
	T.eq(ns.F.pageFor, ID, "the same page")
end)
-- unconfirmed or unnamed reads cached as final
T.catches("named and e.confirmed and e.", "")
-- a late read doesn't redraw the page (the details notice)
T.catches("{ page = true, gives = true }\n\tend },\n\t{ \"items\"", "{ gives = true }\n\tend },\n\t{ \"items\"")

T.test("a failed load keeps the read provisional; a later reopen re-reads and shows the reward", function()
	local ns, q = setup({})
	item(3001, "Shadowforge Blade", true)
	T.ShowPage(ns)
	WOW.Say("QUEST_DATA_LOAD_RESULT", ID, false)
	local D = ns.Snapshot.Details
	T.eq(D.cache[ID], nil)
	q.choices = { 3001 }
	ns.Hide()
	T.ShowPage(ns)
	T.eq(cells(ns), "Shadowforge Blade", "the reopen read it")
end)

T.test("a rewardless quest becomes an empty final read only on confirmation, then no more requests", function()
	local ns = setup({})
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	T.eq(D.cache[ID], nil, "unconfirmed: provisional")
	WOW.rewardData[ID] = true
	WOW.QuestData(ID)
	T.ok(D.cache[ID] and D.cache[ID].final, "confirmed: final")
	T.eq(#D.cache[ID].choices + #D.cache[ID].rewards, 0, "and empty")
	local req = WOW.loadRequests[ID]
	ns.Hide()
	T.ShowPage(ns)
	ns.SelectQuest(6804)
	ns.SelectQuest(ID)
	T.eq(WOW.loadRequests[ID], req, "no further requests")
end)

T.test("an item without a name keeps the read provisional until GET_ITEM_INFO_RECEIVED", function()
	local ns, q = setup({})
	item(3002, "Runed Ring", false)
	q.choices = { 3002 }
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	T.eq(D.cache[ID], nil, "provisional")
	WOW.LoadItem(3002)
	T.eq(cells(ns), "Runed Ring")
	T.ok(D.cache[ID] and D.cache[ID].final)
end)

T.test("an item event re-reads only for an item the page waits on", function()
	local ns, q = setup({})
	item(3002, "Runed Ring", false)
	q.choices = { 3002 }
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local reads, money = 0, GetQuestLogRewardMoney
	GetQuestLogRewardMoney = function(...)
		reads = reads + 1
		return money(...)
	end
	ns.ItemInfo(9999) -- the chain's panel, say, waits for that one
	WOW.LoadItem(9999)
	T.eq(reads, 0, "an item the page doesn't show: no read")
	WOW.Say("GET_ITEM_INFO_RECEIVED", 3002, true)
	T.eq(reads, 0, "said, its name not there yet: no read")
	WOW.LoadItem(3002)
	T.ok(ns.Snapshot.Details.cache[ID], "named: cached")
	WOW.rewardData[6804] = false
	WOW.quests[6804].desc = "Water."
	ns.SelectQuest(6804)
	reads = 0
	WOW.Say("GET_ITEM_INFO_RECEIVED", 9999, true)
	T.eq(reads, 0, "waiting only on reward data: items don't re-read")
	WOW.rewardData[6804] = true
	WOW.QuestData(6804)
	T.eq(reads, 1, "the reward data does")
end)
-- every item event re-reads an uncached page
T.catches("] and waitsFor(D.last[id], ids) ", "] ")

T.test("entries dropped on QUEST_REMOVED, QUEST_TURNED_IN and leaving the log; all on PLAYER_LEVEL_UP", function()
	local ns = setup({})
	WOW.rewardData[ID], WOW.rewardData[6804], WOW.rewardData[6805] = true, true, true
	WOW.quests[6804].desc, WOW.quests[6805].desc = "Water.", "Storms."
	T.ShowPage(ns)
	ns.SelectQuest(6804)
	ns.SelectQuest(6805)
	local D = ns.Snapshot.Details
	T.ok(D.cache[ID] and D.cache[6804] and D.cache[6805])
	WOW.Fire("QUEST_TURNED_IN", 6804)
	T.eq(D.cache[6804], nil, "turned in")
	WOW.Fire("QUEST_REMOVED", 6805)
	T.eq(D.cache[6805], nil, "removed")
	ns.SelectQuest(6804)
	ns.SelectQuest(ID)
	WOW.RemoveQuest(6804, true)
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.RunTimers()
	T.eq(D.cache[6804], nil, "left the log")
	T.ok(D.cache[ID] ~= nil)
	D.cache[4263], D.last[4264] = { final = true }, {} -- stand-ins for other quests' entries
	WOW.Say("PLAYER_LEVEL_UP", 57)
	T.eq(D.cache[4263], nil, "other entries dropped on a level up")
	T.eq(D.last[4264], nil)
	T.ok(D.cache[ID] and D.cache[ID].final, "the open page's quest re-read at once")
end)

T.test("a level up with the page open keeps its text and rewards on screen and re-reads them", function()
	local ns = setup({ choices = { 3001 } })
	item(3001, "Shadowforge Blade", true)
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	T.eq(cells(ns), "Shadowforge Blade")
	local n = reads(ID)
	WOW.Say("PLAYER_LEVEL_UP", 57)
	WOW.RunTimers()
	T.eq(paras(ns), "Flint Shadowmore leads the Shadowforge. | Kill him.", "the text stays")
	T.eq(cells(ns), "Shadowforge Blade", "the rewards stay")
	T.ok(reads(ID) > n, "re-read at the new level")
end)

T.test("a level up in combat, the window shut and reopened in combat: the page keeps its text and rewards", function()
	local ns = setup({ choices = { 3001 } })
	item(3001, "Shadowforge Blade", true)
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	WOW.EnterCombat()
	WOW.Say("PLAYER_LEVEL_UP", 57)
	ns.Hide()
	T.ShowPage(ns)
	T.eq(paras(ns), "Flint Shadowmore leads the Shadowforge. | Kill him.", "the text kept in combat")
	T.eq(cells(ns), "Shadowforge Blade", "the rewards kept in combat")
	WOW.LeaveCombat()
	WOW.NextFrame()
	local D = ns.Snapshot.Details
	T.ok(D.cache[ID] and D.cache[ID].final, "re-read when combat ends")
end)

T.test("the last quest leaving the log: no current page, no reads for it on later item events", function()
	T.MockLog(function(m)
		return m.id == ID
	end)
	local q = WOW.quests[ID]
	q.desc, q.obj = "Flint.", "Kill him."
	item(3002, "Runed Ring", false)
	q.choices = { 3002 }
	local ns = T.Load({ cdb = { selected = ID } })
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	T.eq(D.current, ID)
	WOW.RemoveQuest(ID)
	WOW.RunTimers()
	T.eq(D.current, nil, "no current page")
	local n = #WOW.selectCalls
	WOW.LoadItem(3002)
	WOW.Say("GET_ITEM_INFO_RECEIVED", 9999, true)
	T.eq(#WOW.selectCalls, n, "no reads for the removed quest")
end)

T.test("data events with the window shut don't re-read (no SetSelectedQuest); the next opening does", function()
	local ns, q = setup({})
	item(3002, "Runed Ring", false)
	q.choices = { 3002 }
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	ns.Hide()
	local n = #WOW.selectCalls
	-- Every details read asks the money once: count the reward reads (a read with the quest already selected makes
	-- no SetSelectedQuest call, so selectCalls alone could miss one).
	local reads, money = 0, GetQuestLogRewardMoney
	GetQuestLogRewardMoney = function(...)
		reads = reads + 1
		return money(...)
	end
	WOW.LoadItem(3002)
	WOW.Say("GET_ITEM_INFO_RECEIVED", 9999, true)
	WOW.QuestData(ID)
	T.eq(#WOW.selectCalls, n, "no reads while shut")
	T.eq(reads, 0, "no reward reads while shut")
	T.ShowPage(ns)
	T.eq(cells(ns), "Runed Ring", "the opening reads it")
end)

T.test("select-read-restore leaves the game's selection as it was", function()
	local ns = setup({})
	WOW.selected = 4263
	T.ShowPage(ns)
	ns.SelectQuest(6804)
	T.eq(WOW.selected, 4263)
end)

T.test("the page: title, level line, objective, goals, description, rewards, XP plate, scroll reset", function()
	local ns, q = setup({ sel = 92069 })
	local Q = WOW.quests[92069]
	Q.desc = "One.\n\nTwo.\n\nThree."
	Q.obj = "Gather claws and tusks."
	Q.choices = { 3001, 3002 }
	Q.rewards = { 3003 }
	Q.money = 12345
	item(3001, "Claw Gloves", true)
	item(3002, "Tusk Belt", true)
	item(3003, "Hide Scrap", true)
	WOW.rewardData[92069] = true
	T.ShowPage(ns)
	local B = ns.F.pageBlocks
	T.eq(B.title:GetText(), "Claws That Rend, Tusks that Gore")
	-- the objective, drawn as the drop cap
	T.eq(B.cap:GetText() .. B.capLines[1]:GetText(), "Gather claws and tusks.")
	T.eq(B.objective:IsShown(), false)
	T.eq(paras(ns), "One. | Two. | Three.")
	T.eq(cells(ns), "Claw Gloves, Tusk Belt, Hide Scrap")
	-- the labels as written (round 44 part 3): how many to choose from, then what you always get
	local caps = {}
	for _, l in ipairs(B.caps) do
		if l:IsShown() then
			caps[#caps + 1] = l:GetText()
		end
	end
	T.eq(table.concat(caps, " | "), "Choose 1 of 2 | Also")
	-- XP and money as medallions in a row under the heading, no plates
	local medals = {}
	for _, m in ipairs(B.medals) do
		if m:IsShown() then
			medals[#medals + 1] = m.text:GetText()
		end
	end
	T.eq(table.concat(medals, " | "), ns.Logic.Fmt(12400) .. " | 1g 23s 45c", "XP then money")
	local k, RW = ns.Layout.k, ns.Layout.rw
	local hl, ht = WOW.AbsRect(B.heads[2])
	local m1l, m1t, m1r, m1b = WOW.AbsRect(B.medals[1])
	local m2l = WOW.AbsRect(B.medals[2])
	T.near((m1l - hl) / k, RW.medal.left, 0.01, "the first medallion's line starts under the heading")
	T.near((m1t - m1b) / k, RW.medal.d, 0.01, "a medallion's size")
	local _, _, f1r = WOW.AbsRect(B.medals[1].text)
	T.near((m2l - f1r) / k, RW.medal.wide, 0.01, "money right of XP's figure, the widest gap: there is room")
	T.eq(B.medals[1]:IsMouseEnabled(), false, "XP has no tooltip")
	-- the choices in one box, its edge flush with the heading, two columns of slots inside it
	local g = B.groups[1].back
	local ol, ot = WOW.AbsRect(g[1])
	local _, _, or_ = WOW.AbsRect(g[3])
	T.near((ol - hl) / k, 0, 0.01, "the box's edge flush with the heading")
	T.near((or_ - ol) / k, ns.Layout.ps.contentW, 0.01, "the page's width")
	T.near((m1b - ot) / k, RW.medal.mb, 0.01, "under the medallions")
	local G, c1, c2, c3 = RW.group, B.slots[1], B.slots[2], B.slots[3]
	local inside = ns.Layout.ps.contentW - 2 * G.side
	local l1, t1, r1, b1 = WOW.AbsRect(c1)
	local l2, t2 = WOW.AbsRect(c2)
	T.near((l1 - ol) / k, G.side, 0.01, "room at the box's side")
	T.near(t1, t2, 0.01, "two columns")
	T.near((l2 - l1) / k, (inside + G.gx) / 2, 0.01, "a column and its gap across")
	T.near((r1 - l1) / k, (inside - G.gx) / 2, 0.01, "a column's width")
	T.near((t1 - b1) / k, RW.slot.h, 0.01, "a slot's height")
	local qi = ns.C.qualityInk[3]
	T.same({ c1.name:GetTextColor() }, { qi[1], qi[2], qi[3], 1 }, "the name in quality ink")
	T.eq(c1.glow:IsShown(), false, "no glow on the parchment")
	-- the fixed item under the box, alone, so the page's full width
	local l3, _, r3 = WOW.AbsRect(c3)
	T.near((l3 - hl) / k, 0, 0.01, "fixed items at the heading's edge")
	T.near((r3 - l3) / k, ns.Layout.ps.contentW, 0.01, "a lone fixed item the full width")
	-- goals in the game's wording: "name: have/need", finished ones dimmed and "(Complete)"
	T.ok(B.goals[1]:IsShown() and B.goals[1].text:GetText():match(": %d+/%d+"), "goal text")
	-- scroll: a longer text overflows the page (it has the whole panel since 17 Dec 2026, so the three short
	-- paragraphs fit); a new selection goes back to the top
	Q.desc = Q.desc .. "\n\n" .. string.rep("Four, and a good deal more. ", 40)
	ns.Snapshot.Details.cache[92069] = nil -- read again
	ns.RenderPage(true)
	T.ok(ns.F.pageHeight > ns.Layout.ps.h, "overflows")
	ns.ScrollPage(100)
	T.ok(ns.S.pageOff > 0)
	T.ok(ns.F.pageThumb:IsShown())
	-- the thumb drags (ns.ThumbDrag): the page follows the pointer directly, clamped
	local grip = ns.F.pageGrip
	T.ok(ns.F.pageThumb.grip == grip and grip:IsShown() and grip:IsMouseEnabled(), "a grip over the thumb")
	T.eq(grip:GetFrameLevel(), ns.F.pageArea:GetFrameLevel() + 4, "above the page's links")
	local H, total = ns.Layout.ps.h, ns.F.pageHeight
	local th = math.max(ns.Layout.thumb.minH, H * H / total)
	local scale = ns.F.pageArea:GetEffectiveScale()
	local off0 = ns.S.pageOff
	WOW.cursorY = 1000
	WOW.RunScript(grip, "OnMouseDown", "LeftButton")
	WOW.cursorY = 1000 - ns.U(5) * scale
	WOW.NextFrame()
	T.near(ns.S.pageOff, math.min(total - H, off0 + 5 * (total - H) / (H - th)), 0.001, "5 down the track")
	WOW.cursorY = -100000
	WOW.NextFrame()
	T.near(ns.S.pageOff, total - H, 0.001, "clamped at the end")
	WOW.RunScript(grip, "OnMouseUp", "LeftButton")
	WOW.cursorY = 1000
	WOW.NextFrame()
	T.near(ns.S.pageOff, total - H, 0.001, "released")
	ns.SelectQuest(6804)
	T.eq(ns.S.pageOff, 0, "page scroll resets on a new selection")
end)

T.test("reputation: one medallion however many factions; the biggest gain, a count, every faction in its tooltip", function()
	local ns = setup({ money = 21000, rep = true })
	T.FakeQuestie({ extra = { [ID] = { reputationReward = { { 21, 500 }, { 577, 125 }, { 369, 125 }, { 470, 125 },
		{ 87, -250 } } }, [7261] = { reputationReward = { { 21, -75 } } } } })
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local shown = {}
	for _, m in ipairs(ns.F.pageBlocks.medals) do
		if m:IsShown() then
			shown[#shown + 1] = m
		end
	end
	T.eq(#shown, 3, "XP, money and ONE for reputation")
	local rep = shown[3]
	T.eq(rep.text:GetText(), "+500", "the biggest gain")
	T.ok(rep.badge:IsShown() and rep.count:GetText() == "5", "the count on its badge")
	T.eq(rep.icon:GetTexture(), "Interface\\Icons\\Achievement_Reputation_01", "the handshake, as the chain panel's REP")
	-- the count's disc: 16 across, centred 1 in and 2 up from the ring's lower right, the count white and outlined
	local k, M = ns.Layout.k, ns.Layout.rw.medal
	local bl, bt, br, bb = WOW.AbsRect(rep.badge)
	local _, _, rr, rb = WOW.AbsRect(rep.ring)
	T.near((br - bl) / k, M.badge, 0.01, "the disc's size")
	T.near(((bl + br) / 2 - rr) / k, -M.bx, 0.01, "1 in from the ring's right")
	T.near(((bt + bb) / 2 - rb) / k, M.by, 0.01, "2 up from its foot")
	local cr, cg, cb = rep.count:GetTextColor()
	T.same({ cr, cg, cb }, { 1, 1, 1 }, "white")
	T.eq(select(3, rep.count:GetFont()), "OUTLINE", "the game's black outline")
	local cl, ct, cr2, cb2 = WOW.AbsRect(rep.count)
	T.near(((cl + cr2) / 2 - (bl + br) / 2) / k, M.nx[5], 0.01, "the 5 nudged to the disc's centre (measured in game)")
	T.near(((ct + cb2) / 2 - (bt + bb) / 2) / k, M.ny, 0.01, "and down, as every digit")
	T.ok(rep:IsMouseEnabled(), "a tooltip")
	WOW.RunScript(rep, "OnEnter")
	local lines = WOW.tooltip.lines
	T.eq(#lines, 6, "a title and a line a faction")
	T.eq(lines[2].right, "+500")
	T.eq(lines[6].right, "-250", "a loss")
	WOW.RunScript(rep, "OnLeave")
	-- one faction: its own figure, no badge
	WOW.rewardData[7261] = true
	ns.SelectQuest(7261)
	shown = {}
	for _, m in ipairs(ns.F.pageBlocks.medals) do
		if m:IsShown() then
			shown[#shown + 1] = m
		end
	end
	T.eq(shown[#shown].text:GetText(), "-75")
	T.ok(not shown[#shown].badge:IsShown(), "no count for one faction")
end)

T.test("medallions: each in a seat with a line of its colour (round 63), the money's by its largest coin", function()
	local ns = setup({ money = 21000, rep = true })
	T.FakeQuestie({ extra = { [ID] = { reputationReward = { { 21, 500 } } } } })
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local k, M, line = ns.Layout.k, ns.Layout.rw.medal, ns.C.rwMedal
	local function drawn()
		local out = {}
		for _, m in ipairs(ns.F.pageBlocks.medals) do
			if m:IsShown() then
				out[#out + 1] = m
			end
		end
		return out
	end
	local function colour(m)
		local r, g, b = m.seat:GetVertexColor()
		return { r, g, b }
	end
	local xp, money, rep = unpack(drawn())
	T.same(colour(xp), line.xp, "XP's violet")
	T.same(colour(money), line.coin[1], "2g: gold")
	T.same(colour(rep), line.rep, "reputation's blue")
	T.eq(xp.icon._calls.SetTexCoord[3], M.xpCrop[3], "the XP icon's own grey edge cut off")
	T.eq(money.icon._calls.SetTexCoord[3], 0, "a coin whole")
	for i, m in ipairs({ xp, money, rep }) do
		local sl, st, sr, sb = WOW.AbsRect(m.seat)
		local rl, rt, rr, rb = WOW.AbsRect(m.ring)
		T.near((sr - sl) / k, M.seat, 0.01, "the seat's size " .. i)
		T.near((sl + sr) / 2, (rl + rr) / 2, 0.01, "round the ring's middle " .. i)
		T.near((st + sb) / 2, (rt + rb) / 2, 0.01, "and level with it " .. i)
		T.eq(m.seat:GetDrawLayer(), "BACKGROUND", "under the picture and the ring " .. i)
	end
	-- the same pooled medallions refilled for other quests: silver, copper
	for i, id in ipairs({ 7261, 92069 }) do
		WOW.quests[id].money, WOW.rewardData[id] = i == 1 and 4500 or 75, true
		ns.SelectQuest(id)
		for _, m in ipairs(drawn()) do
			local tex = m.icon:GetTexture()
			if tex:find("Coin") then
				money = m
			end
			T.eq(m.icon._calls.SetTexCoord[3], tex:find("XP_Icon") and M.xpCrop[3] or 0, "the crop goes with the XP icon")
		end
		T.same(colour(money), line.coin[i + 1], i == 1 and "45s: silver" or "75c: copper")
	end
end)

T.test("Reward icon size: 90% as it comes; those there already follow it, on the page and pinned; the figure and the count stay", function()
	local ns = setup({ money = 21000, rep = true })
	T.FakeQuestie({ extra = { [ID] = { reputationReward = { { 21, 500 }, { 577, 125 } } } } })
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local F, k, M = ns.F, ns.Layout.k, ns.Layout.rw.medal
	local function across(t)
		local l, _, r = WOW.AbsRect(t)
		return (r - l) / k
	end
	local function drawn(list)
		local out = {}
		for _, m in ipairs(list) do
			out[#out + 1] = m:IsShown() and m or nil
		end
		return out
	end
	local function check(list, size, what)
		local all = drawn(list)
		T.eq(#all, 3, what .. ": XP, coins, reputation")
		for i, m in ipairs(all) do
			what = what .. " " .. i
			T.near(across(m), 24 * size, 0.01, what .. ": its own size")
			T.near(across(m.ring), 24 * size, 0.01, what .. ": the ring")
			T.near(across(m.icon), 15.84 * size, 0.01, what .. ": its picture")
			T.near(across(m.seat), 36 * size, 0.01, what .. ": its seat")
			T.eq(select(2, m.text:GetFont()), M.fig * k, what .. ": the figure as it was")
			T.near(m.wide, 24 * size + M.gap + m.text:GetStringWidth() / k, 0.01, what .. ": the room it takes")
			T.near(across(m.badge), 16, 0.01, what .. ": the count's disc as it was")
			local _, _, _, foot = WOW.AbsRect(m.ring)
			local _, t, _, b = WOW.AbsRect(m.badge)
			T.near(((t + b) / 2 - foot) / k, 2 * size, 0.01, what .. ": as far up the ring")
		end
		return all
	end
	local first = check(F.pageBlocks.medals, 0.9, "as it comes")[1]
	ns.KeepSettings({ medalSize = 120 })
	T.eq(CleanQuestLogDB.medalSize, 120, "saved")
	T.eq(check(F.pageBlocks.medals, 1.2, "at 120")[1], first, "the same ones")
	local at, head = WOW.AbsRect(first.seat), WOW.AbsRect(F.pageBlocks.heads[2])
	T.near((at - head) / k + (36 / 2 - 24 / 2 - 2.4) * 1.2, 0.8, 0.01, "its line still starts under the heading's first letter")
	ns.Layout.rw.pin.share = 0.5 -- room for the pin again
	ns.RenderPage()
	check(F.rwPin.B.medals, 1.2, "pinned")
	local high = F.rwPin:GetHeight()
	ns.KeepSettings({ medalSize = 70 })
	check(F.rwPin.B.medals, 0.7, "pinned at 70")
	T.ok(F.rwPin:GetHeight() < high, "the bar lower, the text the room")
	ns.KeepSettings({ medalSize = 90 })
	T.eq(CleanQuestLogDB.medalSize, nil, "as it comes: nothing saved")
	check(F.rwPin.B.medals, 0.9, "back")
end)
T.catches('L.SetMedalSize(ns.Setting("medalSize"))', "L.SetMedalSize(90)")
T.catches("if m.d == M.d then", "if m.d then")

T.test("the reputation medallion: off by default (the user, 17 Dec 2026), turned on and off, saved, in the flow and the pin",
	function()
	local ns = setup({ money = 21000 })
	T.FakeQuestie({ extra = { [ID] = { reputationReward = { { 21, 500 }, { 577, 125 } } } } })
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local function medals(list)
		local out = {}
		for _, m in ipairs(list) do
			if m:IsShown() then
				out[#out + 1] = m.rep and "rep" or "other"
			end
		end
		return table.concat(out, " ")
	end
	T.eq(ns.Setting("repMedal"), false, "off by default")
	T.eq(medals(ns.F.pageBlocks.medals), "other other", "XP and money only")
	ns.KeepSettings({ repMedal = true })
	T.eq(CleanQuestLogDB.repMedal, true, "on saved")
	T.eq(medals(ns.F.pageBlocks.medals), "other other rep", "XP, money, reputation")
	ns.KeepSettings({ repMedal = false })
	T.eq(CleanQuestLogDB.repMedal, false, "saved")
	T.eq(medals(ns.F.pageBlocks.medals), "other other", "gone from the flow")
	ns.Layout.rw.pin.share = 0.5 -- room for the pin again
	ns.RenderPage()
	T.eq(medals(ns.F.rwPin.B.medals), "other other", "and from the pinned block")
	ns.KeepSettings({ repMedal = true })
	T.eq(medals(ns.F.rwPin.B.medals), "other other rep", "back")
	-- only true is kept: unset is off, anything else is dropped at load (an old save's false, or none: off)
	T.Load({ db = { repMedal = "no" } })
	T.eq(CleanQuestLogDB.repMedal, nil, "a stray value dropped")
	T.Load({ db = { repMedal = false } })
	T.eq(CleanQuestLogDB.repMedal, nil, "an old off: unset, still off")
	T.Load({ db = { repMedal = true } })
	T.eq(CleanQuestLogDB.repMedal, true, "on kept")
end)

T.test("reputation: a header-only faction (the Alliance's share) left out; a tooltip open over a medallion follows it",
	function()
	local ns = setup({ money = 21000, rep = true })
	T.FakeQuestie({ extra = { [ID] = { reputationReward = { { 72, 250 }, { 469, 250 } } },
		[7261] = { reputationReward = { { 72, 100 }, { 47, 50 } } } } })
	WOW.rewardData[ID], WOW.rewardData[7261] = true, true
	C_Reputation.GetFactionDataByID = function(id)
		return { isHeader = id == 469, reaction = 5 }
	end
	T.ShowPage(ns)
	local rep
	for _, m in ipairs(ns.F.pageBlocks.medals) do
		if m:IsShown() and m.rep then
			rep = m
		end
	end
	T.eq(#rep.rep, 1, "the Alliance header left out")
	T.ok(not rep.badge:IsShown(), "one faction: no count")
	WOW.RunScript(rep, "OnEnter")
	T.eq(#WOW.tooltip.lines, 2, "the title and one faction")
	-- the page re-drawn for another quest under the mouse: a pooled medallion's open tooltip is redrawn with it
	ns.SelectQuest(7261)
	local owner = GameTooltip._owner
	if owner and owner:IsShown() and owner.rep then
		T.eq(#WOW.tooltip.lines, 1 + #owner.rep, "the tooltip follows what the medallion shows now")
	else
		T.ok(not GameTooltip:IsShown(), "or it is shut")
	end
end)

T.test("a reward's tooltip is the item's own, so other add-ons price that item, not the selected quest's", function()
	local ns = setup({ choices = { 3001 }, rewards = { 3002 }, sel = ID })
	item(3001, "Claw Gloves", true)
	item(3002, "Tusk Belt", true)
	WOW.rewardData[ID] = true
	local asked = {}
	hooksecurefunc(GameTooltip, "SetItemByID", function(_, id)
		asked[#asked + 1] = id
	end)
	GameTooltip.SetQuestLogItem = function()
		error("the quest log's")
	end
	T.ShowPage(ns)
	for i, slot in ipairs({ ns.F.pageBlocks.slots[1], ns.F.pageBlocks.slots[2] }) do
		WOW.RunScript(slot, "OnEnter")
		T.eq(asked[i], slot.item.itemID)
		T.eq(WOW.tooltip.lines[1].text, slot.item.name)
	end
	T.eq(#asked, 2, "a choice and what everyone gets")
end)
T.catches("\tif it.itemID then\n\t\tok = pcall(GameTooltip.SetItemByID", "\tif it.itemID and not inPlace(it, quest) then\n\t\tok = pcall(GameTooltip.SetItemByID")

T.test("an item tooltip the game leaves empty falls back to the item's name in its quality colour", function()
	local ns = setup({ choices = { 3001 }, rewards = { 3002 }, sel = ID })
	item(3001, "Claw Gloves", true)
	item(3002, "Tusk Belt", true)
	WOW.rewardData[ID] = true
	GameTooltip.SetQuestLogItem = function()
		WOW.tooltip.lines = {}
	end
	GameTooltip.SetItemByID = GameTooltip.SetQuestLogItem
	T.ShowPage(ns)
	local ink = ns.F.pageBlocks.slots[1]
	WOW.RunScript(ink, "OnEnter")
	T.eq(WOW.tooltip.lines[1] and WOW.tooltip.lines[1].text, ink.item.name, "the name, not an empty tooltip")
	T.ok(GameTooltip:IsShown())
	WOW.RunScript(ink, "OnLeave")
end)

T.test("the page's reward items take the game's modified click (Shift links, Ctrl tries on); right-click still goes Back", function()
	local got = {}
	HandleModifiedItemClick = function(link)
		got[#got + 1] = link
		return false
	end
	local ok, err = pcall(function()
		local ns = setup({ choices = { 3001 }, rewards = { 3002 }, sel = ID })
		item(3001, "Claw Gloves", true)
		item(3002, "Tusk Belt", true)
		WOW.rewardData[ID] = true
		T.ShowPage(ns)
		ns.PickQuest(ID)
		T.eq(ns.SwapView(), "page")
		local ink = ns.F.pageBlocks.slots[1]
		T.ok(ink:IsShown() and ink.item, "a reward row")
		WOW.RunScript(ink, "OnClick", "LeftButton")
		T.same(got, { "item:" .. ink.item.itemID }, "the game's own handler with the item's link (it does nothing unmodified)")
		T.eq(ns.SwapView(), "page", "a left click stays on the page")
		local pin = ns.PageKit.MAKE.rwIcons(ns.F.pageContent) -- the pinned block's icon (its placing: test_looks)
		pin.item = { itemID = 3002 }
		WOW.RunScript(pin, "OnClick", "LeftButton")
		T.eq(got[2], "item:3002", "the pinned strip's icons too")
		WOW.mouseOver[ink] = true
		WOW.RunScript(ink, "OnMouseDown", "RightButton")
		WOW.RunScript(ink, "OnMouseUp", "RightButton")
		WOW.mouseOver[ink] = nil
		T.eq(ns.SwapView(), "list", "a right-click on it goes Back")
		T.eq(#got, 2, "and links nothing")
	end)
	HandleModifiedItemClick = nil
	assert(ok, err)
end)

T.test("combat: a quest first opened shows what the log gives, caches nothing, reads the rest afterwards", function()
	local ns, q = setup({ sel = 7261 })
	T.FakeQuestie()
	q.choices = { 3001 }
	item(3001, "Shadowforge Blade", true)
	WOW.rewardData[ID] = true
	WOW.rewardData[6804] = true
	WOW.quests[6804].desc = "The water is poisoned."
	T.ShowPage(ns)
	ns.SelectQuest(6804) -- cache 6804 before combat
	ns.SelectQuest(7261)
	WOW.EnterCombat()
	ns.SelectQuest(ID) -- would error in the stub if it selected in lockdown
	local B = ns.F.pageBlocks
	T.eq(B.title:GetText(), "Flint Shadowmore")
	T.eq(T.StateWord(B.levelState), "Complete", "the line under the title from the log")
	T.ok(B.levelIcon:IsShown(), "its kind's icon too")
	T.eq(cells(ns), "", "no rewards yet")
	T.eq(paras(ns), "", "no text yet")
	T.eq(ns.Snapshot.Details.cache[ID], nil, "nothing cached")
	WOW.Advance(0.1)
	T.ok(not ns.F.share:IsEnabled() and not ns.F.abandon:IsEnabled(), "Share and Abandon greyed")
	ns.SelectQuest(6804)
	T.ok(ns.Snapshot.Details.cache[6804] ~= nil)
	T.eq(paras(ns), "The water is poisoned.", "a cached quest shows everything in combat")
	ns.SelectQuest(ID)
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(cells(ns), "Shadowforge Blade", "rewards after combat")
	T.eq(paras(ns), "Flint Shadowmore leads the Shadowforge. | Kill him.", "text after combat")
	T.ok(ns.Snapshot.Details.cache[ID] ~= nil)
end)

-- Choices the game leaves out (this client, 22 Dec 2026, docs/agents/quirks/quests.md): q.choices is the game's list; Questie's
-- items are 3001 up, all for ID. fake: T.FakeQuestie's options besides them.
local function short(opts, names, fake)
	local rows = {}
	for i, name in ipairs(names) do
		item(3000 + i, name, opts.cached)
		rows[3000 + i] = { questRewards = { ID } }
	end
	fake = fake or {}
	fake.items = rows
	T.FakeQuestie(fake)
	WOW.rewardData[ID] = true
	local ns = setup(opts)
	T.ShowPage(ns)
	return ns, ns.Snapshot.Details
end

local function choose(ns)
	local fs = ns.F.pageBlocks.caps[1]
	return fs and fs:IsShown() and fs:GetText() or ""
end

T.test("the game lists no choices, Questie knows four: not kept as none; the page offers all four", function()
	C_PlayerInfo = { CanUseItem = function(id)
		return id ~= 3002
	end }
	local ns, D = short({}, { "Manacle Cuffs", "Whipping Belt", "Boots of Requite", "Spare Bracers" })
	T.eq(D.cache[ID], nil, "an unchecked list isn't kept")
	WOW.Advance(0.3)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt, Boots of Requite, Spare Bracers", "every choice")
	T.eq(choose(ns), "Choose 1 of 4")
	T.ok(D.cache[ID] and D.cache[ID].final, "checked: kept")
	T.eq(D.cache[ID].choices[1].usable, true)
	T.eq(D.cache[ID].choices[2].usable, false, "one the character can't use")
	local it = ns.Questie.PanelItems(ID)
	T.eq(#it.items .. " " .. it.nChoice .. " " .. tostring(it.guess), "4 0 true", "the chain's panel: one or more of them, as before the page was opened")
end)
-- the game's short list of choices shown as the whole
T.catches("not listed[item] and { id = item, count = 1 } or nil", "nil")
-- choices kept before Questie could check them
T.catches("nil and not e.unchecked", "nil")
-- the chain surer of Questie's word once the page has been open
T.catches("return shown(items, e.likely and 0 or #e.choices, e.likely)", "return shown(items, #e.choices)")

T.test("the game lists some of the choices: the page offers them all, the game's first, none twice", function()
	local ns, D = short({ choices = { 3003 } }, { "Manacle Cuffs", "Whipping Belt", "Boots of Requite" })
	WOW.Advance(0.3)
	T.eq(cells(ns), "Boots of Requite, Manacle Cuffs, Whipping Belt")
	T.eq(choose(ns), "Choose 1 of 3", "not one item you always get")
	T.eq(D.cache[ID].choices[1].index, 1, "the game's own keeps its index")
	T.eq(D.cache[ID].choices[2].index, nil)
end)

T.test("a fixed reward the game lists is no choice; one stray item of Questie's isn't shown", function()
	local ns, D = short({ rewards = { 3001 } }, { "Runed Ring", "Old Ring" })
	WOW.Advance(0.3)
	T.eq(cells(ns), "Runed Ring")
	T.eq(choose(ns), "")
	T.ok(D.cache[ID] and #D.cache[ID].choices == 0, "kept as the game has it")
	local it = ns.Questie.PanelItems(ID)
	T.eq(#it.items .. " " .. tostring(it.guess), "2 true", "the chain's panel: a guess, the page opened or not")
end)
T.catches("e.final and not (e.again or e.stray) then", "e.final and not e.again then")
-- a stray item of Questie's shown as a reward
T.catches("local choices = game and out.n + #more > 1", "local choices = game and #more > 0")

T.test("a quest Questie knows no items of: the choices the game said before are on the page, though it leaves them out now", function()
	for i, name in ipairs({ "Wild Wristguards", "Wild Cord", "A Letter" }) do
		item(3000 + i, name, true)
	end
	T.FakeQuestie({ items = { [1] = { questRewards = { 1 } } } })
	WOW.rewardData[ID] = true
	local ns = setup({ rewards = { 3003 }, db = { questGives = { made = "1.16.1 65000", lists = { [ID] = "2:3001x1,3002x1,3003x1" } } } })
	T.ShowPage(ns)
	WOW.Advance(0.3)
	T.eq(choose(ns), "Choose 1 of 2")
	T.eq(cells(ns), "Wild Wristguards, Wild Cord, A Letter")
	ns.db.questGives.lists[ID] = "1:3002"
	WOW.QuestData(ID)
	ns.Hide()
	T.ShowPage(ns)
	T.eq(cells(ns), "Wild Cord, A Letter", "one alone too: the game said it, not Questie")
end)
-- the page goes by what the game lists now
T.catches("for i = 1, gives and gives.n or 0 do", "for i = 1, 0 do")

T.test("our own list has the quest: all its choices at once, with no Questie or one still loading, and nothing of Questie's beside them", function()
	for i, name in ipairs({ "Sharp Arrow", "Heavy Shot", "A Letter", "Craftsman's Writ" }) do
		item(3000 + i, name, true)
	end
	WOW.rewardData[ID] = true
	local LIST = " " .. ID .. "=2:3001x200,3002x200,3003"
	local function page(what, opts)
		local ns = setup(opts)
		if opts.read then -- Questie's items, before the page opens
			ns.Questie.ItemsFor(ID)
			WOW.Advance(1)
			T.eq(#ns.Questie.ItemsFor(ID), 2, "fixture: they are read")
		end
		T.ShowPage(ns)
		T.eq(cells(ns), "Sharp Arrow, Heavy Shot, A Letter", what)
		T.eq(choose(ns), "Choose 1 of 2", what)
		local e = ns.Snapshot.Details.cache[ID]
		T.ok(e and e.final, what .. ": nothing to wait for")
		T.eq(e.choices[1].count .. " " .. e.choices[2].count, "200 200", what .. ": how many of each")
	end
	page("no Questie, none listed", { rewards = { 3003 }, list = LIST })
	page("no Questie, the second of them listed", { choices = { { 3002, 200 } }, rewards = { 3003 }, list = LIST })
	T.FakeQuestie({ ready = false })
	page("Questie loading", { rewards = { 3003 }, list = LIST })
	T.FakeQuestie({ items = { [3001] = { questRewards = { ID } }, [3004] = { questRewards = { ID } } } })
	page("Questie has another", { rewards = { 3003 }, list = LIST, read = true })
end)
-- a list of ours waits for Questie, or takes what it has besides
T.catches("\tif game and game.whole then\n\t\treturn game, false\n\tend\n", "")
-- one of each, whatever the amount
T.catches("texture = icon, count = it.count, quality = quality,\n", "texture = icon, count = 1, quality = quality,\n")
-- those left out come last, whatever their place
T.catches("math.min(i, #e.choices + 1)", "#e.choices + 1")

T.test("accepting a quest brings the choices back at new places in the game's list: the open page has them at once, each with its own tooltip", function()
	for i, name in ipairs({ "Manacle Cuffs", "Whipping Belt", "Boots of Requite", "Spare Bracers" }) do
		item(3000 + i, name, true)
	end
	T.FakeQuestie({ items = { [1] = { questRewards = { 1 } } } })
	WOW.rewardData[ID] = true
	local function places(ns)
		local t = {}
		for i, it in ipairs(ns.Snapshot.Details.Get(ID).choices) do
			t[i] = it.index or "-"
		end
		return table.concat(t, " ")
	end
	GameTooltip.SetItemByID = function() -- the item's own left empty: the quest log's is asked for
		WOW.tooltip.lines = {}
	end
	local function hover(ns) -- the belt
		for _, slot in ipairs(ns.F.pageBlocks.slots) do
			if slot:IsShown() and slot.item.itemID == 3002 then
				WOW.RunScript(slot, "OnEnter")
				return WOW.tooltip.lines[1].text
			end
		end
	end
	for _, c in ipairs({
		-- our list, what is on the page while the game leaves two out, their places in the game's list
		{ "", "Whipping Belt, Spare Bracers", "1 2" },
		{ " " .. ID .. "=4:3001,3002,3003,3004", "Manacle Cuffs, Whipping Belt, Boots of Requite, Spare Bracers", "- 1 - 2" },
	}) do
		for _, fight in ipairs({ false, true }) do
			local ns, q = setup({ choices = { 3002, 3004 }, list = c[1] })
			T.ShowPage(ns)
			WOW.Advance(1)
			T.eq(cells(ns), c[2])
			T.eq(places(ns), c[3])
			T.eq(hover(ns), "choice1", "the quest log's own tooltip")
			if fight then
				WOW.EnterCombat()
			end
			q.choices = { 3001, 3002, 3003, 3004 }
			WOW.Fire("QUEST_ACCEPTED", 1)
			WOW.NextFrame()
			if fight then
				T.eq(cells(ns), c[2], "as it was till the fight ends")
				T.eq(hover(ns), "Whipping Belt", "its name: another is at its place in the game's list now")
				WOW.LeaveCombat()
				WOW.NextFrame()
			end
			T.eq(cells(ns), "Manacle Cuffs, Whipping Belt, Boots of Requite, Spare Bracers")
			T.eq(places(ns), "1 2 3 4")
			T.eq(hover(ns), "choice2")
		end
	end
end)
T.catches('ns.On("QUEST_ACCEPTED", readAgain)\n', "")
-- ... never, when it was in a fight
T.catches("\tif late then\n\t\treadAgain()\n", "\tif false then\n")
-- the tooltip of what is at its old place now
T.catches("ns.Public((select(6, getter(it.index, quest)))) == it.itemID", "getter ~= nil")
T.catches("if not ok and inPlace(it, quest) then", "if false then")

T.test("our own list has one item to choose: you get it, as the game's own log says", function()
	item(3001, "Runed Ring", true)
	WOW.rewardData[ID] = true
	local ns = setup({ list = " " .. ID .. "=1:3001" })
	T.ShowPage(ns)
	T.eq(cells(ns), "Runed Ring")
	T.eq(choose(ns), "")
end)
T.catches("for i = 1, gives and gives.n or 0 do", "for i = 1, gives and gives.n > 1 and gives.n or 0 do")

T.test("Questie still loading: the list isn't kept; once it is ready the page fills in by itself", function()
	local ns, D = short({}, { "Manacle Cuffs", "Whipping Belt" }, { ready = false })
	WOW.Advance(1)
	T.eq(cells(ns), "", "nothing to go by yet")
	T.eq(D.cache[ID], nil, "not kept")
	T.QuestieReady()
	T.eq(cells(ns), "", "its items are read a few a frame")
	WOW.Advance(0.5)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt")
	T.ok(D.cache[ID] and D.cache[ID].final)
end)

-- the page doesn't hear that Questie's items are read
T.catches("parts.page or Snap.Details.ItemsKnown() or nil", "parts.page")

T.test("Questie's items not to be had after all: the page stops waiting and keeps the game's own list", function()
	T.ExpectErrors() -- the reading of the items, kept as "item index"
	local ns, D = short({}, { "Manacle Cuffs", "Whipping Belt" }, { ready = false })
	local items = ns.Questie.Lib().Item
	items.GetAllIds = function()
		return { {}, {} } -- no numbers: the second can't be written down
	end
	items.Get = function()
		return { ID }
	end
	T.QuestieReady()
	WOW.Advance(0.5)
	T.eq(ns.Questie.ItemsState(), "none")
	T.ok(D.cache[ID] and D.cache[ID].final, "kept: there is nothing to wait for")
end)
-- the page waits for ever for items that failed to read
T.catches('index.state, index.ids = "none", nil\n\t\t\tspec.told()', 'index.state, index.ids = "none", nil')

T.test("a choice from Questie the client has no name for yet: asked for, and shown once it comes", function()
	local ns, D = short({ cached = false }, { "Manacle Cuffs", "Whipping Belt" })
	WOW.Advance(0.3)
	T.eq(choose(ns), "Choose 1 of 2")
	T.eq(D.cache[ID], nil, "unnamed: not kept")
	WOW.LoadItem(3001)
	WOW.LoadItem(3002)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt")
	T.ok(D.cache[ID] and D.cache[ID].final)
end)

-- No Questie: the game's list is all there is, so each opening must ask it again.
T.test("each opening reads afresh: choices the game lists later are shown, by another quest or the window", function()
	local ns, q = setup({})
	item(3001, "Manacle Cuffs")
	item(3002, "Whipping Belt")
	item(3003, "Boots of Requite")
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	T.eq(cells(ns), "", "the game lists none yet")
	T.ok(D.cache[ID] and D.cache[ID].final)
	q.choices = { 3001, 3002 }
	ns.SelectQuest(6804)
	ns.SelectQuest(ID)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt", "listed since: another quest and back")
	q.choices = { 3001, 3002, 3003 }
	ns.Hide()
	T.ShowPage(ns)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt, Boots of Requite", "listed since: the window shut and opened")
	T.eq(D.cache[ID] and #D.cache[ID].choices, 3)
end)
-- a page opening shows the kept rewards unread
T.catches("ns.InCombat() and (kept or D.last[id])", "kept or ns.InCombat() and D.last[id]")

T.test("an opening after the client let the items' names go keeps them; a longer list without names is asked for",
	function()
	local ns, q = setup({ choices = { 3001 } })
	item(3001, "Manacle Cuffs")
	item(3002, "Whipping Belt", false)
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	local req = WOW.loadRequests[ID]
	WOW.items[3001].cached = false
	ns.Hide()
	T.ShowPage(ns)
	T.eq(cells(ns), "Manacle Cuffs", "the name stays")
	T.ok(D.cache[ID] and D.cache[ID].final, "still kept")
	T.eq(WOW.loadRequests[ID], req, "no request for nothing new")
	q.choices = { 3001, 3002 }
	ns.Hide()
	T.ShowPage(ns)
	T.eq(D.cache[ID], nil, "a longer list, unnamed: provisional")
	WOW.LoadItem(3001)
	WOW.LoadItem(3002)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt")
	T.ok(D.cache[ID] and D.cache[ID].final)
end)
-- an opening loses the names the client let go
T.catches("kept and #e.choices + #e.rewards <= #kept.choices + #kept.rewards", "false")

T.test("a quest's items come after its data: the page isn't final till all are in, and more that comes later is shown", function()
	local ns, q = setup({ rewards = { 3003 } })
	item(3001, "Manacle Cuffs")
	item(3002, "Whipping Belt")
	item(3003, "Boots of Requite", false)
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	WOW.Fire("QUEST_DATA_LOAD_RESULT", ID, true)
	WOW.rewardData[ID] = true
	WOW.LoadItem(3003)
	WOW.NextFrame()
	T.eq(D.cache[ID], nil, "its choices may be a frame away")
	q.choices = { 3001 }
	WOW.Advance(0.2)
	T.eq(cells(ns), "Manacle Cuffs, Boots of Requite")
	T.ok(D.cache[ID] and D.cache[ID].final)
	q.choices = { 3001, 3002 }
	WOW.QuestData(ID)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt, Boots of Requite", "more, though the page was final")
	local drawn, was = 0, ns.RenderPage
	ns.RenderPage = function(...)
		drawn = drawn + 1
		return was(...)
	end
	WOW.QuestData(ID)
	T.eq(drawn, 0, "the same again")
	WOW.items[3001].cached = false
	WOW.QuestData(ID)
	WOW.Advance(3.1)
	T.eq(cells(ns), "Manacle Cuffs, Whipping Belt, Boots of Requite", "the names let go of")
	T.eq(D.cache[ID].again, nil, "looked at")
	q.choices = { 3001 }
	ns.SelectQuest(6804)
	WOW.items[3001].cached = true
	WOW.QuestData(ID)
	T.eq(ns.Questie.PanelItems(ID).nChoice, 2, "another quest's page open")
end)
T.catches("e.confirmed = ns.QuestIn(id)", "e.confirmed = HaveQuestRewardData(id)")
T.catches("\t\tD.cache[id].again = true\n", "")
T.catches("not kept or told(e) ~= told(kept)", "true")
T.catches("\t\tkept.again = nil\n", "")

T.test("a quest whose choices come from elsewhere (96414): the game never says it has its data; the page is final all the same", function()
	local ns, q = setup({})
	item(3001, "Manacle Cuffs")
	local has = HaveQuestRewardData
	HaveQuestRewardData = function(id)
		return id ~= ID and has(id)
	end
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local D = ns.Snapshot.Details
	WOW.Fire("QUEST_DATA_LOAD_RESULT", ID, true)
	WOW.Advance(0.2)
	T.eq(D.cache[ID], nil)
	q.choices = { 3001 }
	WOW.Advance(0.2)
	T.eq(cells(ns), "Manacle Cuffs")
	T.ok(D.cache[ID] and D.cache[ID].final)
	HaveQuestRewardData = has
end)
T.catches("(HaveQuestRewardData(id) or without[id] or false)", "HaveQuestRewardData(id)")

T.test("an item without its name: how many of it comes from our list; one that never gets its name is asked for once, not for ever", function()
	local ns = setup({ choices = { 3001, 3002 }, rewards = { 3003 }, list = " 6184=2:3001x5,3002,3003x20" })
	for i = 1, 3 do
		item(3000 + i, "Item " .. i, false)
	end
	WOW.rewardData[ID] = true
	T.ShowPage(ns)
	local e = ns.Snapshot.Details.Get(ID)
	T.eq(e.choices[1].count .. " " .. e.choices[2].count .. " " .. e.rewards[1].count, "5 1 20")
	ns = setup({ choices = { 3001, 3002 }, list = "" })
	WOW.rewardData[ID] = true
	WOW.LoadItem(3002)
	WOW.loadRequests = {}
	T.ShowPage(ns)
	local drawn, was = 0, ns.RenderPage
	ns.RenderPage = function(...)
		drawn = drawn + 1
		return was(...)
	end
	for _ = 1, 10 do
		WOW.Fire("QUEST_DATA_LOAD_RESULT", ID, true) -- the game's answer to each time it is asked
		WOW.Advance(4)
		if (WOW.loadRequests[ID] or 0) > 2 then
			break
		end
	end
	T.eq(WOW.loadRequests[ID], 2, "by the page and by what gives, once each")
end)
T.catches("many[it.itemID] or it.count", "it.count")
T.catches("if k.unsure and not was then", "if k.unsure then")

T.test("a goal that only repeats the objective sentence is left out; counted goals stay", function()
	local ns = setup({ sel = 6805 })
	local Q = WOW.quests[6805]
	Q.obj = "Take the powder to Ashlan Stonesmirk."
	Q.objectives = { { "Take the powder to Ashlan Stonesmirk", 1, 1 } }
	T.ShowPage(ns)
	local B = ns.F.pageBlocks
	T.ok(not (B.goals[1] and B.goals[1]:IsShown()), "no repeated goal")
	Q.objectives = { { "Stormer Heart", 2, 6 } }
	WOW.Fire("QUEST_LOG_UPDATE")
	WOW.NextFrame()
	T.eq(B.goals[1].text:GetText(), "Stormer Heart: 2/6")
	T.ok(B.goals[1]:IsShown())
end)
