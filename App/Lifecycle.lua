-- Clean Quest Log: the window's life: rendering from the model, show / hide / toggle, the 0.1 s ticker and 5 s
-- watchdog, the warm-up, OpenQuest (the wheel's glide: Core/Scroll.lua). Creates ns.Input, shared by the App files.
local _, ns = ...
local F = ns.F
local Snap = ns.Snapshot

local I = {}
ns.Input = I
local try = ns.Try

----------------------------------------
-- Rendering everything from the model
----------------------------------------
-- Each step guarded (ns.Try, ST1): a step's error leaves that part undrawn, kept for /cql check; the rest still draw.
function ns.RenderAll()
	if not ns.frame then
		return
	end
	try("questie", ns.Questie.BecameReady)
	try("selection", ns.EnsureSelection)
	local reveal = ns.listReveal -- OpenQuest's quest picked while shut: its row scrolled into view
	ns.listReveal = nil
	try("list", ns.RenderList, reveal)
	local opening = ns.pageOpening
	ns.pageOpening = nil
	try("page", ns.RenderPage, opening)
	try("xp bar", ns.RenderXP)
	try("chain pane", ns.RenderDrawer)
	try("buttons", ns.RenderButtons)
end

-- Every setting at once (the settings window's Reset to defaults, Settings/Settings.lua): the list's sizes, the scale,
-- the lay-out, then every draw a setting reaches, as each setter would.
function ns.ApplyAllSettings()
	ns.SizeList()
	if not ns.frame then
		return
	end
	ns.StopSwapMotion()
	ns.ApplyScale()
	ns.ApplyMode()
	if ns.frame:IsShown() then
		ns.RenderAll()
		ns.RenderToolbar()
		ns.RenderMarks()
	end
	if ns.RefreshOptions then
		ns.RefreshOptions()
	end
end

function ns.OnModel()
	if ns.frame and ns.frame:IsShown() then
		ns.RenderAll()
	end
end

-- Data changed under the window (CO5): how data code asks the UI for a redraw (a new model still goes through
-- ns.OnModel), each kind drawn here as it was (a step of the chain on the page: F.pageStep, its items too). "details"
-- (id): a quest's text or rewards read (Data/Details.lua);
-- "items": the item index built or an item named (Data/QuestieRewards.lua); "gold": what quests pay has come
-- (Data/QuestGold.lua); "xp": the player's XP alone moved,
-- "standing": a reputation, "screen": the screen's size or scale (Data/SnapshotLive.lua); "watch": a quest tracked or
-- untracked (Data/QuestActions.lua).
local CHANGED = {
	details = function(id)
		if ns.S.sel == id and Snap.Shown() then
			ns.RenderPage(false)
		end
		ns.RenderTray()
	end,
	items = function()
		if Snap.Shown() then
			if F.pageStep then
				ns.RenderPage(false)
			end
			ns.RenderTray()
		end
	end,
	gold = function() -- drawn once what the whole chain pays is known, and only when it pays
		local chain = Snap.Shown() and ns.SelectedChain()
		local pays = chain and ns.ChainGold(chain)
		if pays and pays.all > 0 then
			if F.pageStep then
				ns.RenderPage(false)
			end
			ns.RenderTray()
		end
	end,
	xp = function()
		ns.RenderXP()
		if ns.DrawerIsOpen() then
			ns.RenderTray()
		end
	end,
	standing = function()
		if Snap.Shown() and ns.DrawerIsOpen() then
			ns.RenderTray()
		end
	end,
	screen = function()
		if Snap.Shown() then
			ns.RenderXP()
		end
	end,
	watch = function()
		ns.RenderButtons()
	end,
}

function ns.DataChanged(what, id)
	CHANGED[what](id)
end

----------------------------------------
-- Show / hide / toggle; the 0.1 s ticker (levels, arrows, the game's abandon popup), the party check, the watchdog
----------------------------------------
I.WATCH_EVERY = 5 -- seconds between the watchdog's signature checks (the user's pick, 15 Dec 2026; was 1)
local ticks = 0

local function tick()
	local f = ns.frame
	if not (f and f:IsShown()) then
		return
	end
	if F.level ~= f:GetFrameLevel() then
		ns.ApplyLevels()
	end
	I.ArrowCheck()
	ns.ButtonsTick()
	if ns.Questie.BecameReady() then
		ns.RenderAll()
	end
	-- Questie itself becoming ready (after its database) opens the way to the chain pane (ns.PaneCan).
	local ready = ns.Questie.QuestieReady()
	if ready ~= I.questieReady then
		I.questieReady = ready
		ns.RenderDrawer()
	end
	Snap.Details.Recheck() -- the page's rewards wait on Questie's items
	ticks = ticks + 1
	if ticks % 10 == 0 then
		ns.CheckChainParty()
		ns.CheckListParty()
	end
	if ticks % (I.WATCH_EVERY * 10) == 0 then
		Snap.Watchdog()
	end
end

local function play(kit)
	if not ns.SoundWindow() then -- the settings window's "Opening and closing the log"
		return
	end
	local id = SOUNDKIT and SOUNDKIT[kit]
	if id and PlaySound then
		pcall(PlaySound, id)
	end
end

-- The tick's body guarded: an error is kept and the next tick runs again (the ticker isn't lost).
local function guardedTick()
	try("tick", tick)
end

-- Each step guarded (ST1): an error in one still shows the Esc catcher and starts the ticker, in the same order.
local function onShow()
	try("levels", ns.ApplyLevels)
	ns.pageOpening = true
	try("chain jump", ns.JumpChain)
	F.showing = true -- the chain pane may keep its rows (UI/Drawer/Chain/ChainRender.lua)
	if Snap.dirty or not ns.M then
		try("refresh", Snap.Refresh)
	else
		ns.RenderAll()
	end
	F.showing = false
	try("drawer sync", ns.SyncDrawer)
	I.questieReady = ns.Questie.QuestieReady()
	I.esc.quiet = false
	I.esc:Show()
	if not I.ticker then
		I.ticker = C_Timer.NewTicker(0.1, guardedTick)
	end
	play("IG_QUEST_LOG_OPEN")
end

local function onHide()
	F.showing = false
	if I.ticker then
		I.ticker:Cancel()
		I.ticker = nil
	end
	I.esc.quiet = true
	I.esc:Hide()
	I.esc.quiet = false
	I.ClearArrows()
	if ns.Abandon.id then
		ns.Abandon.Close()
	end
	if F.search and F.search:HasFocus() then
		F.search:ClearFocus()
	end
	if not ns.frame:IsShown() then -- shut, not a hidden UI (Alt+Z): reopened with no search (the user, 22 Dec 2026)
		try("search dropped", ns.DropSearch)
	end
	ns.MapDock.Close() -- Map mode's docked map: back in its place, shut (UI/Frame/MapDock.lua)
	try("list again", ns.ShutSwapWithWindow) -- reopened on the list, never a page left open
	play("IG_QUEST_LOG_CLOSE")
end
I.OnShow, I.OnHide = onShow, onHide

function ns.Show()
	if ns.frame and not ns.frame:IsShown() then
		ns.frame:Show()
	end
end

function ns.Hide()
	if ns.frame and ns.frame:IsShown() then
		ns.frame:Hide()
	end
end

function ns.Toggle()
	if not ns.frame then
		return
	end
	if ns.frame:IsShown() then
		ns.Hide()
	else
		ns.Show()
	end
end

----------------------------------------
-- The warm-up: the first open's work done ahead, so the chain pane doesn't draw a beat after the window
----------------------------------------
-- With the window closed, once Questie is ready (or WARM_GIVEUP s on) everything is drawn once; polled each WARM_POLL.
-- Without Questie (no global at the first poll) there is nothing to wait for: the first poll draws.
----------------------------------------
local WARM_POLL, WARM_GIVEUP = 1, 60

function ns.Prewarm()
	local f = ns.frame
	if not f or f:IsShown() or I.warmed then
		return false
	end
	I.warmed = true
	if Snap.dirty or not ns.M then
		Snap.Rebuild()
	end
	ns.RenderAll()
	return true
end

function I.StartWarmUp()
	if I.warmTicker or I.warmed then
		return
	end
	local waited = 0
	I.warmTicker = C_Timer.NewTicker(WARM_POLL, function()
		waited = waited + WARM_POLL
		if ns.frame and ns.frame:IsShown() then
			return
		end
		if I.warmed or ns.Questie.QuestieReady() or rawget(_G, "Questie") == nil or waited >= WARM_GIVEUP then
			I.warmTicker:Cancel()
			I.warmTicker = nil
			ns.Prewarm()
		end
	end)
end

----------------------------------------
-- OpenQuest
----------------------------------------
-- True only when the quest is in the log and is now selected and shown (the window opens, a search goes: ns.PickQuest).
-- The quest is picked before the window shows, so a shut window's first draw is the quest's: one draw, and the docked
-- map opened at its zone, not the last quest's first (a tracker's click: about 50 ms less in game, 16 Dec 2026).
function ns.OpenQuest(questID)
	questID = tonumber(questID)
	if not (questID and ns.frame) then
		return false
	end
	if not (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID)) then
		return false
	end
	if Snap.dirty or not (ns.M and ns.M.byId[questID]) then
		Snap.Rebuild()
	end
	if not (ns.M and ns.M.byId[questID]) then
		return false
	end
	ns.RevealZone(ns.M.byId[questID].zone)
	local ok = ns.PickQuest(questID, true) -- shut: the selection and Swap's view only (no draw while hidden)
	ns.listReveal = ok and not ns.frame:IsShown() or nil
	ns.Show()
	ok = ok and ns.S.sel == questID and ns.frame:IsShown() and true or false
	if ok then
		ns.LightQuest(questID) -- a tracker's click: its places lit on the docked map (UI/Frame/MapGo.lua)
	end
	return ok
end
