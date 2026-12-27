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

-- What is in a menu, top to bottom: { title }, { line = true }, or { text, run, off: greyed }.
-- Track, Focus, Share (greyed when it can't), Abandon (its popup), the link; the pane on the map or on the chain; the zone.
local function questEntries(r)
	local q = r.q
	local id, A = q.id, ns.Abandon
	local combat, isF, tr = ns.InCombat(), ns.FocusedQuest() == q.id, ns.IsTracked(q.id)
	local pane = ns.Questie.QuestieReady()
	local out = {
		{ title = q.title },
		{ text = tr and "Untrack" or "Track", off = tr and not ns.CanUntrack(), run = function() -- the game holds a new player's watches
			ns.ToggleTrack(id)
		end },
		-- the game's focus (super-track), as Blizzard's row menu has it: after Track, tracking nothing (UI/List/RowFocus.lua)
		{ text = isF and STOP_SUPER_TRACK_QUEST or SUPER_TRACK_QUEST, run = function()
			ns.SetFocus(not isF and id or nil)
		end },
		{ text = "Share quest", off = combat or not ns.CanShare(id), run = function()
			ns.ShareQuest(id)
		end },
		{ text = "Abandon", off = combat or ns.StockAbandonShown() or A.id ~= nil, run = function()
			ns.SelectQuest(id)
			A.Open(id)
		end },
		{ text = "Link in chat", off = not ns.CanLink(), run = function()
			ns.LinkQuest(id)
		end },
		{ line = true },
	}
	if not r.page then -- (on its own page: it is there)
		out[#out + 1] = { text = "Show on map", off = not (pane or ns.PlaceReady() and (ns.HeadPlace(q.zone) or {}).ui ~= nil), run = function()
			ns.PickQuest(id) -- the map turns to the quest's zone (Swap: its page opens)
		end }
	end
	if pane and ns.Questie.HasChain(id) then
		out[#out + 1] = { text = "Show quest chain", run = function()
			ns.PickQuest(id, nil, true)
		end }
	end
	if not r.page then
		out[#out + 1] = { line = true }
		out[#out + 1] = { text = "Collapse this zone", run = function()
			toggleZone(q.zone)
		end }
	elseif out[#out].line then
		out[#out] = nil
	end
	return out
end

-- The zone's quests in the log, whatever the list leaves out: those tracked, and the others.
local function zoneQuests(zone)
	local on, off = {}, {}
	for _, q in ipairs(ns.M and ns.M.quests or {}) do
		if q.zone == zone then
			local to = ns.IsTracked(q.id) and on or off
			to[#to + 1] = q.id
		end
	end
	return on, off
end

-- A zone header: this zone and its quests, then all of them (greyed when there is nothing to do).
local function zoneEntries(r)
	local anyOpen, anyShut = false, false
	for _, z in ipairs(ns.rows or {}) do
		if z.kind == "zone" then
			anyOpen = anyOpen or z.open
			anyShut = anyShut or not z.open
		end
	end
	local on, off = zoneQuests(r.zone)
	return {
		{ title = r.zone },
		{ text = r.open and "Collapse" or "Expand", run = function()
			toggleZone(r.zone)
		end },
		{ text = "Track all", off = #off == 0, run = function()
			ns.TrackAll(off, true)
		end },
		{ text = "Untrack all", off = #on == 0 or not ns.CanUntrack(), run = function()
			ns.TrackAll(on, false)
		end },
		{ line = true },
		{ text = "Collapse all", off = not anyOpen, run = function()
			ns.ToggleAll(false)
		end },
		{ text = "Expand all", off = not anyShut, run = function()
			ns.ToggleAll(true)
		end },
	}
end

-- For a row's menu, drawn by the game's (the mouse) or by ours (a controller: UI/Pad/PadMenu.lua). r.page: opened on the quest's own page.
function ns.RowEntries(r)
	return r.kind == "quest" and questEntries(r) or zoneEntries(r)
end

function ns.OpenRowMenu(owner, r)
	if not r or r.kind == "none" then
		return false
	end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		for _, e in ipairs(ns.RowEntries(r)) do
			if e.title then
				root:CreateTitle(e.title)
			elseif e.line then
				root:CreateDivider()
			else
				local item = root:CreateButton(e.text, e.run)
				if e.off ~= nil and item and item.SetEnabled then
					item:SetEnabled(not e.off)
				end
			end
		end
	end)
	return true
end
