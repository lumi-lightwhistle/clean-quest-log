-- Clean Quest Log: the map-icons question's card pictures (UI/Map/MapAsk.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): baked shots of one explored spot, the same for every player whatever their
-- settings or map (the user, 17 Dec: a live crop showed fog, and no game pins with Quest Objectives off). Un'Goro
-- Crater round Marshal's Refuge: Questie's icons for a quest there, or the game's marker for it (Media/MapAsk*,
-- tools/make_art.py), shown 1:1; the docked map's own ring on them (one drawing: they can't drift).
local _, ns = ...
local L = ns.Layout
local U = ns.U

local A = {}
ns.MapAskArt = A

A.FILE = { questie = "MapAskQuestie", bz = "MapAskBlizzard" }

----------------------------------------
-- A card's picture
----------------------------------------
-- Draws `card` (MapAsk's: .art, the picture's frame; .rings) for pick `kind`: its shot, L.mm.ask.shot of the map's box.
function A.Draw(card, kind)
	if not card.pic then
		card.pic = card.art:CreateTexture(nil, "BACKGROUND")
		card.pic:SetAllPoints()
		card.pic:SetTexCoord(0, 1, 0, L.mm.ask.shot.used)
	end
	card.pic:SetTexture(ns.MEDIA .. A.FILE[kind])
	A.Rings(card, kind, L.mm.ask.shot)
end

----------------------------------------
-- The ring: the docked map's own (MapRings.lua), as it would ring this quest on the shot's map
----------------------------------------
-- What the map would ring (UI/Map/MapLight.lua's Li.Opened): the game's pin where it shows one (Blizzard only), else
-- Questie's icons. The box fits the zone's canvas.
function A.Spots(kind)
	local P, R, box = L.mm.ask, L.mm.light.around, L.mmBox.map
	local s = math.min(box.w / P.zone.w, box.h / P.zone.h)
	local w, h = P.zone.w * s, P.zone.h * s
	if kind == "questie" then
		return ns.Logic.LitRings(P.icons, w, h, R)
	end
	return { { x = P.pin[1] / 100 * w, y = P.pin[2] / 100 * h, r = R.pin } }, false
end

function A.Rings(card, kind, v)
	local list, crowd = A.Spots(kind)
	for _, o in ipairs(list) do
		o.x, o.y, o.r = U(o.x - v.x), U(o.y - v.y), U(o.r)
	end
	card.rings:Lay(list, crowd, { x0 = 0, y0 = 0, x1 = card.art:GetWidth(), y1 = card.art:GetHeight() })
end

function A.MakeRing(card)
	local f = CreateFrame("Frame", nil, card.art)
	f:SetAllPoints()
	card.ringF, card.rings = f, ns.Rings(f)
	card.ringing = ns.EachFrame("map ask", function()
		local R, now = L.mm.ask.ring, GetTime()
		card.rings:Tick(now)
		f:SetAlpha(math.max(0, math.min(1, (R.stay - (now - f.at)) / R.gone)))
		if now - f.at < R.stay then
			return true
		end
		f:Hide()
	end, function()
		f:Hide()
	end)
end

-- The ring closes in on a card, rests a moment and goes.
function A.Ring(card)
	local f = card.ringF
	f.at = GetTime()
	f:SetAlpha(1)
	f:Show()
	card.rings:Play(f.at)
	card.ringing:Go()
end
