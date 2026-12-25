-- Clean Quest Log: what the window is made of, and the one way to draw it again. Whoever changes something says which parts show it
-- (ns.Redraw): they are drawn at once, or, inside ns.AsOne, once at its end, however many changes asked. Each part is guarded: an
-- error leaves it as it was, kept for /cql check, and the rest still draw.
local _, ns = ...

----------------------------------------
-- The parts, in the order they are drawn
----------------------------------------
-- A mark says how: true, or
-- list: "reveal", scrolled so the picked quest's row shows; "after", another list, which nobody is to see come as this one goes (away);
-- page: "top", the quest read again and shown from its top; "step" and "new", that and its words faded in, a chain step's quicker;
-- chain: "show", the window opens: its rows stay when they show the same (UI/Drawer/Chain/ChainRender.lua); "turn", its view turns: so do
-- they, or those in sight are drawn first.
-- Asked for in two ways at once, the later of these is done.
local RANK = { turn = 0, [true] = 1, after = 1.5, reveal = 2, top = 2, show = 2, step = 3, new = 4 }
local PARTS = {
	{ mark = "list", name = "list", draw = function(how)
		ns.RenderList(how == "reveal")
	end },
	{ mark = "page", name = "page", draw = function(how)
		ns.RenderPage(how ~= true, how == "step" and how or how == "new")
	end },
	{ mark = "xp", name = "xp bar", draw = function()
		ns.RenderXP()
	end },
	{ mark = "chain", name = "chain pane", draw = function(how) -- the docked map with it
		ns.RenderDrawer(how ~= true and how or nil)
	end },
	{ mark = "rest", name = "map band", draw = function() -- the map's place while the game's map isn't in it (its note, your zone's map)
		ns.RenderMapBand(ns.F.mapCtx)
	end },
	{ mark = "panel", name = "chain panel", draw = function() -- what is in the pane alone
		ns.RenderChainPanel()
	end },
	{ mark = "gives", name = "chain gives", draw = function() -- what the chain gives alone: not its steps
		ns.RenderGives()
	end },
	{ mark = "buttons", name = "buttons", draw = function()
		ns.RenderButtons()
	end },
}
local ALL = { list = true, page = true, xp = true, chain = true, buttons = true }
for _, p in ipairs(PARTS) do
	PARTS[p.mark] = p
end

----------------------------------------
-- Drawing what is marked
----------------------------------------
local due, held = {}, 0 -- the marks; how many ns.AsOne are at work
local unseen = {} -- the marks of the list or the page while nobody sees it: they wait till it comes into view

local function add(to, part, how)
	if not to[part] or RANK[how] > RANK[to[part]] then
		to[part] = how
	end
end

local function mark(parts)
	for part, how in pairs(parts) do
		if PARTS[part] and RANK[how] then
			add(due, part, how)
		else
			ns.Record("redraw", ("no part, or no way to draw it: %s, %s"):format(tostring(part), tostring(how)), 2)
		end
	end
end

-- A quest's page on its way into the list's place: the map and the chain beside it are drawn in the frame after, so the page moves at
-- once and no frame is held up by all of them; not over another quest's chain, still in sight. { how, at }; what else is drawn meanwhile
-- takes them along.
local beside
local later = ns.EachFrame("draw", function()
	if beside and beside.at == GetTime() then
		return true -- still the click's own frame
	elseif beside then
		ns.Redraw({ chain = beside.how })
	end
end)

local function spread(now)
	if beside then
		add(now, "chain", beside.how)
		beside = nil
	elseif now.chain and now.page and ns.SwapMoving() == "page" and not ns.F.drawer:IsVisible() and ns.Try("chain pane", ns.ReadyDrawer) then
		beside = { how = "turn", at = GetTime() }
		ns.MapDock.Later()
		now.chain = nil
		later:Go()
	end
end

-- The page while the list has its place, or takes it: it goes as it stood; the list under the page, and one that goes to be another.
local function away(part, how)
	local to = ns.F[part] ~= nil and ns.SwapMoving()
	return ns.F[part] ~= nil and (not ns.F[part]:IsShown() or part == "page" and to == "list" or how == "after" and to == "page")
end

-- whole: what nobody sees too.
local function draw(whole)
	local now = due
	due = {}
	for _, p in ipairs({ "list", "page" }) do
		if now[p] and not whole and away(p, now[p]) then
			add(unseen, p, now[p])
			now[p] = nil
		elseif now[p] and unseen[p] then
			add(now, p, unseen[p])
			unseen[p] = nil
		end
	end
	spread(now)
	ns.MeasurePixel()
	if now.chain and now.panel then
		now.chain, now.panel = true, nil
	end
	if now.chain or now.panel then
		now.gives = nil -- with them
	end
	if now.chain then
		now.rest = nil
	end
	if now.chain and not now.page then -- a step of the chain picked or let go: its page with it
		local ok, behind = ns.Try("page", ns.PageBehind)
		if ok and behind then
			now.page, now.buttons = "step", true
		end
	end
	for _, p in ipairs(PARTS) do
		if now[p.mark] then
			ns.Try(p.name, p.draw, now[p.mark])
		end
	end
	if now.list or now.page or now.chain then
		ns.Try("view", ns.SwapAfterDraw) -- a view on its way: all of it where its motion has it
	end
	ns.Try("grooves", ns.SettleGrooves) -- on whole pixels wherever that put them
end

-- parts: { [part] = how }, nil: all of them. A hidden window isn't drawn: what is marked waits for it to show.
function ns.Redraw(parts)
	mark(parts or ALL)
	if held == 0 and ns.M and ns.frame and ns.frame:IsShown() then
		draw()
	end
end

-- All of it now, a hidden window too.
function ns.DrawAll()
	mark(ALL)
	if held == 0 then
		draw(not ns.frame:IsShown())
	end
end

-- The next part of the hidden window (App/Ahead.lua), the chain's steps out of sight in the frames after it; true while there are more.
local ahead
function ns.DrawAhead()
	ahead = (ahead or 0) + 1
	local p = PARTS[ahead]
	if p and ALL[p.mark] then
		local rest = due
		due = { [p.mark] = p.mark == "chain" and "turn" or true }
		rest[p.mark] = nil
		draw(true)
		for part, how in pairs(rest) do
			add(due, part, how)
		end
	end
	return p ~= nil
end

-- What waited to be seen, drawn: the parts in view now (ns.ShowViewParts), or, `whole`, both: someone is to read them
-- (UI/Popups/Abandon.lua).
function ns.DrawUnseen(whole)
	for part, how in pairs(unseen) do
		if whole or not away(part, how) then
			add(due, part, how)
		end
	end
	if held == 0 and next(due) and ns.frame:IsShown() then
		draw(whole)
	end
end

-- fn(...), and what it asks to be drawn once, at its end: what reads the drawn parts goes after it. area: its name in /cql check.
function ns.AsOne(area, fn, ...)
	held = held + 1
	ns.Try(area, fn, ...)
	held = held - 1
	if next(due) then
		ns.Redraw({})
	end
end
