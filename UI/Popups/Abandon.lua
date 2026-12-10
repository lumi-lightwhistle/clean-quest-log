-- Clean Quest Log: the abandon popup (PLAN.md 4.9): our own confirmation for a quest, its items, the game's own
-- confirmation (read only), and the events that close it or confirm the removal. Built by ns.BuildButtons.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local Snap = ns.Snapshot

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The game's own abandon confirmation: read only, never shown or hidden by us.
------------------------------------------------------------------------------------------------------------------------
local STOCK = { ABANDON_QUEST = true, ABANDON_QUEST_WITH_ITEMS = true }

function ns.StockAbandonShown()
	local visible = rawget(_G, "StaticPopup_Visible")
	if type(visible) == "function" then
		return (visible("ABANDON_QUEST") or visible("ABANDON_QUEST_WITH_ITEMS")) and true or false
	end
	for i = 1, rawget(_G, "STATICPOPUP_NUMDIALOGS") or 4 do
		local p = _G["StaticPopup" .. i]
		if p and p:IsShown() and STOCK[p.which] then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------------------------------------------------------
-- Abandon items: IDs from C_QuestLog.GetAbandonQuestItems, named with C_Item.GetItemInfo; else the global
-- GetAbandonQuestItems (names or IDs). Read with the quest selected and staged.
------------------------------------------------------------------------------------------------------------------------
local function itemName(itemID)
	local get = C_Item and C_Item.GetItemInfo or rawget(_G, "GetItemInfo")
	if not get then
		return nil
	end
	local ok, name = pcall(get, itemID)
	return ok and type(name) == "string" and name ~= "" and name or nil
end

