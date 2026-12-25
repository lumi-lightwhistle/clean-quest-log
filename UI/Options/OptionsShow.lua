-- Clean Quest Log: what the log shows beside each page of the settings window, or part of one (docs/decisions/settings.md): Quest list
-- the list, or an example of one (UI/List/ListSample.lua), Quest page and Quest chain an example (UI/Page/PageExample.lua), Map the
-- quest that is selected; General and Theme's first part leave it as it is. How it is lent, and the player's own comes back after:
-- UI/Frame/Lend.lua.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- The views, each from the player's own (ns.OwnView)
----------------------------------------
-- The first quest with a chain, the selected one before any.
local function chained(own)
	local M, has = ns.M, ns.Questie.HasChain
	if not (M and ns.Questie.QuestieReady()) then
		return nil
	end
	if own.sel and M.byId[own.sel] and has(own.sel) then
		return own.sel
	end
	for _, q in ipairs(M.quests) do
		if has(q.id) then
			return q.id
		end
	end
end

local VIEWS = {}

function VIEWS.list(own)
	return { sel = own.sel, page = false, want = false }
end

-- The list, with an example of each thing the settings beside it change in place of the player's own.
function VIEWS.grounds(own)
	return { sel = own.sel, page = false, want = false, sample = "grounds" }
end

function VIEWS.heads(own)
	return { sel = own.sel, page = false, want = false, sample = "heads" }
end

-- The player's own quest, if one was open; else the example (Edit mode's: UI/Edit/EditMode.lua).
function VIEWS.page(own)
	if not own.page then
		return VIEWS.example(own)
	end
	return { sel = own.sel, page = true, want = false }
end

function VIEWS.example(own)
	return { sel = own.sel, page = true, want = false, example = "quest" }
end

-- The example chain, always open; without Questie, which every chain needs, the player's own quest.
function VIEWS.chain(own)
	local can = ns.Questie.Loaded()
	return { sel = own.sel, page = can or own.sel ~= nil, want = true, example = can and "chain" or nil }
end

-- Edit mode's (UI/Edit/EditMode.lua), which is on the steps themselves: the player's own if there is one.
function VIEWS.steps(own)
	local id = chained(own)
	return id and { sel = id, page = true, want = true } or VIEWS.chain(own)
end

-- No chain over the map it is about.
function VIEWS.map(own)
	return { sel = own.sel, page = own.sel ~= nil, want = false }
end

-- The page's view (a VIEWS name), or the player's own again (nil).
function K.ShowLog(view)
	local v = view and VIEWS[view](ns.OwnView())
	if v then
		v.view = view
	end
	ns.Lend(v)
end
