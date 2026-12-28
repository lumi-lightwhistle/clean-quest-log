-- Clean Quest Log: the window's life: rendering from the model, show / hide / toggle, the 0.1 s ticker and 5 s
-- watchdog, OpenQuest (the wheel's glide: Core/Scroll.lua). Creates ns.Input, shared by the App files.
local _, ns = ...
local F = ns.F
local Snap = ns.Snapshot

local I = {}
ns.Input = I
local try = ns.Try

----------------------------------------
-- Rendering everything from the model
----------------------------------------
-- Its parts, each guarded: Core/Draw.lua.
function ns.RenderAll()
	if not ns.frame then
		return
	end
	try("selection", ns.EnsureSelection)
	ns.DrawAll()
end

-- The log's quests are others now (Data/SnapshotLive.lua). ids: those that are ({ [id] = true, or "tracked": only whether it is }); all:
-- any part can show it. Else the page and the chain, which show one quest and not whether it is tracked, are drawn only for that one; the
-- chain for one of its side quests in your log too.
function ns.OnModel(ids, all)
	if not Snap.Shown() then
		return
	elseif ids and not all and ids[ns.S.sel] ~= true then
		ns.Redraw({ list = true, xp = true, buttons = true, panel = ns.ChainHas(ids) or nil })
	else
		ns.RenderAll()
	end
end

-- What can change under the open window besides the log's quests (those: ns.OnModel), and the parts that show it: { its name, the
-- parts, or a function that takes note of it and returns them }. Data code says it by name, as often as it likes (ns.DataChanged,
-- Data/SnapshotLive.lua: gathered, told once a frame); ids: { [id] = true }, the quests or items it was said of.
local function stepToo() -- what the chain gives, and the page while a step of the chain is on it
	return { page = F.pageStep ~= nil or nil, gives = true }
end
local CHANGED = {
	{ "questie", function() -- Questie is ready (Data/QuestieChains.lua): any part can show what it says
		Snap.Details.ItemsKnown()
		ns.RenderAll()
	end },
	{ "details", function(ids) -- quests' text or rewards have come, or can be read again
		return ids[Snap.Details.current] and Snap.Details.Reread() and { page = true, gives = true }
	end },
	{ "items", function(ids) -- items' names have come (Core/Items.lua)
		ns.FinishItemClick(ids)
		ns.Abandon.Named(ids)
		return { page = Snap.Details.Named(ids) or ns.StepWants(ids) or nil, gives = ns.GivesWant(ids) or nil }
	end },
	{ "index", function() -- Questie's items by quest, all read or not to be had (Data/QuestieRewards.lua)
		local parts = stepToo()
		parts.page = parts.page or Snap.Details.ItemsKnown() or nil
		return parts
	end },
	{ "given", stepToo }, -- what the game says quests give may be more than it was (Data/QuestGives.lua)
	{ "gold", function() -- what quests pay: once the whole chain's is known, when it pays, a step is on the page or the game gives more than was shown
		local chain = ns.SelectedChain()
		local pays = chain and ns.ChainGold(chain)
		local more = pays and ns.GivesNews()
		return pays and (pays.all > 0 or F.pageStep or more) and stepToo()
	end },
	{ "xp", function() -- yours alone, the log the same
		ns.SettleXPBar()
		return { xp = true, gives = true }
	end },
	{ "standing", { gives = true } }, -- yours with a faction
	{ "needs", function() -- a skill or a standing the chain's quests ask for
		return ns.Questie.AddNeeds(ns.SelectedChain()) and { page = F.pageStep ~= nil or nil, chain = true }
	end },
	{ "screen", { list = true, page = true, xp = true, chain = true } }, -- its size or scale: every line and cut name
	{ "place", function() -- you are in another zone or sub-zone (UI/List/ListHere.lua): no motion, the quest you picked kept in view
		return { list = ns.ListElsewhere() and "reveal" or nil, rest = true }
	end },
	{ "watch", { buttons = true } }, -- a quest tracked or untracked (Data/QuestActions.lua)
}

-- all: { [name] = ids }.
function ns.OnChanged(all)
	for _, c in ipairs(CHANGED) do
		local ids, parts = all[c[1]], c[2]
		all[c[1]] = nil
		if ids then
			ns.Redraw(type(parts) == "function" and (parts(ids) or {}) or parts)
		end
	end
	if next(all) then
		ns.Record("redraw", "nothing says who shows this change: " .. next(all), 2)
	end
end

