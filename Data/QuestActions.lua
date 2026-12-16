-- Clean Quest Log: the quest actions the page's buttons (UI/Footer/Buttons.lua) and the list's rows (UI/List/RowFocus.lua,
-- RowMenu.lua) share: tracked or not, track or untrack within the game's watch limit, share with the group (CO5).
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- Tracking
----------------------------------------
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
	ns.DataChanged("watch")
	return true
end

----------------------------------------
-- Sharing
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

ns.ToggleTrack = toggleTrack
ns.IsTracked = tracked
ns.CanUntrack = canUntrack
ns.CanShare = shareable
ns.ShareQuest = share
