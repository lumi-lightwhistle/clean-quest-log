-- Clean Quest Log: the chain's steps drawn as a plan has them (ChainRender.lua: where each place and step goes): the places' headings,
-- the rows, the bars beside them, a place at a time (K.DrawSteps); or what is drawn only put elsewhere (K.PlacePlan, ChainBlend.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

----------------------------------------
-- The parts
----------------------------------------
local function pooled(pool, n, make)
	return K.Pooled(pool, n, make, F.drawerContent)
end

-- How far down head i of plan p's picture goes: to the next one, or the end.
local function footOf(p, i)
	return p.heads[i + 1] and p.heads[i + 1].y or p.total
end

-- Place i of plan p: its heading, its rows put by row(k, their place in p) and the "11 more" lines by more(n, theirs), each giving where its
-- words end, the shade behind them, its bars. passing: on their way to another plan's, for one frame.
local function drawPlace(p, i, row, more, passing)
	local at = p.places[i]
	local pt, b = at.part, at.head and pooled(F.chainHeads, at.head, K.MakeHead)
	if b then
		local y = p.heads[at.head].y
		K.FillHead(b, pt, F.drawerContent, y, L.wing.w, footOf(p, at.head) - y, passing)
	end
	local far = 0
	for k = pt.first, pt.last do
		local m = p.more[k]
		if m then
			m.far = more(m.nth, m) or m.far
		end
		if p.rows[k] then -- (none: shut in)
			row(k, p.rows[k])
		end
		far = math.max(far, m and m.far or 0, p.far[k] or 0)
	end
	if b then
		K.ShadeHead(b, far)
	end
	for n, bar in ipairs(p.bars) do
		if bar.place == i then
			K.DrawBar(F.chainLine, n, bar)
		end
	end
end

local function begin(p)
	K.DrawFoldGround(p.folded and K.FoldOpen() and p.high or 0)
	p.bars = K.BarPieces(p)
end

----------------------------------------
-- All of them
----------------------------------------
local rest -- { p, on, left = { [place] = true }, n (how many) }: the plan whose places aren't all drawn yet

local function fill(i)
	local p, on = rest.p, rest.on
	rest.left[i], rest.n = nil, rest.n - 1
	if rest.n == 0 then
		rest = nil
	end
	drawPlace(p, i, function(k, at)
		p.far[k] = K.FillRow(pooled(F.chainRows, k, K.MakeRow), p.chain.rows[k], k, at.y, L.wing.w, at.h, at.two, ns.S.panel.pick == k, on[k])
	end, function(n, m)
		return K.FillMore(pooled(F.chainMore, n, K.MakeMore), m, m.party)
	end)
end

-- The places of the plan not drawn yet: those with something of them between `from` and `to` (units down the steps); nil: all.
function K.DrawRest(from, to)
	local r = rest
	for i, at in ipairs(r and r.p.places or {}) do
		if r.left[i] then
			if not from or at.top < to and math.max(at.foot, at.head and footOf(r.p, at.head) or 0) > from then
				fill(i)
			end
		end
	end
end

-- One a frame, so none is held up by a long chain's.
local others = ns.EachFrame("chain steps", function()
	if rest then
		fill((next(rest.left)))
	end
	return rest ~= nil
end)

-- Hidden from the n-th on, or the one: what a row showed is let go.
local function hideRow(k)
	local row = pooled(F.chainRows, k, K.MakeRow)
	row:Hide()
	row.data = nil
end

-- The rows, places and bars of plan p; on: who is on each row. turn: what is in sight as the steps are scrolled (K.DrawRest, from
-- DrawerScroll.lua), the others in the frames after. p.far from here on: where each row's words end.
function K.DrawSteps(p, on, turn)
	begin(p)
	p.far, rest = {}, { p = p, on = on, left = {}, n = #p.places }
	for i in ipairs(p.places) do
		rest.left[i] = true
	end
	K.HideFrom(F.chainHeads, turn and 1 or #p.heads + 1)
	K.HideFrom(F.chainRows, #p.chain.rows + 1, "data")
	K.HideFrom(F.chainMore, turn and 1 or p.more.n + 1, "more")
	K.EndBars(F.chainLine, turn and 0 or #p.bars)
	for k in ipairs(p.chain.rows) do
		if turn or not p.rows[k] then -- (none: folded away)
			hideRow(k)
		end
	end
	if turn then
		others:Go()
	else
		K.DrawRest()
	end
end

-- None of them there, till the next draw.
function K.ClearSteps()
	rest = nil
	K.HideFrom(F.chainHeads, 1)
	K.HideFrom(F.chainMore, 1, "more")
	K.EndBars(F.chainLine, 0)
	for k in ipairs(F.chainRows) do
		hideRow(k)
	end
end

function K.SetSteps(p)
	K.SetTotal(K.StepsView, p.total, L.chainPlace.after + L.chainRow.foot)
end

-- What is drawn, put where plan p has it, the panel as high: no words, no colours.
function K.PlacePlan(p, passing)
	ns.PlaceMapChain(p.need)
	if K.OnRewards() then
		K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)
		return
	end
	begin(p)
	for i in ipairs(p.places) do
		drawPlace(p, i, function(k, at)
			ns.Place(F.chainRows[k], F.drawerContent, 0, at.y, L.wing.w, at.h)
		end, function(n, m)
			ns.Place(F.chainMore[n], F.drawerContent, 0, m.y, L.wing.w, m.h)
		end, passing)
	end
	ns.S.panel.off = p.off
	K.SetSteps(p)
end

-- Where its parts are, said to who draws over them (UI/Options/OptionsDark.lua): put(frame [, last, box]) for each on show: its places
-- ("zones"), or the one your step is in with all its steps ("yours").
function ns.ChainParts(name, put)
	for _, b in ipairs(F.chainHeads or {}) do
		if b:IsVisible() and (name == "zones" or b.state == "cur") then
			put(b, nil, name == "yours" and { 0, 0, b.w, b.tall } or nil)
		end
	end
end

function K.BuildSteps()
	local content = F.drawerContent
	F.chainRows = {}
	F.chainMore = {}
	F.chainHeads = {}
	local over = CreateFrame("Frame", nil, content) -- the bars, over the rows' lights
	over:SetAllPoints(content)
	over.raise = 4
	ns.LevelNew(over)
	F.chainLine = K.MakeBar(over)
end