----------------------------------------
-- Show / hide / toggle; the 0.1 s ticker (levels, arrows, the game's abandon popup), the party check, the watchdog
----------------------------------------
I.WATCH_EVERY = 5 -- seconds in which the watchdog has looked at the whole log once (the user's pick, 15 Dec 2026; was 1)
local ticks = 0

-- What an open window looks at: { its name, every how many ticks (nil: each), what }. Each guarded: one that fails is kept, the others
-- and the next tick go on. What they change is drawn once, at the tick's end.
local LOOKS = {
	{ "levels", nil, function()
		if F.level ~= ns.frame:GetFrameLevel() then
			ns.ApplyLevels()
		end
	end },
	{ "arrows", nil, function()
		I.ArrowCheck()
	end },
	{ "buttons", nil, function()
		ns.ButtonsTick()
	end },
	{ "party", 10, function()
		ns.CheckChainParty()
		ns.CheckListParty()
		ns.CheckPartyTip()
	end },
	{ "watchdog", nil, function()
		Snap.Watch(I.WATCH_EVERY * 10) -- a change no event told of
	end },
}

local function tick()
	if not (ns.frame and ns.frame:IsShown()) then
		return
	end
	ticks = ticks + 1
	for _, look in ipairs(LOOKS) do
		if ticks % (look[2] or 1) == 0 then
			try(look[1], look[3])
		end
	end
end

-- The first open without Questie says why no quest has a chain, and again only once Questie was back and gone (the user, 28 Dec 2026).
local function tellNoQuestie()
	local gone = not ns.Questie.Loaded()
	if gone and not ns.cdb.noQuestie then
		ns.Print("Quest chains need Questie, a separate add-on. Install it or turn it on to see them.")
	end
	ns.SaveNoQuestie(gone)
end

-- Each step guarded (ST1): an error in one still shows the Esc catcher and starts the ticker, in the same order.
local function onShow()
	try("levels", ns.ApplyLevels)
	try("chain jump", ns.JumpChain)
	ns.AsOne("refresh", function()
		ns.Redraw({ page = "top", chain = "show" })
		Snap.CatchUp()
		ns.SettleXPBar()
		ns.RenderAll()
	end)
	Snap.missed = false
	I.esc:Show()
	if not I.ticker then
		I.ticker = ns.Every(0.1, "tick", function()
			ns.AsOne("tick", tick)
		end)
	end
	ns.Sound("IG_QUEST_LOG_OPEN", true)
	try("no Questie", tellNoQuestie)
end

-- Each step guarded, as in onShow: the docked map always goes back to its place.
local function onHide()
	ns.frame:Hide() -- gone with the whole UI (Alt+Z, a cinematic): shut for good, as the game shuts every window then
	if I.ticker then
		I.ticker:Cancel()
		I.ticker = nil
	end
	I.esc:Hide()
	try("arrows", I.ClearArrows)
	if ns.Abandon.id then
		try("abandon", ns.Abandon.Close)
	end
	if F.search and F.search:HasFocus() then
		F.search:ClearFocus()
	end
	try("search dropped", ns.DropSearch) -- reopened with no search (the user, 22 Dec 2026)
	try("docked map", ns.MapDock.Close) -- back in its place, shut (UI/Map/MapDock.lua)
	try("list again", ns.ShutSwapWithWindow) -- reopened on the list, never a page left open
	ns.Sound("IG_QUEST_LOG_CLOSE", true)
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
-- OpenQuest
----------------------------------------
-- True only when the quest is in the log and is now selected and shown (the window opens, a search goes: ns.PickQuest).
-- The quest is picked before the window shows, so a shut window's first draw is the quest's: one draw, and the docked
-- map opened at its zone, not the last quest's first (a tracker's click: about 50 ms less in game, 16 Dec 2026).
function ns.OpenQuest(questID)
	questID = tonumber(questID)
	if not (questID and ns.frame and C_QuestLog.IsOnQuest(questID)) then
		return false
	end
	if Snap.dirty or not (ns.M and ns.M.byId[questID]) then
		Snap.Refresh()
	end
	if not (ns.M and ns.M.byId[questID]) then
		return false
	end
	ns.RevealZone(ns.M.byId[questID].zone)
	local ok = ns.PickQuest(questID, true) -- shut: the selection and Swap's view only (no draw while hidden)
	if ok and not ns.frame:IsShown() then
		ns.Redraw({ list = "reveal" }) -- as it opens
	end
	ns.Show()
	ok = ok and ns.S.sel == questID and ns.frame:IsShown() and true or false
	if ok then
		ns.LightQuest(questID) -- a tracker's click: its places lit on the docked map (UI/Map/MapGo.lua)
	end
	return ok
end
