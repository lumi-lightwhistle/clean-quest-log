-- Clean Quest Log: a change made from the settings goes over into the log (round 75, 24 Dec 2026, docs/decisions/settings-feel.md): one look
-- melts into the next, with no flash between, and a change on the way goes on from what is on the screen. Every pick, try and Undo
-- comes through here (Settings/Picks.lua, Settings/Looks.lua, UI/Options/OptionsRest.lua). A theme's colours and the strengths go from
-- one value to the next; the list has two copies, one coming in over the other (UI/List/ListTwin.lua); the chain's second lines
-- change where they stand (UI/Drawer/Chain/ChainBlend.lua); the chain over the map, when it changes sides or opens, and the reputation
-- medallion go, are drawn, and come. At once, as ever, while the settings aren't there to change it.
local _, ns = ...
local F = ns.F

local PACE, KICK = 0.85, 0.5 -- of a control's speed (Core/Motion.lua); what it sets off with

----------------------------------------
-- What goes over: { look = fn(k), picks, numbers, panel, lists = true, names }, and how far
----------------------------------------
local run
local far

-- The names of the chain's places, in the colours they have: { font string, its colour }.
local function namesNow()
	local out = {}
	ns.ChainParts("zones", function(b)
		out[#out + 1] = { b.name, { b.name:GetTextColor() } }
	end)
	return out
end

local function inkNames(names, k)
	for _, n in ipairs(names or {}) do
		ns.InkFrom(n[1], n[2], k)
	end
end

-- The change can be seen, and nothing else moves the log.
local function soft()
	local f = ns.frame
	return f and f:IsVisible() and ns.M and not ns.SwapMoving() and F.options and F.options:IsVisible() or false
end

-- Another look has come: the whole window is drawn once more in it, some of it a frame, as all of it is more than one frame's worth (8 ms
-- in game, 24 Dec 2026) and nothing of it is seen to change.
local LAST = { { list = true, page = true }, { chain = true }, { xp = true, buttons = true } }
local at -- the next of them

-- That one. True while there are more.
local function draws()
	if not (at and ns.frame:IsShown()) then -- (hidden: drawn as it opens)
		at = nil
		return false
	end
	ns.Redraw(LAST[at])
	at = at < #LAST and at + 1 or nil
	if not at then
		ns.Try("blend", ns.Opt.Refresh) -- the settings' pictures of the log
	end
	return at ~= nil
end
local after = ns.EachFrame("blend", draws)

-- All that are left, now.
local function last()
	local more = at ~= nil
	while more do
		more = draws()
	end
	after:Stop()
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
		ns.InkChain()
	end
	if r.lists then
		ns.LandLists()
	end
	inkNames(r.names, 1)
	if r.look then
		at = 1
		after:Go()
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
		ns.InkChain()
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
	inkNames(r.names, k)
end

-- Another change: what is on its way goes on from here.
local function begin()
	far = far or ns.Spring(0, draw, 0.004, PACE)
	run = run or {}
	last()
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
	run.names = run.names and namesNow()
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
	last()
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
-- How it goes over: as its row says (`over`: "lists", "chain", "steps", "medal"), else the list's two copies where its draw changes how the
-- list looks.
local LISTS = { RenderListArt = true, ApplyHeads = true, list = true, ["list chain"] = true, RenderOpenZones = true, ApplyListSize = true }

-- What `changed` touches: the strengths in it, whether the list looks another way, and the one part it changes, if that is all.
local function touches(changed)
	local numbers, lists, part, more = {}, false, nil, false
	for field in pairs(changed) do
		local p = ns.SETTINGS[field]
		local over = p.over or LISTS[p.redraw] and "lists" or nil
		if p.fine then
			numbers[field] = true
		else
			lists = lists or over == "lists"
		end
		if over == nil or over == "lists" then
			more = true
		elseif part ~= "chain" then
			part = over
		end
	end
	return numbers, lists and F.list:IsVisible(), not more and part or nil
end

-- write() changes the fields in `changed`, draw() shows them. The quest list's side and the chain's go over behind the settings
-- (UI/Options/OptionsTurn.lua).
function ns.Soften(changed, write, redraw)
	if not soft() then
		ns.LandBlend()
		write()
		redraw()
		return
	end
	local numbers, lists, part = touches(changed)
	if changed.mapSide or changed.mapChain then
		ns.LandBlend()
		write()
		if not ns.CoverSides(redraw) then
			redraw()
		end
		return
	elseif part == "steps" then
		write()
		ns.BlendSteps(redraw)
		return
	elseif part then
		write()
		through(part, redraw)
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
		r.lists, r.panel, r.names = true, true, namesNow()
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

-- The theme's picks.
function ns.SoftenLook(picks)
	if not soft() then
		ns.LandBlend()
		ns.WearLook(picks)
		ns.Repaint()
		return
	end
	at = nil -- the last look's: drawn once this one has come
	local r = begin()
	r.picks, r.look = picks, ns.LookWay(picks)
	go()
end

-- Another list, an example's or the player's own (ns.DrawSample), drawn by redraw().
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
