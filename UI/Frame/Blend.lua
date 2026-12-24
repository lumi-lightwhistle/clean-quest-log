-- Clean Quest Log: a change made from the settings goes over into the log (round 75, 24 Dec 2026, docs/decisions/settings-feel.md): one look
-- melts into the next, with no flash between, and a change on the way goes on from what is on the screen. Every pick, try and Undo
-- comes through here (Settings/Picks.lua, Settings/Looks.lua, UI/Options/OptionsRest.lua). A theme's colours and the strengths go from
-- one value to the next; the list has two copies, one coming in over the other (UI/List/ListTwin.lua); the chain's second lines
-- change where they stand (UI/Drawer/Chain/ChainBlend.lua); the chain over the map, when it changes sides or opens, and the reputation
-- medallion go, are drawn, and come. At once, as ever, while neither the settings nor Edit mode are there to change it.
local _, ns = ...
local F = ns.F

local PACE, KICK = 0.85, 0.5 -- of a control's speed (Core/Motion.lua); what it sets off with

----------------------------------------
-- What goes over: { look = fn(k), picks, numbers, panel, lists = true }, and how far
----------------------------------------
local run
local far

-- The change can be seen, and nothing else moves the log.
local function soft()
	local f = ns.frame
	return f and f:IsVisible() and ns.M and not ns.SwapMoving() and (F.options and F.options:IsVisible() or ns.Editing()) or false
end

