-- combatclose: the log closed in a fight (the user, 22 Dec 2026: "Closes fully", docs/decisions/map-view.md). The game
-- refuses add-on code its map's shut in combat, so the close box and L go through Blizzard's own close button
-- (UI/Frame/MapDockPanel.lua, App/Keys.lua): the map and the window shut together. What can't (/cql, an add-on's Toggle,
-- a refusal) takes the map out of sight at once and shuts it when the fight ends. Never the game's half-empty map
-- window on its own, whatever the route; the same fight's reopen, the fight's end, M, Esc and a map link after each.
local AZ, AZ_UI = 16, 1447

-- The window open in Map mode with Blizzard's map docked. panel: the game's quest list left open on it by a tracker's
-- click (parked out of sight, the map's own window 333 wider).
local function open(panel)
	local w = T.FakeMap()
	local filter = CreateFrame("Button", nil, w) -- hung off the nav bar's end, as Forever has it
	filter:SetSize(32, 32)
	filter:SetPoint("LEFT", w.NavBar, "RIGHT", 10, -2)
	w.NavBar:SetSize(500, 34)
	w.WorldMapTrackingOptionsButton = filter
	T.MockLog()
	T.FakeQuestie({ zones = { ui = { [AZ] = AZ_UI } } })
	local ns = T.Load({ cdb = { selected = 92069 } })
	ns.Show()
	w.deliver()
	w.deliver()
	if panel then
		w.questLogWidth = 333
		QuestMapFrame:SetSize(333, 500)
		QuestMapFrame:SetPoint("TOPRIGHT", w, "TOPRIGHT", -3, -25)
		QuestMapFrame:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", -3, 3)
		QuestMapFrame:Show()
		w:SetWidth(702 + 333)
		WOW.NextFrame()
		T.ok(ns.MapDock.Parked(), "fixture: the game's list parked")
	end
	T.ok(ns.MapDock.Docked(), "fixture: docked")
	return ns, w
end

-- The close box under the pointer: Blizzard's own while the map is docked and lies over the window.
local function closeBox(ns)
	local F = ns.F
	local over = F.shut and F.shut:IsVisible() and WorldMapFrame:GetRaisedFrameLevel() > ns.frame:GetRaisedFrameLevel()
	return over and F.shut or F.close
end

local function pressX(ns)
	WOW.MouseClick(closeBox(ns))
end

local function pressL()
	WOW.PressKey("L")
end

local function slash()
	SlashCmdList.CLEANQUESTLOG("")
end

-- f on the screen: shown, and not wholly off its left edge.
local function inView(f)
	return f:IsVisible() and (f:GetRight() or 0) > 0
end

-- Nothing of the log or the game's map left on the screen, and nothing asked of the game that it refuses.
local function gone(ns, w, what)
	T.eq(ns.frame:IsShown(), false, what .. ": the window shut")
	T.eq(inView(w), false, what .. ": no map left on the screen")
	T.eq(inView(w.NavBar), false, what .. ": nor its path bar")
	T.eq(inView(w.WorldMapTrackingOptionsButton), false, what .. ": nor its filter button")
	T.eq(w.BlackoutFrame:IsVisible(), false, what .. ": no blackout")
	T.eq(WOW.blockedPanels or 0, 0, what .. ": nothing refused")
end

-- The game's map as the game had it, for its next show.
local function putBack(ns, w, what)
	local p, rel, _, x = w:GetPoint(1)
	T.eq(ns.MapDock.Docked(), false, what .. ": let go")
	T.ok(p == "TOPLEFT" and rel == UIParent and x == 16, what .. ": its own place")
	T.eq(w:GetScale(), 1, what .. ": its own scale")
	T.eq(w:GetHeight(), 534, what .. ": its own size")
	T.ok(w.BorderFrame:IsShown(), what .. ": its border")
	T.eq(select(2, w.NavBar:GetPoint(1)), w, what .. ": its path bar on it")
	T.eq(select(2, w.WorldMapTrackingOptionsButton:GetPoint(1)), w.NavBar, what .. ": its filter button too")
	T.eq(ns.MapDock.Parked(), false, what .. ": its quest list back in it")
	T.eq(ns.MapDock.driver:GetScript("OnUpdate"), nil, what .. ": the watch stopped")
end

local function note(ns)
	local n = ns.F.mmMap.note
	return n:IsVisible() and n:GetText() or nil
end

----------------------------------------
-- The close box and L: the game shuts its own map
----------------------------------------
for _, panel in ipairs({ false, true }) do
	for name, press in pairs({ ["the close box"] = pressX, L = pressL }) do
		local with = panel and " (the game's quest list open on the map)" or ""
		T.test("in a fight, " .. name .. " shuts the window and the map together" .. with, function()
			local ns, w = open(panel)
			WOW.EnterCombat()
			press(ns)
			T.eq(w:IsShown(), false, "the map really shut, at once")
			gone(ns, w, "at once")
			WOW.NextFrame()
			gone(ns, w, "the next frame")
			putBack(ns, w, "in the fight")
			-- reopened in the same fight: the window with the placeholder map; the fight over, the map joins
			ns.Show()
			WOW.NextFrame()
			T.ok(ns.frame:IsShown(), "reopened")
			T.eq(note(ns), "The map joins once combat ends.", "the placeholder")
			T.eq(inView(w), false, "no map of the game's yet")
			T.eq(w.refused or 0, 0, "none asked for in the fight")
			WOW.LeaveCombat()
			WOW.NextFrame()
			w.deliver()
			w.deliver()
			T.ok(ns.MapDock.Docked() and inView(w), "the map joins")
			T.eq(note(ns), nil, "the note gone")
		end)
		T.test("in a fight, " .. name .. ", then the fight ends: all stays shut, and opens as ever" .. with, function()
			local ns, w = open(panel)
			WOW.EnterCombat()
			press(ns)
			WOW.LeaveCombat()
			WOW.NextFrame()
			gone(ns, w, "after")
			putBack(ns, w, "after")
			ns.Show()
			w.deliver()
			w.deliver()
			T.ok(ns.MapDock.Docked() and inView(w), "opened: docked")
		end)
	end
end

T.test("L in a fight on the up half too (ActionButtonUseKeyDown 0); again in the fight: the window, no map", function()
	local ns, w = open()
	WOW.cvars.ActionButtonUseKeyDown = "0"
	WOW.EnterCombat()
	pressL()
	T.eq(w:IsShown(), false)
	gone(ns, w, "L")
	pressL()
	T.ok(ns.frame:IsShown(), "L opens it again")
	T.eq(note(ns), "The map joins once combat ends.")
	pressL()
	gone(ns, w, "L once more")
	WOW.LeaveCombat()
end)

T.test("out of combat the same ways shut both; the close box is one box, whichever button is under the pointer", function()
	local ns, w = open()
	local F = ns.F
	T.ok(F.shut:IsVisible() and not F.close:IsShown(), "docked: Blizzard's close button in our box's place")
	for _, get in ipairs({ "GetLeft", "GetTop", "GetRight", "GetBottom" }) do
		T.near(F.shut[get](F.shut) * F.shut:GetEffectiveScale(), F.close[get](F.close) * F.close:GetEffectiveScale(), 0.01,
			"the same box: " .. get)
	end
	T.eq(F.shut:GetParent(), w, "the map's: its click shuts its parent")
	pressX(ns)
	gone(ns, w, "the close box")
	putBack(ns, w, "the close box")
	T.ok(F.close:IsShown() and not F.shut:IsShown(), "our own box back")
	ns.Show()
	T.eq(closeBox(ns), F.close, "the map still opening: our own box")
	pressX(ns)
	w.deliver()
	WOW.NextFrame()
	gone(ns, w, "shut while it opened")
	pressL()
	w.deliver()
	w.deliver()
	T.eq(closeBox(ns), F.shut, "docked again")
	pressL()
	gone(ns, w, "L")
	putBack(ns, w, "L")
end)

T.test("L with the window shut and the game's own map open: the map is taken, never shut", function()
	local ns, w = open()
	pressL()
	for _, fight in ipairs({ false, true }) do
		if fight then
			WOW.EnterCombat()
		end
		w.queue = { 947 }
		w.deliver() -- M: the game shows its map
		T.ok(w:IsShown() and not ns.frame:IsShown(), "the game's map alone")
		pressL()
		WOW.NextFrame()
		T.ok(ns.frame:IsShown() and w:IsShown() and ns.MapDock.Docked(), "L opens the window over it")
		pressL()
		gone(ns, w, "and L shuts both")
	end
	WOW.LeaveCombat()
end)

T.test("a map locked in combat (a secure frame hung on it): the close box and L still shut both", function()
	for _, press in ipairs({ pressX, pressL }) do
		local ns, w = open()
		w.IsProtected = function()
			return true
		end
		WOW.EnterCombat()
		press(ns)
		T.eq(w:IsShown(), false, "the game shuts it")
		gone(ns, w, "locked")
		WOW.LeaveCombat()
		WOW.NextFrame()
		putBack(ns, w, "once combat ends")
	end
end)

T.test("a map locked in combat, a click on the window raising it over the map: a close box still on top", function()
	local ns, w = open()
	w.IsProtected = function()
		return true
	end
	WOW.EnterCombat()
	ns.frame:Raise() -- the game, on a click; the locked map isn't raised after it (ns.Stack)
	WOW.NextFrame()
	T.eq(closeBox(ns), ns.F.close, "fixture: the window over the map")
	pressX(ns)
	T.eq(ns.frame:IsShown(), false, "it closes the window")
	ns.Show()
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(not ns.F.close:IsShown() and closeBox(ns) == ns.F.shut, "combat over: one box again, the game's")
end)

----------------------------------------
-- What only add-on code can do (/cql, another add-on's Toggle, a click the game refuses): out of sight, then shut
----------------------------------------
local refuse = {
	["/cql"] = slash,
	["another add-on's Toggle"] = function()
		CleanQuestLog.Toggle()
	end,
	["a click the game refuses"] = function(ns)
		local f = closeBox(ns)
		f:Click() -- as add-on code: the game's shut refused, ours follows
		WOW.blockedPanels = nil
	end,
}
for _, panel in ipairs({ false, true }) do
	for name, press in pairs(refuse) do
		local with = panel and " (the game's quest list open on the map)" or ""
		T.test("in a fight, " .. name .. ": the map out of sight at once, shut when the fight ends" .. with, function()
			local ns, w = open(panel)
			WOW.EnterCombat()
			press(ns)
			gone(ns, w, "at once")
			WOW.NextFrame()
			gone(ns, w, "the next frame")
			-- the game's panel layout moves its open map back (another panel opens) and shows its blackout again
			w:ClearAllPoints()
			w:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, 0)
			w.BlackoutFrame:Show()
			WOW.NextFrame()
			gone(ns, w, "moved back by the game")
			WOW.LeaveCombat()
			WOW.NextFrame()
			T.eq(w:IsShown(), false, "shut when the fight ends")
			gone(ns, w, "after")
			putBack(ns, w, "after")
		end)
		T.test("in a fight, " .. name .. ", then open again: the map straight back in its place" .. with, function()
			local ns, w = open(panel)
			local size, opens = w:GetWidth(), #w.opens
			WOW.EnterCombat()
			press(ns)
			WOW.NextFrame()
			ns.Show()
			T.eq(select(2, w:GetPoint(1)), ns.F.mmMap, "in its slot at once")
			T.near(w:GetWidth(), size, 0.01, "at the slot's size")
			T.eq(note(ns), nil, "no placeholder")
			T.eq(closeBox(ns), ns.F.shut, "the close box the game's again")
			T.eq(select(2, w.NavBar:GetPoint(1)), ns.F.mmCrumbSlot, "its path bar in our band again")
			WOW.NextFrame()
			T.eq(ns.MapDock.PanelShown(), false, "the game's list out of sight")
			WOW.LeaveCombat()
			WOW.NextFrame()
			T.ok(ns.frame:IsShown() and inView(w) and ns.MapDock.Docked(), "and stays once the fight ends")
			T.eq(w.refused or 0, 0, "no open refused")
			T.ok(#w.opens >= opens)
			pressX(ns)
			gone(ns, w, "shut out of combat")
			putBack(ns, w, "shut out of combat")
		end)
	end
end

T.test("the map out of sight, then the game shuts it (Esc): put back at once; the game's next show is its own", function()
	local ns, w = open()
	WOW.EnterCombat()
	slash()
	WOW.NextFrame()
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(w:IsShown(), false)
	putBack(ns, w, "in the fight")
	w:Show() -- M again
	WOW.NextFrame()
	T.ok(inView(w) and not ns.frame:IsShown(), "the game's map, its own window")
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(inView(w), "and left alone when the fight ends")
end)

T.test("the map out of sight, then maximised by the game (M): the player's, at the game's place, left open", function()
	local ns, w = open()
	WOW.EnterCombat()
	slash()
	WOW.NextFrame()
	w.maxed = true
	w:ClearAllPoints()
	w:SetPoint("TOP", UIParent, "TOP", 0, 0)
	w:SetSize(1300, 700)
	w.BlackoutFrame:Show()
	WOW.NextFrame()
	T.ok(inView(w), "in view")
	T.eq((w:GetPoint(1)), "TOP", "where the game put it")
	T.near(w:GetWidth(), 1300, 0.01, "at the game's size")
	T.ok(w.BorderFrame:IsShown() and w.BlackoutFrame:IsShown(), "whole")
	T.eq(ns.MapDock.Docked(), false)
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.ok(inView(w), "left open when the fight ends")
	T.eq(ns.MapDock.driver:GetScript("OnUpdate"), nil, "the watch stopped")
end)

T.test("our open's map arriving in a fight after the window shut again: never in view, shut when it ends", function()
	for _, locked in ipairs({ false, true }) do
		local ns, w = open()
		pressX(ns)
		ns.Show()
		ns.Hide() -- shut before the game showed the map
		WOW.EnterCombat()
		w.IsProtected = function()
			return locked
		end
		w.deliver()
		if not locked then -- (a locked one can't be moved)
			gone(ns, w, "arrived")
		end
		ns.Show() -- opened and shut again in the fight: still owed
		ns.Hide()
		WOW.NextFrame()
		WOW.LeaveCombat()
		WOW.NextFrame()
		gone(ns, w, "after")
		putBack(ns, w, "after")
		T.eq(GetCVar("miniWorldMap"), "0", "the player's settings back")
	end
end)

T.test("opened in a fight and closed in it, the map never joined: the window alone comes and goes", function()
	local ns, w = open()
	pressX(ns)
	WOW.EnterCombat()
	for _, press in ipairs({ pressX, pressL, slash }) do
		ns.Show()
		T.eq(note(ns), "The map joins once combat ends.")
		T.eq(closeBox(ns), ns.F.close, "our own close box: no map to shut")
		press(ns)
		gone(ns, w, "shut")
	end
	WOW.LeaveCombat()
	WOW.NextFrame()
	T.eq(#w.queue, 0, "no map opened after")
	T.eq(w:IsShown(), false)
end)
