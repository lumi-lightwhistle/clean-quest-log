-- Clean Quest Log: what other add-ons have hung on the game's map, while it is docked (the user, 29 Dec 2026, docs/decisions/map.md): a frame
-- of theirs made for the game's own window (Leatrix Maps' simple map frame: a black backdrop as wide as the map and its quest panel, a title
-- bar, a footer) would lie over our list and our bars. So whatever covers our window beside the map is taken out of the way, whoever made it, and
-- goes back as it was with the map. What stays inside the map (icons, buttons, a cave's plan) is left alone, always.
-- Their buttons on our title bar: UI/Map/MapTray.lua.
local ADDON, ns = ...
local F = ns.F
local D = ns.MapDock

----------------------------------------
-- Whose a frame is
----------------------------------------
-- The add-on that made f, by the file the game says it was made in, else by who set the fields on it: its folder's name, or nil. And whether f
-- is the game's own: it has fields, and the game set them all.
local function maker(f)
	local folder = tostring(f.GetSourceLocation and f:GetSourceLocation()):match("AddOns[/\\]([^/\\]+)")
	if folder and not folder:find("^Blizzard_") then
		return folder, false
	end
	local fields = false
	for k in pairs(f) do
		if type(k) == "string" then
			local game, by = issecurevariable(f, k)
			if not game then
				return by or "", false
			end
			fields = true
		end
	end
	local name = f:GetName()
	return nil, fields or name ~= nil and (issecurevariable(name))
end

-- What others hang their frames on: the map, its canvas's holder, its border and the title on that (Mapster's button).
local function holders(w)
	local border = w.BorderFrame
	local out = { w }
	out[#out + 1] = w.ScrollContainer
	out[#out + 1] = border
	out[#out + 1] = border and border.TitleContainer
	return out
end

-- The game's own parts of the map, whoever has written on them since: those its code keeps by name, and what it lays over the map.
local function gamesParts(w)
	local own = {}
	for _, holder in ipairs(holders(w)) do
		for k, v in pairs(holder) do
			if type(k) == "string" and type(v) == "table" and issecurevariable(holder, k) then
				own[v] = true
			end
		end
	end
	for _, v in ipairs(w.overlayFrames or {}) do
		own[v] = true
	end
	for _, v in pairs({ D.QuestPanel(), F.shut }) do -- (nil: not there)
		own[v] = true
	end
	return own
end

-- The frames others have hung on the map: { f, by = the add-on's name (nil: the game can't say), framed = on the map's own border, which
-- is hidden while docked }. Read again when one more hangs there, which is asked every ASK s.
local ASK = 0.5

function D.Strangers(w, g)
	if g.strangers and g.now < g.due then
		return g.strangers
	end
	g.due = g.now + ASK
	local n = 0
	for _, holder in ipairs(holders(w)) do
		n = n + holder:GetNumChildren()
	end
	if g.strangers and g.children == n then
		return g.strangers
	end
	local own, out = nil, {} -- (own: asked for only when there is one that isn't plainly the game's)
	local function add(holder, framed)
		for _, f in ipairs({ holder:GetChildren() }) do
			if not (f.IsForbidden and f:IsForbidden()) then
				local by, game = maker(f)
				if not game and by ~= ADDON then
					own = own or gamesParts(w)
					if not own[f] then
						out[#out + 1] = { f = f, by = by ~= "" and by or nil, framed = framed }
					end
				end
			end
		end
	end
	for _, holder in ipairs(holders(w)) do
		add(holder, holder ~= w and holder ~= w.ScrollContainer)
	end
	g.strangers, g.children = out, n
	return out
end

----------------------------------------
-- What of it is in the way
----------------------------------------
-- f's box on the screen: left, right, bottom, top; nil when it has none, or the game keeps it secret.
function D.Box(f)
	local s = ns.Public(f:GetEffectiveScale())
	local l, r, b, t = ns.Public(f:GetLeft()), ns.Public(f:GetRight()), ns.Public(f:GetBottom()), ns.Public(f:GetTop())
	if s and l and r and b and t then
		return l * s, r * s, b * s, t * s
	end
end

-- Units a frame may reach past the map: a map button's ring, a side panel's edge over ours. A thin bar has less: a quarter of itself.
local REACH, SLIP = 8, 1

-- A button of theirs: never put away, one on our title bar goes in the tray. One with a word on it may be longer (Mapster's: 95 by 18).
local BIG, LONG, LOW = 48, 140, 32

function D.IsButton(f)
	local w, h = ns.Public(f:GetWidth()), ns.Public(f:GetHeight())
	return f:IsObjectType("Button") and w ~= nil and h ~= nil and (w <= BIG and h <= BIG or w <= LONG and h <= LOW)
end

-- A menu, a list or a dialog of theirs, there while the player uses it: these levels are for those, and it may lie over us as the game's own do.
local POPS = { DIALOG = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }

-- True when f lies over our window beside the map, on any side of it.
function D.Covers(f)
	local l, r, b, t = D.Box(f)
	local wl, wr, wb, wt = D.Box(ns.frame)
	local ml, mr, mb, mt = D.Box(F.mmMap)
	if not (l and wl and ml) then
		return false
	end
	local s = ns.frame:GetEffectiveScale()
	l, r, b, t = math.max(l, wl), math.min(r, wr), math.max(b, wb), math.min(t, wt) -- its part over our window
	if r - l < SLIP * s or t - b < SLIP * s then
		return false
	end
	local across = math.max(ml - l, r - mr)
	local along = math.max(mb - b, t - mt)
	local w, h = ns.Public(f:GetWidth()), ns.Public(f:GetHeight())
	local fs = f:GetEffectiveScale()
	return across > math.min(REACH * s, w * fs / 4) or along > math.min(REACH * s, h * fs / 4)
end

----------------------------------------
-- Out of the way, and back
----------------------------------------
-- Clear and off the screen, with what hangs on it. Its parent, depth and whether it shows stay as its add-on has them: a frame given another parent
-- and back is drawn over its neighbours from then on (in game, 29 Dec 2026: a title bar over its own close button, docs/agents/quirks/map.md).
local function off(f)
	local width, height = f:GetSize()
	f:SetSize(width, height) -- as wide and high as its points made it: nothing inside it lays out again
	D.PutOff(f)
	f:SetAlpha(0)
end

local function back(f, was)
	if D.IsOff(f) then
		D.SetPoints(f, was.points)
	end
	f:SetAlpha(was.alpha)
end

-- What f is like where its add-on has it, for one of ours to take it: its parent, place and depth, the last two as its parent's when it has them
-- from there.
function D.Whence(f)
	local p = f:GetParent()
	local strata = f:GetFrameStrata()
	return { parent = p, points = D.Points(f), strata = strata ~= p:GetFrameStrata() and strata or nil,
		level = f:GetFrameLevel() - p:GetFrameLevel() }
end

function D.BackWhence(f, was)
	f:SetParent(was.parent)
	D.SetPoints(f, was.points)
	if was.strata then
		f:SetFrameStrata(was.strata)
	end
	f:SetFrameLevel(math.max(0, was.parent:GetFrameLevel() + was.level))
end

-- What the game has on the map that an add-on moved into a frame of its own now away (Leatrix Maps' footer has the game's coordinates): at the
-- map's foot meanwhile, as far along it.
local UP, FOOT = 2, 2100 -- over the map's foot; over its icons

local function bringBack(w, away, lent)
	for f in pairs(away) do
		for _, part in ipairs({ f:GetChildren() }) do
			local by, game = maker(part)
			if game and not by then
				local was = D.Whence(part)
				local p, _, _, x = part:GetPoint(1)
				if p then
					lent[part] = was
					local at = p:gsub("TOP", "BOTTOM")
					part:SetParent(w.ScrollContainer)
					part:ClearAllPoints()
					part:SetPoint(at, w.ScrollContainer, at, x, UP)
					part:SetFrameLevel(w:GetFrameLevel() + FOOT)
				end
			end
		end
	end
end

-- Those away that their add-on has touched since: placed anew or hung elsewhere, let go as they are; looked at afresh then (D.PutGuests), so one
-- that covers us no more is seen.
local function follow(away)
	for f, was in pairs(away) do
		if not ns.Locked(f) then
			local a = f:GetAlpha()
			was.alpha = a > 0 and a or was.alpha
			if f:GetParent() ~= was.parent or not D.IsOff(f) then
				away[f] = nil
				back(f, was)
			elseif a > 0 then
				f:SetAlpha(0)
			end
		end
	end
end

-- The frames back; each by itself, so one that fails leaves the others to come back.
local function framesBack(g)
	local away, lent = g.away, g.lent
	g.away, g.lent = {}, {}
	for part, was in pairs(lent) do
		if part:GetParent() == D.Map().ScrollContainer then
			ns.Try("map guests", D.BackWhence, part, was)
		end
	end
	for f, was in pairs(away) do
		ns.Try("map guests", back, f, was)
	end
end

-- The look, as the map docks and with each look of the dock's watch: all that is in the way, away; also what came since, and what its add-on
-- has moved again.
-- g: what they were like (PART.guests, MapDockParts.lua): away, by frame; lent, by part; tray, a list. now: GetTime().
function D.PutGuests(w, g, now)
	g.now = now
	if ns.Setting("hideFrames") then
		follow(g.away)
		local go = {} -- all looked at first: one gone takes along those placed by it
		for _, s in ipairs(D.Strangers(w, g)) do
			local f = s.f
			if not (g.away[f] or s.framed or D.IsButton(f) or POPS[f:GetFrameStrata()] or ns.Locked(f)) and f:IsVisible() and D.Covers(f) then
				go[#go + 1] = f
			end
		end
		for _, f in ipairs(go) do
			g.away[f] = { parent = f:GetParent(), points = D.Points(f), alpha = f:GetAlpha() }
			off(f)
		end
		bringBack(w, g.away, g.lent)
	elseif (next(g.away) or next(g.lent)) and not ns.Locked(w) then
		framesBack(g)
	end
	D.FillTray(w, g) -- (their buttons: MapTray.lua)
end

-- All of it back where its add-on had it. What that has taken elsewhere itself since stays there.
function D.GuestsBack(g)
	framesBack(g)
	D.EmptyTray(g)
end

-- The switch turned (Settings/Rows.lua, "hideFrames").
function ns.MapFramesChanged()
	local g = D.Guests()
	if g then
		D.PutGuests(D.Map(), g, GetTime())
	end
end
