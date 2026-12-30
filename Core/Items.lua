-- Clean Quest Log: an item, wherever the log shows one: its name, quality and icon, which the game often sends late (the one place that
-- asks for them and hears they have come), its tooltip, and its modified click.
local _, ns = ...

----------------------------------------
-- What the game knows of it
----------------------------------------
-- Unused items' data goes again after about 8 s; from then on the game has no name until its server has answered once more, and its
-- answer can come before the name can be read (docs/agents/quirks/quests.md).
-- [id]: true until the game answers; false when the answer brought no name: still waited for, and the next to show it asks again.
local asked = {}

local function info(id)
	local ok, name, link, quality, _, _, _, _, _, _, icon = pcall(C_Item.GetItemInfo, id)
	if ok and name and name ~= "" then
		return name, link, quality, icon
	end
end

local function came(id)
	if asked[id] ~= nil and info(id) then
		asked[id] = nil
		ns.DataChanged("items", id) -- all of a frame's together (App/Lifecycle.lua says who shows them)
	end
end
ns.On("GET_ITEM_INFO_RECEIVED", function(_, id)
	came(id)
	asked[id] = asked[id] and false
end)
ns.On("PLAYER_ENTERING_WORLD", function()
	for id in pairs(asked) do
		asked[id] = false -- a loading screen can lose an answer
	end
end)

local function ask(id)
	if asked[id] then
		return
	end
	asked[id] = true
	local ok, item = pcall(Item.CreateFromItemID, Item, id)
	if ok and item and item.ContinueOnItemLoad then
		pcall(item.ContinueOnItemLoad, item, function()
			came(id)
		end)
	end
end

-- Item id's name, quality and icon, as far as the game has them now. One without its name is asked for by this alone: whoever shows
-- it draws again at ns.DataChanged "items".
function ns.ItemInfo(id)
	local name, _, quality, icon = info(id)
	if not icon then
		local ok, known = pcall(C_Item.GetItemIconByID, id)
		icon = ok and known or nil
	end
	if not name then
		ask(id)
	end
	return name, quality, icon
end

-- Its link for the chat; nil while it isn't loaded.
function ns.ItemLink(id)
	return (select(2, info(id)))
end

----------------------------------------
-- The game's tooltip on it: the item's, else the quest log's, else its name
----------------------------------------
-- True when the tooltip has lines (a call can return without error and fill nothing while the item loads).
local function filled()
	return GameTooltip:NumLines() > 0
end

-- Whether the game still has item it at the place it was read from: its list grows as you accept a quest, in a fight too, where the page can't
-- be read again (Data/Details.lua).
local function inPlace(it, quest)
	local getter = it.kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
	return it.kind and it.index and ns.Public((select(6, getter(it.index, quest)))) == it.itemID
end

-- For a button with an item: self.item = { itemID, name, quality, kind and index (in the game's log: a reward of quest questID, else
-- of the open one) }.
function ns.ItemTip(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok, quest = false, it.questID or ns.S.sel
	-- By its ID first: on a quest log's tooltip Auctionator prices the reward of the game's selected quest, which is seldom this one.
	if it.itemID then
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID) and filled()
	end
	if not ok and inPlace(it, quest) then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT") -- afresh: after an empty fill this client ignores what follows
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, quest) and filled()
	end
	if not ok and it.name then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local qc = it.quality and ITEM_QUALITY_COLORS[it.quality]
		GameTooltip:SetText(it.name, qc and qc.r or 1, qc and qc.g or 1, qc and qc.b or 1)
		ok = true
	end
	GameTooltip:SetShown(ok)
	if ok and ns.PadOn(self) then -- a controller has no Shift: what you wear beside it at once, as in the game's own log
		pcall(GameTooltip_ShowCompareItem, GameTooltip)
	end
end

-- Item id's tooltip filled and shut at once, in no one's sight: other add-ons have done their part on it (App/Ahead.lua says why). False
-- while the item isn't loaded: it is asked for.
function ns.ItemTipAhead(id)
	if not ns.ItemInfo(id) then
		return false
	end
	GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
	pcall(GameTooltip.SetItemByID, GameTooltip, id)
	GameTooltip:Hide()
	return true
end

----------------------------------------
-- The game's modified click on it
----------------------------------------
local WAIT = 2 -- seconds a click waits for the item's link
local click -- the last one on an item without a link yet: { its ID, when }

-- The same button clicked: HandleModifiedItemClick, as every item in the game (Shift links it in an open chat box, Ctrl tries it on; a
-- plain click does nothing). An item not loaded yet has no link: with a modifier held the click is finished if one comes in time.
function ns.ItemClick(self)
	local id = self.item and self.item.itemID
	if not id then
		return
	end
	local _, link = info(id)
	if link then
		return HandleModifiedItemClick(link)
	elseif IsModifierKeyDown() then
		click = { id, GetTime() }
		ask(id)
	end
end

-- Items have come (ids: { [id] = true }): the click that waited for one of them.
function ns.FinishItemClick(ids)
	local due = click
	if not (due and ids[due[1]]) then
		return
	end
	local _, link = info(due[1])
	if link then
		click = nil
		if GetTime() - due[2] <= WAIT then
			HandleModifiedItemClick(link)
		end
	end
end
