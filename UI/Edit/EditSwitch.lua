-- Clean Quest Log: the way into Edit mode (round 68, the user's pick "D", 24 Dec 2026, docs/decisions/edit-mode.md): the words
-- "Edit mode" and a small switch in the title bar, apart from the cog by a thin line. The mode itself: UI/Edit/EditMode.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local A = ns.HeadBox
local U = ns.U

local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- How it looks, and what it says
----------------------------------------
-- The words and the knob in the highlight's colour while it is on; under the pointer the words are paler.
local function look(b)
	local S, on = L.edit.switch, ns.Editing()
	local c = on and C.hereName or b.over and C.headHover or C.headLabel
	b.words:SetTextColor(c[1], c[2], c[3])
	local k = on and C.hereName or C.hereEdge
	b.knob:SetVertexColor(k[1], k[2], k[3], on and 1 or S.off)
	ns.Anchor(b.knob, on and "RIGHT" or "LEFT", b.track, on and "RIGHT" or "LEFT", on and -U(S.inset) or U(S.inset), 0)
end

local function tip(self)
	if ns.InCombat() then
		ns.Tip(self, "Edit mode", { { key = "Not while you're in combat", dim = true } })
	else
		ns.Tip(self, "Edit mode", { { key = ns.Editing() and "Click to finish" or "Click any part of the log to change it", dim = true } })
	end
end

----------------------------------------
-- The switch: the words, the track with its knob, the line after it
----------------------------------------
function ns.BuildEditSwitch()
	local S = L.edit.switch
	local b = CreateFrame("Button", nil, ns.frame)
	F.editSwitch = b
	local track = CreateFrame("Frame", nil, b)
	b.track = track
	track:SetSize(U(S.w), U(S.h))
	track:SetPoint("RIGHT")
	local well = A.Well(track)
	A.PlaceWell(well, S.w, S.h, S.round)
	ns.Paint(function()
		ns.ShadeRound(well.edge, function()
			return C.hereEdge[1], C.hereEdge[2], C.hereEdge[3], L.here.btn.edgeA
		end)
	end)
	b.knob = track:CreateTexture(nil, "ARTWORK")
	ns.Media(b.knob, "BadgePill")
	b.knob:SetSize(U(S.knob), U(S.knob))
	b.words = ns.Text(b, S.font, C.headLabel)
	b.words:SetText("Edit mode")
	b.words:SetPoint("RIGHT", track, "LEFT", -U(S.words), -U(L.head.ink * S.font))
	local line = b:CreateTexture(nil, "ARTWORK")
	line:SetTexture(WHITE)
	line:SetSize(U(S.line.w), U(S.line.h))
	line:SetPoint("LEFT", track, "RIGHT", U(S.right - S.line.x), 0)
	ns.PaintVertex(line, C.hereEdge, S.line.a)
	b:SetScript("OnEnter", function(self)
		self.over = true
		look(self)
		tip(self)
	end)
	b:SetScript("OnLeave", function(self)
		self.over = nil
		look(self)
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", function(self)
		ns.ToggleEdit()
		if self:IsMouseOver() then
			tip(self)
		end
	end)
	ns.Paint(function()
		look(b)
	end)
	ns.PlaceEditSwitch()
end

-- Its right end before the cog, on the title bar's buttons' row: as high as they are, from its first letter on.
function ns.PlaceEditSwitch()
	local b, S = F.editSwitch, L.edit.switch
	if b then
		local w = S.w + S.words + b.words:GetStringWidth() / L.k
		ns.Place(b, ns.frame, L.cog.x - S.right - w, L.cog.y, w, L.cog.h)
	end
end

-- The mode went on or off.
function ns.PaintEditSwitch()
	if F.editSwitch then
		look(F.editSwitch)
	end
end
