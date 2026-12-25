-- Clean Quest Log: the clicked line's light on the page (the user's picks, 22 Dec 2026, docs/decisions/map-light.md): behind a
-- link's name (PageLinks.lua) or a goal's row (PageGoals.lua), for as long as its place is lit on the map, and fading
-- with it (UI/Map/MapGo.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local K = ns.PageKit

local lamp -- the light: a rounded box behind the page's words, made at the first click
local on, left -- the place it is lit for, how much of it

local function shade(at)
	local a, z = C.lineLamp.top, C.lineLamp.foot
	return a[1] + (z[1] - a[1]) * at, a[2] + (z[2] - a[2]) * at, a[3] + (z[3] - a[3]) * at, (a[4] + (z[4] - a[4]) * at) * left
end

----------------------------------------
-- Its line on the page
----------------------------------------
-- Place p's line on the page as drawn: the frame it is laid in, its box there, its corners; nil when it isn't on it.
local function line(p)
	local B = F.pageBlocks
	for _, btn in ipairs({ B.metaBtn, B.giverBtn }) do
		if btn:IsShown() and btn.kind == p.who then
			return nil, btn.box, L.meta.lamp.round
		end
	end
	for _, b in ipairs(p.who == "goal" and B.goals or {}) do
		if b:IsShown() and b.where and b.o and b.o.i == p.i then
			return b, { x = 0, y = 0, w = b.w, h = b.h }, L.goals.round
		end
	end
end

-- The page drawn: the light at its line's new place, or gone with it.
function K.PlaceLamp()
	if not on then
		return
	end
	local rel, box, round
	if on.id == ns.S.sel then
		rel, box, round = line(on)
	end
	if box then
		ns.PlaceRound(lamp, rel, box.x, box.y, box.w, box.h, round)
	else
		ns.HideRound(lamp)
	end
end

-- Lights place p's line, v of it left (nil: none).
function ns.LightLine(p, v)
	if not p then
		on = nil
		ns.HideRound(lamp)
		return
	end
	lamp = lamp or ns.Round(F.pageBlocks.metaBtn:GetParent(), "BACKGROUND", 1)
	local moved = on ~= p
	on, left = p, v
	lamp.shade = shade
	if moved then
		K.PlaceLamp()
	elseif lamp.shown then
		ns.ShadeRound(lamp)
	end
end
