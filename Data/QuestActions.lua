-- Clean Quest Log: the quest actions the page's buttons (UI/Footer/Buttons.lua) and the list's rows (UI/List/RowFocus.lua,
-- RowMenu.lua) share: tracked or not, track or untrack within the game's watch limit, share with the group (CO5); and the
-- chat link, for every place that names a quest.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- Tracking
----------------------------------------
local function tracked(id)
	return id and id > 0 and C_QuestLog.GetQuestWatchType and C_QuestLog.GetQuestWatchType(id) ~= nil or false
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

----------------------------------------
-- The chat link (docs/decisions/chat-links.md)
----------------------------------------
-- The chat box being typed in, or nil.
function ns.ChatBox()
	local CF = rawget(_G, "ChatFrameUtil")
	local get = CF and CF.GetActiveWindow or rawget(_G, "ChatEdit_GetActiveWindow")
	return get and get() or nil
end

-- Quest id's link: the game's own, given for a quest in the log. For any other (a chain's step done or to come) the one
-- Questie writes on this client: level 0, as General and Trade strip any other, and a colour, as the client sends none
-- without (it puts its own over it). Its name is the game's, else Questie's; nil when neither knows it.
local YELLOW = "ffff00"
local function questLink(id)
	local get, title = rawget(_G, "GetQuestLink"), C_QuestLog.GetTitleForQuestID
	local link = get and get(id)
	if link and link ~= "" then
		return link
	end
	local name = title and title(id)
	if not name or name == "" then
		name = (ns.Questie.Quest(id) or {}).name
	end
	return name and name ~= "" and ("|cff%s|Hquest:%d:0|h[%s]|h|r"):format(YELLOW, id, name) or nil
end

-- The quest's link into the open chat box, else a new one opened with it. Returns true when placed.
function ns.LinkQuest(id)
	local link = questLink(id)
	if not link then
		return false
	end
	local CF = rawget(_G, "ChatFrameUtil")
	if ns.ChatBox() then
		local insert = CF and CF.InsertLink or rawget(_G, "ChatEdit_InsertLink")
		return insert and insert(link) and true or false
	end
	local open = CF and CF.OpenChat or rawget(_G, "ChatFrame_OpenChat")
	if open then
		open(link)
		return true
	end
	return false
end

-- A click on quest id's name (nil: on none; under 1: a step of the settings' example, none either): the game's chat-link click
-- (shift unless rebound) with a chat box open links it there. True then: the click does nothing else. opens: with none open, one
-- opens with it (the quest chain's names, the user, 23 Dec 2026; the list's shift-click tracks then).
function ns.LinkClick(id, opens)
	local modified = rawget(_G, "IsModifiedClick")
	if not (id and id > 0 and modified and modified("CHATLINK") and (opens or ns.ChatBox())) then
		return false
	end
	ns.LinkQuest(id)
	return true
end

-- The same for names that are only words on f, a frame that takes the mouse: under() -> the quest whose name the pointer
-- is on, or nil. opens: as LinkClick's.
function ns.LinkNames(f, under, opens)
	f:HookScript("OnMouseUp", function(_, button)
		if button == "LeftButton" then
			ns.LinkClick(under(), opens)
		end
	end)
end

ns.ToggleTrack = toggleTrack
ns.IsTracked = tracked
ns.CanUntrack = canUntrack
ns.CanShare = shareable
ns.ShareQuest = share