local function readItems()
	local out = {}
	local list = C_QuestLog.GetAbandonQuestItems and C_QuestLog.GetAbandonQuestItems()
	if type(list) == "table" and #list > 0 then
		for _, itemID in ipairs(list) do
			out[#out + 1] = { id = itemID, name = itemName(itemID) }
		end
		return out
	end
	local global = rawget(_G, "GetAbandonQuestItems")
	if type(global) == "function" then
		local r = { global() }
		if type(r[1]) == "table" then
			r = r[1]
		end
		for _, v in ipairs(r) do
			local n = tonumber(v)
			if n then
				out[#out + 1] = { id = n, name = itemName(n) }
			elseif type(v) == "string" and v ~= "" then
				out[#out + 1] = { name = v }
			end
		end
	end
	return out
end

local function sameItems(a, b)
	if #a ~= #b then
		return false
	end
	for i = 1, #a do
		local x, y = a[i], b[i]
		if x.id or y.id then
			if x.id ~= y.id then
				return false
			end
		elseif x.name ~= y.name then
			return false
		end
	end
	return true
end

local function allNamed(items)
	for _, it in ipairs(items) do
		if not it.name then
			return false
		end
	end
	return true
end

------------------------------------------------------------------------------------------------------------------------
-- The popup
------------------------------------------------------------------------------------------------------------------------
local A = { token = 0 }
ns.Abandon = A

local function popupText()
	local title = A.title or ""
	if #A.items > 0 then
		local names = {}
		for i, it in ipairs(A.items) do
			names[i] = it.name or "..."
		end
		return ABANDON_QUEST_CONFIRM_WITH_ITEMS:format(title, table.concat(names, ", "))
	end
	return ABANDON_QUEST_CONFIRM:format(title)
end

local function layoutPopup()
	local p = F.popup
	local P = L.pop
	p.text:SetText(popupText())
	local th = p.text:GetStringHeight() / L.k
	if th <= 0 then
		th = 16.2
	end
	local border = 2
	local h = border + P.padT + th + P.btnTop + L.buttons.h + P.padB + border
	p:SetHeight(U(h))
	local bx = (P.w - 2 * P.btnW - P.gap) / 2
	local by = border + P.padT + th + P.btnTop
	ns.Place(p.accept, p, bx, by, P.btnW, L.buttons.h)
	ns.Place(p.cancel, p, bx + P.btnW + P.gap, by, P.btnW, L.buttons.h)
end

function A.Refresh()
	local p = F.popup
	if not (p and p:IsShown()) then
		return
	end
	A.named = allNamed(A.items)
	layoutPopup()
	ns.SetActive(p.accept, A.named and not ns.InCombat())
	ns.SetActive(p.cancel, true)
end

local function watchNames(token)
	if not (Item and Item.CreateFromItemID) then
		return
	end
	for _, it in ipairs(A.items) do
		if it.id and not it.name then
			local ok, item = pcall(Item.CreateFromItemID, Item, it.id)
			if ok and item and item.ContinueOnItemLoad then
				item:ContinueOnItemLoad(function()
					if A.token ~= token then
						return
					end
					it.name = itemName(it.id)
					A.Refresh()
				end)
			end
		end
	end
end

function A.Close()
	A.token = A.token + 1
	A.id, A.title, A.items = nil, nil, {}
	if F.popup then
		F.popup:Hide()
	end
	ns.RenderButtons()
end

-- Opens our confirmation for quest id; captures the ID and title and reads the items (select-read-restore).
function A.Open(id)
	if not id or ns.InCombat() or ns.StockAbandonShown() then
		return false
	end
	local q = ns.M and ns.M.byId[id]
	A.token = A.token + 1
	local token = A.token
	A.id = id
	A.title = q and q.title or (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)) or ""
	A.items = {}
	local blocked = false
	Snap.WithSelected(id, function()
		if ns.StockAbandonShown() then
			blocked = true
			return
		end
		C_QuestLog.SetAbandonQuest()
		A.items = readItems()
	end)
	if blocked then
		A.Close()
		return false
	end
	F.popup:Show()
	A.Refresh()
	watchNames(token)
	ns.RenderButtons()
	return true
end

-- Accept: recheck, then the stock sequence; abandon only our own staged quest with the same items.
function A.Accept()
	local id = A.id
	if not id or ns.InCombat() or not A.named then
		return
	end
	if not C_QuestLog.IsOnQuest(id) or (C_QuestLog.CanAbandonQuest and not C_QuestLog.CanAbandonQuest(id)) then
		A.Close()
		return
	end
	if ns.StockAbandonShown() then
		A.Close()
		return
	end
	local order = Logic.Order(ns.rows or {})
	local outcome
	Snap.WithSelected(id, function()
		if ns.StockAbandonShown() then
			outcome = "stock"
			return
		end
		C_QuestLog.SetAbandonQuest()
		if C_QuestLog.GetAbandonQuest() ~= id then
			outcome = "other"
			return
		end
		local items = readItems()
		if not sameItems(items, A.items) then
			A.items = items
			outcome = "changed"
			return
		end
		C_QuestLog.AbandonQuest()
		outcome = "called"
	end)
	if outcome == "changed" then
		A.token = A.token + 1
		A.Refresh()
		watchNames(A.token)
		return
	end
	if outcome == "called" then
		local pending = { id = id, title = A.title, order = order }
		A.pending = pending
		C_Timer.After(5, function()
			if A.pending == pending then
				A.pending = nil
			end
		end)
	end
	A.Close()
end

-- Removal confirmed (QUEST_REMOVED for that ID, or IsOnQuest false on a later QUEST_LOG_UPDATE).
local function confirmed(id)
	local p = A.pending
	if not (p and p.id == id) then
		return
	end
	A.pending = nil
	ns.Toast(p.title .. " abandoned.")
	if ns.AfterAbandon then
		ns.AfterAbandon(p.order, id)
	end
end

local function left(id)
	if A.id == id then
		A.Close()
	end
end

ns.On("QUEST_REMOVED", function(_, id)
	left(id)
	confirmed(id)
end)
ns.On("QUEST_LOG_UPDATE", function()
	if A.id and not C_QuestLog.IsOnQuest(A.id) then
		left(A.id)
	end
	local p = A.pending
	if p and not C_QuestLog.IsOnQuest(p.id) then
		confirmed(p.id)
	end
end)

------------------------------------------------------------------------------------------------------------------------
-- Building (ns.BuildButtons calls it after the four buttons)
------------------------------------------------------------------------------------------------------------------------
function ns.BuildPopup(f)
	-- Popup: DialogBorderDarkTemplate, 320 wide, at the top centre of the screen where the game's own dialogs appear
	-- (UIParent, TOP, L.pop.top down, as StaticPopup1), DIALOG strata, at the window's scale; closed by Esc and when
	-- the log hides. The template uses its parent's level (SetFrameLevel does nothing on it), so it is the art of a
	-- plain frame that takes the popup's level, and the text sits on its own child above that art.
	local p = CreateFrame("Frame", nil, UIParent)
	F.popup = p
	p:SetFrameStrata("DIALOG")
	p:SetScale(f:GetScale())
	p:SetSize(U(L.pop.w), U(L.pop.h))
	p:SetPoint("TOP", UIParent, "TOP", 0, -U(L.pop.top))
	p:EnableMouse(true)
	p:Hide()
	p.art = CreateFrame("Frame", nil, p, "DialogBorderDarkTemplate")
	p.art:SetAllPoints(p)
	p.front = CreateFrame("Frame", nil, p)
	p.front:SetAllPoints(p)
	p.text = ns.Text(p.front, L.pop.font, ns.C.popupText)
	p.text:SetWordWrap(true)
	p.text:SetJustifyH("CENTER")
	p.text:SetWidth(U(L.pop.w - 2 * (L.pop.padX + 2)))
	p.text:SetPoint("TOP", p, "TOP", 0, -U(2 + L.pop.padT))
	p.accept = ns.RedButton(p, L.pop.btnW, L.buttons.h, ACCEPT or "Accept", L.buttons.font)
	p.cancel = ns.RedButton(p, L.pop.btnW, L.buttons.h, CANCEL or "Cancel", L.buttons.font)
	p.accept:SetScript("OnClick", A.Accept)
	p.cancel:SetScript("OnClick", A.Close)
	A.items = {}
end
