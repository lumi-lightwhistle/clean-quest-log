-- pad: the log with a controller (UI/Pad/; round 83, docs/decisions/gamepad.md): the game hands it over and gets it back, in a fight at once; every
-- button does its job in every place; the pointer comes to everything there is; nothing of it without the game's controller interface.
-- The game's side as its code has it (Blizzard_GamepadSharedUtility, forever branch): who has the controller, whom it goes back to, and a map
-- that has a quest list of its own to be moved off first.

----------------------------------------
-- The game's side
----------------------------------------
local G -- { shownFrames, focusedFrame, isUIFocused } as the game's manager has them, .refused: what was asked in a fight

local function manager()
	local m = { shownFrames = {}, isUIFocused = false }
	G = m
	local function focus(f)
		local was = m.focusedFrame
		if was == f then
			return
		end
		if was and was.UnfocusGamepad then
			was:UnfocusGamepad()
		end
		m.focusedFrame, m.isUIFocused = f, f ~= nil
		if f then
			f:FocusGamepad()
		end
	end
	local function asked()
		if InCombatLockdown() and not WOW.secure then
			error("blocked: the controller moved in a fight", 3)
		end
	end
	local function has(f)
		for i, one in ipairs(m.shownFrames) do
			if one == f then
				return i
			end
		end
	end
	function m:HandlePopupShown(f)
		asked()
		if not has(f) then
			table.insert(self.shownFrames, 1, f)
			f.goesBack = self.focusedFrame
			focus(f)
		end
	end
	-- A window of the game's own, the furthest left: nothing goes back to who had the controller.
	function m:FrameShown(f)
		table.insert(self.shownFrames, f)
		focus(f)
	end
	function m:FrameHidden(f)
		asked()
		local i = has(f)
		if i then
			table.remove(self.shownFrames, i)
			if self.focusedFrame == f then
				focus(has(f.goesBack) and f.goesBack or self.shownFrames[1])
			end
		end
	end
	GamepadMode = { FrameControlsManager = m }
	SmartNavigation = { targets = {}, SetTargetButtonForFrame = function(self, f, b)
		asked()
		self.targets[f] = b
	end, SetScrollFrameForFrame = function(self, _, s)
		asked()
		self.scroll = s
	end, RemovePanelInfo = function(self, f)
		asked()
		self.targets[f] = nil
	end }
	InputUtil = { IsGamepadUIEnabled = function()
		return true
	end }
	return m
end

-- The game's map: it takes the controller as it shows, on its own quest list first; Left goes from there to the map.
local function map()
	local w = T.FakeMap()
	function w.FocusGamepad()
		w.at = w.at or "quests"
	end
	w:HookScript("OnShow", function()
		WOW.Secure(function()
			w.at = nil
			G:HandlePopupShown(w)
		end)
	end)
	w:HookScript("OnHide", function()
		WOW.Secure(function()
			G:FrameHidden(w)
		end)
	end)
	return w
end

----------------------------------------
-- The log, open, with a controller
----------------------------------------
local ns, P, w

local function open(opts)
	opts = opts or {}
	T.MockLog()
	T.FakeQuestie()
	if opts.before then
		opts.before()
	end
	w = map()
	w.late = opts.late
	manager()
	ns = T.Load({ db = opts.db or { mapAsked = true, schema = 4 }, cdb = { selected = 6184 } })
	P = ns.Pad
	ns.Show()
	WOW.Advance(1)
	return ns
end

-- A press as the game gives it, held for `s` seconds: to ours first, and to what the game has when that lets it through. True: it did.
local function press(key, s)
	local pad, passed = P.pad, true
	if pad and pad._pad then
		WOW.RunScript(pad, "OnGamePadButtonDown", key)
		passed = pad._passes
	end
	if passed and G.focusedFrame == w and w.at == "quests" and key == "PADDLEFT" then
		w.at = "map"
	end
	WOW.Advance(s or 0.05)
	if pad and pad._pad then
		WOW.RunScript(pad, "OnGamePadButtonUp", key)
	end
	WOW.Advance(0.5)
	return passed
end

local function row()
	local _, _, r = P.At()
	return r and (r.q and r.q.title or r.zone)
end

local function part()
	return (P.At())
end

local function ours()
	return G.focusedFrame == P.pad and P.Focused()
end

