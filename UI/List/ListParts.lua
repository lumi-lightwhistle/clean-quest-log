-- Clean Quest Log: what the quest list is made of, said by the list itself to who draws on it: its parts on show, for Edit mode
-- (UI/Edit/EditParts.lua, docs/decisions/edit-mode.md), and where each of its sizes is, for the light of a setting pointed at
-- (UI/Options/OptionsLight.lua, docs/decisions/settings.md). Who builds a row another way changes what is said of it here.
local _, ns = ...
local L, F = ns.Layout, ns.F
local K = ns.ListKit
local px, max = ns.Px, math.max

----------------------------------------
-- Its rows and its panes
----------------------------------------
local NONE = {}

-- Every row made, your zone's held ones first (they lie over the others): fn(row, held, with).
function K.EachRow(fn, with)
	for _, row in ipairs(F.listHeld and F.listHeld.rows or NONE) do
		fn(row, true, with)
	end
	for _, row in ipairs(F.rows) do
		fn(row, false, with)
	end
end

-- What a row shows; nil: it isn't on show.
local function shows(row)
	return row:IsVisible() and row.data or nil
end

local function fadeH(fade)
	return fade:IsShown() and K.FadeH() or 0
end

-- The frame its scrolled rows are cut to (held: its held ones), how high its fade is now at the top and at the foot, and how far
-- down its rows start, under the held ones (units).
function ns.ListPane(held)
	if held then
		return F.listClip, 0, 0, 0
	end
	return F.listArea, fadeH(F.listFadeTop), fadeH(F.listFade), K.heldH
end

----------------------------------------
-- Its parts for Edit mode (`add`: UI/Edit/EditParts.lua)
----------------------------------------
-- What a row and a heading reach past their frames (units: left, right, up and down): into the scroll bar's lane, as their
-- ground does; on your zone's card as far as the card goes.
local LANE, PAD = L.thumb.w, L.here.card.pad
local GROW = { list = { quest = { 0, LANE, 0 }, zone = { 0, LANE, 0 } },
	held = { quest = { -PAD, LANE - PAD, 0 }, zone = { -PAD, LANE - PAD, 0 } } }

local function words(row, held, add)
	local r, pane = shows(row), held and "held" or "list"
	if not r then
		return
	elseif r.kind == "quest" then -- its words and the icon before them; what is right of them is the zone's ground
		add(ns.QuestKind(r.q), r.q.id, pane, row.level, row.tag:IsShown() and row.tag or row.title, "quest", row,
			L.quest.level.x).grow = GROW[pane].quest
	elseif r.kind == "zone" then
		add("zones", r.zone, pane, row.name, nil, "zone").own = r.here and ns.Setting("zoneHigh") or nil
	end
end

local function heading(row, held, add)
	local r, pane = shows(row), held and "held" or "list"
	if r and r.kind == "zone" then
		local grow = GROW[pane].zone
		grow[3] = L.zone.over -- as far as its map does; "Simple" ones end at their rows
		add("heads", r.zone, pane, row).grow = grow
	end
end

function ns.ListParts(add)
	K.EachRow(words, add)
	K.EachRow(heading, add)
	for _, bed in ipairs(F.openBeds) do
		if bed:IsVisible() then
			add("open", bed.zone, "list", bed)
		end
	end
	add("back", "list", nil, F.list)
end

----------------------------------------
-- Where its sizes are, for the light: put(frame, x, y, w, h), in the picture's pixels from the frame's top left
----------------------------------------
local G = L.opt.glow

local function place(row, held, out)
	local r = shows(row)
	if r and r.kind ~= "none" and row:GetTop() then
		local top, left, one, zone = F.list:GetTop(), F.list:GetLeft(), ns.U(px(1)), r.kind == "zone"
		local from, to = zone and row.name or row.level, zone and row.name or row.title
		local x = from:GetLeft() or left
		out[#out + 1] = { zone = zone, held = held, y0 = (top - row:GetTop()) / one, y1 = (top - row:GetBottom()) / one,
			x0 = (x - left) / one, x1 = ((to:GetLeft() or x) + to:GetStringWidth() - left) / one }
	end
end

-- The rows on show from the top: { zone (or a quest), held, y0, y1, x0 and x1: its words' }.
local function rows()
	local out = {}
	if F.list:IsVisible() and F.list:GetTop() then
		K.EachRow(place, out)
	end
	table.sort(out, function(a, b)
		return a.y0 < b.y0
	end)
	return out
end

local AT = {} -- a size's field -> fn(put, r, the row after it)

local function text(zone)
	return function(put, r)
		if r.zone == zone then
			put(F.list, r.x0 - G.side, (r.y0 + r.y1) / 2 - G.words / 2, r.x1 - r.x0 + 2 * G.side, G.words)
		end
	end
end
AT.headText, AT.questText = text(true), text(false)

function AT.headHeight(put, r)
	if r.zone then
		put(F.list, 0, r.y0, G.wide, r.y1 - r.y0)
	end
end

-- Over each heading, two quests: as high as the gap is, a thin one where there is none.
function AT.zoneGap(put, r, n)
	if n and n.zone and r.held == n.held then
		local h = max(ns.Setting("zoneGap") / px(1), G.least)
		put(F.list, 0, n.y0 - L.zone.gapUp / px(1) - h / 2, G.wide, h)
	end
end

function AT.listGap(put, r, n)
	if n and not (r.zone or n.zone) then -- a row is as much higher as the gap is
		local h = max(ns.Setting("listGap") / px(1), G.least)
		put(F.list, 0, r.y1 - h / 2, G.wide, h)
	end
end

-- Over a zone's first quest and under its last. A "Simple" heading's row reaches past its first quest's top: from its name there.
function AT.questPad(put, r, n)
	if n and r.zone ~= n.zone then
		local from = r.zone and L.zone.simple and (r.y0 + r.y1 + G.words) / 2 or r.y1
		put(F.list, 0, from, G.wide, max(n.y0 - from, G.least))
	end
end

function AT.questIndent(put, r)
	if not r.zone then
		put(F.list, 0, r.y0, G.indent + ns.Setting("questIndent") / px(1), r.y1 - r.y0)
	end
end

-- fn(put), which puts every place on show where the size `field` is; nil: it isn't one of the list's.
function ns.ListSizeAt(field)
	local at = AT[field]
	return at and function(put)
		local on = rows()
		for i, r in ipairs(on) do
			at(put, r, on[i + 1])
		end
	end
end
