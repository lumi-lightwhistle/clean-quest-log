-- Clean Quest Log: the quest's buttons (Abandon / Track / Share) on the page's strip, and their states. Track and Share
-- are shared with the list's row menu (ns.ToggleTrack, ns.ShareQuest); the popup is UI/Popups/Abandon.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Snap = ns.Snapshot

local function selectedId()
	local S, M = ns.S, ns.M
	return S.sel and M and M.byId[S.sel] and S.sel or nil
end

----------------------------------------
-- Building
----------------------------------------
local function shareable(id)
	return id and IsInGroup() and C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(id) and true or false
end

local function share(id)
	if ns.InCombat() or not shareable(id) then
		return
	end
	if QuestUtil and QuestUtil.ShareQuest then
		pcall(QuestUtil.ShareQuest, id)
	else
		Snap.WithSelected(id, function()
			QuestLogPushQuest()
		end)
	end
end

local function tracked(id)
	return id and C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(id) ~= nil or false
end

-- The game's watch limit (Constants.QuestWatchConsts here, MAX_WATCHABLE_QUESTS later; else 25, the game's own, as
-- Clean Quest Tracker reads it).
local function watchLimit()
	local K = rawget(_G, "Constants")
	local W = K and K.QuestWatchConsts
	return W and W.MAX_QUEST_WATCHES or rawget(_G, "MAX_WATCHABLE_QUESTS") or 25
end

-- Whether a watch may be removed: not by a character in the New Player Experience (the game's own check, as Clean
-- Quest Tracker asks it).
local function canUntrack()
	return not (QuestUtil and QuestUtil.CanRemoveQuestWatch) or QuestUtil.CanRemoveQuestWatch() and true or false
end

-- Track or untrack; at the watch limit nothing is added and the game's red line says so; a watch the game holds stays.
-- True when it changed.
local function toggleTrack(id)
	if not id then
		return false
	end
	if tracked(id) then
		if not canUntrack() then
			return false
		end
		C_QuestLog.RemoveQuestWatch(id)
	else
		local most = watchLimit()
		local n = C_QuestLog.GetNumQuestWatches and C_QuestLog.GetNumQuestWatches() or 0
		if most and n >= most then
			local errors, say = rawget(_G, "UIErrorsFrame"), rawget(_G, "QUEST_WATCH_TOO_MANY")
			if errors and say then
				errors:AddMessage(say:format(most), 1.0, 0.1, 0.1, 1.0)
			end
			return false
		end
		C_QuestLog.AddQuestWatch(id)
	end
	Snap.Request(false)
	ns.RenderButtons()
	return true
end
ns.ToggleTrack = toggleTrack
ns.IsTracked = tracked
ns.CanUntrack = canUntrack
ns.CanShare = shareable
ns.ShareQuest = share

function ns.BuildButtons()
	local f = ns.frame
	local B = L.buttons
	local function make(box, text)
		local b = ns.RedButton(F.pageStrip, box.w, B.h, text, B.font)
		ns.Place(b, f, box.x, B.y, box.w, B.h)
		return b
	end
	F.abandon = make(B.abandon, "Abandon")
	F.track = make(B.track, "Track")
	F.share = make(B.share, "Share")
	F.abandon:SetScript("OnClick", function()
		ns.Abandon.Open(selectedId())
	end)
	F.track:SetScript("OnClick", function()
		toggleTrack(selectedId())
	end)
	F.share:SetScript("OnClick", function()
		share(selectedId())
	end)

	ns.BuildPopup(f)
end

-- Enabled states and the Track label: on show, a new selection, the events below and ns.ButtonsTick.
function ns.RenderButtons()
	local A = ns.Abandon
	if not F.abandon then
		return
	end
	local id = selectedId()
	local combat = ns.InCombat()
	local stock = ns.StockAbandonShown()
	ns.SetActive(F.abandon, id and not combat and not stock and not A.id)
	ns.SetActive(F.track, id ~= nil and (canUntrack() or not tracked(id)))
	ns.SetLabel(F.track, tracked(id) and "Untrack" or "Track")
	ns.SetActive(F.share, id and not combat and shareable(id))
	if A.id and F.popup:IsShown() then
		if stock then
			A.Close()
			return
		end
		ns.SetActive(F.popup.accept, A.named and not combat)
	end
end

-- The ticker's check (App/Lifecycle.lua, while the window shows): the game's own abandon popup comes and goes with no
-- event, so the buttons redraw when it does; all else they show has its event below, or the selection's redraw.
local stockWas
function ns.ButtonsTick()
	local stock = ns.StockAbandonShown()
	if stock ~= stockWas then
		stockWas = stock
		ns.RenderButtons()
	end
end

for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
	"QUEST_WATCH_LIST_CHANGED" }) do
	ns.On(event, function()
		if ns.Snapshot.Shown() then -- show draws them
			ns.RenderButtons()
		end
	end)
end
