-- Clean Quest Log: what lies under the quest list's last row, down to the pane's foot (rounds 66 and 67, 23 and 24 Dec 2026,
-- docs/decisions/settings.md, panel-texture.md): the picture the list's stone may wear, and the soft shadow a short list's last zone
-- casts on the bare panel. The ground behind an opened zone's quests: OpenZone.lua. Sizes: L.openZone.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.ListKit
local min = math.min

local WHITE = "Interface\\Buttons\\WHITE8X8"
local O = L.openZone

----------------------------------------
-- Under the last row: the list's own picture, and the shadow a short list's last zone casts on the bare panel (round 66)
----------------------------------------
-- How far down the pane the rows end, the last zone's ground with them, and whether it is a zone's end: not your card's, which has a
-- shadow of its own. from: where they start (ListPane.lua).
local function rowsEnd(from)
	local rows = K.scroll or {}
	local last = rows[#rows]
	local zone = last ~= nil and not (K.flow and K.mine == #rows)
	local more = zone and (last.kind == "zone" and L.zone.over or last.kind == "quest" and O.under) or 0
	return from + ns.Logic.Snap((last and K.foot or 0) + more, L.zone.snap), zone
end

-- The picture shows from there down, or throughout.
function K.PlaceArt(from)
	ns.SurfaceArt.ShowArtFrom(K.ArtThroughout() and 0 or min(rowsEnd(from), L.list.h))
end

-- The shadow, only when more than O.fall.room of the panel is bare; under every row. None under "Simple" headings: they have no ground
-- to cast it.
local fall
K.Trade(function(o, n)
	o.fall, fall = fall, n.fall
	F.listFall = fall
end)

-- `v` of it there (0 to 1): as one list goes over into the next.
function K.FadeFall(f, v)
	local W = O.fall
	for i, t in ipairs(f) do
		ns.Gradient(t, "VERTICAL", 0, 0, 0, W[i + 1][2] * v, 0, 0, 0, W[i][2] * v)
	end
end

function K.PlaceFall(from)
	local W, S = O.fall, F.listHolder
	local y, on = rowsEnd(from)
	on = on and L.list.h - y > W.room and not L.zone.simple
	if not fall then
		if not on then
			return
		end
		fall = { S:CreateTexture(nil, "BORDER"), S:CreateTexture(nil, "BORDER") }
		F.listFall = fall
		for i, t in ipairs(fall) do
			t:SetTexture(WHITE)
		end
		K.FadeFall(fall, 1)
	end
	local key = on and y .. "/" .. L.k .. "/" .. L.list.w or false
	if fall.key ~= key then
		fall.key = nil
		for i, t in ipairs(fall) do
			t:SetShown(on)
			if on then
				ns.Place(t, S, 0, y + W[i][1], L.list.w, W[i + 1][1] - W[i][1])
			end
		end
		fall.key = key
	end
end
