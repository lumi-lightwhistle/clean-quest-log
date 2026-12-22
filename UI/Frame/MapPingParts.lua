-- Clean Quest Log: the parts of the map's ping (UI/Frame/MapPing.lua): its rings, and the note under a turn-in's mark
-- (round 44 part 3, 22 Dec 2026, docs/decisions/page-links.md). Adds to ns.MapPing.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local P = ns.MapPing

local EXPAND = "Interface\\Minimap\\UI-Minimap-Ping-Expand"

----------------------------------------
-- The rings
----------------------------------------
-- The ping's rings (Blizzard's Expand ring; the smooth-pulse round, 17 Dec 2026): L.mm.ping.pulses textures `size`
-- wide on parent (each its own: they overlap), each one pulse: grown from near the spot, eased out, faded in, then
-- out evenly; each later one waits its turn. Also the map-icons question's cards (UI/Frame/MapAskArt.lua).
function P.MakeRings(parent, size, layer)
	local A, r = L.mm.ping, { tex = {}, anims = {} }
	for i = 1, A.pulses do
		local ring = parent:CreateTexture(nil, layer or "BACKGROUND")
		ring:SetTexture(EXPAND)
		ring:SetBlendMode("ADD")
		ring:SetPoint("CENTER", parent, "CENTER", 0, 0)
		ring:SetAlpha(0) -- seen only while its fades play
		local g, at = ring:CreateAnimationGroup(), (i - 1) * (A.each + A.next)
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(A.from, A.from)
		sc:SetScaleTo(A.to, A.to)
		sc:SetSmoothing("OUT")
		sc:SetStartDelay(at)
		sc:SetDuration(A.each)
		for _, f in ipairs({ { 0, 1, 0, A.fadeIn }, { 1, 0, A.each * A.fadeAt, A.each * (1 - A.fadeAt) } }) do
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(f[1])
			a:SetToAlpha(f[2])
			a:SetStartDelay(at + f[3])
			a:SetDuration(f[4])
		end
		r.tex[i], r.anims[i] = ring, g
	end
	function r:Play() -- from the start
		for _, g in ipairs(self.anims) do
			g:Stop()
			g:Play()
		end
	end
	function r:Stop()
		for _, g in ipairs(self.anims) do
			g:Stop()
		end
	end
	function r:IsPlaying()
		return self.anims[#self.anims]:IsPlaying() -- the last pulse ends last
	end
	function r:SetSize(w)
		for _, t in ipairs(self.tex) do
			t:SetSize(w, w)
		end
	end
	function r:SetGrey(on)
		for _, t in ipairs(self.tex) do
			t:SetDesaturated(on)
		end
	end
	r:SetSize(size)
	return r
end

----------------------------------------
-- The note
----------------------------------------
-- A spot's note and its plate, hidden till placed; a frame of their own, as Questie's "?" may stand for our mark.
function P.MakeNote(s)
	s.plate = ns.Round(s.noteF, "ARTWORK", -1)
	ns.ShadeRound(s.plate, function()
		return C.notePlate[1], C.notePlate[2], C.notePlate[3], C.notePlate[4]
	end)
	s.note = ns.Text(s.noteF, L.mm.ping.note.font, C.note["not"])
end

-- The note under the mark (over it near the map's foot, y in %; moved in from the map's sides: the mark is x from the
-- left one of a map wide) on its plate; none once the quest is ready, nor for a pulse.
function P.PlaceNote(s, x, y, wide)
	local N, show = L.mm.ping.note, P.mode == "end" and not P.ready and P.note
	s.note:SetShown(show and true or false)
	if not show then
		ns.HideRound(s.plate)
		return
	end
	local c, mid = C.note[P.noteKind], L.mm.ping.ring / 2
	s.note:SetText(show)
	s.note:SetTextColor(c[1], c[2], c[3])
	local w, h = s.note:GetStringWidth() + 2 * N.padX, N.h
	local top = y > N.flip and mid - L.mm.ping.disc / 2 - N.gap - h or mid + L.mm.ping.disc / 2 + N.gap
	local left = math.max(N.side - x, math.min(-w / 2, wide - x - N.side - w))
	ns.PlaceRound(s.plate, s.f, mid + left, top, w, h, N.round)
	s.note:SetPoint("CENTER", s.f, "TOPLEFT", mid + left + w / 2, -(top + h / 2))
end
