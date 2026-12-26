-- Clean Quest Log: the list's row menu (right-click).
local _, ns = ...
local Logic = ns.Logic

----------------------------------------
-- The row menu (right-click): the game's own context menu (MenuUtil)
----------------------------------------
local function toggleZone(zone)
	Logic.ToggleZone(ns.S, ns.cdb.closed, zone)
	ns.Redraw({ list = true })
	ns.ListKit.ShowZone(zone) -- ListPane.lua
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
	root:CreateButton(isF and STOP_SUPER_TRACK_QUEST or SUPER_TRACK_QUEST, function()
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
	end), pane or ns.PlaceReady() and (ns.HeadPlace(q.zone) or {}).ui ~= nil)
	if pane and ns.Questie.HasChain(id) then
		root:CreateButton("Show quest chain", function()
			ns.PickQuest(id, nil, true)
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
		ns.ToggleAll(false)
	end), anyOpen)
	enable(root:CreateButton("Expand all", function()
		ns.ToggleAll(true)
	end), anyShut)
end

function ns.OpenRowMenu(owner, r)
	if not r or r.kind == "none" then
		return false
	end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		if r.kind == "quest" then
			questMenu(root, r.q)
		else
			zoneMenu(root, r)
		end
	end)
	return true
end
