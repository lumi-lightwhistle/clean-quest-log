-- Clean Quest Log: what the log shows beside each page of the settings window (round 66, docs/decisions/settings.md): Quest list
-- the list, Quest page an example quest (UI/Page/PageExample.lua), Quest chain a quest that has one, Map the quest that is
-- selected; General and Theme leave it as it is. At once, with no motion and nothing saved; the player's own view comes back
-- after, unless they went to another themselves meanwhile.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- Two views: the player's own, and the page's
----------------------------------------
local own -- the player's own view, while a page shows another
local put -- the one shown in its place

local function now()
	local S = ns.S
	return { sel = S.sel, page = S.swapOpen or false, want = S.want, tab = S.mmTab, hidden = ns.ListHidden() }
end

-- Drawn only where it differs from what is there (the chain and its tab show with the page alone).
local function show(v)
	local n = now()
	local same = n.sel == v.sel and n.page == v.page and n.hidden == v.hidden
		and (ns.ExampleQuest() ~= nil) == (v.example or false) and (not v.page or n.want == v.want and n.tab == v.tab)
	ns.ShowSelected(v.sel)
	ns.ShowWant(v.want)
	ns.ShowExample(v.example)
	ns.ShowView(v.page, v.tab, v.hidden, same)
end

-- The first quest with a chain, the selected one before any.
local function chained()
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

function VIEWS.list()
	return { sel = own.sel, page = false, want = false, tab = "quest" }
end

-- The player's own quest, if one was open; else the example (Edit mode's: UI/Edit/EditMode.lua).
function VIEWS.page()
	if not own.page then
		return VIEWS.example()
	end
	return { sel = own.sel, page = true, want = false, tab = "quest" }
end

function VIEWS.example()
	return { sel = own.sel, page = true, want = false, tab = "quest", example = true }
end

-- The chain open while Auto-open is on, as it would be for any quest opened.
function VIEWS.chain()
	local id, auto = chained(), ns.AutoChain()
	return { sel = id or own.sel, page = own.sel ~= nil, want = auto, tab = auto and "chain" or "quest", chain = id }
end

-- The same, always open: Edit mode's (UI/Edit/EditMode.lua), which is on the steps themselves.
function VIEWS.steps()
	local id = chained()
	return { sel = id or own.sel, page = (id or own.sel) ~= nil, want = id ~= nil, tab = id and "chain" or "quest", chain = id }
end

-- No chain over the map it is about.
function VIEWS.map()
	return { sel = own.sel, page = own.sel ~= nil, want = false, tab = "quest" }
end

-- The page's view (a VIEWS name), or the player's own again (nil).
function K.ShowLog(view)
	if put and (ns.S.sel ~= put.sel or (ns.S.swapOpen or false) ~= put.page) then
		own, put = nil, nil -- the player went on from it: that is their view now
		ns.ShowExample(nil)
	end
	if view then
		own = own or now()
		put = VIEWS[view]()
		put.view, put.hidden = view, false
		show(put)
	elseif own then
		local v = own
		own, put = nil, nil
		show(v)
	end
end

-- Whether there is a chain to show.
function K.HasChain()
	own = own or now()
	local id = chained()
	own = put and own or nil
	return id ~= nil
end

-- The view shown for the settings: its name, and the quest a chain is shown for.
function K.Showing()
	return put and put.view, put and put.chain
end

-- Auto-open changed or tried while the chain's page is open: the chain opens or shuts for the quest shown, unsaved. True then
-- (ns.AutoChainChanged, UI/Frame/MapChain.lua).
function ns.SettingsChain()
	if not (put and (put.view == "chain" or put.view == "steps")) then
		return false
	end
	K.ShowLog(put.view)
	return true
end
