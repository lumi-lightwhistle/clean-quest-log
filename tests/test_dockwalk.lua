-- dockwalk: the docked map through some hundred random steps, seeded so that every run (on any machine) takes the same ones: the window opened
-- and shut every way there is, in fights and out of them; quests picked and left; the game's map asked for, turned, made large or small, moved
-- or shut by the game or the player, its quest list opened beside it; a late or a lost open; a map locked in the fight; the window's scale. On
-- both stand-in maps: T.FakeMap, whose opens come late, and test_redirect.lua's, with the game's own ways into its log.
-- After every step that let a frame go by:
--   nothing was asked of the game that it refuses (the red "Interface action failed");
--   the game's map is never half ours: docked it fills its slot, else it is whole, as the game has it, or out of sight with all its parts;
--   a map the player asked the game for is in view;
--   the window shut: no map left behind, but one the player asked the game for; open: none beside it that nobody asked for.
-- And whenever all has come to rest, the fight over: with the window the map is docked, at the map of what is open (or the slot says why not);
-- without it the game has everything back, the player's own map settings too.
T.Borrow("test_redirect.lua")

local layOut = REDIRECT.layOut
local LIST, LARGE = 333, { 1703, 1200 } -- the quest list's width; the maximised map
local MAPS = { 1447, 1453, 1429, 947 } -- what the player turns the map to
local HOME = { 1453, 1429 } -- where the player stands, by turns
local ART = { layerWidth = 1002, layerHeight = 668, minScale = 1, maxScale = 3, additionalZoomSteps = 2 }

-- Park and Miller's generator (as test_random.lua's): r(n): 1 to n; r(): 0 to 1.
local function generator(seed)
	local x = seed
	return function(n)
		x = x * 16807 % 2147483647
		return n and x % n + 1 or x / 2147483647
	end
end

