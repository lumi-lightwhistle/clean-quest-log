-- Clean Quest Log: the quest actions the page's buttons (UI/Footer/Buttons.lua) and the list's rows (UI/List/RowFocus.lua,
-- RowMenu.lua) share: tracked or not, track or untrack within the game's watch limit, share with the group (CO5); and the
-- chat link, for every place that names a quest.
local _, ns = ...
local Snap = ns.Snapshot

----------------------------------------
-- Tracking
----------------------------------------
local function tracked(id)
	return id and id > 0 and C_QuestLog.GetQuestWatchType(id) ~= nil or false
end

-- Whether a watch may be removed: not by a character in the New Player Experience (the game's own check, as Clean
-- Quest Tracker asks it).
local function canUntrack()
	return QuestUtil.CanRemoveQuestWatch() and true or false
end

-- Tracked, unless the player is at the watch limit: the game's red line says so then, as its own log does.
local function watch(id)
	if C_QuestLog.GetNumQuestWatches() >= Constants.QuestWatchConsts.MAX_QUEST_WATCHES then
		UIErrorsFrame:AddMessage(OBJECTIVES_WATCH_TOO_MANY, 1.0, 0.1, 0.1, 1.0)
		return false
	end
	C_QuestLog.AddQuestWatch(id)
	return true
end

-- The player's own click: shown at once.
local function watched()
	Snap.Request(false)
	ns.OnChanged({ watch = {} })
end

-- Track or untrack; at the watch limit nothing is added; a watch the game holds stays. True when it changed.
local function toggleTrack(id)
	if not id then
		return false
	end
	if tracked(id) then
		if not canUntrack() then
			return false
		end
		C_QuestLog.RemoveQuestWatch(id)
	elseif not watch(id) then
		return false
	end
	watched()
	return true
end

-- All of `ids` tracked (on) or untracked, as one click; at the watch limit the rest stays untracked.
function ns.TrackAll(ids, on)
	for _, id in ipairs(ids) do
		if not on then
			C_QuestLog.RemoveQuestWatch(id)
		elseif not watch(id) then
			break
		end
	end
	watched()
end

----------------------------------------
-- Sharing
----------------------------------------
local function shareable(id)
	return id and IsInGroup() and C_QuestLog.IsPushableQuest(id) and true or false
end

local function share(id)
	if not ns.InCombat() and shareable(id) then
		pcall(QuestUtil.ShareQuest, id)
	end
end

----------------------------------------
-- The chat link (docs/decisions/chat-links.md)
----------------------------------------
-- The chat box being typed in, or nil.
function ns.ChatBox()
	return ChatFrameUtil.GetActiveWindow() or nil
end

-- Quest id's link: the game's own, given for a quest in the log. For any other (a chain's step done or to come) the one
-- Questie writes on this client: level 0, as General and Trade strip any other, and a colour, as the client sends none
-- without (it puts its own over it). Its name is the game's, else Questie's; nil when neither knows it.
local YELLOW = "ffff00"
local function questLink(id)
	local link = GetQuestLink(id)
	if link and link ~= "" then
		return link
	end
	local name = C_QuestLog.GetTitleForQuestID(id)
	if not name or name == "" then
		name = (ns.Questie.Quest(id) or {}).name
	end
	return name and name ~= "" and ("|cff%s|Hquest:%d:0|h[%s]|h|r"):format(YELLOW, id, name) or nil
end

-- A link has somewhere to go: with a controller only an open chat box, as one opened from here would leave the game's own chat broken
-- (docs/agents/quirks/gamepad.md).
function ns.CanLink()
	return not ns.Pad.On() or ns.ChatBox() ~= nil
end

-- The quest's link into the open chat box, else a new one opened with it. Returns true when placed.
function ns.LinkQuest(id)
	local link = questLink(id)
	if not (link and ns.CanLink()) then
		return false
	end
	if ns.ChatBox() then
		return ChatFrameUtil.InsertLink(link) and true or false
	end
	ChatFrameUtil.OpenChat(link)
	return true
end

-- A click on quest id's name (nil: on none; under 1: a step of the settings' example, none either): the game's chat-link click
-- (shift unless rebound) with a chat box open links it there. True then: the click does nothing else. opens: with none open, one
-- opens with it (the quest chain's names, the user, 23 Dec 2026; the list's shift-click tracks then).
function ns.LinkClick(id, opens)
	if not (id and id > 0 and IsModifiedClick("CHATLINK") and (opens or ns.ChatBox())) then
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
