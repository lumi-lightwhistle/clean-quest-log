-- Clean Quest Log: the chain's beads and the rail between them (ns.ChainBeads; Core/Layout/Drawer.lua chainBeads).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local U = ns.U

local STATE = { done = "done", current = "cur" } -- anything else is ahead

local function beadState(s)
	return STATE[s] or "ahead"
end

function K.BeadLook()
	return L.chainBeads[ns.ChainBeads()]
end

----------------------------------------
-- Drawing a bead and the rail to the next one
----------------------------------------
-- The bead of a step in state s at cx, cy (its centre) in `parent`: texture t, its number n in fs (the numbered look).
function K.SetBead(t, fs, s, n, parent, cx, cy)
	local B = K.BeadLook()
	s = beadState(s)
	local box = B.box[s]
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
	local on = B.font ~= nil and n ~= nil
	fs:SetShown(on)
	if on then
		ns.SetFontSize(fs, n > 9 and B.small or B.font)
		local c = C.beadDigit[s]
		fs:SetTextColor(c[1], c[2], c[3])
		fs:SetText(tostring(n))
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", parent, "TOPLEFT", U(cx), -U(cy))
	end
end

-- The rail t from the bead at y1 (its step in state s) down to the one at y2 (state `to`), from edge to edge and into
-- neither, past a place's name when one stands between: green behind you, dim from yours on.
function K.SetRail(t, s, to, parent, x, y1, y2)
	local r, w = K.BeadLook().r, L.chainRow.rail
	y1, y2 = y1 + r[beadState(s)], y2 - r[beadState(to)]
	t:SetShown(y2 - y1 > 0.2)
	if y2 - y1 > 0.2 then
		local c = beadState(s) == "done" and C.rail.done or C.rail.ahead
		t:SetColorTexture(c[1], c[2], c[3], 1)
		ns.Place(t, parent, x - w / 2, y1, w, y2 - y1)
	end
end