-- Another look has come: the whole window is drawn once more in it (ns.RenderAll's parts), a part a frame, as all of it is more than
-- one frame's worth (8 ms in game, 24 Dec 2026) and nothing of it is seen to change.
local LAST = { function()
	ns.RenderList()
	ns.RenderPage()
end, function()
	ns.RenderDrawer()
end, function()
	ns.RenderXP()
	ns.RenderButtons()
	ns.Opt.Refresh() -- the settings' pictures of the log
end }
local at, waits -- the next of them; what it waits on

-- all: the rest of them now.
local function last(all)
	waits = ns.Drop(waits)
	while at and ns.frame:IsShown() do -- (hidden: drawn as it opens)
		local fn = LAST[at]
		at = at < #LAST and at + 1 or nil
		ns.Try("blend", fn)
		if at and not all then
			waits = ns.Wait(0, last)
			return
		end
	end
	at = nil
end

local function land()
	local r = run
	run = nil
	if r.numbers then
		ns.StepNumbers(1)
	end
	if r.panel then
		ns.SurfaceWay(nil)
	end
	if r.look then
		r.look(1)
		ns.PaintAll()
		ns.InkList()
	end
	if r.lists then
		ns.LandLists()
	end
	if r.look then
		at, waits = 1, ns.Drop(waits) or ns.Wait(0, last)
	end
end

local function draw()
	local r, k = run, far.x
	if not r then
		return
	elseif k == far.to and not far:Moving() then
		land()
		return
	end
	if r.look and k > 0 then -- (at 0 it is what shows: no paint in the click's own frame)
		r.look(k)
		ns.PaintAll()
		ns.InkList()
	end
	if r.panel then
		ns.SurfaceWay(k)
	end
	if r.numbers then
		ns.StepNumbers(k)
	end
	if r.lists then
		ns.FadeLists(k)
	end
end

-- Another change: what is on its way goes on from here.
local function begin()
	far = far or ns.Spring(0, draw, 0.004, PACE)
	run = run or {}
	last(true)
	if run.look then
		run.look = ns.LookWay(run.picks)
	end
	if run.numbers then
		ns.StartNumbers({})
	end
	if run.panel then
		ns.SurfaceWay(0)
	end
	if run.lists then
		ns.KeepLists()
	end
	return run
end

local function go()
	far:Go(0, true)
	far:Go(1, false, KICK)
	draw()
end

----------------------------------------
-- The parts that go and come: what they are drawn by waits until they have gone
----------------------------------------
local PARTS = {
	chain = function()
		return { F.drawer, F.mmEdge }
	end,
	medal = function()
		return ns.RepMedals()
	end,
}
local parts = {}

local function fade(part, v)
	for _, f in ipairs(PARTS[part]()) do
		f:SetAlpha(v)
	end
end

local function seen(part)
	for _, f in ipairs(PARTS[part]()) do
		if f:IsVisible() then
			return true
		end
	end
	return false
end

local function through(part, redraw)
	local p = parts[part]
	if not p then
		p = {}
		parts[part] = p
		p.x = ns.Spring(1, function()
			if p.x.x == 0 and p.redraw then
				local fn = p.redraw
				p.redraw = nil
				fn()
				p.x:Go(1)
			end
			fade(part, p.x.x)
		end, 0.02)
	end
	p.redraw = redraw
	if not seen(part) then
		p.x:Go(0, true)
	end
	p.x:Go(0)
	p.x.draw()
end

-- All of it there, now: the log is about to move, or to go.
function ns.LandBlend()
	if run then
		far:Go(1, true)
		ns.Try("blend", draw)
	end
	last(true)
	ns.LandSteps()
	for part, p in pairs(parts) do
		if p.redraw or p.x:Moving() then
			local fn = p.redraw
			p.redraw = nil
			p.x:Go(1, true)
			if fn then
				ns.Try("blend", fn)
			end
			fade(part, 1)
		end
	end
end

----------------------------------------
-- A change of settings
----------------------------------------
local LISTS = { RenderListArt = true, ApplyHeads = true, RenderList = true, RenderOpenZones = true, ApplyListSize = true, Repaint = true }
local GOES = { mapChain = "chain", autoChain = "chain", chainLine = "steps", chainRows = "steps", repMedal = "medal" }

-- What `changed` touches: the strengths in it, whether the list looks another way, and the one part it changes, if that is all.
local function touches(changed)
	local numbers, lists, part, more = {}, false, nil, false
	for field, new in pairs(changed) do
		local how, fine = ns.SettingDraw(field)
		local goes = GOES[field]
		if new == "same" and not (parts[goes] and parts[goes].redraw) then -- shown already, or not on its way
			goes = nil
		elseif fine then
			numbers[field] = true
		else
			lists = lists or LISTS[how] or field == "xpShow"
		end
		if not goes then
			more = true
		elseif part ~= "chain" then
			part = goes
		end
	end
	return numbers, lists and F.list:IsVisible(), not more and part or nil
end

-- write() changes the fields in `changed`, draw() shows them. The quest list's side goes over behind the settings
-- (UI/Options/OptionsTurn.lua).
function ns.Soften(changed, write, redraw)
	if not soft() then
		ns.LandBlend()
		write()
		redraw()
		return
	end
	local numbers, lists, part = touches(changed)
	local chain = parts.chain and parts.chain.redraw
	if part == "steps" and not chain then
		write()
		ns.BlendSteps(redraw)
		return
	elseif part == "steps" then -- the chain is on its way out: it comes back with this as well
		write()
		through("chain", function()
			chain()
			redraw()
		end)
		return
	elseif part then
		write()
		through(part, redraw)
		return
	elseif changed.mapSide == true then
		ns.LandBlend()
		write()
		if not ns.CoverSides(redraw) then
			redraw()
		end
		return
	elseif not lists and not next(numbers) then
		write()
		redraw()
		return
	end
	local r = begin()
	if next(numbers) then
		r.numbers = true
		ns.StartNumbers(numbers)
	end
	if lists then
		r.lists, r.panel = true, true
		ns.SurfaceWay(0)
		ns.PartLists()
	end
	write()
	redraw()
	if lists then
		ns.MeetLists()
	end
	go()
end

-- The theme's picks; `later`: its caller draws the log.
function ns.SoftenLook(picks, later)
	if not soft() then
		ns.LandBlend()
		ns.WearLook(picks)
		if later then
			ns.PaintAll()
		else
			ns.Repaint()
		end
		return
	end
	at = nil -- the last look's: drawn once this one has come
	local r = begin()
	r.picks, r.look = picks, ns.LookWay(picks)
	go()
end

-- What the list shows for the settings (ns.PeekList), drawn by redraw().
function ns.BlendList(redraw)
	if soft() and F.list:IsVisible() then
		local r = begin()
		r.lists, r.panel = true, true
		ns.SurfaceWay(0)
		ns.PartLists()
		redraw()
		ns.MeetLists()
		go()
	else
		ns.LandBlend()
		redraw()
	end
end
