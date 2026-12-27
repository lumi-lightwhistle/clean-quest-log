-- Clean Quest Log: the controller's pointer (round 83, docs/decisions/gamepad.md): what it is on, how the D-pad moves it, and where it goes as things
-- come and go under it. What it is on is told so as with the mouse (FocusEnter: its OnEnter), so it lights and explains itself the same.
-- The parts of the log stand side by side, map, chain, quest or list: Left and Right go over from one to the next, each keeps its place.
-- In the list it is on a row of the list, not on a frame: the pool hands those round (UI/List/ListPad.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local P = ns.Pad

-- .part: "list", "page", "chain", or what lies over the log (P.Over); .stop: the frame it is on; .key: in the list its row's (Logic.RowKey);
-- .at: where that is (Logic.PadPlace), as last seen; .parked: scrolled past all there is to be on, it waits at the edge.
local on = {}
P.point = on
local told -- the frame that was told
local wait -- it isn't told yet: a D-pad held runs over things without setting each off
local under -- the part of the log it was in, while something lies over that
local came -- the part it came from
local places = {} -- [part] = the frame it was on there; .list: its row's key; .quest: the quest the page's is of

----------------------------------------
-- On and off a frame
----------------------------------------
local function untell()
	local f = told
	told, wait = nil, nil
	if f then
		if f.UnlockHighlight then
			f:UnlockHighlight()
		end
		f:FocusExit()
	end
end

local function tell()
	wait = nil
	if on.stop and told ~= on.stop and P.Focused() then
		told = on.stop
		if on.stop.LockHighlight then -- its light, which waits for the mouse itself
			on.stop:LockHighlight()
		end
		on.stop:FocusEnter()
	end
end

-- Whether it is on f, for who asks the mouse the same (a redraw under it: UI/List/RowInput.lua); `inside`: or on something in f.
function ns.PadOn(f, inside)
	return told ~= nil and (told == f or inside and P.Within(told, f)) or false
end

local function lay()
	local spot = P.spot
	spot:ClearAllPoints()
	if on.stop then
		spot:SetPoint("TOPLEFT", on.stop)
		spot:SetPoint("BOTTOMRIGHT", on.stop)
	else -- on nothing: at the top of what scrolls
		local area = P.AreaOf(on.part) or ns.frame
		spot:SetSize(L.row.h * L.k, L.row.h * L.k)
		spot:SetPoint("TOPLEFT", area, "TOPLEFT", 0, 0)
	end
end

local function set(f, k)
	if on.stop == f and on.key == k then
		return
	end
	if told ~= f then
		untell()
	end
	on.stop, on.key = f, k
	on.at = f and P.Measure(f) or on.at
	places[on.part] = k or f
	if on.part == "page" then
		places.quest = ns.S.sel
	end
	lay()
	if P.Running() and on.part ~= "list" and on.part ~= "menu" then
		wait = true
	else
		tell()
	end
	P.Say() -- PadStrip.lua
end

-- Scrolled so that all of place p can be seen, clear of the fades.
local function reveal(p)
	local area, scroll = P.AreaOf(on.part)
	if not (area and P.Within(p.stop, area)) then
		return
	end
	local a, unit = P.Measure(area), area:GetEffectiveScale() * L.k
	local clear = math.min(L.pad.clear * unit, (a.bottom - a.top) / 4)
	local d = p.top < a.top + clear and p.top - a.top - clear or math.max(0, math.min(p.bottom - a.bottom + clear, p.top - a.top - clear))
	if d ~= 0 then
		scroll(d / unit)
	end
end

-- (The list's rows: `row`.)
local function take(p)
	if not p then
		return false
	end
	reveal(p)
	set(p.stop)
	return true
end

local function row(k)
	local f = k and ns.ListRowFrame(k)
	if f then
		set(f, k)
	end
	return f ~= nil
end

----------------------------------------
-- Where it starts in a part
----------------------------------------
local function usable(f)
	return type(f) == "table" and f:IsVisible() and (on.part == "menu" or on.part == P.Over() or on.part == "list" or on.part == "page" and not P.Within(f, F.drawer)
		or on.part == "chain" and P.Within(f, F.drawer)) and not (f.IsEnabled and f:IsEnabled() == false)
end

-- Those of `list` on what scrolls in this part (inside), or round it.
local function only(list, inside)
	local area, out = P.AreaOf(on.part), {}
	for _, p in ipairs(list) do
		if (area and P.Within(p.stop, area) or false) == inside then
			out[#out + 1] = p
		end
	end
	return out
end

local START = {}

local function at0(f)
	local p = f and P.Measure(f)
	if p then
		p.stop = f
		return take(p)
	end
end

-- Those of `all` in sight.
local function inSight(all)
	local area, out = P.AreaOf(on.part), {}
	local a = area and P.Measure(area)
	for _, p in ipairs(all) do
		if not (a and P.Within(p.stop, area)) or p.top >= a.top - 1 and p.bottom <= a.bottom + 1 then
			out[#out + 1] = p
		end
	end
	return out
end

-- Back from a quest's page: on that quest.
function START.list()
	local was = places.list
	return came == "page" and row(ns.ListStep("quest:" .. tostring(ns.S.sel), 0)) or type(was) == "string" and row(ns.ListStep(was, 0))
		or usable(was) and at0(was) or row(ns.ListStart())
end

-- In sight, so that a page opens at its top: of what it says, else its rewards or its buttons.
function START.page(all)
	local says, foot = {}, {}
	for _, p in ipairs(inSight(all)) do
		if P.Within(p.stop, F.page) then
			says[#says + 1] = p
		elseif P.Within(p.stop, F.pageStrip) then
			foot[#foot + 1] = p
		end
	end
	return take(Logic.PadFirst(says)) or take(Logic.PadFirst(foot))
end

-- Your step, or the one on the page; its rewards: the first.
function START.chain(all)
	return at0(ns.ChainStart()) or take(Logic.PadFirst(inSight(only(all, true))))
end

function START.sort()
	return at0(ns.SortStart())
end

function START.ask()
	return at0(ns.MapAskCard())
end

function START.menu()
	return at0(P.menu.first)
end

-- Into part `to`: where it was there before, else where it starts; afresh: not where it was.
local function enter(to, afresh)
	untell()
	came, on.part, on.stop, on.key = on.part, to, nil, nil
	local was = places[to]
	if to == "page" and places.quest ~= ns.S.sel then
		was = nil
	end
	if not afresh and to ~= "list" and usable(was) and at0(was) then
		return
	end
	local all = P.Stops(to)
	if not (START[to] and START[to](all)) and not take(Logic.PadFirst(all)) then
		lay()
		P.Say()
	end
end

P.Enter = enter

-- What it is on now: its part, its frame, its row of the list.
function P.At()
	local r
	if on.part == "list" and on.stop then
		r = select(2, ns.ListRowOf(on.stop))
	end
	return on.part, on.stop, r
end

----------------------------------------
-- Following what changes under it
----------------------------------------
-- What it was on has gone: the nearest there is now.
local function land()
	untell()
	on.stop, on.key = nil, nil
	if on.part == "list" and (row(ns.ListMiddle()) or row(ns.ListStart())) then
		return
	end
	local seen = inSight(P.Stops(on.part))
	if not take(on.at and Logic.PadNear(seen, on.at) or Logic.PadFirst(seen)) then
		lay()
		P.Say()
	end
end

local follow = ns.Watch("controller", function()
	if not P.Focused() then
		return
	end
	local over = P.Over()
	local to = over or P.PartFor(under or on.part)
	if to ~= on.part then
		under = over and (under or on.part) or nil
		enter(to, over ~= nil)
		return
	end
	if on.key then
		local f = ns.ListRowFrame(on.key)
		if not f then
			land()
		elseif f ~= on.stop then
			set(f, on.key)
		end
	elseif on.stop and not usable(on.stop) then
		land()
	elseif not on.stop and not on.parked then
		land()
	end
	if on.stop then
		on.at = P.Measure(on.stop) or on.at
	end
	if wait and not P.Running() then
		tell()
	end
end)

function P.Come()
	on.parked = false
	follow:Go()
	local to = P.Over() or P.PartFor(under or on.part)
	if to == on.part and on.stop and (on.key and ns.ListRowFrame(on.key) == on.stop or not on.key and usable(on.stop)) then
		lay()
		tell()
		P.Say()
	else
		enter(to)
	end
end

function P.Rest()
	follow:Stop()
	P.ShutMenu()
	untell()
	P.Say()
end

-- The log has shut: it starts afresh.
function P.Forget()
	follow:Stop()
	untell()
	on.part, on.stop, on.key, on.at, places, under, came, on.parked = nil, nil, nil, nil, {}, nil, nil, false
	P.ShutMenu()
	P.Say()
end

P.go = { take = take, row = row, only = only, untell = untell, lay = lay, land = land } -- for PadSteps.lua
