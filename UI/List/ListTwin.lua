-- Clean Quest Log: one list going over into the next while the settings are open (round 75, 24 Dec 2026, docs/decisions/settings-feel.md):
-- a second copy of what lies on its panel (the rows, your zone's card, what is behind the opened zones). A change leaves the copy on
-- show as it is, still, and draws the other one: what is the same on both stands whole, the rest goes over. The panel itself is
-- one and the same (UI/Frame/Surface.lua: ns.SurfaceWay). What is alike on both: ListSame.lua; how far it is: UI/Frame/Blend.lua.
local _, ns = ...
local L, C, F = ns.Layout, ns.C, ns.F
local K = ns.ListKit
local same = ns.ListSame
local MOST = 3 -- copies: pointing goes on to a third choice before the second is whole

----------------------------------------
-- The copies
----------------------------------------
-- fn(old, new): a file's own part of the one on show goes into old, new's takes its place.
local trades = {}
function K.Trade(fn)
	trades[#trades + 1] = fn
end

K.Trade(function(o, n) -- (ListPane.lua, ListHere.lua)
	o.rows, o.held, o.flow = F.rows, F.listHeld, F.hereFlow
	F.rows, F.listHeld, F.hereFlow = n.rows or {}, n.held, n.flow
end)

local now = {} -- the one on show
local spare = {} -- those put away
local still = {} -- those on their way out

local function trade(n)
	for _, fn in ipairs(trades) do
		fn(now, n)
	end
	now = n
end

-- Every row of the one on show (or of `s`, not on show), the held card's too.
local function eachRow(s, fn)
	local rows, held = F.rows, F.listHeld
	if s ~= now then
		rows, held = s.rows, s.held
	end
	for _, row in ipairs(rows) do
		fn(row)
	end
	for _, row in ipairs(held and held.rows or {}) do
		fn(row, true)
	end
end

local function eachCard(s, fn)
	local held, flow = F.listHeld, F.hereFlow
	if s ~= now then
		held, flow = s.held, s.flow
	end
	for _, f in ipairs({ held or false, flow or false }) do
		if f then
			fn(f)
		end
	end
end

-- s no longer follows the settings: no redraw reaches its headings' pictures (or, still false, does again).
local function hold(s, on)
	eachRow(s, function(row)
		local m = row.map
		if m and on then
			m.kept, m.cut = m.cut, nil
		elseif m and m.kept then
			m.cut, m.kept = m.kept, nil
		end
	end)
	eachCard(s, function(f)
		for _, d in ipairs(f.card.down) do
			d.still = on or nil
		end
		if not on then
			f.card.tops = nil
		end
	end)
end

----------------------------------------
-- What lies over what, while one goes over into the next: from the panel's own level (F.listHolder)
----------------------------------------
local function at(f, n, on)
	local raise = f.raise
	f.raise = nil
	ns.SetTreeLevel(f, on:GetFrameLevel() + n)
	f.raise = raise
end

local function stack()
	local H, A = F.listHolder, F.listArea
	at(A, 8, H)
	at(F.listFade, 14, H)
	at(F.listFadeTop, 14, H)
	at(F.listThumb:GetParent(), 34, H)
	for _, s in ipairs(still) do
		for _, row in ipairs(s.rows) do
			at(row, 2, A)
		end
		if s.flow then
			at(s.flow, 1, H)
			at(s.flow.card.top, 12, H)
		end
		if s.held then
			at(s.held, 16, H)
		end
	end
	for _, row in ipairs(F.rows) do
		at(row, 6, A)
	end
	if now.roll then
		at(now.roll, 1, A)
	end
	if F.hereFlow then
		at(F.hereFlow, 4, H)
		at(F.hereFlow.card.top, 13, H)
	end
	if F.listHeld then
		at(F.listHeld, 24, H)
	end
end

local function unstack()
	local H = F.listHolder
	for _, f in ipairs({ F.listArea, F.listFade, F.listFadeTop, F.listThumb:GetParent(), F.listHeld or nil }) do
		at(f, f.raise or 1, H)
	end
	if F.hereFlow then
		at(F.hereFlow, F.hereFlow.raise or 1, H)
	end
end

----------------------------------------
-- How much of each there is
----------------------------------------
-- Writing and pictures: more than half there half way, so what is on both sides of a change never thins in the middle.
local function rise(k)
	return 1 - (1 - k) ^ 1.5
end

-- Each part f of the lists: f.now, how much of it shows; f.was, how much as this change began.
local function set(f, v)
	if f.now ~= v then
		f.now = v
		f:SetAlpha(v * (f.dim or 1)) -- (dim: KindLight.lua)
	end
end

local function live(s, fn) -- the parts of s there to be seen: fn(part, plain); plain: a ground, which goes over evenly
	eachRow(s, function(row)
		if row.on then
			fn(row)
		end
	end)
	for _, b in ipairs(s == now and F.openBeds or s.beds) do
		if b:IsShown() then
			fn(b, true)
		end
	end
	eachCard(s, function(f)
		if f:IsShown() then
			fn(f, true)
		end
	end)
end

function ns.FadeLists(k)
	for _, s in ipairs(still) do
		live(s, function(f, plain)
			set(f, f.stays and f.was or f.was * (plain and 1 - k or rise(1 - k)))
			if f.card then
				f.card.top:SetAlpha(f.stays and 1 - k or 1)
			end
		end)
		if s.fall and s.fall.key then
			K.FadeFall(s.fall, 1 - k)
		end
	end
	live(now, function(f, plain)
		local was = f.was or 1
		set(f, was + (1 - was) * (plain and k or rise(k)))
	end)
	if F.listFall and F.listFall.key then
		K.FadeFall(F.listFall, k)
	end
end

----------------------------------------
-- A change
----------------------------------------
-- One made, or a put away one as the list is now sized and coloured.
local function ready(n)
	K.AddRows()
	local stale = n.worn ~= C.worn
	hold(n, false)
	eachRow(n, function(row)
		if row.sized ~= K.Sizes() then
			K.SizeRow(row)
		end
		if stale then
			row.memo = nil
			if row.map then
				row.map.k = nil
			end
		end
	end)
	if stale then
		for _, b in ipairs(F.openBeds) do
			b.key = nil
		end
	end
	if n.roll then
		n.roll:Show()
	end
end

local function whole(row) -- its words again its own
	for name in pairs(row.words or {}) do
		row[name]:SetIgnoreParentAlpha(false)
	end
	for name in pairs(row.dry or {}) do
		row[name]:Show()
	end
	row.words, row.dry = nil, nil
end

local function done(f)
	set(f, 1)
	f.was, f.stays = nil, nil
end

local function away(s)
	eachRow(s, function(row)
		whole(row)
		done(row)
		row.on = false
		row:Hide()
	end)
	for _, b in ipairs(s.beds) do
		done(b)
	end
	eachCard(s, function(f)
		done(f)
		f.card.top:SetAlpha(1)
		f:Hide()
	end)
	if s.held then
		s.held.area:SetIgnoreParentAlpha(false)
	end
	if s.roll then
		s.roll:Hide()
	end
	if s.fall then
		s.fall.key = false
		for _, t in ipairs(s.fall) do
			t:Hide()
		end
	end
	s.worn = C.worn
	spare[#spare + 1] = s
end

-- Another copy, made ahead of the first change: the settings are open.
function ns.ReadyLists()
	if F.rows and #spare + #still == 0 then
		local shown, new = now, {}
		trade(new)
		K.AddRows()
		for _, row in ipairs(F.rows) do
			row.on = false
			row:Hide()
		end
		trade(shown)
		new.worn = C.worn
		spare[1] = new
	end
end

-- The list on show stays as it is, on its way out; the next draw is another copy's, on its way in. Then K.MeetLists.
function ns.PartLists()
	ns.StopGlide("list")
	K.DropLight()
	live(now, function(f)
		f.was, f.stays = f.now or 1, nil
	end)
	eachRow(now, function(row, held)
		row.at = held and K.heldTops[row.idx] or row.y
		whole(row)
	end)
	for _, s in ipairs(still) do
		live(s, function(f)
			f.was = f.now or 1
		end)
	end
	if #still + 1 >= MOST then
		away(table.remove(still, 1))
	end
	hold(now, true)
	still[#still + 1] = now
	trade(table.remove(spare) or {})
	ready(now)
	K.drawn = false -- (ns.DrawRows)
end

-- Both are drawn: what is the same on both, and what goes over.
function ns.MeetLists()
	if not K.drawn then
		ns.DrawRows()
	end
	local had = {}
	for _, s in ipairs(still) do
		live(s, function(f)
			if f.kind and f.data then
				had[same.Key(f)] = f
			end
		end)
	end
	live(now, function(f)
		f.was = 0
	end)
	eachRow(now, function(row, held)
		row.at = held and K.heldTops[row.idx] or row.y
		local old = row.on and had[same.Key(row)]
		if not old then
			return
		elseif same.Row(old, row) then
			row.was = old.was
			old.on = false
			old:Hide()
		else
			same.Words(old, row)
		end
	end)
	for _, s in ipairs(still) do
		for _, old in ipairs(s.beds) do
			for _, b in ipairs(F.openBeds) do
				if same.Bed(old, b) then
					b.was = old.was
					old:Hide()
				end
			end
		end
		for _, name in ipairs({ "held", "flow" }) do
			local old, f = s[name], F[name == "held" and "listHeld" or "hereFlow"]
			if old and f and old:IsShown() and f:IsShown() then
				old.stays = same.Card(old, f) or nil
			end
		end
	end
	if F.listHeld then
		F.listHeld.area:SetIgnoreParentAlpha(true)
	end
	stack()
end

-- How far each has got is where the next change begins (nothing of the list's own changed).
function ns.KeepLists()
	for _, s in ipairs(still) do
		live(s, function(f)
			f.was = f.now or 1
		end)
	end
	live(now, function(f)
		f.was = f.now or 1
	end)
end

-- There: the one on show alone.
function ns.LandLists()
	for _, s in ipairs(still) do
		away(s)
	end
	still = {}
	eachRow(now, function(row)
		whole(row)
		done(row)
	end)
	for _, b in ipairs(F.openBeds) do
		done(b)
	end
	eachCard(now, done)
	if F.listHeld then
		F.listHeld.area:SetIgnoreParentAlpha(false)
	end
	if F.listFall and F.listFall.key then
		K.FadeFall(F.listFall, 1)
	end
	unstack()
end
