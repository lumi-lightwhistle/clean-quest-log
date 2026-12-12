-- Clean Quest Log: the window's life: applying the ideas and rendering everything from the model, show / hide /
-- toggle with the 0.1 s ticker and the 1 s watchdog, and OpenQuest (PLAN.md 4.12, 4.2). Creates ns.Input, the
-- table the App files share.
local _, ns = ...
local F = ns.F
local Snap = ns.Snapshot

local I = {}
ns.Input = I

------------------------------------------------------------------------------------------------------------------------
-- Rendering everything from the model
------------------------------------------------------------------------------------------------------------------------
function ns.ApplyIdeas()
	ns.ApplyFrameIdeas()
	ns.ApplyListIdeas()
	ns.ApplyPageIdeas()
end

function ns.RenderAll()
	if not ns.frame then
		return
	end
	ns.Questie.BecameReady() -- Questie's data replaces anything read before it was ready
	ns.EnsureSelection()
	ns.ApplyIdeas()
	ns.RenderList()
	-- The page opens (details read, scroll to the top) when the window is shown or the selection moved.
	local opening = ns.pageOpening
	ns.pageOpening = nil
	ns.RenderPage(opening)
	ns.RenderXP()
	ns.RenderDrawer()
	ns.RenderButtons()
end

function ns.OnModel()
	if ns.frame and ns.frame:IsShown() then
		ns.RenderAll()
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Show / hide / toggle; the 0.1 s ticker (levels, arrows, buttons) and the 1 s watchdog
------------------------------------------------------------------------------------------------------------------------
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
	ns.RenderButtons()
	if ns.Questie.BecameReady() then
		ns.RenderAll()
	end
	-- Questie itself becoming ready (after its database) opens the way to the chain pane (ns.PaneCan).
	local ready = ns.Questie.QuestieReady()
	if ready ~= I.questieReady then
		I.questieReady = ready
		ns.RenderPageHead()
		ns.RenderDrawer()
	end
	ticks = ticks + 1
	if ticks % 10 == 0 then
		Snap.Watchdog()
	end
end
I.Tick = tick

local function play(kit)
	local id = SOUNDKIT and SOUNDKIT[kit]
	if id and PlaySound then
		pcall(PlaySound, id)
	end
end

local function onShow()
	ns.ApplyLevels()
	ns.pageOpening = true
	if Snap.dirty or not ns.M then
		Snap.Rebuild()
	else
		ns.RenderAll()
	end
	ns.SyncDrawer()
	I.questieReady = ns.Questie.QuestieReady()
	I.esc.quiet = false
	I.esc:Show()
	if not I.ticker then
		I.ticker = C_Timer.NewTicker(0.1, tick)
	end
	play("IG_QUEST_LOG_OPEN")
end

local function onHide()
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
	play("IG_QUEST_LOG_CLOSE")
end
I.OnShow, I.OnHide = onShow, onHide -- hooked on the window by App/Boot.lua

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

-- OpenQuest (A6): true only when the quest is in the log and is now selected and shown: the window opens, a search
-- that hides the quest is cleared, its zone opens (for the search, or for good), and the row is revealed.
function ns.OpenQuest(questID)
	questID = tonumber(questID)
	if not (questID and ns.frame) then
		return false
	end
	if not (C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID)) then
		return false
	end
	-- Membership first: a quest the list leaves out (hidden, a task) returns false with the window untouched, so the
	-- caller's fallback (the game's log) is the only window that opens.
	if Snap.dirty or not (ns.M and ns.M.byId[questID]) then
		Snap.Rebuild()
	end
	if not (ns.M and ns.M.byId[questID]) then
		return false
	end
	ns.Show()
	local q = ns.M and ns.M.byId[questID]
	if not q then
		return false
	end
	local S = ns.S
	if (S.q or "") ~= "" and not ns.Logic.SearchHit(q, S.q) then
		ns.ClearSearch()
	end
	ns.RevealZone(q.zone)
	ns.RenderList()
	return ns.SelectQuest(questID, true) and S.sel == questID and ns.frame:IsShown() and true or false
end
