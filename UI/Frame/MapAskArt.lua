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

local EXPAND = "Interface\\Minimap\\UI-Minimap-Ping-Expand"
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
-- The ping: the map's ring (UI/Frame/MapPing.lua's timing, L.mm.ping), twice, on the picked quest's spot
----------------------------------------
function A.MakeRing(card)
	local P, T = L.mm.ask, L.mm.ping
	local f = CreateFrame("Frame", nil, card.art)
	f:SetSize(1, 1)
	local ring = f:CreateTexture(nil, "OVERLAY")
	ring:SetTexture(EXPAND)
	ring:SetBlendMode("ADD")
	ring:SetSize(U(P.ring), U(P.ring))
	ring:SetPoint("CENTER")
	ring:SetAlpha(0)
	local grow = ring:CreateAnimationGroup()
	grow:SetLooping("REPEAT")
	local sc = grow:CreateAnimation("Scale")
	sc:SetScaleFrom(T.from, T.from)
	sc:SetScaleTo(T.to, T.to)
	sc:SetDuration(T.grow * T.pace)
	local blink = ring:CreateAnimationGroup()
	for i, at in ipairs(T.blink.at) do
		local a = blink:CreateAnimation("Alpha")
		local up = i % 2 == 1
		a:SetFromAlpha(up and 0 or 1)
		a:SetToAlpha(up and 1 or 0)
		a:SetStartDelay(at * T.pace)
		a:SetDuration(T.blink.dur * T.pace)
	end
	blink:SetScript("OnFinished", function()
		card.loops = (card.loops or 1) - 1
		grow:Stop()
		if card.loops > 0 then
			grow:Play()
			blink:Play()
		else
			ring:SetAlpha(0)
		end
	end)
	card.ringF, card.ring, card.grow, card.blink = f, ring, grow, blink
end

-- Plays the ring on a card (L.mm.ping.loops times).
function A.Ping(card)
	card.grow:Stop()
	card.blink:Stop()
	card.ring:SetAlpha(0)
	card.loops = L.mm.ping.loops
	card.grow:Play()
	card.blink:Play()
end
