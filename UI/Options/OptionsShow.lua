-- Clean Quest Log: what the log shows beside each page of the settings window, or part of one (docs/decisions/settings.md): Quest list
-- the list, or an example of one (UI/List/ListSample.lua), Quest page and Quest chain an example (UI/Page/PageExample.lua), Map the
-- quest that is selected; General and Theme's first part leave it as it is. At once, with no motion and nothing saved; the player's own
-- view comes back after, unless they went to another themselves meanwhile.
local _, ns = ...
local K = ns.Opt

----------------------------------------
-- Two views: the player's own, and the page's
----------------------------------------
local own -- the player's own view, while a page shows another
local put -- the one shown in its place

local function now()
	local S = ns.S
	return { sel = S.sel, page = S.swapOpen or false, want = S.want, hidden = ns.ListHidden(), example = ns.ExampleKind(),
		map = ns.DockedMap() }
end

-- Drawn only where it differs from what is there (the chain shows with the page alone). mine: the player's own view, whose map
-- comes back with it from the example chain, which had turned it.
local function show(v, mine)
	local n = now()
	local same = n.sel == v.sel and n.page == v.page and n.hidden == v.hidden
		and n.example == v.example and (not v.page or n.want == v.want)
	local list = ns.ListSample() ~= v.sample
	ns.ShowSample(v.sample)
	ns.ShowSelected(v.sel)
	ns.ShowExample(v.example)
	ns.ShowWant(v.want)
	if n.example == "chain" and not v.example and v.page == mine.page then
		ns.NextMap(mine.map)
	end
	ns.ShowView(v.page, v.hidden, same)
	if list and same then -- (else drawn with the view)
		ns.DrawSample()
	end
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
	return { sel = own.sel, page = false, want = false }
end

-- The list, with an example of each thing the settings beside it change in place of the player's own.
function VIEWS.grounds()
	return { sel = own.sel, page = false, want = false, sample = "grounds" }
end

function VIEWS.heads()
	return { sel = own.sel, page = false, want = false, sample = "heads" }
end

-- The player's own quest, if one was open; else the example (Edit mode's: UI/Edit/EditMode.lua).
function VIEWS.page()
	if not own.page then
		return VIEWS.example()
	end
	return { sel = own.sel, page = true, want = false }
end

function VIEWS.example()
	return { sel = own.sel, page = true, want = false, example = "quest" }
end

-- The example chain, always open; without Questie, which every chain needs, the player's own quest.
function VIEWS.chain()
	local can = ns.Questie.Loaded()
	return { sel = own.sel, page = can or own.sel ~= nil, want = true, example = can and "chain" or nil }
end

-- Edit mode's (UI/Edit/EditMode.lua), which is on the steps themselves: the player's own if there is one.
function VIEWS.steps()
	local id = chained()
	return id and { sel = id, page = true, want = true } or VIEWS.chain()
end

-- No chain over the map it is about.
function VIEWS.map()
	return { sel = own.sel, page = own.sel ~= nil, want = false }
end

-- The page's view (a VIEWS name), or the player's own again (nil).
function K.ShowLog(view)
	if put and put.example and put.example == ns.ExampleKind() then
		own.sel, put.sel = ns.S.sel, ns.S.sel -- their quest left the log under an example: the next one is theirs
	end
	if put and (ns.S.sel ~= put.sel or (ns.S.swapOpen or false) ~= put.page or ns.ExampleKind() ~= put.example) then
		own, put = nil, nil -- the player went on from it: that is their view now
		ns.ShowExample(nil)
		ns.ShowSample(nil)
	end
	if view then
		own = own or now()
		put = VIEWS[view]()
		put.view, put.hidden = view, false
		show(put, own)
	elseif own then
		local v = own
		own, put = nil, nil
		show(v, v)
	end
end

-- Whether the chain shown is the settings' or Edit mode's own, open whatever Auto-open says (ns.AutoChainChanged,
-- UI/Frame/MapChain.lua).
function ns.SettingsChain()
	return put ~= nil and (put.view == "chain" or put.view == "steps")
end
