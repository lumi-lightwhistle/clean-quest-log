-- Clean Quest Log: what two copies of the list have alike (ListTwin.lua: one going over into the next): a row, a heading's own words, an
-- opened zone's ground, your zone's card. What is alike stands still while the rest goes over.
local _, ns = ...
local L = ns.Layout

local S = {}
ns.ListSame = S

----------------------------------------
-- A row
----------------------------------------
-- Two tables with the same in them (none: an empty one).
local function same(a, b)
	a, b = a or {}, b or {}
	for key, v in pairs(a) do
		if b[key] ~= v then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local PICTURE = { "kind", "w", "h", "mine", "strong", "paper", "on", "k" }
local function samePicture(a, b)
	local cut = a and a.kept
	if not cut or not (b and b.cut) then
		return not cut and not (b and b.cut)
	end
	for _, key in ipairs(PICTURE) do
		if a[key] ~= b[key] then
			return false
		end
	end
	return cut == b.cut and a.r.cap == b.r.cap and a.r.foot == b.r.foot and a.r.below == b.r.below
end

local function sameInk(a, b)
	local r, g, bl, k = a:GetTextColor()
	local r2, g2, b2, k2 = b:GetTextColor()
	return r == r2 and g == g2 and bl == b2 and k == k2
end

-- Where the row is, and as big.
local function samePlace(a, b)
	return a.at == b.at and a.h == b.h and a.sized == b.sized and (a.hereMine or false) == (b.hereMine or false)
end

function S.Row(a, b)
	if not samePlace(a, b) then
		return false
	elseif a.kind ~= "zone" then
		return a.data.text == b.data.text and same(a.memo, b.memo)
	end
	return samePicture(a.map, b.map) and same(a.memo, b.memo) and same(a.mark, b.mark) and same(a.bare, b.bare)
		and sameInk(a.name, b.name) and sameInk(a.count, b.count)
end

-- A heading's own words where both have them alike: they stand whole while its picture goes over.
local WORDS = { "name", "count", "fold", "foldShade" }
function S.Words(a, b)
	if a.kind ~= "zone" or not samePlace(a, b) or not same(a.memo, b.memo) then
		return
	end
	for _, key in ipairs(WORDS) do
		local t, old = b[key], a[key]
		local free = L.zone.simple and key ~= "name"
		if t:IsShown() and old:IsShown() and not free and (not t.GetText or sameInk(t, old)) then
			t:SetIgnoreParentAlpha(true)
			old:Hide()
			b.words = b.words or {}
			b.words[key] = true
			a.dry = a.dry or {}
			a.dry[key] = true
		end
	end
end

-- What a row stands for.
function S.Key(row)
	local r = row.data
	return r.kind .. ":" .. tostring(r.q and r.q.id or r.zone or r.text)
end

----------------------------------------
-- What lies under the rows
----------------------------------------
-- What lies behind an opened zone's quests.
function S.Bed(a, b)
	return a:IsShown() and b:IsShown() and a.zone == b.zone and a.key == b.key and a.top == b.top and a.line == b.line
end

-- Your zone's card in the same place, as big (the held panel has one place).
function S.Card(a, b)
	local c, d = a.card, b.card
	return c.w == d.w and c.h == d.h and c.scale == d.scale and (a.placeMemo or c).y == (b.placeMemo or d).y
end