-- What the strip says, "PAD1 Select, ..." without the keys.
local function says()
	local out = {}
	for _, fs in ipairs(P.strip and P.strip:IsVisible() and { P.strip:GetRegions() } or {}) do
		if fs:GetObjectType() == "FontString" and fs:IsShown() then
			out[#out + 1] = fs:GetText()
		end
	end
	return table.concat(out, ", ")
end

local function menuOf()
	local out = {}
	for _, b in ipairs({ P.menu:GetChildren() }) do
		if b:IsShown() and b.label then
			out[#out + 1] = b.label:GetText() .. (b:IsEnabled() and "" or " (off)")
		end
	end
	return table.concat(out, ", ")
end

-- Down (or up) to the menu's line of that name, and A.
local function choose(text)
	for _ = 1, 12 do
		local _, stop = P.At()
		if stop.label:GetText() == text then
			press("PAD1")
			return true
		end
		press("PADDDOWN")
	end
	T.fail("no line " .. text)
end

----------------------------------------
-- Handed over, and back
----------------------------------------
T.test("the log opens: the controller is ours, over the game's map, on the picked quest; shut, the game has it all back", function()
	open()
	T.ok(ours(), "ours")
	T.eq(P.pad.goesBack, w, "over the map in its slot")
	T.eq(SmartNavigation.targets[P.pad], P.spot)
	T.eq(row(), ns.M.byId[6184].title, "on the quest that is picked")
	local _, stop = P.At()
	local a, b, c, d = stop:GetScaledRect()
	T.same({ P.spot:GetScaledRect() }, { a, b, c, d }, "the game's pointer lies on it")
	press("PAD2")
	T.eq(ns.frame:IsShown(), false, "B shuts it")
	T.eq(#G.shownFrames, 0, "nothing of ours or of the map's left with the game")
	T.eq(SmartNavigation.targets[P.pad], nil)
	T.eq(P.pad._pad, false, "it listens no more")
	ns.Show()
	WOW.Advance(1)
	T.ok(ours(), "and again")
	T.eq(#ns.errors, 0)
end)
-- the pad left with the game as the window shuts
T.catches("\t\tleave(true)\n\t\tP.Forget()", "\t\tP.Forget()")

T.test("the game's map comes late: the controller waits for it, or it would go back to nothing", function()
	open({ late = true })
	T.eq(P.pad, nil, "not yet")
	w.deliver()
	WOW.Advance(1)
	T.ok(ours())
	T.eq(P.pad.goesBack, w)
	T.eq(#ns.errors, 0)
end)
-- taken before the game's map is there
T.catches("elseif ns.MapDock.Busy() and not ns.MapDock.Docked() then\n\t\treturn true", "elseif false then\n\t\treturn true")

T.test("Left goes to the game's map in the one press; Right and B come back; its other keys are its own", function()
	open()
	T.eq(press("PADDLEFT"), true, "let through")
	T.eq(G.focusedFrame, w)
	T.eq(w.at, "map", "past the game's own quest list")
	T.eq(says(), "", "no prompts of ours")
	for _, key in ipairs({ "PAD1", "PADDUP", "PADLSHOULDER", "PAD3" }) do
		T.eq(press(key), true, key .. " is the map's")
	end
	T.eq(press("PADDRIGHT"), false, "kept")
	T.ok(ours(), "back in the list")
	T.eq(row(), ns.M.byId[6184].title, "where it was")
	press("PADDLEFT")
	T.eq(press("PAD2"), false)
	T.ok(ours() and ns.frame:IsShown(), "B too, and nothing shuts")
	T.eq(#ns.errors, 0)
end)
-- the press kept: the game stays on its quest list
T.catches("\tif P.ToMap() then\n\t\treturn nil\n\tend", "\tif P.ToMap() then\n\t\treturn nothing\n\tend")
-- B on the map is the game's: it shuts it
T.catches("local HOME = { PADDRIGHT = true, PAD2 = true }", "local HOME = { PADDRIGHT = true }")

T.test("a chat box opened over the log and shut: ours again, not the map's; gone to the map by the triggers: the map's", function()
	open()
	press("PADDDOWN")
	local was = row()
	local chat = CreateFrame("Frame")
	chat.FocusGamepad = function() end
	table.remove(G.shownFrames, 1)
	table.insert(G.shownFrames, P.pad) -- the map is further left
	G:FrameShown(chat)
	WOW.Advance(1)
	T.ok(not ours() and says() == "", "the chat's")
	G:FrameHidden(chat)
	T.eq(G.focusedFrame, w, "the game goes to the map")
	WOW.Advance(0.2)
	T.ok(ours())
	T.eq(row(), was, "where it was")
	table.remove(G.shownFrames, 1)
	table.insert(G.shownFrames, P.pad)
	G:FrameShown(chat)
	WOW.Advance(1)
	G.focusedFrame = w -- with the chat still open
	WOW.Advance(1)
	T.eq(G.focusedFrame, w, "the player's own way")
	T.eq(#ns.errors, 0)
end)
-- left on the map
T.catches("\t\tlent:Go()\n", "")
-- taken from under the player
T.catches("if instead and not open(instead) then", "if instead then")

T.test("a fight: given back as it starts, the log stays to be read; ours again after it, where it was", function()
	open()
	press("PADDDOWN")
	local was = row()
	WOW.EnterCombat()
	WOW.Advance(1)
	T.eq(G.focusedFrame, w, "the game has it")
	T.eq(P.pad._pad, false)
	T.ok(ns.frame:IsShown())
	T.eq(says(), "")
	press("PADDDOWN")
	WOW.LeaveCombat()
	WOW.Advance(1)
	T.ok(ours())
	T.eq(row(), was)
	T.eq(#ns.errors, 0)
end)
-- kept into the fight
T.catches('ns.On("PLAYER_REGEN_DISABLED", fight)', "")
-- not taken again
T.catches('ns.On("PLAYER_REGEN_ENABLED", over)', "")

T.test("the game's restriction says so before the fight's lockdown: given back in time", function()
	open()
	WOW.Say("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
	T.eq(G.focusedFrame, w)
	WOW.restricted = true
	P.Take()
	T.eq(G.focusedFrame, w, "nothing asked of the game meanwhile")
	WOW.restricted = nil
	WOW.Say("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
	WOW.Advance(1)
	T.ok(ours())
	T.eq(#ns.errors, 0)
end)
-- taken while the game refuses it
T.catches("InCombatLockdown() or C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)", "InCombatLockdown()")

T.test("the game's own log picked: nothing is taken, the page has the switch; without the controller interface nothing is made", function()
	open({ db = { mapAsked = true, schema = 4, padStock = true } })
	T.eq(G.focusedFrame, w)
	T.eq(P.pad, nil)
	ns.KeepSettings({ padStock = false })
	WOW.Advance(1)
	T.ok(ours(), "at once")
	T.MockLog()
	InputUtil = { IsGamepadUIEnabled = function()
		return false
	end }
	ns = T.Load({ cdb = { selected = 6184 } })
	ns.Show()
	WOW.Advance(1)
	T.eq(ns.Pad.pad, nil)
	T.eq(#WOW.keyboardCalls, 0)
end)
-- the setting is not asked
T.catches('return P.On() and not ns.Setting("padStock")', "return P.On()")

----------------------------------------
-- The list
----------------------------------------
T.test("Up and Down go row by row of the whole list, which scrolls along; LB and RB zone by zone; past its ends the header and the foot", function()
	open()
	for _ = 1, 80 do
		press("PADLSHOULDER")
	end
	T.eq(row(), ns.rows[1].zone, "the first heading")
	for _ = 1, 40 do
		T.eq(select(3, P.At()).kind, "zone")
		press("PADRSHOULDER")
	end
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	local seen = { row() }
	for _ = 1, 100 do
		press("PADDDOWN")
		if not row() then
			break
		end
		seen[#seen + 1] = row()
		local _, stop = P.At()
		T.ok(stop:IsVisible(), "in sight: " .. row())
	end
	local all = {}
	for _, r in ipairs(ns.rows) do
		all[#all + 1] = r.kind == "quest" and r.q.title or r.kind == "zone" and r.zone or nil
	end
	T.same(seen, all, "each once, in order")
	press("PADDUP")
	T.eq(row(), all[#all], "and back up")
	press("PADLSHOULDER")
	T.eq(select(3, P.At()).kind, "zone")
	for _ = 1, 80 do
		press("PADLSHOULDER")
	end
	press("PADDUP")
	T.eq(row(), nil)
	local _, stop = P.At()
	T.ok(P.Within(stop, ns.F.listHead) or P.Within(stop, ns.F.listCtl), "the header over it")
	T.eq(#ns.errors, 0)
end)
-- a row under the fold isn't scrolled to
T.catches("\t\tshow(to)\n", "")
-- the zones' keys stop at each row
T.catches('rows[i].kind == "quest" and not heads', 'rows[i].kind == "quest"')

T.test("held, the D-pad runs on, and stops as it is let go", function()
	open()
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	press("PADDDOWN", 1.2)
	local far = row()
	T.ok(far ~= ns.rows[2].q.title, "further than one")
	WOW.Advance(1)
	T.eq(row(), far)
	T.eq(#ns.errors, 0)
end)
-- it never stops
T.catches("if hold and hold.key == key then", "if false then")

T.test("A folds a zone and opens a quest, X focuses it, View opens the search, B ends that first", function()
	open()
	press("PADLSHOULDER")
	local z = row()
	press("PAD1")
	T.eq(ns.cdb.closed[z], true)
	T.eq(row(), z, "still on it")
	press("PAD1")
	T.eq(ns.cdb.closed[z], nil)
	press("PADDDOWN")
	local _, _, r = P.At()
	press("PAD3")
	T.eq(ns.FocusedQuest(), r.q.id)
	press("PADBACK")
	T.ok(ns.SearchOpen() and ns.F.search:HasFocus())
	press("PAD2")
	T.ok(not ns.SearchOpen() and ns.frame:IsShown(), "B: only the search")
	press("PADBACK")
	ns.F.search:SetText("a")
	WOW.Advance(0.5)
	press("PADDDOWN")
	T.ok(ns.SearchOpen() and not ns.F.search:HasFocus(), "Down: out of the box, on to what it found")
	press("PAD2")
	T.ok(not ns.SearchOpen() and ns.frame:IsShown(), "B: only the search")
	r = select(3, P.At())
	if r.kind == "zone" then
		press("PADDDOWN")
		r = select(3, P.At())
	end
	press("PAD1")
	T.ok(ns.SwapOpen())
	T.eq(ns.S.sel, r.q.id)
	T.eq(part(), "page")
	T.eq(#ns.errors, 0)
end)
-- B shuts the window with the search
T.catches("\tif ns.SearchOpen() then\n\t\tns.CloseSearch()\n\telse", "\tdo")

T.test("Y: a quest's menu and a zone's, by D-pad; B puts it away; Abandon asks, A and B answer", function()
	open()
	press("PAD4")
	T.eq(part(), "menu")
	T.eq(menuOf(), "Track, Focus, Share quest (off), Abandon, Link in chat (off), Show on map, Show quest chain, Collapse this zone")
	T.eq(says(), "Select, Back")
	press("PAD2")
	T.eq(part(), "list")
	T.eq(row(), ns.M.byId[6184].title)
	press("PAD4")
	choose("Track")
	T.eq(ns.IsTracked(6184), true)
	T.eq(part(), "list")
	press("PAD4")
	choose("Abandon")
	T.eq(part(), "popup")
	press("PAD2")
	T.eq(ns.F.popup:IsShown(), false)
	T.eq(#WOW.abandoned, 0)
	press("PAD4")
	choose("Abandon")
	press("PAD1")
	T.eq(WOW.abandoned[1], 6184)
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	local z = row()
	press("PAD4")
	choose("Track all")
	local n = 0
	for _, q in ipairs(ns.M.quests) do
		if q.zone == z then
			n = n + 1
			T.ok(ns.IsTracked(q.id), q.title)
		end
	end
	T.ok(n > 0)
	press("PAD4")
	choose("Untrack all")
	for _, q in ipairs(ns.M.quests) do
		T.ok(q.zone ~= z or not ns.IsTracked(q.id), q.title)
	end
	T.eq(#ns.errors, 0)
end)
-- a link that would open a chat box is offered
T.catches("return not ns.Pad.On() or ns.ChatBox() ~= nil", "return true")
-- all of a zone but one
T.catches('if q.zone == zone then\n\t\t\tlocal to', 'if q.zone == zone and #off == 0 then\n\t\t\tlocal to')

T.test("the right stick scrolls the list; what the pointer was on gone from sight, it goes to one in sight", function()
	open()
	ns.ToggleAll(true)
	WOW.Advance(1)
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	local was = ns.ListKit.ListPos()
	P.stick:SetVerticalScroll(P.stick:GetVerticalScroll() + 400)
	WOW.Advance(0.1)
	T.ok(ns.ListKit.ListPos() > was, "down")
	local _, stop = P.At()
	T.ok(stop and stop:IsVisible() and row(), "on a row there is")
	T.eq(#ns.errors, 0)
end)
-- the stick moves nothing
T.catches('stick:SetScript("OnVerticalScroll", scrolled)', "")

----------------------------------------
-- The page and the chain
----------------------------------------
T.test("the page: LB and RB the quest before and after, Left the chain, there its rewards, Right the page, B the page, then the list", function()
	open()
	press("PAD1")
	T.eq(part(), "page")
	local id = ns.S.sel
	press("PADRSHOULDER")
	T.ok(ns.S.sel ~= id, "the next quest")
	press("PADLSHOULDER")
	T.eq(ns.S.sel, id)
	T.eq(part(), "page")
	for _ = 1, 5 do
		press("PADDLEFT")
	end
	T.ok(part() == "chain" or G.focusedFrame == w)
	if G.focusedFrame == w then
		press("PADDRIGHT")
	end
	T.eq(part(), "chain")
	press("PADRSHOULDER")
	T.eq(ns.S.panel.view, "rewards")
	press("PADLSHOULDER")
	T.eq(ns.S.panel.view, "steps")
	press("PADDRIGHT")
	T.eq(part(), "page")
	press("PADDLEFT")
	press("PAD2")
	T.eq(part(), "page")
	T.ok(ns.SwapOpen())
	press("PAD2")
	T.eq(part(), "list")
	T.eq(row(), ns.M.byId[id].title, "on the quest it read")
	T.eq(#ns.errors, 0)
end)

T.test("the chain: A on a step brings it on the page; B there goes back to your own", function()
	open()
	press("PAD1")
	ns.ShowChain()
	P.Enter("chain")
	local mine = select(2, P.At())
	press("PADDDOWN")
	local _, stop = P.At()
	T.ok(stop ~= mine)
	press("PAD1")
	T.ok(ns.StepOnPage(), "the step")
	T.eq(part(), "chain")
	press("PAD2")
	press("PAD2")
	T.ok(ns.SwapOpen() and not ns.StepOnPage())
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- What lies over it
----------------------------------------
T.test("sorting: A picks a group up, Down carries it, A puts it down, B back where it was; B shuts the panel", function()
	open({ db = { mapAsked = true, schema = 4, sortGroups = "mine" } })
	ns.ListKit.ToggleSortPanel()
	WOW.Advance(0.2)
	T.eq(part(), "sort")
	local order = table.concat(ns.Setting("sortMine"), " ")
	T.eq(select(2, P.At()).group, ns.Setting("sortMine")[1])
	T.eq(says(), "Move, Up or down, Back")
	press("PAD1")
	T.eq(says(), "Drop, Up or down, Cancel")
	press("PADDDOWN")
	T.ok(table.concat(ns.Setting("sortMine"), " ") ~= order, "one place on")
	press("PAD2")
	T.eq(table.concat(ns.Setting("sortMine"), " "), order, "back")
	press("PAD1")
	press("PADDDOWN")
	press("PAD1")
	T.ok(table.concat(ns.Setting("sortMine"), " ") ~= order, "kept")
	T.eq(ns.SortCarried(), false)
	press("PADDDOWN")
	press("PAD2")
	T.ok(not ns.F.sortPanel:IsShown() and ns.frame:IsShown())
	T.eq(part(), "list")
	T.eq(#ns.errors, 0)
end)
-- a carried group stays where B left it
T.catches("\t\tns.KeepSettings(before)\n", "")

T.test("the first question: Left and Right pick a card, A takes it, B not now", function()
	open()
	ns.ShowMapAsk()
	WOW.Advance(0.2)
	T.eq(part(), "ask")
	T.eq(ns.F.mapAsk.sel, "questie")
	press("PADDRIGHT")
	T.eq(ns.F.mapAsk.sel, "bz")
	press("PADDLEFT")
	T.eq(ns.F.mapAsk.sel, "questie")
	press("PAD2")
	T.eq(ns.F.mapAsk:IsShown(), false)
	T.ok(ns.frame:IsShown())
	T.eq(part(), "list")
	T.eq(#ns.errors, 0)
end)

T.test("the settings: Left and Right change a slider, A flips a switch, X takes it back, LB and RB turn the page, B is done", function()
	open()
	ns.OpenOptions("Window")
	WOW.Advance(1)
	T.eq(part(), "options")
	local function on(field)
		for _ = 1, 12 do
			local _, stop = P.At()
			if stop.only and stop.only.spec.field == field then
				return true
			end
			press("PADDDOWN")
		end
		T.fail("never on " .. field)
	end
	on("scale")
	press("PADDRIGHT")
	T.eq(ns.Setting("scale"), 105)
	press("PAD3")
	T.eq(ns.Setting("scale"), 100)
	on("padStock")
	press("PADRSHOULDER")
	T.eq(ns.OPTION_PAGES[ns.Opt.Win.current].name, "Sound")
	on("soundFocus")
	local was = ns.Setting("soundFocus")
	press("PAD1")
	T.eq(ns.Setting("soundFocus"), not was)
	T.eq(says(), "Change, Page, Undo, Done")
	press("PAD2")
	WOW.Advance(1)
	T.ok(not ns.F.options:IsShown() and ns.frame:IsShown())
	T.eq(part(), "list")
	T.eq(#ns.errors, 0)
end)
-- a slider the D-pad steps off
T.catches("\t\tif ns.OptionsAcross(select(2, P.At()), 0) then", "\t\tif false then")

----------------------------------------
-- Everything there is can be come to
----------------------------------------
-- From where the pointer is, every way from every place it comes to; what of P.Stops it never came to, by its place.
local WAYS = { "PADDDOWN", "PADDUP", "PADDRIGHT", "PADDLEFT" }
local function walk(here)
	local all, tried, been, at = {}, {}, {}, nil
	for _, p in ipairs(P.Stops(here)) do
		if not ns.ListRowOf(p.stop) then
			all[p.stop] = p
		end
	end
	local function id()
		local _, stop = P.At()
		return ns.ListRowOf(stop) or stop or "edge"
	end
	local function go(key)
		local from = id()
		WOW.RunScript(P.pad, "OnGamePadButtonDown", key)
		WOW.RunScript(P.pad, "OnGamePadButtonUp", key)
		WOW.NextFrame()
		if part() ~= here or not P.Focused() then -- over to the next part: back
			P.Take()
			P.Enter(here)
			WOW.NextFrame()
		end
		tried[from][key] = id()
		return id()
	end
	at = id()
	for _ = 1, 4000 do
		tried[at], been[at] = tried[at] or {}, true
		local key
		for _, k in ipairs(WAYS) do
			key = key or not tried[at][k] and k or nil
		end
		if not key then -- the shortest way to a place with one untried
			local from, queue = { [at] = false }, { at }
			local goal
			for _, one in ipairs(queue) do
				for _, k in ipairs(WAYS) do
					local to = tried[one] and tried[one][k]
					if not (tried[one] and to) then
						goal = goal or one
					elseif from[to] == nil then
						from[to] = { one, k }
						queue[#queue + 1] = to
					end
				end
				if goal then
					break
				end
			end
			if not goal then
				break
			end
			while from[goal] and from[goal][1] ~= at do
				goal = from[goal][1]
			end
			key = from[goal] and from[goal][2] or WAYS[1]
		end
		at = go(key)
	end
	local lost, n = {}, 0
	for stop, p in pairs(all) do
		n = n + 1
		if stop:IsVisible() and not been[stop] then
			lost[#lost + 1] = ("%s %d,%d %dx%d"):format(stop.label and stop.label.GetText and stop.label:GetText() or stop._name or "?", p.left, p.top,
				p.right - p.left, p.bottom - p.top)
		end
	end
	table.sort(lost)
	return table.concat(lost, "; "), n
end

T.test("the D-pad comes to everything in the list, on the page and in the chain", function()
	open()
	local lost, n = walk("list")
	T.eq(lost, "", "the list's")
	T.ok(n >= 7, "the header, the title bar: " .. n)
	open()
	press("PAD1")
	lost, n = walk("page")
	T.eq(lost, "", "the page's")
	T.ok(n >= 8, "the page: " .. n)
	ns.ShowChain()
	P.Enter("chain")
	lost, n = walk("chain")
	T.eq(lost, "", "the chain's")
	T.ok(n >= 3, "the chain: " .. n)
	ns.SetChainView("rewards")
	P.Enter("chain", true)
	T.eq(walk("chain"), "", "its rewards'")
	T.eq(#ns.errors, 0)
end)

T.test("the D-pad comes to everything on every page of the settings, and in the sort panel", function()
	open()
	ns.ListKit.ToggleSortPanel()
	WOW.Advance(0.2)
	T.eq(walk("sort"), "")
	press("PAD2")
	for _, page in ipairs(ns.OPTION_PAGES) do
		ns.OpenOptions(page.name)
		WOW.Advance(1)
		P.Enter("options", true)
		local lost, n = walk("options")
		T.eq(lost, "", page.name)
		T.ok(n >= 4, page.name .. ": " .. n)
	end
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- The rules
----------------------------------------
T.test("where the D-pad goes: the nearest line that way, in it the nearest across; beside it; onto what is on it", function()
	open()
	local L = ns.Logic
	local function at(name, l, r, t, b)
		local p = L.PadPlace(l, r, t, b)
		p.name = name
		return p
	end
	local a, b, c, d = at("a", 0, 100, 0, 20), at("b", 0, 40, 30, 50), at("c", 60, 100, 30, 50), at("d", 0, 100, 60, 80)
	local all = { a, b, c, d }
	T.eq(L.PadUpDown(all, a, 1).name, "b")
	T.eq(L.PadUpDown(all, d, -1).name, "b")
	T.eq(L.PadUpDown(all, c, 1).name, "d")
	T.eq(L.PadUpDown(all, a, -1), nil)
	T.eq(L.PadAcross(all, b, 1).name, "c")
	T.eq(L.PadAcross(all, c, -1).name, "b")
	T.eq(L.PadAcross(all, a, 1), nil, "nothing beside it")
	T.eq(L.PadFirst({ d, c, b }).name, "b")
	T.eq(L.PadNear({ b, d }, c).name, "b")
	local on = at("on", 80, 95, 2, 18)
	T.eq(L.PadAcross({ on }, a, 1).name, "on")
	T.eq(L.PadUpDown({ on, a }, a, 1), nil)
end)
-- Up goes down
T.catches("(p.y - edge) * way > 0", "(p.y - edge) * way < 0")

----------------------------------------
-- Each button, where it does something else
----------------------------------------
-- The pointer to the row of that name in the list.
local function onRow(name)
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	for _ = 1, 80 do
		if row() == name then
			return
		end
		press("PADDDOWN")
	end
	T.fail("never on " .. name)
end

T.test("X in the list is for the row it is on, not for the quest that is open; on a zone it does nothing", function()
	open()
	onRow(ns.M.byId[5082].title)
	press("PAD3")
	T.eq(ns.FocusedQuest(), 5082)
	press("PADLSHOULDER")
	press("PAD3")
	T.eq(ns.FocusedQuest(), 5082)
	T.eq(#ns.errors, 0)
end)
-- always the open quest's
T.catches('\tif part ~= "list" then\n\t\treturn ns.S.sel\n\tend', '\tif part then\n\t\treturn ns.S.sel\n\tend')

T.test("on the page X and Y are for its quest; Y on a reward tries it on, or links it in a chat box that is open", function()
	open({ before = function()
		WOW.quests[6184].choices, WOW.quests[6184].rewards, WOW.rewardData[6184] = { 3001, 3003 }, { 3002 }, true
		for i, name in ipairs({ "Claw Gloves", "Tusk Belt", "Hide Boots" }) do
			WOW.items[3000 + i] = { name = name, quality = 3, icon = i, cached = true }
		end
	end })
	press("PAD1")
	local id = ns.S.sel
	press("PAD3")
	T.eq(ns.FocusedQuest(), id)
	local item
	for _, p in ipairs(P.Stops("page")) do
		item = item or p.stop.item and p.stop
	end
	T.ok(item, "a quest with a reward")
	for _ = 1, 20 do
		if select(2, P.At()).item then
			break
		end
		press("PADDDOWN")
	end
	local it = select(2, P.At()).item
	press("PAD4")
	T.eq(part(), "menu")
	T.eq(P.menu.title:GetText(), it.name)
	T.eq(menuOf(), "Try on, Link in chat (off)")
	choose("Try on")
	T.ok(WOW.dressed, "tried on")
	T.eq(part(), "page")
	for _ = 1, 20 do
		if not select(2, P.At()).item then
			break
		end
		press("PADDDOWN")
	end
	press("PAD4")
	T.eq(P.menu.title:GetText(), ns.M.byId[id].title, "elsewhere: the quest's")
	T.eq(#ns.errors, 0)
end)
-- the reward's own menu never comes
T.catches('elseif part == "page" and stop and stop.item then', "elseif false then")

T.test("in the search box A, Up and Down leave it for the list; every other key is the game's typing", function()
	open()
	for _, key in ipairs({ "PAD1", "PADDDOWN", "PADDUP" }) do
		press("PADBACK")
		ns.F.search:SetText("a")
		WOW.Advance(0.5)
		local was = row()
		T.eq(press(key), false, key)
		T.ok(ns.SearchOpen() and not ns.F.search:HasFocus(), key .. ": out of the box")
		T.ok(not ns.SwapOpen(), "nothing pressed")
		T.eq(row(), was, "nor gone on")
		press("PAD2")
	end
	T.eq(#ns.errors, 0)
end)
-- A in the box opens the quest it was on
T.catches('if key == "PAD1" or key == "PADDDOWN" or key == "PADDUP" then', 'if key == "PADDDOWN" or key == "PADDUP" then')

T.test("the first question: A takes the card, Up and Down move nothing; X and the shoulders do nothing over it", function()
	open()
	ns.ShowMapAsk()
	WOW.Advance(0.2)
	for _, key in ipairs({ "PADDUP", "PADDDOWN", "PAD3", "PAD4", "PADRSHOULDER" }) do
		T.eq(press(key), false, key .. " is kept from the game")
		T.eq(ns.F.mapAsk.sel, "questie", key)
	end
	press("PAD1")
	T.eq(ns.F.mapAsk:IsShown(), false)
	T.eq(ns.Setting("mapAreas"), "questie")
	T.eq(#ns.errors, 0)
end)

T.test("a page turned, by either shoulder, starts at its top, not where it was left", function()
	open()
	ns.OpenOptions("Window")
	WOW.Advance(1)
	local n = ns.Opt.Win.current
	local top = select(2, P.At())
	press("PADDDOWN")
	T.ok(select(2, P.At()) ~= top)
	press("PADLSHOULDER")
	T.eq(ns.Opt.Win.current, n - 1)
	press("PADRSHOULDER")
	T.eq(ns.Opt.Win.current, n)
	T.eq(select(2, P.At()), top)
	press("PAD2")
	WOW.Advance(1)
	press("PAD1")
	local first = ns.S.sel
	press("PADRSHOULDER")
	local at = select(2, P.At())
	press("PADDDOWN")
	press("PADLSHOULDER")
	T.eq(ns.S.sel, first)
	press("PADRSHOULDER")
	T.eq(select(2, P.At()), at, "the next quest: from its top")
	T.eq(#ns.errors, 0)
end)

T.test("Left with the chain shut opens it; with no chain it is the map's; without the map it is kept", function()
	open()
	press("PAD1")
	T.ok(ns.HasChain() and ns.PaneCan())
	if ns.F.drawer:IsVisible() then
		ns.HideChain()
		WOW.Advance(1)
	end
	T.ok(not ns.F.drawer:IsVisible())
	for _ = 1, 5 do
		if part() == "page" then
			press("PADDLEFT")
		end
	end
	T.eq(part(), "chain")
	T.ok(ns.F.drawer:IsVisible())
	ns.HasChain = function()
		return false
	end
	open()
	local docked = ns.MapDock.Docked
	ns.MapDock.Docked = function()
		return false
	end
	T.eq(press("PADDLEFT"), false, "kept")
	T.ok(ours(), "and nothing given back")
	ns.MapDock.Docked = docked
	T.eq(#ns.errors, 0)
end)
-- given to the game with no map there to go to
T.catches("\tif not ns.MapDock.Docked() then\n\t\treturn false\n\tend\n\tgive()", "\tgive()")

----------------------------------------
-- What the game is given
----------------------------------------
T.test("the frames: over the log, never in the mouse's way, the stick's own unseen and long; both named to the game", function()
	open()
	local pad, spot, stick = P.pad, P.spot, P.stick
	T.eq(pad:GetParent(), nil, "on nothing: never hidden")
	T.eq(pad:GetFrameStrata(), "DIALOG")
	T.eq(pad:IsMouseEnabled(), false)
	T.eq(spot:IsMouseEnabled(), false)
	T.eq(stick:GetAlpha(), 0)
	T.eq(stick:GetWidth(), 1)
	T.eq(SmartNavigation.scroll, stick)
	local answered = pad.SmartNavigationCloseHandler()
	T.eq(answered, true, "B asked for by the game: answered")
	T.eq(ns.frame:IsShown(), false, "and done")
end)
-- the game goes looking for a close button
T.catches('ns.Try("controller", P.Back)\n\t\treturn true', 'ns.Try("controller", P.Back)')

T.test("one press is kept at a time: a frame later the game gets those the log has no use for", function()
	open()
	WOW.RunScript(P.pad, "OnGamePadButtonDown", "PADDDOWN")
	T.eq(P.pad._passes, false)
	WOW.RunScript(P.pad, "OnGamePadButtonUp", "PADDDOWN")
	WOW.NextFrame()
	WOW.NextFrame()
	T.eq(P.pad._passes, true)
	T.eq(press("PADLTRIGGER"), true, "the game's own")
	WOW.restricted = true
	local was = row()
	T.eq(press("PADDDOWN"), true, "refused just now: not touched")
	T.eq(row(), was)
	WOW.restricted = nil
	T.eq(#ns.errors, 0)
end)
-- kept from then on
T.catches("\t\tpassing:Go()\n", "")

T.test("held: one, a wait, then on and on; let go of another key it goes on", function()
	open()
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	local n = 0
	local up = P.UpDown
	P.UpDown = function(way)
		n = n + 1
		return up(way)
	end
	WOW.RunScript(P.pad, "OnGamePadButtonDown", "PADDDOWN")
	WOW.Advance(0.3)
	T.eq(n, 1, "not yet")
	T.eq(P.Running(), false)
	WOW.Advance(0.3)
	T.ok(n >= 2 and n <= 4, n)
	T.eq(P.Running(), true)
	WOW.RunScript(P.pad, "OnGamePadButtonUp", "PAD1")
	WOW.Advance(0.3)
	T.ok(n >= 4, n)
	local was = n
	WOW.RunScript(P.pad, "OnGamePadButtonUp", "PADDDOWN")
	WOW.Advance(1)
	T.eq(n, was)
	T.eq(#ns.errors, 0)
end)
-- as fast as the frames come
T.catches("hold.left, hold.again = NEXT, true", "hold.left, hold.again = 0, true")

T.test("the stick, on and on one way, never comes to its end; its putting back moves nothing", function()
	open()
	ns.ToggleAll(true)
	WOW.Advance(1)
	local far = P.stick:GetVerticalScroll()
	for _ = 1, 30 do
		P.stick:SetVerticalScroll(P.stick:GetVerticalScroll() + 2000)
	end
	local pos, _, _, last = ns.ListKit.ListPos(), ns.ListKit.ListRange()
	T.near(pos, last, 0.01, "the list at its end")
	T.ok(math.abs(P.stick:GetVerticalScroll() - far) <= far / 2 + 2000, "put back on the way")
	T.eq(#ns.errors, 0)
end)
-- never put back
T.catches("\t\tif at < FAR / 4 or at > FAR * 3 / 4 then\n\t\t\trewind()\n\t\tend\n", "")

T.test("another of the game's restrictions, or a fight's that has begun, says nothing to us", function()
	open()
	WOW.Say("ADDON_RESTRICTION_STATE_CHANGED", Enum.AddOnRestrictionType.Combat + 1, Enum.AddOnRestrictionState.Activating)
	T.ok(ours())
	WOW.Say("ADDON_RESTRICTION_STATE_CHANGED", Enum.AddOnRestrictionType.Combat, Enum.AddOnRestrictionState.Active)
	T.ok(ours())
	T.eq(#ns.errors, 0)
end)
-- any restriction takes the controller away
T.catches("if kind ~= Enum.AddOnRestrictionType.Combat then", "if false then")

T.test("shut and opened again: from the start, not where it was", function()
	open()
	press("PAD1")
	press("PAD2")
	press("PADDDOWN")
	local was = row()
	press("PAD2")
	ns.Show()
	WOW.Advance(1)
	T.ok(ours())
	T.eq(row(), ns.M.byId[ns.S.sel].title, "on the open quest")
	T.ok(row() ~= was)
	T.eq(#ns.errors, 0)
end)
-- it remembers over a shutting
T.catches("\t\tP.Forget()\n", "")

T.test("with no quest picked the pointer starts on the first row; a step taken stops the list where it glides", function()
	open()
	ns.S.sel = nil
	T.eq(ns.ListStart(), ns.Logic.RowKey(ns.rows[1]))
	ns.ToggleAll(true)
	WOW.Advance(1)
	local stopped = 0
	local stop = ns.StopGlide
	ns.StopGlide = function(what)
		stopped = stopped + (what == "list" and 1 or 0)
		return stop(what)
	end
	ns.ScrollList(40)
	T.eq(stopped, 1, "the stick")
	ns.ListKit.SetListPos(0)
	ns.ListStep(ns.Logic.RowKey(ns.rows[#ns.rows]), 0)
	T.eq(stopped, 2, "the D-pad")
end)
-- nowhere to start without a picked quest
T.catches('elseif r.kind ~= "none" and not first then\n\t\t\tfirst = i', 'elseif false then\n\t\t\tfirst = i')

----------------------------------------
-- What the pointer does to what it is on
----------------------------------------
-- 6184 with a page longer than its pane, and rewards.
local function long()
	WOW.quests[6184].desc = ("A long tale of the plague and those who fought it.\n\n"):rep(40)
	WOW.quests[6184].choices, WOW.quests[6184].rewards, WOW.rewardData[6184] = { 3001, 3003 }, { 3002 }, true
	for i, name in ipairs({ "Claw Gloves", "Tusk Belt", "Hide Boots" }) do
		WOW.items[3000 + i] = { name = name, quality = 3, icon = i, cached = true }
	end
end

T.test("what it is on is told so as with the mouse, and told when it is left; ns.PadOn says so meanwhile", function()
	open()
	local a = select(2, P.At())
	T.ok(ns.PadOn(a))
	T.ok(ns.PadOn(ns.frame, true) and not ns.PadOn(ns.frame), "in the window, not on it")
	local left, came = 0, 0
	a:HookScript("OnLeave", function()
		left = left + 1
	end)
	press("PADDUP")
	T.eq(left, 1)
	T.eq(ns.PadOn(a), false)
	local b = select(2, P.At())
	b:HookScript("OnEnter", function()
		came = came + 1
	end)
	b:HookScript("OnLeave", function()
		left = left + 1
	end)
	press("PADDLEFT")
	T.eq(left, 2, "to the map: left")
	T.eq(ns.PadOn(b), false)
	press("PADDRIGHT")
	T.eq(came, 1, "back: on it again")
	press("PAD2")
	T.eq(left, 3, "shut")
	T.eq(#ns.errors, 0)
end)
-- it stays lit where it was
T.catches("\t\tf:FocusExit()\n", "")
-- lit while the map has the controller
T.catches("\tfollow:Stop()\n\tP.ShutMenu()\n\tuntell()\n", "\tfollow:Stop()\n\tP.ShutMenu()\n")

T.test("a D-pad held on the page runs over things without setting each off; the one it stops on is told", function()
	open({ before = long })
	press("PAD1")
	local n = 0
	for _, p in ipairs(P.Stops("page")) do
		if p.stop.HookScript then
			p.stop:HookScript("OnEnter", function()
				n = n + 1
			end)
		end
	end
	WOW.RunScript(P.pad, "OnGamePadButtonDown", "PADDDOWN")
	WOW.Advance(1.5)
	local held = n
	WOW.RunScript(P.pad, "OnGamePadButtonUp", "PADDDOWN")
	WOW.Advance(1)
	T.ok(ns.PadOn((select(2, P.At()))), "the last is told")
	T.ok(held <= 1, "not those it ran over: " .. held)
	T.eq(#ns.errors, 0)
end)
-- never told, once held
T.catches("if wait and not P.Running() then", "if false then")
-- each one it passes is told
T.catches("if wait and not P.Running() then", "if wait then")

T.test("a long page: Down reads on to its end before it leaves it; Up the same way back", function()
	open({ before = long })
	press("PAD1")
	P.Enter("page", true)
	local content = ns.F.pageArea
	local function offset()
		return ns.S.pageOff or 0
	end
	T.eq(offset(), 0)
	local most, steps = 0, 0
	for _ = 1, 60 do
		local before = offset()
		local _, stop = P.At()
		press("PADDDOWN")
		if offset() > before then
			steps = steps + 1
			T.ok(not (select(2, P.At())) or P.Within((select(2, P.At())), content), "it stays in the page while there is more")
		end
		most = math.max(most, offset())
		local _, now = P.At()
		if now and P.Within(now, content) then
			local a, s = P.Measure(content), P.Measure(now)
			T.ok(s.bottom > a.top and s.top < a.bottom, "what it is on is in sight")
		end
		if now == stop and offset() == before then
			break
		end
	end
	T.ok(steps >= 2, "in steps: " .. steps)
	ns.ScrollPage(10000)
	T.near(most, offset(), 0.01, "to its end")
	T.ok(most > 0)
	for _ = 1, 60 do
		press("PADDUP")
	end
	T.eq(offset(), 0, "back at the top")
	T.eq(#ns.errors, 0)
end)
-- on nothing after a scroll, it is off to the nearest button
T.catches("if into or not on.stop or P.Within(on.stop, area) then", "if into or on.stop and P.Within(on.stop, area) then")
-- the text between its goals and its rewards is passed over
T.catches("\t\telseif further(way) then\n\t\t\treturn true\n", "")

T.test("the right stick scrolls the page and the chain; what goes out of sight is left for what is in sight", function()
	open({ before = long })
	press("PAD1")
	local function turn(d)
		P.stick:SetVerticalScroll(P.stick:GetVerticalScroll() + d)
		WOW.Advance(0.1)
	end
	turn(120)
	T.ok((ns.S.pageOff or 0) > 0, "on")
	for _ = 1, 40 do
		turn(120)
	end
	local far = ns.S.pageOff
	for _ = 1, 3 do
		local _, stop = P.At()
		if stop and P.Within(stop, ns.F.pageArea) then
			local a, s = P.Measure(ns.F.pageArea), P.Measure(stop)
			T.ok(s.bottom >= a.top and s.top <= a.bottom, "in sight")
		end
		turn(-400)
	end
	T.ok(ns.S.pageOff < far, "and back")
	T.eq(#ns.errors, 0)
end)

T.test("a row that goes from under it: on to one near it; a page's button that goes too", function()
	open()
	for _ = 1, 40 do
		press("PADLSHOULDER")
	end
	press("PADDDOWN")
	local was = select(3, P.At())
	T.eq(was.kind, "quest")
	ns.cdb.closed[was.zone or was.q.zone] = true
	ns.RenderList()
	WOW.Advance(0.2)
	local _, stop, r = P.At()
	T.ok(stop and stop:IsVisible() and r, "on another row")
	T.ok(r.q ~= was.q)
	T.eq(P.point.key, ns.Logic.RowKey(r), "and it knows: the frame it was on is another row's now")
	press("PAD2")
	T.eq(ns.frame:IsShown(), false)
	open()
	press("PAD1")
	for _ = 1, 30 do
		if P.Within((select(2, P.At())), ns.F.pageStrip) then
			break
		end
		press("PADDDOWN")
	end
	local b = select(2, P.At())
	T.ok(P.Within(b, ns.F.pageStrip), "on a button of the foot")
	b:Hide()
	WOW.Advance(0.2)
	T.ok(select(2, P.At()) ~= b and select(2, P.At()):IsVisible())
	T.eq(#ns.errors, 0)
end)
-- it hangs on a row that isn't there
T.catches("\t\tif not f then\n\t\t\tland()\n\t\telseif", "\t\tif not f then\n\t\t\tP.Say()\n\t\telseif")

T.test("the settings opened over a quest's page: shut, the pointer is back where it was on it", function()
	open()
	press("PAD1")
	press("PADDDOWN")
	local was = select(2, P.At())
	ns.OpenOptions("Sound")
	WOW.Advance(1)
	T.eq(part(), "options")
	press("PAD2")
	WOW.Advance(1)
	T.eq(part(), "page")
	T.eq(select(2, P.At()), was)
	T.eq(#ns.errors, 0)
end)

----------------------------------------
-- The prompts
----------------------------------------
-- The icons a frame of the strip shows, by what they are drawn from.
local function icons()
	local out = {}
	for _, t in ipairs({ P.strip:GetRegions() }) do
		if t:GetObjectType() == "Texture" and t:IsShown() and t:GetAtlas() then
			out[#out + 1] = t:GetAtlas():match("^gamepad%-xbox1%-(.+)%-normal$")
		end
	end
	return table.concat(out, " ")
end

T.test("the strip says what each button does here, and only what it does; focused already: Unfocus", function()
	open()
	T.eq(says(), "Select, Focus, More, Map, Zone, Close")
	press("PAD3")
	T.eq(says(), "Select, Unfocus, More, Map, Zone, Close")
	press("PADLSHOULDER")
	T.eq(says(), "Select, More, Map, Zone, Close", "a zone isn't focused")
	press("PADDDOWN")
	press("PADBACK")
	T.eq(says(), "Done, End search", "typing: the rest is the keyboard's")
	ns.F.search:ClearFocus()
	T.ok(says():find("Close", 1, true), "nothing typed: shut by itself")
	press("PADBACK")
	ns.F.search:SetText("a")
	WOW.Advance(0.5)
	press("PADDDOWN")
	T.ok(says():find("Select", 1, true) and says():find("End search", 1, true), says())
	press("PAD2")
	T.ok(says():find("Close", 1, true), says())
	onRow(ns.M.byId[6184].title)
	press("PAD1")
	T.eq(says(), "Unfocus, Options, Chain, Quest, Back")
	P.Enter("chain")
	T.eq(says(), "Open, Map, Quest, Back")
	press("PAD2")
	press("PAD4")
	T.eq(says(), "Select, Back")
	T.eq(#ns.errors, 0)
end)
-- the search box opened: the words before it stay
T.catches('{ "OnEditFocusGained", "OnEditFocusLost" }', '{ "OnEditFocusLost" }')
-- Map offered with no map there
T.catches('\tif ns.MapDock.Docked() then\n\t\tout[#out + 1] = { "PADDLEFT", "Map" }', '\tif false then\n\t\tout[#out + 1] = { "PADDLEFT", "Map" }')

T.test("the strip under the window: at its right end, the settings' at its left; as wide as its prompts; the controller's own icons", function()
	open()
	T.eq(icons(), "buttona buttonx buttony dpadleft trigger-lb trigger-rb buttonb")
	local s, f, A = T.box(ns, P.strip), T.box(ns, ns.frame), ns.Layout.pad.strip
	T.near(s.x + s.w, f.x + f.w - A.x, 0.01, "its right end")
	T.near(s.y, f.y + f.h + A.y, 0.01, "under it")
	T.near(s.h, A.h, 0.01)
	local wide = s.w
	local prev = -1
	for _, t in ipairs({ P.strip:GetRegions() }) do
		if t:IsShown() and t:GetObjectType() == "FontString" then
			local b = T.box(ns, t)
			T.ok(b.x > prev, "in a row")
			prev = b.x + t:GetStringWidth() / ns.Layout.k
			T.ok(prev <= s.x + s.w - A.pad + 0.01, "in it")
		end
	end
	press("PAD4")
	T.ok(T.box(ns, P.strip).w < wide, "two prompts: shorter")
	T.eq(icons(), "buttona buttonb")
	press("PAD2")
	ns.OpenOptions("Sound")
	WOW.Advance(1)
	T.near(T.box(ns, P.strip).x, f.x + A.x, 0.01, "its left end")
	T.eq(#ns.errors, 0)
end)
-- always at the right
T.catches('local side = left and "LEFT" or "RIGHT"', 'local side = "RIGHT"')

T.test("another make of controller: the icons the game gives for it", function()
	local name = InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture
	InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture = function(key)
		return "gamepad-ps5-" .. key
	end
	open()
	local found
	for _, t in ipairs({ P.strip:GetRegions() }) do
		found = found or t:GetObjectType() == "Texture" and t:IsShown() and t:GetAtlas() == "gamepad-ps5-PAD1"
	end
	InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture = name
	T.ok(found)
end)
-- an Xbox's always
T.catches("if not (ok and name and ns.Atlas(t, name)) then", "if true then")

-- What has its button's icon on it now.
local function badged()
	local out = {}
	for name, on in pairs({ search = ns.F.searchBtn, back = ns.F.swapBack, tab1 = ns.F.chainTabs and ns.F.chainTabs.tabs[1],
		tab2 = ns.F.chainTabs and ns.F.chainTabs.tabs[2], accept = ns.F.popup and ns.F.popup.accept, cancel = ns.F.popup and ns.F.popup.cancel }) do
		for _, c in ipairs({ on:GetChildren() }) do
			for _, t in ipairs({ c:GetRegions() }) do
				if c:IsShown() and t.GetAtlas and (t:GetAtlas() or ""):find("^gamepad") then
					out[#out + 1] = name
				end
			end
		end
	end
	table.sort(out)
	return table.concat(out, " ")
end

T.test("a button's icon by what it presses, while it does: search, Back, the chain's halves, the abandon question", function()
	open()
	T.eq(badged(), "search")
	press("PAD1")
	T.eq(badged(), "back")
	P.Enter("chain")
	T.eq(badged(), "back tab1 tab2")
	press("PAD2")
	press("PAD2")
	press("PAD4")
	choose("Abandon")
	T.eq(badged(), "accept cancel")
	press("PAD2")
	press("PADDLEFT")
	T.eq(badged(), "", "on the map: none")
	T.eq(#ns.errors, 0)
end)
-- they stay on
T.catches("\t\t\tb.f:SetShown(on ~= nil)\n", "")

----------------------------------------
-- The menu
----------------------------------------
T.test("the menu: under its row, or over it near the window's foot; its lines from edge to edge, lit in turn; shut with the window", function()
	open()
	ns.ToggleAll(true)
	WOW.Advance(1)
	for _ = 1, 80 do
		press("PADLSHOULDER")
	end
	press("PAD4")
	local r, m = P.Measure(ns.ListRowFrame(ns.Logic.RowKey(ns.rows[1]))), P.Measure(P.menu)
	T.ok(m.top >= r.bottom, "under it")
	local first = P.menu.first
	local b, box = T.box(ns, first), T.box(ns, P.menu)
	T.near(b.x, box.x, 0.01)
	T.near(b.w, box.w, 0.01)
	T.ok(first.hot:IsShown())
	press("PADDDOWN")
	T.ok(not first.hot:IsShown() and select(2, P.At()).hot:IsShown())
	press("PAD2")
	press("PADLSHOULDER")
	for _ = 1, 100 do
		press("PADDDOWN")
		if select(3, P.At()) == ns.rows[#ns.rows] then
			break
		end
	end
	press("PAD4")
	r, m = P.Measure(ns.ListRowFrame(ns.Logic.RowKey(ns.rows[#ns.rows]))), P.Measure(P.menu)
	T.ok(m.bottom <= r.top + 1, "over it")
	ns.Hide()
	T.eq(P.menu:IsShown(), false)
	ns.Show()
	WOW.Advance(1)
	T.eq(P.menu:IsShown(), false)
	press("PAD4")
	T.ok(P.menu:IsShown())
	WOW.EnterCombat()
	WOW.Advance(0.2)
	T.eq(P.menu:IsShown(), false, "nor left without the controller")
	WOW.LeaveCombat()
	T.eq(#ns.errors, 0)
end)
-- it runs off the window's foot
T.catches("local over = room < menu:GetHeight() * menu:GetEffectiveScale()", "local over = false")

----------------------------------------
-- The settings
----------------------------------------
T.test("the settings: Reset asks, B there says no and stays; a covered switch isn't pressed", function()
	open()
	ns.OpenOptions("Window")
	WOW.Advance(1)
	ns.Opt.Win.Ask(true)
	WOW.Advance(0.5)
	T.ok(ns.Opt.Win.panel.no:IsVisible())
	press("PAD2")
	WOW.Advance(0.5)
	T.ok(ns.F.options:IsShown(), "still open")
	press("PAD2")
	WOW.Advance(1)
	T.ok(not ns.F.options:IsShown())
	T.eq(#ns.errors, 0)
end)
-- B on the question shuts the settings
T.catches("\t\tW.Ask(false)\n\telse\n\t\tW.Go()", "\t\tW.Go()\n\telse\n\t\tW.Go()")

T.test("who else is on the quest: Right goes onto the mark on its row, Left back to the row; Up and Down go on from it", function()
	open()
	ns.Party.fake = 2
	ns.RenderList()
	WOW.Advance(0.5)
	local _, f, r = P.At()
	T.ok(f.pill and f.pill:IsVisible(), "the mark")
	press("PADDRIGHT")
	T.eq(select(2, P.At()), f.pill)
	T.ok(ns.PadOn(f.pill), "it says who")
	press("PADDLEFT")
	T.eq(select(3, P.At()), r)
	T.ok(ours())
	press("PADDRIGHT")
	press("PADDDOWN")
	T.ok(select(3, P.At()) ~= r and part() == "list")
	ns.Party.fake = nil
	T.eq(#ns.errors, 0)
end)
-- Right finds nothing on a row
T.catches("all[1].stop = on.stop.pill", "all[1].stop, all[1] = on.stop.pill, nil")

T.test("the settings: A on a choice of words takes the next one, after the last the first", function()
	open()
	ns.OpenOptions("Window")
	WOW.Advance(1)
	for _ = 1, 12 do
		local _, stop = P.At()
		if stop.only and stop.only.spec.field == "mapSide" then
			break
		end
		press("PADDDOWN")
	end
	T.eq(select(2, P.At()).only.spec.field, "mapSide")
	local was = ns.Setting("mapSide")
	press("PAD1")
	T.ok(ns.Setting("mapSide") ~= was)
	press("PAD1")
	T.eq(ns.Setting("mapSide"), was, "round again")
	T.eq(#ns.errors, 0)
end)
-- it stops at the last
T.catches("last.on and first.value or c.Next(1)", "c.Next(1) or last.value")

T.test("rewards at the end of a long page: Down comes to them, all of each in sight; Up from the buttons under it to what is in sight", function()
	open({ before = long })
	ns.Layout.rw.pin.share = 0 -- in the page's flow, as where they fit no foot
	ns.RenderPage()
	press("PAD1")
	P.Enter("page", true)
	local area = ns.F.pageArea
	local function whole()
		local a, s = P.Measure(area), P.Measure((select(2, P.At())))
		return s.top >= a.top - 1 and s.bottom <= a.bottom + 1
	end
	local seen = {}
	for _ = 1, 60 do
		press("PADDDOWN")
		local _, stop = P.At()
		if stop and stop.item then
			T.ok(P.Within(stop, area), "in the page")
			T.ok(whole(), stop.item.name .. ": all of it")
			if stop.item.name == "Claw Gloves" and not seen["Claw Gloves"] then -- the next line of them half under the fold
				local belt
				for _, p in ipairs(P.Stops("page")) do
					belt = p.stop.item and p.stop.item.name == "Tusk Belt" and p.stop or belt
				end
				local now, a = P.Measure(belt), P.Measure(area)
				ns.ScrollPage((now.y - a.bottom) / (area:GetEffectiveScale() * ns.Layout.k))
				now = P.Measure(belt)
				T.ok(now.top < a.bottom and now.bottom > a.bottom + 1, "half of it")
			end
			seen[stop.item.name] = true
		elseif stop and P.Within(stop, ns.F.pageStrip) then
			break
		end
	end
	T.ok(seen["Claw Gloves"] and seen["Tusk Belt"], "both lines of them")
	T.ok(P.Within((select(2, P.At())), ns.F.pageStrip), "then the buttons")
	ns.ScrollPage(-120)
	local off = ns.S.pageOff
	press("PADDUP")
	T.eq(select(2, P.At()), nil, "Up: into its words, no reward in sight")
	T.ok(ns.S.pageOff < off and ns.S.pageOff > 0, "read on upwards")
	for _ = 1, 10 do
		press("PADDUP")
	end
	T.eq(ns.S.pageOff, 0, "to its top")
	T.eq(#ns.errors, 0)
end)
-- off to the bar over the page
T.catches("return past and further(way, true) or take(p)", "return take(p)")
-- one half under the fold is left so
T.catches("\t\tscroll(d / unit)\n", "")

T.test("a button's light is on while the pointer is on it, which the mouse isn't", function()
	open()
	local lit = {}
	local cog = ns.F.cog
	cog.LockHighlight = function()
		lit[#lit + 1] = "on"
	end
	cog.UnlockHighlight = function()
		lit[#lit + 1] = "off"
	end
	for _ = 1, 80 do
		press("PADLSHOULDER")
	end
	for _ = 1, 4 do
		if select(2, P.At()) == cog then
			break
		end
		press("PADDUP")
		for _ = 1, 8 do
			if select(2, P.At()) == cog then
				break
			end
			P.Across(-1)
		end
	end
	T.eq(select(2, P.At()), cog)
	press("PADDDOWN")
	T.eq(table.concat(lit, " "), "on off")
	T.eq(#ns.errors, 0)
end)
-- never lit
T.catches("\t\t\ton.stop:LockHighlight()\n", "")
