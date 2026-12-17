-- Clean Quest Log: the map-icons question's card pictures (UI/Frame/MapAsk.lua; the user's plan and its prototype,
-- 17 Dec 2026, docs/decisions/app.md): baked shots of one explored spot, the same for every player whatever their
-- settings or map (the user, 17 Dec: a live crop showed fog, and no game pins with Quest Objectives off). Un'Goro
-- Crater round Marshal's Refuge with Pawn Captures Queen picked: Questie's icons, the game's marker, or both
-- (Media/MapAsk*.tga, tools/make_art.py), shown 1:1; the map's ping rings the quest's spot.
local _, ns = ...
local L = ns.Layout
local U = ns.U

local A = {}
ns.MapAskArt = A

A.FILE = { questie = "MapAskQuestie", bz = "MapAskBlizzard", both = "MapAskBoth" }

----------------------------------------
-- A card's picture
----------------------------------------
-- Draws `card` (MapAsk's: .art, the picture's frame; .ringF, the ping) for pick `kind` in `mode` ("first", two big
-- cards; "again", three small): the part of its shot (L.mm.ask.shot) the mode's cards show (L.mm.ask.view).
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
	local at = P.spot[kind]
	card.ringF:ClearAllPoints()
	card.ringF:SetPoint("CENTER", card.art, "TOPLEFT", U(at[1] - v.x), -U(at[2] - v.y))
end

----------------------------------------
-- The ping: the map's rings (UI/Frame/MapPing.lua, L.mm.ping), on the picked quest's spot
----------------------------------------
function A.MakeRing(card)
	local f = CreateFrame("Frame", nil, card.art)
	f:SetSize(1, 1)
	card.ringF, card.rings = f, ns.MapPing.MakeRings(f, U(L.mm.ask.ring), "OVERLAY")
end

-- Plays the rings on a card, from the start.
function A.Ping(card)
	card.rings:Play()
end
