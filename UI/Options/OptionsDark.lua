-- Clean Quest Log: while a setting is pointed at, all of the log it doesn't change goes dark (round 82, 25 Dec 2026,
-- docs/decisions/settings.md): the chain's column and the quest list's side, but for the parts it changes, found where they are now and
-- followed as they move. What the settings themselves lie on, and the headers, stay as they are.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F, OC, A = ns.F, C.opt, C.optA
local K = ns.Opt
local U = ns.U

----------------------------------------
-- What stays bright: AREAS[name](put, what); put(frame [, last]) for each part, from one to the last of a run; `name:what` asks for one of them
----------------------------------------
local AREAS = {}

function AREAS.none() end

function AREAS.list(put)
	put(F.list)
end

function AREAS.page(put)
	put(F.page)
end

function AREAS.chain(put)
	put(F.drawer)
end

-- The buttons under a quest's page.
function AREAS.buttons(put)
	put(F.pageStrip)
end

-- The box round "Choose 1 of 2", and the reputation beside the coins (where it isn't shown: what it would stand beside).
function AREAS.choose(put)
	local on, x, y, w, h = ns.ChooseBox()
	if on then
		put(on, nil, { x, y, w, h })
	end
end

local function medals(put, all)
	local out, seen = L.opt.medal, false
	for _, m in ipairs(ns.RepMedals(all)) do
		if m:IsVisible() then
			seen = true
			put(m, nil, { -out[1], -out[2], m.wide + 2 * out[1], L.rw.medal.d + 2 * out[2] })
		end
	end
	return seen
end

function AREAS.medal(put)
	return medals(put) or medals(put, true)
end

-- XP, the coins and the reputation: all there are.
function AREAS.medals(put)
	medals(put, true)
end

-- The map beside the settings.
function AREAS.map(put)
	local M, W = L.mmBox.map, L.wing
	put(ns.frame, nil, { W.x, M.y, W.w, M.h })
end

-- The list's own parts, and the chain's: each says where they are (UI/List/ListParts.lua, UI/Drawer/Chain/ChainSteps.lua). zones: the bars and
-- the places in the chain; yours: the place your step is in and your own zone at the top. (The chain's
-- steps have colours of their own, not the quest names'.)
for name, chain in pairs({ bars = false, marks = false, open = false, zones = "zones", yours = "yours", quests = false }) do
	AREAS[name] = function(put, what)
		ns.ListParts(name == "zones" and "bars" or name, put, what)
		if chain then
			ns.ChainParts(chain, put)
		end
	end
end

----------------------------------------
-- Where that is, in the window's units from its top left: { left, top, right, foot }
----------------------------------------
local function edges(f)
	local l, t, r, b = f:GetLeft(), f:GetTop(), f:GetRight(), f:GetBottom()
	if not (l and t and r and b) then
		return
	end
	local win, k = ns.frame, f:GetEffectiveScale() / ns.frame:GetEffectiveScale()
	local x, y, u = win:GetLeft(), win:GetTop(), L.k
	return (l * k - x) / u, (y - t * k) / u, (r * k - x) / u, (y - b * k) / u
end

-- The two sides that go dark, the log laid out as it is: the chain's column, and the list's side.
local function sides()
	local M, W, B = L.mmBox.map, L.wing, L.list
	local out = { { W.x, M.y, W.x + W.w, M.y + M.h } }
	if not L.mmBox.hidden then
		out[2] = { B.x, B.y, B.x + B.w, B.y + B.h }
	end
	return out
end

-- How dark each place on side s is: rows of places of one darkness, each { left, top, right, foot, dark }. on: the areas there now, each
-- { holes, how much of it there is }.
local function around(s, on, out)
	local ys = { s[2], s[4] }
	for _, a in ipairs(on) do
		for _, h in ipairs(a.holes) do
			if h[1] < s[3] and h[3] > s[1] then
				ys[#ys + 1], ys[#ys + 2] = ns.Clamp(h[2], s[2], s[4]), ns.Clamp(h[4], s[2], s[4])
			end
		end
	end
	table.sort(ys)
	for i = 1, #ys - 1 do
		local top, foot = ys[i], ys[i + 1]
		if foot - top > 0.05 then
			local xs = { s[1], s[3] }
			for _, a in ipairs(on) do
				a.here = {}
				for _, h in ipairs(a.holes) do
					if h[2] <= top + 0.02 and h[4] >= foot - 0.02 and h[3] > s[1] and h[1] < s[3] then
						a.here[#a.here + 1] = h
						xs[#xs + 1], xs[#xs + 2] = math.max(h[1], s[1]), math.min(h[3], s[3])
					end
				end
			end
			table.sort(xs)
			local last
			for n = 1, #xs - 1 do
				local l, r = xs[n], xs[n + 1]
				if r - l > 0.05 then
					local mid, k = (l + r) / 2, 0
					for _, a in ipairs(on) do
						local bright = false
						for _, h in ipairs(a.here) do
							bright = bright or h[1] <= mid and h[3] >= mid
						end
						k = k + (bright and 0 or a.much)
					end
					if last and math.abs(last[5] - k) < 0.001 then
						last[3] = r
					else
						last = { l, top, r, foot, k }
						out[#out + 1] = last
					end
				end
			end
		end
	end
end

----------------------------------------
-- Drawing it, again each frame while it is there
----------------------------------------
-- One area goes over into the next: what is dark for both stays as dark, the rest goes or comes evenly. now: the one pointed at (nil: none);
-- areas[name]: how much of it there was as the last change began, and is now; way: how far that change has come.
local now
local areas = {}
local dark, way

local function find(area)
	local holes = {}
	local name, what = area:match("^(%a+):?(%a*)$")
	AREAS[name](function(f, last, box)
		local l, t, r, b = edges(f)
		if not l then
			return
		elseif box then -- part of it, in units from its top left
			l, t, r, b = l + box[1], t + box[2], l + box[1] + box[3], t + box[2] + box[4]
		elseif last then
			local _, _, r2, b2 = edges(last)
			r, b = math.max(r, r2 or r), math.max(b, b2 or b)
		end
		holes[#holes + 1] = { l, t, r, b }
	end, what ~= "" and what or nil)
	return holes
end

local function draw()
	local on, out = {}, {}
	for name, a in pairs(areas) do
		a.much = ns.Mix(a.was, name == now and 1 or 0, way.x)
		if a.much > 0 then
			a.holes = find(name)
			on[#on + 1] = a
		elseif name ~= now then
			areas[name] = nil
		end
	end
	for _, s in ipairs(#on > 0 and sides() or {}) do
		around(s, on, out)
	end
	local n = 0
	for _, r in ipairs(out) do
		if r[5] > 0 then
			n = n + 1
			local t = dark[n]
			if not t then
				t = K.Solid(dark, "ARTWORK", OC.dark)
				dark[n] = t
			end
			ns.Place(t, dark, r[1], r[2], r[3] - r[1], r[4] - r[2])
			t:SetAlpha(A.dark * r[5])
			t:Show()
		end
	end
	for i = n + 1, #dark do
		dark[i]:Hide()
	end
	dark:SetShown(#on > 0 or now ~= nil)
end

local function build()
	dark = CreateFrame("Frame", nil, K.Win.beside)
	dark:SetAllPoints()
	K.dark = dark
	way = ns.Spring(1, function() end, 0.01, 1, K.Win.beside)
	ns.WhileShown(dark, "settings dark", draw)
	ns.LevelNew(dark)
end

-- area: what stays bright (AREAS), nil: all of it.
function K.Dark(area)
	if not (dark or area) or area == now then
		return
	elseif not dark then
		build()
	end
	for _, a in pairs(areas) do
		a.was = a.much or a.was
	end
	now = area
	if area then
		areas[area] = areas[area] or { was = 0 }
	end
	way:Go(0, true)
	way:Go(1)
	draw()
end
