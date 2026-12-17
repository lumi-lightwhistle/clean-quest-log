-- Clean Quest Log: the list's row menu (right-click) and the quest chat link.
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The row menu (right-click) and the chat link: the game's own context menu (MenuUtil)
----------------------------------------
local function chatBox()
	local CF = rawget(_G, "ChatFrameUtil")
	local get = CF and CF.GetActiveWindow or rawget(_G, "ChatEdit_GetActiveWindow")
	return get and get() or nil
end
ns.ChatBox = chatBox

-- The quest's link into the open chat box, else a new one opened with it. Returns true when placed.
function ns.LinkQuest(id)
	local getLink = rawget(_G, "GetQuestLink")
	local link = getLink and getLink(id)
	if not link then
		return false
	end
	local CF = rawget(_G, "ChatFrameUtil")
	if chatBox() then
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

-- Opens (or shuts) every zone shown: the fold button's ToggleAll, run again when the first run went the other way.
local function setAll(open)
	for _ = 1, 2 do
		local differ = false
		for _, r in ipairs(ns.rows or {}) do
			if r.kind == "zone" and r.open ~= open then
				differ = true
			end
		end
		if not differ then
			return
		end
		ns.ToggleAll()
	end
end

local function toggleZone(zone)
	Logic.ToggleZone(ns.S, ns.cdb.closed, zone)
	ns.RenderList()
end

local function enable(item, on)
	if item and item.SetEnabled then
		item:SetEnabled(on and true or false)
	end
end

-- Track, Focus, Share (greyed when it can't), Abandon (its popup), the link; the pane on the map or on the chain; the zone.
local function questMenu(root, q)
	local id, A = q.id, ns.Abandon
	local combat = ns.InCombat()
	root:CreateTitle(q.title)
	local tr = ns.IsTracked(id)
	enable(root:CreateButton(tr and "Untrack" or "Track", function()
		ns.ToggleTrack(id)
	end), not tr or ns.CanUntrack()) -- the game holds a new player's watches
	-- the game's focus (super-track), as Blizzard's row menu has it: after Track, tracking nothing (UI/List/RowFocus.lua)
	local isF = ns.FocusedQuest() == id
	root:CreateButton(isF and (rawget(_G, "STOP_SUPER_TRACK_QUEST") or "Stop focusing")
		or (rawget(_G, "SUPER_TRACK_QUEST") or "Focus"), function()
		ns.SetFocus(not isF and id or nil)
	end)
	enable(root:CreateButton("Share quest", function()
		ns.ShareQuest(id)
	end), not combat and ns.CanShare(id))
	enable(root:CreateButton("Abandon", function()
		ns.SelectQuest(id)
		A.Open(id)
	end), not combat and not ns.StockAbandonShown() and not A.id)
	root:CreateButton("Link in chat", function()
		ns.LinkQuest(id)
	end)
	root:CreateDivider()
	local pane = ns.Questie.QuestieReady()
	enable(root:CreateButton("Show on map", function()
		ns.PickQuest(id) -- the map turns to the quest's zone (Swap: its page opens)
	end), pane)
	if pane and ns.Questie.HasChain(id) then
		root:CreateButton("Show quest chain", function()
			ns.PickQuest(id)
			ns.ShowChain() -- the drawer or the Chain tab (UI/Frame/MapChain.lua)
		end)
	end
	root:CreateDivider()
	root:CreateButton("Collapse this zone", function()
		toggleZone(q.zone)
	end)
end

-- A zone header: this zone, then all of them (greyed when there is nothing to do).
local function zoneMenu(root, r)
	local anyOpen, anyShut = false, false
	for _, z in ipairs(ns.rows or {}) do
		if z.kind == "zone" then
			anyOpen = anyOpen or z.open
			anyShut = anyShut or not z.open
		end
	end
	root:CreateTitle(r.zone)
	root:CreateButton(r.open and "Collapse" or "Expand", function()
		toggleZone(r.zone)
	end)
	root:CreateDivider()
	enable(root:CreateButton("Collapse all", function()
		setAll(false)
	end), anyOpen)
	enable(root:CreateButton("Expand all", function()
		setAll(true)
	end), anyShut)
end

function ns.OpenRowMenu(owner, r)
	local MU = rawget(_G, "MenuUtil")
	if not (r and MU and MU.CreateContextMenu) or r.kind == "none" then
		return false
	end
	MU.CreateContextMenu(owner, function(_, root)
		if r.kind == "quest" then
			questMenu(root, r.q)
		else
			zoneMenu(root, r)
		end
	end)
	return true
end
