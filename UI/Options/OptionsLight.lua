-- Clean Quest Log: what a setting pointed at changes, lit on the log itself (24 Dec 2026, docs/decisions/settings.md): each size of
-- the quest list exactly as tall as it is there, and a line round the reward choice box. It follows them as they move.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F, OC = ns.F, C.opt
local K = ns.Opt
local G = L.opt.glow

----------------------------------------
-- What there is to light: each(put): put(frame, x, y, w, h), in the picture's pixels from the top left of `frame`
----------------------------------------
-- The box round "Choose 1 of 2".
local CHOOSE = { edge = true, each = function(put)
	local on, x, y, w, h = ns.ChooseBox()
	if on then
		local u = ns.Px(1)
		put(on, x / u - G.out, y / u - G.out, w / u + 2 * G.out, h / u + 2 * G.out)
	end
end }

-- What setting `field` changes, for K.Glow: a size of the list (where it says it is: UI/List/ListParts.lua) or that box; nil: nothing is
-- lit for it.
function K.LightOf(field)
	local at = ns.ListSizeAt(field)
	return field == "chooseStrong" and CHOOSE or at and { each = at } or nil
end

----------------------------------------
-- Drawing it, again each frame while it is there
----------------------------------------
local now -- what is lit (K.LightOf's), still while it fades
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
	ns.WhileShown(glow, "settings light", function()
		if now then
			draw()
		end
	end)
end

-- what: K.LightOf the row pointed at (nil: none is, it fades).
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
