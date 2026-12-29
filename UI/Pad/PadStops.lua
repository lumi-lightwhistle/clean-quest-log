-- Clean Quest Log: what the controller's pointer can go to (round 83, docs/decisions/gamepad.md): whatever of ours a mouse can click or
-- point at, found as it is needed, so a new button is reached with nothing said here. A frame says otherwise by a field of its own:
-- padSkip, true or fn(frame), leaves it out (the keys do its job, or it needs a mouse); padOut leaves out all that is on it (it is going).
-- Creates ns.Pad, which the UI/Pad files share.
local _, ns = ...
local F = ns.F
local Logic = ns.Logic

local P = {}
ns.Pad = P

----------------------------------------
-- The parts, and what lies over them
----------------------------------------
-- What lies over the log and takes the controller while it shows, the topmost first: { its name, its frame }.
local OVER = {
	{ "menu", function() return P.menu end },
	{ "popup", function() return F.popup end },
	{ "ask", function() return F.mapAsk end },
	{ "sort", function() return F.sortPanel end },
	{ "tray", function() return F.guestTray end },
	{ "options", function() return F.options end },
}

function P.Over()
	for _, o in ipairs(OVER) do
		local f = o[2]()
		if f and f:IsVisible() and not f.padOut then
			return o[1], f
		end
	end
end

-- The part of the log the pointer may be in now, `want` if that shows: "list", "page" or "chain".
function P.PartFor(want)
	local own = ns.SwapOpen() and "page" or "list"
	return want == "chain" and F.drawer and F.drawer:IsVisible() and "chain" or own
end

-- The frames whose content scrolls, and how: area, its clip; scroll(d), d units on (true when it moved).
function P.AreaOf(part)
	if part == "page" then
		return F.pageArea, ns.ScrollPage
	elseif part == "chain" then
		return ns.S.panel.view == "rewards" and F.tabArea or F.drawerArea, ns.ScrollChain
	end
end

----------------------------------------
-- Where a frame is
----------------------------------------
-- Down from the screen's top, in its own pixels; nil: nowhere yet.
function P.Measure(f)
	local left, bottom, w, h = f:GetScaledRect()
	return left and Logic.PadPlace(left, left + w, -(bottom + h), -bottom)
end

local function within(f, holder)
	while f and f ~= holder do
		f = f:GetParent()
	end
	return f ~= nil
end
P.Within = within

----------------------------------------
-- The walk
----------------------------------------
local function takes(f)
	return (f:HasScript("OnClick") and f:GetScript("OnClick") or f:GetScript("OnEnter")) and f:IsMouseEnabled() ~= false
		and not (f.IsEnabled and f:IsEnabled() == false)
end

local function skipped(f)
	local s = f.padSkip
	return s and (s == true or s(f))
end

local function walk(out, not_, ...)
	for i = 1, select("#", ...) do
		local f = select(i, ...)
		if f:IsShown() and not not_[f] and not f.padOut then
			if takes(f) and not skipped(f) then
				local p = P.Measure(f)
				if p then
					p.stop = f
					out[#out + 1] = p
				end
			end
			walk(out, not_, f:GetChildren())
		end
	end
end

-- All there is to go to in `part` (its places, Logic.PadPlace, each with its .stop): one lying over the log, else the list or the page
-- with the header and the foot round it, or the chain. What is scrolled out of sight counts on the page and in the chain alone.
function P.Stops(part)
	local out, over, f = {}, P.Over()
	if over then
		walk(out, {}, f)
	elseif part == "chain" then
		walk(out, {}, F.drawer)
	else
		local other = part == "page" and F.list or F.page
		-- (F.arrow, the map in its slot and the band's path over it: the game's, and its own keys do what they do)
		local skip = { [F.drawer] = true, [F.mmMap] = true, [F.mmBand] = true }
		for _, f in pairs({ other, part == "page" and F.listCtl or F.pageStrip, F.arrow }) do
			skip[f] = true
		end
		walk(out, skip, ns.frame, F.mmOver)
	end
	return out
end
