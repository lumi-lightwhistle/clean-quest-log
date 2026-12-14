-- Clean Quest Log: Map mode's grip (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM1): the gold seam between the
-- list and the page. Built by UI/Frame/Mode.lua the first time Map mode shows and placed by ns.PlaceMapMode; the split
-- is Core/Layout/MapMode.lua's (L.SetSplit), saved by ns.SaveMapSplit.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

----------------------------------------
-- The grip: a gold seam between the list and the page; drag to share the panel's height, double-click for 0.4
----------------------------------------
local function gripLit(g, on)
	g.glow:SetShown(on and true or false)
	g.pill:SetAlpha(on and 1 or L.mm.grip.pill.rest)
end

local function cursorY()
	local _, y = GetCursorPosition()
	return (y or 0) / ns.frame:GetEffectiveScale() / L.k
end

local function applySplit(split)
	if L.SetSplit(split) then
		ns.Relayout()
	end
end

local function gripStep(g)
	local d = g.drag
	if not d then
		return
	end
	local h = d.h0 - (cursorY() - d.y0) -- the cursor up shortens the list
	local lh = L.SplitHeight(h / d.room, d.room)
	if lh ~= d.cur then
		d.cur, d.split = lh, lh / d.room
		applySplit(d.split)
	end
end

function ns.BuildMapGrip(f)
	local g = CreateFrame("Button", nil, f)
	F.mmGrip = g
	g:EnableMouse(true)
	g.seam = g:CreateTexture(nil, "ARTWORK")
	ns.Media(g.seam, "GoldSeam")
	g.seam:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1) -- turned, as the footer's seam
	g.glow = g:CreateTexture(nil, "OVERLAY")
	ns.Media(g.glow, "GoldSeam")
	g.glow:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	g.glow:SetBlendMode("ADD")
	g.pill = g:CreateTexture(nil, "OVERLAY", nil, 1)
	ns.Media(g.pill, "GripPill")
	g.pill:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
	g.pill:SetVertexColor(C.gold[1], C.gold[2], C.gold[3])
	gripLit(g, false)
	g:SetScript("OnEnter", function(self)
		gripLit(self, true)
		ns.Tip(self, "Drag", { { key = "to trade the list's height for the quest's", dim = true },
			{ key = "Double-click for the default", dim = true } })
	end)
	g:SetScript("OnLeave", function(self)
		if not self.drag then
			gripLit(self, false)
		end
		GameTooltip_Hide()
	end)
	g:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		local now = GetTime()
		if self.last and now - self.last <= L.mm.grip.double then
			self.last = nil
			ns.SaveMapSplit(nil)
			applySplit(L.mm.grip.split)
			return
		end
		self.last = now
		local B = L.mmBox
		self.drag = { y0 = cursorY(), h0 = B.list, room = B.room, cur = B.list }
		self:SetScript("OnUpdate", gripStep)
	end)
	g:SetScript("OnMouseUp", function(self)
		local d = self.drag
		if not d then
			return
		end
		self:SetScript("OnUpdate", nil)
		self.drag = nil
		if d.split then
			ns.SaveMapSplit(d.split)
		end
		gripLit(self, self:IsMouseOver())
	end)
end

