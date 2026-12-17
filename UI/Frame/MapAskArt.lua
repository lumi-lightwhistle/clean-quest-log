-- Clean Quest Log: the map-icons question's card pictures (UI/Frame/MapAsk.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): baked shots of one explored spot, the same for every player whatever their
-- settings or map (the user, 17 Dec: a live crop showed fog, and no game pins with Quest Objectives off). Un'Goro
-- Crater round Marshal's Refuge: Questie's icons for a quest there, the game's marker for it, or both (Media/MapAsk*.tga,
-- tools/make_art.py), shown 1:1; the docked map's own ping on them (its rings and their looks: they can't drift).
local _, ns = ...
local L = ns.Layout
local U = ns.U

local A = {}
ns.MapAskArt = A

A.FILE = { questie = "MapAskQuestie", bz = "MapAskBlizzard", both = "MapAskBoth" }

----------------------------------------
-- A card's picture
----------------------------------------
-- Draws `card` (MapAsk's: .art, the picture's frame; .ringF, the pings' layer) for pick `kind` in `mode` ("first", two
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
-- The ping: the docked map's own (UI/Frame/MapPing.lua), as it would ring this quest on the shot's map
----------------------------------------
-- The spots as MapPing's spots() picks them: the game's pin where it shows one (Blizzard only, Both), else Questie's
-- icons, twins merged, soft in a crowd (a pulse on objectives). The map's ring scale: L.mm.ping.pin over the canvas's
-- (the box fitting the zone's canvas; the global pin scale 1: only the battlefield map changes it).
function A.Spots(kind)
	local P, M = L.mm.ask, L.mm.ping
	local box = L.mmBox.map
	local s = math.min(box.w / P.zone.w, box.h / P.zone.h)
	local list, soft = { P.pin }, false
	if kind == "questie" then
		list, soft = ns.Logic.MergeSpots(P.icons, P.zone.w, P.zone.h, M.merge), true
	end
	local looks = ns.Logic.PulseLooks(list, P.zone.w, P.zone.h, M.pin / s, soft, M)
	for i, p in ipairs(list) do
		looks[i].x, looks[i].y = p[1] / 100 * P.zone.w * s, p[2] / 100 * P.zone.h * s -- in the box
		looks[i].size = looks[i].size * M.pin -- ring units on the canvas x its scale: in the box
	end
	return looks
end

function A.Rings(card, kind, v)
	card.pings = card.pings or {}
	local list = A.Spots(kind)
	for i, o in ipairs(list) do
		local p = card.pings[i]
		if not p then
			p = { f = CreateFrame("Frame", nil, card.ringF) }
			p.f:SetSize(1, 1)
			p.rings = ns.MapPing.MakeRings(p.f, 1, "OVERLAY")
			card.pings[i] = p
		end
		p.f:ClearAllPoints()
		p.f:SetPoint("CENTER", card.art, "TOPLEFT", U(o.x - v.x), -U(o.y - v.y))
		p.f:SetAlpha(o.str)
		p.rings:SetSize(U(o.size))
		p.f:Show()
	end
	for i = #list + 1, #card.pings do
		card.pings[i].rings:Stop()
		card.pings[i].f:Hide()
	end
	card.nPings = #list
end

function A.MakeRing(card)
	card.ringF = CreateFrame("Frame", nil, card.art)
	card.ringF:SetAllPoints()
end

-- Plays every ring on a card, from the start (all at once, as the map's do).
function A.Ping(card)
	for i = 1, card.nPings or 0 do
		card.pings[i].rings:Play()
	end
end