----------------------------------------
-- The game's map
----------------------------------------
-- The map and what it refused an add-on in a fight. late: T.FakeMap, else test_redirect.lua's.
local function build(late, r)
	local w, refused = late and T.FakeMap() or REDIRECT.game(), {}
	if late then
		w.questLogWidth, w.late = LIST, true
		w.showFirst = r(2) == 1
		local open = C_Map.OpenWorldMap -- (an open comes late; a map that shows is turned at once)
		C_Map.OpenWorldMap = function(ui)
			open(ui)
			if w:IsShown() and not WOW.lockdown then
				w.queue = {}
				w.setMap(ui)
			end
		end
		w.afterShow = function()
			if w:IsShown() and not w.laid then
				w.laid = true
				WOW.Secure(layOut, w)
			end
		end
		w:HookScript("OnHide", function()
			w.laid = nil
		end)
		QuestMapFrame:SetSize(LIST, 500)
		QuestMapFrame:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -25)
		QuestMapFrame:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
	end
	w.NavBar:SetSize(500, 34)
	local filter = CreateFrame("Button", nil, w)
	filter:SetSize(32, 32)
	filter:SetFrameStrata("HIGH")
	filter:SetPoint("LEFT", w.NavBar, "RIGHT", 10, -2)
	w.WorldMapTrackingOptionsButton = filter
	w.IsProtected = function()
		return w.locked or false
	end
	for _, f in ipairs({ w, w.NavBar, QuestMapFrame }) do -- a locked one is moved by the game alone in a fight
		for _, m in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetFrameStrata", "SetHitRectInsets", "SetScale" }) do
			local real = f[m]
			f[m] = function(...)
				if w.locked and WOW.lockdown and not WOW.secure then
					refused[#refused + 1] = m
					return
				end
				return real(...)
			end
		end
	end
	layOut(w)
	w.strata = w:GetFrameStrata()
	return w, refused
end

local function on(f, i)
	return (select(2, f:GetPoint(i or 1)))
end

-- Why it isn't in the slot as it should be, else nil.
local function notDocked(ns, w)
	local F, arrow, nav, filter = ns.F, w.BorderFrame.MaximizeMinimizeFrame, w.NavBar, w.WorldMapTrackingOptionsButton
	local small = ns.Layout.mm.crumb.scale
	return on(w) ~= F.mmMap and "not in its slot" or (on(nav) ~= F.mmCrumbSlot or on(nav, 2) ~= F.mmCrumbSlot) and "its path bar isn't in ours"
		or on(filter) ~= F.mmFilterSlot and "its filter button isn't in ours"
		or (nav:GetScale() ~= small or filter:GetScale() ~= small) and "its path bar or filter button isn't at ours' scale"
		or w.BorderFrame:IsShown() and "its border shows" or w.BlackoutFrame:IsShown() and "its blackout shows"
		or w.SidePanelToggle:IsShown() and "its side button shows" or ns.MapDock.PanelShown() and "its quest list shows"
		or math.abs(w:GetEffectiveScale() - F.mmMap:GetEffectiveScale()) > 1e-6 and "not at the window's scale"
		or math.abs(w:GetHeight() - 69 - F.mmMap:GetHeight()) > 0.5 and "not of its slot's size"
		or not (F.shut:IsShown() and F.shut:IsEnabled()) and "no close button of the game's" or F.mmMap.note:IsShown() and "a note over it"
		or F.arrow ~= (not w.maxed and arrow or nil) and "the title bar's arrow is the wrong one"
		or w:GetFrameStrata() ~= ns.frame:GetFrameStrata() and "not in the window's strata" or nil
end

-- What of it isn't as the game has it, else nil.
local function notWhole(ns, w)
	local list, filter, spacer = QuestMapFrame, w.WorldMapTrackingOptionsButton, w.TitleCanvasSpacerFrame
	local arrow = w.BorderFrame.MaximizeMinimizeFrame
	for i = 1, w.NavBar:GetNumPoints() do
		local point, rel, _, x = w.NavBar:GetPoint(i)
		if rel ~= (spacer or w) or spacer and point == "TOPLEFT" and x ~= (w.maxed and 8 or 64) then
			return "its path bar isn't on it"
		end
	end
	local point, rel, _, x = w:GetPoint(1)
	local width, height = w.maxed and LARGE[1] or 702 + (list:IsShown() and LIST or 0), w.maxed and LARGE[2] or 534
	return (rel ~= UIParent or point ~= (w.maxed and "TOP" or "TOPLEFT") or x ~= (w.maxed and 0 or 16))
			and ("%s at %s %d, not in the game's place"):format(w.maxed and "large" or "small", point, x)
		or w:GetScale() ~= 1 and "not at its own scale"
		or (math.abs(w:GetWidth() - width) > 0.5 or math.abs(w:GetHeight() - height) > 0.5) and ("%.0f x %.0f"):format(w:GetSize())
		or not w.BorderFrame:IsShown() and "without its border" or w.SidePanelToggle:IsShown() == w.maxed and "its side button is wrong"
		or w.BlackoutFrame:IsShown() ~= w.maxed and "its blackout is wrong" or w.NavBar:GetScale() ~= 1 and "its path bar has our scale"
		or on(filter) ~= w.NavBar and "its filter button isn't on its path bar" or filter:GetScale() ~= 1 and "its filter button has our scale"
		or on(list) ~= w and "its quest list is put away" or ns.F.shut:IsShown() and "our close button lies over it"
		or arrow and on(arrow) ~= w.BorderFrame and "its arrow is still in our title bar"
		or (w:GetFrameStrata() ~= w.strata or filter:GetFrameStrata() ~= "HIGH") and "in our strata" or nil
end

----------------------------------------
-- A walk
----------------------------------------
local function walk(seed, late, count)
	local r = generator(seed)
	T.MockLog()
	T.FakeQuestie({ zones = { ui = { [16] = 1447, [28] = 1422, [46] = 1428, [331] = 1440, [361] = 1448, [618] = 1452 } } })
	local w, refused = build(late, r)
	WOW.nested = seed % 4 == 1 and "at once" or nil
	for _, ui in ipairs({ 1447, 1422, 1428, 1440, 1448, 1452, 1453, 1429, 947, 946 }) do
		WOW.mapArt[ui] = { layer = ART }
	end
	WOW.playerMap = HOME[1]
	local own, setCVar = { miniWorldMap = r(3) == 1 and "0" or "1", questLogOpen = r(2) == 1 and "1" or "0" }, SetCVar -- the player's
	for k, v in pairs(own) do
		WOW.cvars[k] = v
	end
	SetCVar = function(k, v)
		if WOW.secure and own[k] and not (CleanQuestLogCharDB and CleanQuestLogCharDB.heldCVars) then -- (else the game goes by what we hold)
			own[k] = tostring(v)
		end
		setCVar(k, v)
	end
	local ns = T.Load({ cdb = { selected = 6184 } })
	local D, ids, log = ns.MapDock, {}, {}
	for id in pairs(WOW.quests) do
		ids[#ids + 1] = id
	end
	table.sort(ids)

	local want -- the map to be at once all has come to rest (nil: not known)
	local undrawn -- when a quest was picked last
	local asked = false -- the player asked the game for its map: the window's shut leaves it
	local theirs = false -- and that map showed, the window shut: it stays in view
	local seen = false -- the map was in view as the last frame was drawn: the player can click on it
	local gone = false -- the map was shut, for a moment at least: one asked for in it is gone too
	w:HookScript("OnHide", function()
		gone = true
	end)
	local function fail(what)
		error(("seed %d, step %d: %s (%s, %s; the steps before: %s)"):format(seed, #log, what, D.Stands(),
			WOW.lockdown and "in a fight" or "no fight", table.concat(log, " > ", math.max(1, #log - 11))), 0)
	end
	local function inView()
		return w:IsVisible() and (w:GetRight() or 0) > 0
	end
	local function docked()
		return D.Stands():find("^docked") ~= nil
	end
	local function anyQuest()
		return ids[r(#ids)]
	end
	-- An open of the game's, or its log asked for, in this very frame, still on its way here: what comes of both isn't known.
	local function busy()
		return #(w.queue or {}) > 0 or (" " .. table.concat(ns.Running(), " ") .. " "):find(" redirect ", 1, true) ~= nil
	end
	-- What is open: nil, "list", or the quest whose page it is.
	local function open()
		return ns.frame:IsShown() and (ns.SwapOpen() and ns.S.sel or "list") or nil
	end
	-- The game's own doing, never refused; its map laid out anew when that changed it.
	local function game(fn, ...)
		local function state()
			return ("%s %s %s"):format(tostring(w:IsShown()), tostring(w.maxed), tostring(QuestMapFrame:IsShown()))
		end
		local was = state()
		WOW.Secure(fn, ...)
		if w:IsShown() and state() ~= was then
			WOW.Secure(layOut, w)
		end
	end
	local function byPlayer(fn, ...)
		asked = true
		game(fn, ...)
	end
	local function size(large)
		local ours = docked()
		if seen and inView() and w.maxed ~= large then
			byPlayer(w.Maximize and (large and w.Maximize or w.Minimize) or function()
				w.maxed = large
				QuestMapFrame:SetShown(not large and r(2) == 1)
			end, w)
			if not ours then
				return false -- (its quest list may lead here: the map kept)
			end
		end
	end
	local function turn(ui)
		local owed = want ~= w:GetMapID()
		if w.setMap then
			w.setMap(ui)
		else
			w.mapID = ui
		end
		if docked() then
			return not owed and ui or nil -- (what the fight holds back comes all the same)
		end
		return false
	end

	-- { weight, name, step }: what a step returns is the map wanted from then on (false: not known; nil: the one of what is open, if that changed)
	local steps, total = {}, 0
	local function step(weight, name, fn)
		steps[#steps + 1] = { weight, name, fn }
		total = total + weight
	end
	step(6, "open", function() ns.Show() end)
	step(2, "shut", function() ns.Hide() end)
	step(5, "L", function()
		local was = ns.frame:IsShown()
		WOW.PressKey("L")
		if ns.frame:IsShown() == was then
			fail("L didn't " .. (was and "shut" or "open") .. " the log")
		end
	end)
	step(2, "/cql", function()
		local was = ns.frame:IsShown()
		SlashCmdList.CLEANQUESTLOG("")
		if ns.frame:IsShown() == was then
			fail("/cql didn't " .. (was and "shut" or "open") .. " the log")
		end
	end)
	step(2, "Esc", function() WOW.PressEscape() end)
	step(2, "close box", function()
		local box = ns.F.shut:IsVisible() and ns.F.shut or ns.F.close
		if box:IsVisible() then
			WOW.MouseClick(box)
			if ns.frame:IsShown() then
				fail("the close box didn't shut the log")
			end
		end
	end)
	step(2, "title arrow", function()
		if not (seen and docked() and w:IsShown()) then
			return
		elseif ns.F.arrow then
			byPlayer(w.Maximize, w)
		elseif w.maxed and not WOW.lockdown then -- (in a fight it says why not)
			asked, theirs = true, true
			ns.F.maxBtn:Click()
		end
	end)
	local lockAt -- when that changed last: an add-on needs a frame between two fights for it
	step(6, "fight", function()
		if not WOW.inCombat and lockAt ~= GetTime() then
			WOW.EnterCombat(r(2) == 1 and "lockdown-first" or nil)
		end
	end)
	local function fightOver()
		if WOW.inCombat then
			local two = busy()
			WOW.LeaveCombat()
			if two then
				return false
			end
		end
	end
	step(4, "fight over", fightOver)
	step(1, "lock", function() -- (by an add-on, out of a fight alone)
		if not WOW.lockdown then
			w.locked, lockAt = not w.locked, GetTime()
		end
	end)
	step(5, "quest", function()
		if ns.frame:IsShown() then
			ns.PickQuest(anyQuest())
		end
	end)
	step(4, "Back", function()
		if ns.frame:IsShown() then
			ns.SwapBack()
		end
	end)
	step(1, "icon", function()
		if seen and docked() and inView() then
			ns.MapClick.Open(anyQuest())
			return w:GetMapID()
		end
	end)
	step(2, "turned", function()
		if seen and inView() then
			return turn(MAPS[r(#MAPS)])
		end
	end)
	step(1, "larger", function() return size(true) end)
	step(1, "smaller", function() return size(false) end)
	step(1, "moved", function()
		if w:IsShown() then
			WOW.Secure(layOut, w)
		end
	end)
	step(1, "pushed out", function() game(HideUIPanel, w) end)
	step(2, "scale", function() ns.KeepSettings({ scale = ({ 80, 100, 115 })[r(3)] }) end)
	step(1, "travel", function()
		WOW.playerMap = HOME[r(#HOME)]
		WOW.Fire("ZONE_CHANGED_NEW_AREA")
		return false
	end)
	step(1, "log changed", function() WOW.Fire("QUEST_LOG_UPDATE") end)
	if late then
		step(2, "map key", function()
			if w:IsShown() then
				byPlayer(HideUIPanel, w)
			else
				asked = true
				w.queue[#w.queue + 1] = WOW.playerMap
				return false
			end
		end)
		step(1, "open lost", function()
			w.queue = {}
			return false
		end)
		step(1, "quest list", function()
			if seen and inView() and not w.maxed then
				local ours = docked()
				byPlayer(function()
					QuestMapFrame:SetShown(not QuestMapFrame:IsShown())
				end)
				if not ours then
					return false
				end
			end
		end)
	else
		step(3, "map key", function()
			local ours, was = docked(), open()
			byPlayer(ToggleWorldMap)
			theirs = w:IsShown() and not was -- (it shuts an open window and its map as one)
			if not ours and w:IsShown() then
				return w:GetMapID() -- the last asked for: it is kept
			end
		end)
		step(1, "side button", function()
			if seen and inView() and not w.maxed then
				local ours = docked()
				byPlayer(w.ToggleSidePanel, w)
				if not ours then
					return false
				end
			end
		end)
		step(2, "!", function() byPlayer(ToggleQuestLog) end)
		step(3, "map link", function()
			local ui = MAPS[r(#MAPS)]
			byPlayer(OpenWorldMap, ui)
			theirs = not ns.frame:IsShown()
			return ui
		end)
		step(1, "log at a map", function()
			byPlayer(OpenQuestLog, MAPS[r(#MAPS)])
			return false
		end)
		step(2, "tracker", function()
			local was = open()
			byPlayer(QuestMapFrame_OpenToQuestDetails, anyQuest())
			if open() == was or not (ns.MapContext() or {}).ui then
				return false
			end
		end)
		step(1, "popup", function()
			local p = QuestLogPopupDetailFrame
			game(p:IsShown() and HideUIPanel or QuestUtil.OpenQuestDetails, p:IsShown() and p or anyQuest())
			return false
		end)
	end

	local function check()
		if D.Docked() ~= docked() then
			fail("said to be in the slot, or not, when it is the other way round")
		end
		if #refused > 0 or (w.refused or 0) > 0 or (WOW.blockedPanels or 0) > 0 then
			fail("refused by the game: " .. (refused[1] or (w.refused or 0) > 0 and "OpenWorldMap" or "HideUIPanel"))
		end
		if docked() or not w:IsShown() and #(w.queue or {}) == 0 then
			asked = false -- ours, or shut
		end
		theirs = theirs and w:IsShown() and not ns.frame:IsShown()
		if ns.F.shut:IsVisible() and not ns.frame:IsShown() then
			fail("the window shut, its close button left on the screen")
		end
		if ns.Locked(w) then
			return -- as it stands till the fight ends
		elseif D.Stands():find("back") then
			fail("the window is back and the map free, but it isn't docked")
		elseif docked() then
			local why = notDocked(ns, w)
			if why then
				fail("docked, but " .. why)
			end
		elseif inView() then
			local why = notWhole(ns, w)
			if why then
				fail("the game's map in view, but " .. why)
			elseif not asked then
				fail(ns.frame:IsShown() and "the game's map beside the window" or "the window shut, its map left behind")
			end
		elseif w:IsShown() then
			if theirs then
				fail("the map asked for, but out of sight")
			end
			for name, part in pairs({ ["path bar"] = w.NavBar, ["filter button"] = w.WorldMapTrackingOptionsButton, ["quest list"] = QuestMapFrame }) do
				if part:IsShown() and (part:GetRight() or 0) > 0 then
					fail("the game's map out of sight, but not its " .. name)
				end
			end
		end
	end
	local function frame(seconds, deliver)
		local was, queue = open(), w.queue or {}
		queue.since = #queue > 0 and (queue.since or GetTime()) or nil
		if queue.since and GetTime() - queue.since > D.WAIT then
			w.queue = {} -- (the game's open comes within the ask, this one's later, but never later than we wait for it)
		elseif queue.since and deliver then
			w.deliver()
		end
		if seconds then
			WOW.Advance(seconds)
		else
			WOW.NextFrame()
		end
		if open() ~= was then
			want = nil -- (the game shut it, or its log led here)
		end
		seen = inView()
		check()
	end
	local function rest()
		for _ = 1, 4 do
			frame(0.6, true)
		end
		if WOW.lockdown then
			return
		end
		local is = D.Stands()
		if not ns.frame:IsShown() then
			local why = is ~= "away" and "the map is still " .. is or notWhole(ns, w)
			if why then
				fail("at rest, the window shut: " .. why)
			end
		elseif is == "broken" then
			if not ns.F.mmMap.note:IsShown() then
				fail("no map, and the slot doesn't say why")
			end
		elseif is ~= "docked" then
			fail("at rest, the window open: the map isn't docked")
		elseif want and w:GetMapID() ~= want then
			fail(("the map of %s is %d, it shows %d"):format(tostring(open()), want, w:GetMapID()))
		end
		for k, v in pairs(own) do
			if GetCVar(k) ~= v or ns.cdb.heldCVars then
				fail("the player's " .. k .. " isn't back")
			end
		end
		if D.watch.on ~= (is == "docked") then
			fail("the watch " .. (D.watch.on and "runs on" or "has stopped"))
		end
	end

	local function go()
		local x = r() * total
		local s
		for _, t in ipairs(steps) do
			s, x = t, x - t[1]
			if x <= 0 then
				break
			end
		end
		log[#log + 1] = s[2]
		local was, two = open(), busy()
		gone = false
		local ui = s[3]()
		local now = open()
		theirs = theirs and not now
		if gone then
			want = nil
		end
		if ui ~= nil then
			want = ui and not two and ui or nil
		elseif now and now ~= was then
			local ctx = now ~= "list" and ns.MapContext()
			local wait = undrawn == GetTime() -- (a quest picked in this very frame, never drawn: its map never came)
			want = now == "list" and WOW.playerMap or ctx and ctx.ui or was and not wait and docked() and want or nil
			undrawn = now ~= "list" and GetTime() or nil
			if two then
				want = nil
			end
		end
		x = r()
		if x > 0.93 then
			rest()
		elseif x > 0.4 then
			frame(x > 0.87 and 0.3 or nil, x < 0.8)
		end
	end
	for _ = 1, count do
		go()
	end
	for _, last in ipairs({ "fight over", "shut" }) do
		log[#log + 1] = last
		if last == "shut" then
			ns.Hide()
		else
			w.locked = false
			if fightOver() == false then
				want = nil
			end
		end
		rest()
	end
	return D
end

T.walks = { -- (tools/walks.py)
	late = function(seed)
		walk(seed, true, 150)
	end,
	game = function(seed)
		walk(seed, false, 150)
	end,
}

-- The walks of every run, each with the mistakes it is here to notice: a new one's walk is found with tools/walks.py.
local function on150(seed, late)
	T.test(("walk %d: the docked map whole, in its slot or out of it, through 150 steps (%s)"):format(seed,
		late and "the game's opens late" or "the game's own ways into its log"), function()
		T.eq(walk(seed, late, 150).Stands(), "away")
	end)
end

on150(8)
-- the map left in view as the window goes in a fight; the game asked to shut it then (refused); not shut as the fight ends
T.catches("\t\tD.PutAway(w)\n\t\treturn\n", "\t\treturn\n")
T.catches("elseif at.shut and w:IsShown() and ns.InCombat() then", "elseif false then")
T.catches("\tif at.shut and w:IsShown() then\n", "\tif false then\n")
-- put off the screen without its path bar and filter button; its quest list left there for good; our close button left on the screen, unseen
T.catches("\t\tD.PutOff(w)\n\t\tD.Unhang(w)\n", "\t\tD.PutOff(w)\n")
T.catches("if whole or not f:IsShown() then", "if not f:IsShown() then")
T.catches("\tD.HoldShut(false)\n\tD.Tick()", "\tD.Tick()")
-- a map link followed in a fight, the window shut: the map out of sight all the same
T.catches("\t\tat.shut = false\n\t\tD.Tick()\n", "\t\tD.Tick()\n")
-- a map the game has made large or small since: at the size and place it had before; its path bar where the other size has it
T.catches("\t\tif max == was.max then\n\t\t\treturn was.w, was.h\n\t\tend\n\t\treturn nil\n", "\t\treturn was.w, was.h\n")
T.catches("if not putByUs(w) then", "if false then")
T.catches("if max ~= was.max and spacer then", "if false then")

on150(15)
-- the game's map, opened as a fight ends, beside the window for a moment
T.catches("\t\tD.Tick() -- shown already", "\t\t-- shown already")
-- the title bar's arrow, after the game has made a large map small
T.catches("\t\tD.LendArrow(w)\n\tend\n\tns.Try(", "\tend\n\tns.Try(")

on150(19, true)
-- where the game has put its map since it docked, forgotten, or taken for one at its own scale
T.catches("if not putByUs(w) then", "if false then")
T.catches("p[4] * w:GetScale() / was.scale", "p[4]")
-- a map held back by the fight, though another was asked for since; a click on the map turns it
T.catches("\t\tat.owed = nil\n\t\tif ui == shown then", "\t\tif ui == shown then")
T.catches("\tkeeping = true\n", "")

on150(60, true)
-- the window shut and open again before the game shows the map: shut as it comes, for good
T.catches("at.cancel = nil -- (the window", "local _ = 0 -- (the window")

on150(282)
-- a map the game makes large in the moment the window goes: without its backdrop from then on
T.catches("black = not D.Maxed(w) or black and black:IsShown()", "black = black and black:IsShown()")

on150(380)
-- a map link followed while another map waits for the fight's end
T.catches('\telseif at.is == "docked" then\n\t\tat.owed = nil\n', "")

on150(2255)
-- a map link followed while the window waits for the fight's end: turned away from as it ends
T.catches('elseif at.is == "opening" or at.is == "waiting" or at.back then', "elseif false then")
-- a map asked for (M, a map link) while a locked one waits to be put back
T.catches("\tif at.back then\n\t\tagain(at.view)", "\tif at.back then\n\t\tagain()")
T.catches('\treturn D.at.is == "docked"\n', "\treturn D.at.had ~= nil\n")

on150(2300)
-- the same, let go of as the map is opened after it
T.catches('\t\tD.To("away")\n\t\tagain(at.view)', '\t\tD.To("away")\n\t\tagain()')
