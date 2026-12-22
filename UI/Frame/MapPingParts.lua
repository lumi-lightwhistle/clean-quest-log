-- Clean Quest Log: the rings of the map's ping (UI/Frame/MapPing.lua). Adds to ns.MapPing.
local _, ns = ...
local L = ns.Layout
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
	function r:Play(n) -- from the start, the first n pulses (nil: all)
		for i, g in ipairs(self.anims) do
			g:Stop()
			if i <= (n or A.pulses) then
				g:Play()
			end
		end
	end
	function r:Stop()
		for _, g in ipairs(self.anims) do
			g:Stop()
		end
	end
	function r:IsPlaying()
		for _, g in ipairs(self.anims) do
			if g:IsPlaying() then
				return true
			end
		end
		return false
	end
	function r:SetSize(w)
		for _, t in ipairs(self.tex) do
			t:SetSize(w, w)
		end
	end
	function r:SetGrey(on)
		if (self.grey or false) ~= on then
			self.grey = on
			for _, t in ipairs(self.tex) do
				t:SetDesaturated(on)
			end
		end
	end
	r:SetSize(size)
	return r
end
