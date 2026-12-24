-- Clean Quest Log: what a setting pointed at changes, lit on the log itself (24 Dec 2026, docs/decisions/settings.md): each size of
-- the quest list exactly as tall as it is there, and a line round the reward choice box. It follows them as they move.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F, OC = ns.F, C.opt
local K = ns.Opt
local P = K.P
local G = L.opt.glow
local max = math.max

----------------------------------------
-- What there is to light: put(on, x, y, w, h), in the picture's pixels from the top left of frame `on`
----------------------------------------
-- The rows of the list on show, from the top: { zone (or a quest), y0, y1, x0 and x1: its words', held: on your zone's card }.
local function rows()
	local list, top, left, one = {}, F.list:GetTop(), F.list:GetLeft(), P(1)
	if not (top and left) then
		return list
	end
	for i, set in ipairs({ F.listHeld and F.listHeld:IsShown() and F.listHeld.rows or {}, F.rows }) do
		for _, row in ipairs(set) do
			local r = row:IsVisible() and row.data
			if r and r.kind ~= "none" and row:GetTop() then
				local zone = r.kind == "zone"
				local from, to = zone and row.name or row.level, zone and row.name or row.title
				local x = from:GetLeft() or left
				list[#list + 1] = { zone = zone, held = i == 1, y0 = (top - row:GetTop()) / one, y1 = (top - row:GetBottom()) / one,
					x0 = (x - left) / one, x1 = ((to:GetLeft() or x) + to:GetStringWidth() - left) / one }
			end
		end
	end
	table.sort(list, function(a, b)
		return a.y0 < b.y0
	end)
	return list
end

local BAND = {} -- field -> fn(put, r, the row after it)

local function words(zone)
	return function(put, r)
		if (r.zone or false) == zone then
			put(r.x0 - G.side, (r.y0 + r.y1) / 2 - G.words / 2, r.x1 - r.x0 + 2 * G.side, G.words)
		end
	end
end
BAND.headText, BAND.questText = words(true), words(false)

function BAND.headHeight(put, r)
	if r.zone then
		put(0, r.y0, G.wide, r.y1 - r.y0)
	end
end

-- Over each heading, two quests: as high as the gap is, a thin one where there is none (where it lies: Core/Layout/ListSize.lua).
function BAND.zoneGap(put, r, n)
	if n and n.zone and r.held == n.held then
		local u, gap = ns.Px(1), ns.Setting("zoneGap")
		local mid, h = n.y0 - (L.zone.simple and 0 or L.zone.over + gap / 2) / u, max(gap / u, G.least)
		put(0, mid - h / 2, G.wide, h)
	end
end

function BAND.listGap(put, r, n)
	if n and not (r.zone or n.zone) then -- a row is as much higher as the gap is
		local h = max(ns.Setting("listGap") / ns.Px(1), G.least)
		put(0, r.y1 - h / 2, G.wide, h)
	end
end

function BAND.questPad(put, r, n)
	if n and r.zone ~= n.zone then
		put(0, r.y1, G.wide, n.y0 - r.y1)
	end
end

function BAND.questIndent(put, r)
	if not r.zone then
		put(0, r.y0, G.indent + ns.Setting("questIndent") / ns.Px(1), r.y1 - r.y0)
	end
end

-- For a size of the list: spec.lights.
function K.ListLight(field)
	return { field = field, each = function(put)
		if not F.list:IsVisible() then
			return
		end
		local list = rows()
		for i, r in ipairs(list) do
			BAND[field](function(x, y, w, h)
				put(F.list, x, y, w, h)
			end, r, list[i + 1])
		end
	end }
end

-- The box round "Choose 1 of 2".
K.ChooseLight = { edge = true, each = function(put)
	local on, x, y, w, h = ns.ChooseBox()
	if on then
		local u = ns.Px(1)
		put(on, x / u - G.out, y / u - G.out, w / u + 2 * G.out, h / u + 2 * G.out)
	end
end }

----------------------------------------
-- Drawing it, again each frame while it is there
----------------------------------------
local now -- what is lit (spec.lights), still while it fades
local glow -- the frame, cut to the list, or on the page
local seen

local function box(i)
	local b = glow.boxes[i]
	if not b then
		b = CreateFrame("Frame", nil, glow)
		b.fill, b.edges = K.Fill(b, OC.accent, G.a, "ARTWORK"), K.Edge(b, OC.accent, 1, nil, nil, "OVERLAY")
		glow.boxes[i] = b
	end
	return b
end

local function draw()
	local n, on = 0, nil
	now.each(function(host, x, y, w, h)
		n, on = n + 1, host
		local b = box(n)
		K.Put(b, glow, x, y, w, h)
		b.fill:SetShown(not now.edge)
		for _, t in ipairs(b.edges) do
			t:SetShown(now.edge or false)
		end
		b:Show()
	end)
	if on and glow.on ~= on then
		glow.on = on
		glow:SetParent(on)
		glow:SetFrameStrata(on:GetFrameStrata())
		glow:SetFrameLevel(on:GetFrameLevel() + G.level)
		glow:SetAllPoints(on)
		glow:SetClipsChildren(not now.edge)
	end
	for i = n + 1, #glow.boxes do
		glow.boxes[i]:Hide()
	end
end

local function build()
	glow = CreateFrame("Frame", nil, F.list)
	glow.boxes = {}
	seen = ns.Spring(0, function()
		glow:SetShown(seen.x > 0 or seen.to > 0)
		glow:SetAlpha(seen.x)
		if seen.x == 0 and seen.to == 0 then
			now = nil
		end
	end, 0.01)
	glow:SetScript("OnUpdate", ns.Guard("settings light", function()
		if now then
			draw()
		end
	end))
end

-- what: spec.lights of the row pointed at (nil: none is, it fades).
function K.Glow(what)
	if not (glow or what) then
		return
	elseif not glow then
		build()
	end
	now = what or now
	if what then
		draw()
	end
	seen:Go(what and 1 or 0)
	seen.draw()
end
