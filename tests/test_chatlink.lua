-- chatlink (the user, 23 Dec 2026, docs/decisions/chat-links.md): the game's chat-link click (shift unless rebound) on any
-- quest the window names, with a chat box open, links it there and does nothing else; with none open the quest chain's names
-- open one with the link, and every other click is as it was (the list's shift-click tracks).
-- The link: the game's own for a quest in the log, else the one Questie writes on Forever. On the chain 6184 (Flint
-- Shadowmore, 6 steps, you on 3): its other steps are in Questie's data alone, not in the log.
local ME, OTHER = 6184, 6804 -- two quests of the log

-- The chat: box (one is open), put (what went into it), opened (a new one's text), held (the modifier held: its action's name).
-- GetQuestLink answers as the client does: a link for a quest in the log, else nil.
local function stubChat()
	local chat = { box = {}, put = {}, held = "CHATLINK" }
	ChatFrameUtil = {
		GetActiveWindow = function()
			return chat.box
		end,
		InsertLink = function(text)
			chat.put[#chat.put + 1] = text
			return true
		end,
		OpenChat = function(text)
			chat.opened = text
		end,
	}
	GetQuestLink = function(id)
		return WOW.quests[id] and "[game " .. id .. "]" or nil
	end
	IsModifiedClick = function(action)
		return action == chat.held
	end
	IsShiftKeyDown = function()
		return chat.held ~= nil
	end
	return chat
end

local function open(opts)
	opts = opts or {}
	T.MockLog()
	T.FakeQuestie()
	WOW.mapInfo = { [28] = { name = "Western Plaguelands" }, [16] = { name = "Azshara" } }
	local ns = T.Load({ cdb = { selected = opts.sel or ME, drawerWant = true } })
	ns.Show()
	if opts.page ~= false then
		ns.OpenSwap()
	end
	WOW.Advance(1)
	return ns, stubChat()
end

-- The link for a quest the log doesn't hold.
local function native(ns, id)
	return "|cffffff00|Hquest:" .. id .. ":0|h[" .. ns.Questie.Quest(id).name .. "]|h|r"
end

-- What went into the chat box since the last ask, and nothing more.
local function took(chat, want, what)
	T.same(chat.put, want and { want } or {}, what)
	chat.put = {}
end

-- What a new chat box opened with since the last ask.
local function opened(chat, want, what)
	T.eq(chat.opened, want, what)
	chat.opened = nil
end

-- The left button let go over `on` (a name's words) on f, the frame under them that has the mouse.
local function release(f, on, button)
	WOW.mouseOver = {}
	for _, r in ipairs(on) do
		WOW.mouseOver[r] = true
	end
	WOW.RunScript(f, "OnMouseUp", button or "LeftButton")
	WOW.mouseOver = {}
end

-- Row i of the open chain, and the index of the first row in a state.
local function step(ns, state)
	for i, r in ipairs(ns.SelectedChain().rows) do
		if r.state == state then
			return ns.F.chainRows[i], r, i
		end
	end
end

----------------------------------------
-- The link
----------------------------------------
T.test("the link: the game's for a quest in the log; else level 0 with the game's name, or Questie's; no name, no link", function()
	local ns, chat = open()
	T.eq(ns.LinkQuest(ME), true)
	took(chat, "[game 6184]", "in the log: the game's own")
	local _, done = step(ns, "done")
	T.eq(ns.LinkQuest(done.id), true)
	took(chat, native(ns, done.id), "not in the log: Questie's name")
	local title = C_QuestLog.GetTitleForQuestID
	C_QuestLog.GetTitleForQuestID = function(id)
		return id == done.id and "As the Game Has It" or title(id)
	end
	ns.LinkQuest(done.id)
	took(chat, "|cffffff00|Hquest:" .. done.id .. ":0|h[As the Game Has It]|h|r", "the game's name first")
	C_QuestLog.GetTitleForQuestID = function()
		return "" -- a client that has the quest without its words
	end
	ns.LinkQuest(done.id)
	took(chat, native(ns, done.id), "an empty one is none")
	C_QuestLog.GetTitleForQuestID = title
	T.eq(ns.LinkQuest(999999), false, "no one knows it")
	T.eq(ns.LinkClick(999999), true, "a chat-link click all the same: it does nothing else")
	T.eq(ns.LinkClick(nil), false, "on no name: not one")
	took(chat, nil, "nothing made up")
	chat.box = nil
	ns.LinkQuest(done.id)
	T.eq(chat.opened, native(ns, done.id), "no chat box (the row menu's Link in chat): a new one opens with it")
	took(chat, nil)
end)
-- a link at a level, which General and Trade strip
T.catches('"|cff%s|Hquest:%d:0|', '"|cff%s|Hquest:%d:1|')

T.test("the click: the player's own chat-link key, not Shift; a plain click with a chat box open does what it did", function()
	local ns, chat = open()
	T.eq(ns.LinkClick(ME), true)
	took(chat, "[game 6184]")
	chat.held = "DRESSUP" -- shift held, and the chat link bound to another key
	T.eq(ns.LinkClick(ME), false, "shift alone isn't it")
	chat.held = nil
	T.eq(ns.LinkClick(ME), false)
	local row, _, i = step(ns, "done")
	row:Click()
	T.eq(ns.S.panel.pick, i, "a plain click on a step: on the page")
	took(chat, nil)
end)
-- a hard-coded Shift, not the player's own key
T.catches('and IsModifiedClick("CHATLINK"', "and IsShiftKeyDown(")

----------------------------------------
-- The list
----------------------------------------
T.test("the list: a quest's row, its icon (the focused one's too) and its tick box link and do nothing else", function()
	local ns, chat = open({ page = false })
	local focus, sets = 0, 0
	C_SuperTrack = {
		GetSuperTrackedQuestID = function()
			return focus
		end,
		SetSuperTrackedQuestID = function(id)
			focus, sets = id, sets + 1
		end,
		ClearAllSuperTracked = function()
			focus, sets = 0, sets + 1
		end,
	}
	local was = ns.IsTracked(OTHER)
	local function each(what)
		local row = T.rowFor(ns, OTHER)
		for _, part in ipairs({ row, row.poi, row.box }) do
			WOW.RunScript(part, "OnClick", "LeftButton")
			took(chat, "[game 6804]", what)
			T.eq(ns.S.sel, ME, "not picked")
			T.eq(ns.IsTracked(OTHER), was, "nor tracked")
			T.eq(sets, 0, "nor focused, nor let go")
		end
	end
	each("not focused")
	focus = OTHER
	WOW.Fire("SUPER_TRACKING_CHANGED")
	each("focused")
	-- no chat box: as before
	chat.box = nil
	WOW.RunScript(T.rowFor(ns, OTHER).poi, "OnClick", "LeftButton")
	T.eq(focus, 0, "the focused quest's icon stops focusing")
	WOW.RunScript(T.rowFor(ns, OTHER).box, "OnClick", "LeftButton")
	T.eq(ns.IsTracked(OTHER), not was, "the tick box tracks or untracks")
	chat.held = "QUESTWATCHTOGGLE"
	WOW.RunScript(T.rowFor(ns, OTHER), "OnClick", "LeftButton")
	T.eq(ns.IsTracked(OTHER), was, "a shift-click on the row too")
	chat.held = "CHATLINK"
	WOW.RunScript(T.rowFor(ns, OTHER), "OnClick", "LeftButton")
	took(chat, nil)
	opened(chat, nil, "the list never opens one")
end)
-- the list's shift-click opens a chat box, not tracks
T.catches("and ns.LinkClick(r.q.id", "and ns.LinkClick(r.q.id, true")

T.test("a search's results link as the list's rows do", function()
	local ns, chat = open({ page = false })
	ns.SetSearch("poisoned")
	WOW.RunScript(T.rowFor(ns, OTHER), "OnClick", "LeftButton")
	took(chat, "[game 6804]")
	T.eq(ns.S.sel, ME, "not picked")
	T.eq(ns.S.q, "poisoned", "the search stays")
end)

----------------------------------------
-- The chain
----------------------------------------
T.test("the chain's steps: finished, yours and to come, each links and none goes to the page; no chat box: one opens with it", function()
	local ns, chat = open()
	for _, state in ipairs({ "done", "current", "next", "future" }) do
		local row, r = step(ns, state)
		T.ok(row and row:IsShown(), "fixture: a row " .. state)
		local link = state == "current" and "[game 6184]" or native(ns, r.id)
		row:Click()
		took(chat, link, "a step " .. state)
		opened(chat, nil, "the open box, not a new one")
		chat.box = nil
		row:Click()
		opened(chat, link, "no chat box, a step " .. state)
		took(chat, nil)
		chat.box = {}
		T.eq(ns.S.panel.pick, nil, "not picked")
		T.eq(ns.F.pageStep, nil, "your quest still on the page")
	end
	chat.box, chat.held = nil, nil
	local row, r, i = step(ns, "done")
	row:Click()
	opened(chat, nil, "a plain click opens none")
	T.eq(ns.S.panel.pick, i, "it picks the step")
	T.eq(ns.F.pageStep, r.id, "and on the page")
	took(chat, nil)
end)
-- a chain's step doesn't link
T.catches("not ns.LinkClick(row.data.id, true)", "true")
-- the chain's names open no chat box
T.catches("(opens or ns.ChatBox()", "ns.ChatBox(")

T.test("a folded step links once its line is open; the line names no quest: it opens and shuts as ever", function()
	local ns, chat = open({ sel = 3509 })
	local fold = ns.F.chainFold
	T.ok(fold.row:IsShown(), "fixture: finished steps folded")
	fold.row:Click()
	WOW.Advance(1)
	T.eq(ns.S.panel.fold, true)
	took(chat, nil)
	local row, r = step(ns, "done")
	T.ok(row:IsShown(), "the first step out")
	row:Click()
	took(chat, native(ns, r.id))
	T.eq(ns.S.panel.pick, nil)
	T.eq(ns.S.panel.fold, true, "still open")
end)

T.test("the chain's header: on what comes next that quest, else the step it says; the chain stays as it is", function()
	local ns, chat = open()
	local b, rows = ns.F.chainBar, ns.SelectedChain().rows
	local function click(on)
		WOW.mouseOver = on and { [on] = true } or {}
		b:Click()
		WOW.mouseOver = {}
	end
	T.eq(ns.MapChainOpen(), true, "fixture: open")
	click(b.name)
	took(chat, native(ns, rows[4].id), "the next one's name")
	click(b.next)
	took(chat, native(ns, rows[4].id), "the word before it")
	click()
	took(chat, "[game 6184]", "Step 3 of 6: yours")
	ns.PickStep(6)
	click()
	took(chat, native(ns, rows[6].id), "another step on the page: that one")
	click(b.name)
	took(chat, native(ns, rows[6].id), "The last step: nothing comes after it")
	ns.PickStep(5)
	click(b.name)
	took(chat, native(ns, rows[6].id), "what comes after the step shown")
	T.eq(ns.MapChainOpen(), true, "never shut by it")
	chat.box = nil
	click(b.name)
	opened(chat, native(ns, rows[6].id), "no chat box: one opens with it")
	click()
	opened(chat, native(ns, rows[5].id), "the step it says too")
	T.eq(ns.MapChainOpen(), true, "still not shut")
	chat.held = nil
	click(b.name)
	T.eq(ns.MapChainOpen(), false, "a plain click: shut")
	click()
	T.eq(ns.MapChainOpen(), true, "and shown")
	opened(chat, nil)
	took(chat, nil)
end)
-- the chain's header links your quest wherever the pointer is
T.catches("LinkClick(pointed(self)", "LinkClick(self.sel")

T.test("the Rewards view: a step's name links; the rest of the view, a hidden view and a scrolled-out name do not", function()
	local ns, chat = open()
	local r = ns.SelectedChain().rows
	ns.Questie.PanelItems = function(id)
		return { items = (id == r[2].id or id == r[5].id) and { { itemID = 9001, name = "A" } } or {} }
	end
	ns.SetChainView("rewards")
	local F, at = ns.F, {}
	for _, fs in ipairs(F.tabPool.list.text) do
		if fs:IsShown() then
			at[fs:GetText()] = fs
		end
	end
	T.ok(at[r[2].title] and at[r[5].title], "fixture: both names drawn")
	release(F.drawer, { F.tabArea, at[r[2].title] })
	took(chat, native(ns, r[2].id), "a finished step")
	release(F.drawer, { F.tabArea, at[r[5].title] })
	took(chat, native(ns, r[5].id), "one to come")
	release(F.drawer, { F.tabArea })
	took(chat, nil, "beside them")
	release(F.drawer, { at[r[5].title] })
	took(chat, nil, "under the strip or the foot")
	release(F.drawer, { F.tabArea, at[r[5].title] }, "RightButton")
	took(chat, nil, "the left button's")
	ns.RenderChainPanel()
	release(F.drawer, { F.tabArea, at[r[5].title] })
	took(chat, native(ns, r[5].id), "drawn again: once")
	T.eq(ns.S.panel.view, "rewards", "the view stays")
	chat.box = nil
	release(F.drawer, { F.tabArea, at[r[5].title] })
	opened(chat, native(ns, r[5].id), "no chat box: one opens with it")
	release(F.drawer, { F.tabArea })
	opened(chat, nil, "beside them: none")
	took(chat, nil)
	chat.box = {}
	ns.SetChainView("steps")
	release(F.drawer, { F.tabArea, at[r[5].title] })
	took(chat, nil, "the steps shown: not from the view behind")
end)
-- a step's name in Rewards doesn't link
T.catches("names[#names + 1] = { fs = fs, id = g.id }", "")

----------------------------------------
-- The page, the popup, the map
----------------------------------------
T.test("the page's title: your quest, or the chain's step in its place; the page around it does nothing", function()
	local ns, chat = open()
	local F = ns.F
	local title = F.pageBlocks.title
	release(F.page, { title })
	took(chat, "[game 6184]")
	release(F.page, {})
	took(chat, nil, "beside the title")
	release(F.page, { title }, "RightButton")
	took(chat, nil, "a right-click is Back's")
	ns.OpenSwap()
	local _, r, i = step(ns, "future")
	ns.PickStep(i)
	T.eq(F.pageStep, r.id, "fixture: the step on the page")
	release(F.page, { title })
	took(chat, native(ns, r.id), "a step to come")
	T.eq(F.pageStep, r.id, "still there")
	ns.SelectQuest(92069)
	release(F.page, { title })
	took(chat, "[game 92069]", "a quest with no chain")
	chat.box = nil
	release(F.page, { title })
	took(chat, nil, "no chat box: nothing, as before")
	opened(chat, nil, "nor a new one")
end)
-- a step's title on the page links your own quest
T.catches("(F.pageStep or not ns.ExampleQuest() and ns.S.sel)", "ns.S.sel")

T.test("the abandon popup's words link its quest; it stays open", function()
	local ns, chat = open({ sel = OTHER })
	ns.F.abandon:Click()
	local p = ns.F.popup
	release(p, { p.text })
	took(chat, "[game 6804]")
	T.eq(p:IsShown(), true)
	T.eq(ns.Abandon.id, OTHER)
	release(p, {})
	took(chat, nil, "beside them")
	chat.box = nil
	release(p, { p.text })
	took(chat, nil, "no chat box")
	opened(chat, nil, "nor a new one")
end)

T.test("a click on a quest's map icon with the chat box open stays the icon's own (Questie's and the game's link it)", function()
	local ns, chat = open({ page = false })
	local K, icon = ns.MapClick, {}
	K.Hit = function()
		return { frame = icon, questie = true, id = OTHER, type = "monster" }
	end
	chat.held = nil
	IsModifierKeyDown = function()
		return false
	end
	local function click()
		K.OnMouse("GLOBAL_MOUSE_DOWN", "LeftButton")
		K.OnMouse("GLOBAL_MOUSE_UP", "LeftButton")
	end
	click()
	T.eq(ns.S.sel, ME, "the chat box open: no page")
	chat.box = nil
	click()
	T.eq(ns.S.sel, OTHER, "none: its page")
end)
