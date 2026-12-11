-- Clean Quest Log: the quest's buttons (Abandon / Track / Share) on the page's strip and their states (PLAN.md 4.9;
-- the panes build moved them there and dropped Close, BUILD-BRIEF section 1: the header's x closes the window); the
-- abandon popup is UI/Popups/Abandon.lua (ns.Abandon, read at call time: it loads later).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Snap = ns.Snapshot

local function selectedId()
	local S, M = ns.S, ns.M
	return S.sel and M and M.byId[S.sel] and S.sel or nil
end

------------------------------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------------------------------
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
		local id = selectedId()
		if not id then
			return
		end
		if tracked(id) then
			C_QuestLog.RemoveQuestWatch(id)
		else
			C_QuestLog.AddQuestWatch(id)
		end
		Snap.Request(false)
		ns.RenderButtons()
	end)
	F.share:SetScript("OnClick", function()
		share(selectedId())
	end)

	ns.BuildPopup(f)
end

-- Enabled states and the Track label; also run by the window's 0.1 s ticker (keeps the look honest; the guard is the
-- synchronous test before every SetAbandonQuest).
function ns.RenderButtons()
	local A = ns.Abandon
	if not F.abandon then
		return
	end
	local id = selectedId()
	local combat = ns.InCombat()
	local stock = ns.StockAbandonShown()
	ns.SetActive(F.abandon, id and not combat and not stock and not A.id)
	ns.SetActive(F.track, id ~= nil)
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

for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
	"QUEST_WATCH_LIST_CHANGED" }) do
	ns.On(event, function()
		ns.RenderButtons()
	end)
end
