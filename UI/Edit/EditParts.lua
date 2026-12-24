-- Clean Quest Log: what can be clicked in Edit mode (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): the parts of the log
-- that are on screen now, each with the box it opens (EditBoxes.lua). Read afresh while the mode is on, as the list scrolls
-- and the page changes; the smallest comes first, so the first one under the pointer is the one meant. What is a button of
-- its own already (the header's, the title bar's, the chain's tabs) is none of them: it works as usual.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local U, px = ns.U, ns.Px

local E = {}
ns.Edit = E
local M = L.edit.mark

----------------------------------------
-- The parts, kept in one list: { key, id, clip, a, b, high, band, left, own, grow, wide, ink }
----------------------------------------
local items, n = {}, 0

-- key: its box (false: nothing here, and nothing under it); id: which one of them; clip: the pane it is cut to (E.Clip); from
-- region a to region b, `high` pixels high (nil: a alone, as high as it is); band: the region outlined once it is the one
-- picked; left: how much further to the left the pointer still finds it (units); own: it has another kind's colour; grow: how
-- much wider and higher than its frame a row is drawn (GROW); wide: as wide as this, whatever its box is; ink: on the parchment.
local function add(key, id, clip, a, b, high, band, left)
	n = n + 1
	local it = items[n]
	if not it then
		it = {}
		items[n] = it
	end
	it.key, it.id, it.clip, it.a, it.b, it.high, it.band, it.left = key, id, clip, a, b or a, high, band, left or 0
	it.own, it.grow, it.wide, it.ink = nil, nil, nil, nil
	return it
end

local function seen(region)
	return region and region:IsVisible() and region or nil
end

----------------------------------------
-- The quest list
----------------------------------------
-- What a row and a heading reach past their frames (units: left, right, up and down): into the scroll bar's lane, as their
-- ground does; on your zone's card as far as the card goes.
local LANE, PAD, OVER = L.thumb.w, L.here.card.pad, L.headMap.over
local GROW = { list = { quest = { 0, LANE, 0 }, zone = { 0, LANE, OVER } },
	held = { quest = { -PAD, LANE - PAD, 0 }, zone = { -PAD, LANE - PAD, OVER } } }

local function listRow(row, clip)
	local r = row:IsShown() and row.data
	if not r then
		return
	elseif r.kind == "quest" then -- its words and the icon before them; what is right of them is the zone's ground
		add(ns.QuestKind(r.q), r.q.id, clip, row.level, row.tag:IsShown() and row.tag or row.title, M.quest, row,
			L.quest.level.x).grow = GROW[clip].quest
	elseif r.kind == "zone" then
		add("zones", r.zone, clip, row.name, nil, M.zone).own = r.here and ns.ZoneHigh() or nil
	end
end

local function headRow(row, clip)
	if row:IsShown() and row.data and row.data.kind == "zone" then
		add("heads", row.data.zone, clip, row).grow = GROW[clip].zone
	end
end

local function rows(fn)
	for _, row in ipairs(seen(F.listHeld) and F.listHeld.rows or {}) do
		fn(row, "held")
	end
	for _, row in ipairs(F.rows) do
		fn(row, "list")
	end
end

local function list()
	rows(listRow)
	GROW.list.zone[3], GROW.held.zone[3] = L.zone.over, L.zone.over -- "Simple" ones end at their rows
	rows(headRow)
	for _, bed in ipairs(F.openBeds) do
		if seen(bed) then
			add("open", bed.zone, "list", bed)
		end
	end
	add("back", "list", nil, F.list)
end

----------------------------------------
-- The quest page: its rewards, its headings and the names in it that can be clicked, the paper
----------------------------------------
local function rewards(B, clip)
	for i, g in ipairs(B.groups or {}) do
		if seen(g.back[5]) then -- its nine pieces (ns.Round): from the first corner to the last
			add("choose", i, clip, g.back[1], g.back[9])
		end
	end
	local first, last
	for _, m in ipairs(B.medals or {}) do
		if seen(m) then
			first, last = first or m, m
		end
	end
	if first then -- the XP's ring to the last one's figure
		add("medals", "row", clip, first, last.text, L.rw.medal.d * 1.8 + 8)
	end
end

-- A heading: its line of words, as long as they are (their box is as wide as the page).
local function words(id, t, high)
	local it = add("page", id, "page", t, nil, high)
	it.ink, it.wide = true, math.min(t:GetStringWidth(), t:GetWidth())
end

local function page()
	local B, pin = F.pageBlocks, seen(F.rwPin)
	if pin then
		rewards(pin.B, nil)
		add(false, "plate", nil, pin)
	end
	rewards(B, "page")
	for _, key in ipairs({ "metaBtn", "giverBtn" }) do
		if seen(B[key]) then
			add("page", key, "page", B[key]).ink = true
		end
	end
	if seen(B.title) then
		words("title", B.title, nil)
	end
	for i, t in ipairs(B.heads) do
		if seen(t) then
			words("head" .. i, t, M.page)
		end
	end
	local paper = add("page", "paper", nil, F.page)
	paper.ink, paper.own = true, true -- the colour is not on it
end

----------------------------------------
-- The quest chain: its steps, and the places they are in
----------------------------------------
local STEP = { done = "stepDone", current = "stepNow" } -- anything else is to come

local function chain()
	local area = seen(F.drawerArea)
	if area then
		for _, row in ipairs(F.chainRows) do
			local r = row:IsShown() and row.data
			if r then
				add(STEP[r.state] or "stepNext", "step" .. r.id, "chain", row.title, nil, M.quest, row, L.chainRow.x)
			end
		end
		for i, b in ipairs(F.chainHeads) do
			if b:IsShown() then
				add("zones", "place" .. i, "chain", b.name, nil, M.zone).own = b.state == "cur" and ns.ZoneHigh() or nil
			end
		end
	end
	add(false, "chain", nil, F.drawer)
end

----------------------------------------
-- Everything, the smallest and the topmost first
----------------------------------------
local start = { 0, 0, 0 } -- World starts under the book: its line where it comes out

local function path()
	local p = F.mmPath
	start[1] = -p.from
	for i, s in ipairs(p.steps) do
		if s.on then
			local it = add("path", "step" .. i, nil, s.first and s.body or s.notch, s.point)
			if s.first then
				it.left, it.grow = -p.from, start
			end
		end
	end
end

-- The parts on screen now; returns the list and how many are in it.
function E.Read()
	n = 0
	if seen(F.bookBack) then
		add("book", "book", nil, F.bookBack)
	end
	if seen(F.mmPath) then
		path()
	end
	for _, key in ipairs({ "swapBack", "abandon", "track", "share" }) do
		if seen(F[key]) then
			add("buttons", key, nil, F[key])
		end
	end
	if seen(F.drawer) then
		chain()
	end
	if seen(F.page) then
		page()
	elseif seen(F.list) then
		list()
	end
	if seen(F.footer) then
		add("xp", "xp", nil, F.footer)
	end
	if seen(F.mmMap) then
		add("map", "map", nil, F.mmMap)
	end
	add("line", "line", nil, F.titleArt, nil, nil, ns.frame)
	return items, n
end

-- Whether x, y is between the left and top of region a and the right and foot of b, `out` further and `left` more on the left; high:
-- that high, on a's middle; wide: that wide, from a's left.
local function inside(x, y, a, b, out, left, high, wide)
	local l, r, t, f = a:GetLeft(), b:GetRight(), a:GetTop(), b:GetBottom()
	if not (l and r and t and f) then
		return false
	end
	r = wide and l + wide or r
	if high then
		local mid = (t + a:GetBottom()) / 2
		t, f = mid + high / 2, mid - high / 2
	end
	return x >= l - out - left and x <= r + out and y <= t and y >= f
end

-- The part at x, y (the log's own coordinates; nil: none, or nothing that has a box).
function E.At(x, y)
	for i = 1, n do
		local it = items[i]
		local clip = it.clip and E.Clip(it.clip)
		if (not clip or inside(x, y, clip, clip, 0, 0)) and (inside(x, y, it.a, it.b, it.high and U(px(M.out)) or 0, U(it.left),
			it.high and U(px(it.high)), it.wide) or it.clip == "chain" and it.band and inside(x, y, it.band, it.band, 0, 0)) then
			return it.key and it or nil
		end
	end
end

function E.Under()
	local x, y = GetCursorPosition()
	local s = ns.frame:GetEffectiveScale()
	return E.At(x / s, y / s)
end

----------------------------------------
-- What else a colour is on, for All colours: drawn round, never clicked
----------------------------------------
local MORE = {}

function MORE.words(put)
	local c = ns.frame.TitleContainer
	put(c and c.TitleText)
	put(F.ready)
	put(F.chainTabs)
end

function MORE.mark(put)
	put(F.editSwitch, F.close)
	put(F.searchBtn)
	put(F.all)
	put(F.hereSwitch, F.fold)
end

function MORE.panel(put)
	put(F.list)
	put(F.drawer)
	put(F.rwPin)
end

function MORE.line(put)
	put(ns.frame)
end

-- Adds them for colour `kind`, as parts of the key `kind`.
function E.ReadMore(kind)
	local more = MORE[kind]
	if more then
		more(function(a, b)
			if seen(a) and (not b or b:IsShown()) then
				add(kind, "more" .. n, nil, a, b)
			end
		end)
	end
	return n
end
