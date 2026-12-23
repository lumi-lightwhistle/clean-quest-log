-- Clean Quest Log: the map-icons question's card pictures (UI/Frame/MapAsk.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): baked shots of one explored spot, the same for every player whatever their
-- settings or map (the user, 17 Dec: a live crop showed fog, and no game pins with Quest Objectives off). Un'Goro
-- Crater round Marshal's Refuge: Questie's icons for a quest there, the game's marker for it, or both (Media/MapAsk*.tga,
-- tools/make_art.py), shown 1:1; the docked map's own ring on them (one drawing: they can't drift).
local _, ns = ...
local L = ns.Layout
local U = ns.U

local A = {}
ns.MapAskArt = A

A.FILE = { questie = "MapAskQuestie", bz = "MapAskBlizzard", both = "MapAskBoth" }

----------------------------------------
-- A card's picture
----------------------------------------
-- Draws `card` (MapAsk's: .art, the picture's frame; .rings) for pick `kind` in `mode` ("first", two
-- big cards; "again", three small): the part of its shot (L.mm.ask.shot) the mode's cards show (L.mm.ask.view).
function A.Draw(card, kind, mode)
	local P = L.mm.ask
	local sh, v = P.shot[kind], P.view[mode] or P.view.first
	local S = mode == "again" and P.card3 or P.card2
	if not card.pic then
		card.pic = card.art:CreateTexture(nil, "BACKGROUND")
		card.pic:SetAllPoints()
	end
	card.pic:SetTexture(ns.MEDIA .. A.FILE[kind])
	card.pic:SetTexCoord((v.x - sh.x) / sh.w, (v.x + S.w - sh.x) / sh.w, (v.y - sh.y) / sh.h, (v.y + S.h - sh.y) / sh.h)
	A.Rings(card, kind, v)
end

----------------------------------------
-- The ring: the docked map's own (MapRings.lua), as it would ring this quest on the shot's map
----------------------------------------
-- What the map would ring (UI/Frame/MapLight.lua's Li.Opened): the game's pin where it shows one (Blizzard only, Both), else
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
	card.ringF = CreateFrame("Frame", nil, card.art)
	card.ringF:SetAllPoints()
	card.rings = ns.Rings(card.ringF)
end

local function stop(f)
	f:SetScript("OnUpdate", nil)
	f:Hide()
end

-- The ring closes in on a card, rests a moment and goes.
function A.Ring(card)
	local R, at, f = L.mm.ask.ring, GetTime(), card.ringF
	f:SetAlpha(1)
	f:Show()
	card.rings:Play(at)
	f:SetScript("OnUpdate", ns.Guard("map ask", function()
		local t = GetTime() - at
		card.rings:Tick(GetTime())
		f:SetAlpha(math.max(0, math.min(1, (R.stay - t) / R.gone)))
		if t >= R.stay then
			stop(f)
		end
	end, stop))
end
