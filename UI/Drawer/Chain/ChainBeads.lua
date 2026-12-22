-- Clean Quest Log: the chain's beads and the rail between them (ns.ChainBeads; Core/Layout.lua chainBeads).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U

local STATE = { done = "done", current = "cur", cur = "cur" } -- anything else is ahead

----------------------------------------
-- The look and where the rail stops
----------------------------------------
function K.BeadLook()
	return L.chainBeads[ns.ChainBeads()]
end

local function beadState(s)
	return STATE[s] or "ahead"
end

-- How far from a bead's centre the rail stops (units; scale: the Route tab's).
function K.BeadStop(B, s, scale)
	return (B.size / 2 + (beadState(s) == "cur" and B.halo or 0)) * (scale or 1) + B.gap
end

-- The texture coordinate's end for a gap `len` long: whole dashes (`on` / `off`), a full dash at each end.
function Logic.DashFit(len, on, off)
	local p = on + off
	local n = math.max(1, math.floor((len + off) / p + 0.5))
	while n > 1 and (len - n * on) / (n - 1) < 0.6 do
		n = n - 1
	end
	if n == 1 then
		return on / p
	end
	return n - off / p
end

----------------------------------------
-- Drawing a bead and a gap's rail
----------------------------------------
function K.SetBead(t, fs, B, s, n, parent, cx, cy, scale)
	s = beadState(s)
	scale = scale or 1
	local box = B.box[s] * scale
	ns.Media(t, B.art[s])
	if s == "done" then
		ns.TintDone(t)
	elseif s == "cur" then
		ns.TintGold(t)
	else
		t:SetDesaturated(false)
		t:SetVertexColor(1, 1, 1, 1)
	end
	ns.Place(t, parent, cx - box / 2, cy - box / 2, box, box)
	t:Show()
	if not fs then
		return
	end
	local on = B.font ~= nil and n ~= nil
	fs:SetShown(on)
	if on then
		ns.SetFontSize(fs, (n > 9 and B.small or B.font) * scale)
		local c = C.beadDigit[s]
		fs:SetTextColor(c[1], c[2], c[3])
		fs:SetText(tostring(n))
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", parent, "TOPLEFT", U(cx), -U(cy))
	end
end

-- Rail texture t from y1 to y2 at x after a bead in state s: solid behind you, whole dashes from yours on.
function K.SetRail(t, B, s, parent, x, y1, y2)
	local len = y2 - y1
	if len <= 0.2 then
		t:Hide()
		return
	end
	ns.Place(t, parent, x - B.rail / 2, y1, B.rail, len)
	local c
	if beadState(s) == "done" then
		t:SetTexture(K.WHITE)
		t:SetTexCoord(0, 1, 0, 1)
		c = C.rail.done
	else
		t:SetTexture(ns.MEDIA .. "PathDash", "REPEAT", "REPEAT")
		t:SetTexCoord(0, 1, 0, Logic.DashFit(len, B.on, B.off))
		c = C.rail[B.ahead]
	end
	t:SetVertexColor(c[1], c[2], c[3], 1)
	t:Show()
end
