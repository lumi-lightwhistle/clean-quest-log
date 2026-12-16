-- Clean Quest Log: the quest's buttons (Abandon / Track / Share) on the page's strip, and their states. Track and Share
-- are the quest actions the list's rows share (Data/QuestActions.lua); the popup is UI/Popups/Abandon.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local function selectedId()
	local S, M = ns.S, ns.M
	return S.sel and M and M.byId[S.sel] and S.sel or nil
end

----------------------------------------
-- Building
----------------------------------------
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
		ns.ToggleTrack(selectedId())
	end)
	F.share:SetScript("OnClick", function()
		ns.ShareQuest(selectedId())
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
	ns.SetActive(F.track, id ~= nil and (ns.CanUntrack() or not ns.IsTracked(id)))
	ns.SetLabel(F.track, ns.IsTracked(id) and "Untrack" or "Track")
	ns.SetActive(F.share, id and not combat and ns.CanShare(id))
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
