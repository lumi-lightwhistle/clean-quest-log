-- Clean Quest Log: Map mode's grip (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM1): the gold seam between the
-- list and the page. Built by UI/Frame/Mode.lua the first time Map mode shows and placed by ns.PlaceMapMode; the split
-- is Core/Layout/MapMode.lua's (L.SetSplit), saved by ns.SaveMapSplit.
local _, ns = ...
local L = ns.Layout
local F = ns.F

----------------------------------------
-- Looks: rest, hovered, held (and held against a limit): the seam's glow and the rod's added light
----------------------------------------
local function look(g)
	local G = L.mm.grip
	local held = g.drag ~= nil
	local lit = held or g.glide ~= nil or g:IsMouseOver()
	g.glow:SetShown(lit)
	g.over:SetShown(lit)
	-- held: the glow full, dimmed back while the seam leans on a limit (its resistance shows)
	g.glow:SetAlpha((held and not g.drag.past) and G.held or G.glow)
	g.over:SetAlpha(held and G.rod.over.held or G.rod.over.hover)
end

----------------------------------------
-- Moving the seam
----------------------------------------
local function cursorY()
	local _, y = GetCursorPosition()
	return (y or 0) / ns.frame:GetEffectiveScale() / L.k
end

-- Lays the panel out with the list h high (give: units past a limit allowed); re-places only when it changed.
local function showHeight(h, give)
	local B = L.mmBox
	if not B then
		return
	end
	local was = B.list
	if L.SetSplit(h / B.room, give) ~= was then
		ns.Relayout()
	end
end

-- The list's limits in the room (whole units: L.SplitLimits).
local function limits(room)
	return L.SplitLimits(room)
end

-- The height shown for a wanted one: as wanted inside the limits; past one, a short way further under growing
-- resistance (at most `give`), so the seam leans on the limit instead of stopping dead.
local function resist(want, lo, hi)
	local give = L.mm.grip.give
	if want > hi then
		return hi + give * (1 - math.exp(-(want - hi) / (give * 2))), true
	elseif want < lo then
		return lo - give * (1 - math.exp(-(lo - want) / (give * 2))), true
	end
	return want, false
end

----------------------------------------
-- Gliding (only ever right after the user's own click or release: a settle off a limit, a double-click's reset)
----------------------------------------
local function endGlide(g)
	local s = g.glide
	if not s then
		return
	end
	g.glide = nil
	g:SetScript("OnUpdate", nil)
	showHeight(s.to)
	look(g)
end

local function glideStep(g, elapsed)
	local s = g.glide
	if not s then
		return
	end
	s.t = s.t + (elapsed or 0)
	local p = s.dur > 0 and math.min(1, s.t / s.dur) or 1
	if p >= 1 then
		endGlide(g)
		return
	end
	local e = 1 - (1 - p) ^ 3 -- ease out: quick off the mark, soft into place
	showHeight(s.from + (s.to - s.from) * e, L.mm.grip.give)
end
local guardedGlide = ns.Guard("grip glide", glideStep, endGlide) -- an error ends the glide at its end (ST1)

local function glideTo(g, to, dur)
	local from = L.mmBox and L.mmBox.list
	if not from or math.abs(from - to) < 0.5 then
		showHeight(to)
		return
	end
	g.glide = { from = from, to = to, t = 0, dur = dur }
	g:SetScript("OnUpdate", guardedGlide)
	look(g)
end

----------------------------------------
-- Dragging
----------------------------------------
local stopDrag

local function dragStep(g)
	local d = g.drag
	if not d then
		return
	end
	local down = rawget(_G, "IsMouseButtonDown")
	if down and not down("LeftButton") then -- let go where no OnMouseUp reached us
		stopDrag(g)
		return
	end
	-- the grab's offset kept: the seam moves exactly as far as the cursor has, from where it was taken
	local want = d.h0 - (cursorY() - d.y0)
	local lo, hi = limits(d.room)
	local shown, past = resist(want, lo, hi)
	if math.abs(want - d.h0) >= 1 then
		d.moved = true
	end
	if past ~= d.past then
		d.past = past
		look(g)
	end
	showHeight(shown, L.mm.grip.give)
end

-- Ends a drag: saves the split held inside the limits, settling the seam back onto a limit it leans past.
stopDrag = function(g)
	local d = g.drag
	if not d then
		return
	end
	g.drag = nil
	g:SetScript("OnUpdate", nil)
	local B = L.mmBox
	if B and d.moved then
		local lo, hi = limits(d.room)
		local h = math.max(lo, math.min(hi, B.list))
		ns.SaveMapSplit(h / d.room)
		if h ~= B.list then
			glideTo(g, h, L.mm.grip.settle)
		end
	end
	look(g)
end

local guardedDrag = ns.Guard("grip drag", dragStep, function(g) -- an error ends the drag as a release (ST1)
	stopDrag(g)
end)

local function startDrag(g)
	endGlide(g) -- a click mid-glide takes the seam where it stands
	local B = L.mmBox
	if not B then
		return
	end
	g.drag = { y0 = cursorY(), h0 = B.list, room = B.room }
	g:SetScript("OnUpdate", guardedDrag)
	look(g)
end

----------------------------------------
-- The grip: a gold seam between the list and the page; drag to share the panel's height, double-click for 0.4
----------------------------------------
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
	-- the handle: the scroll rod across the panel (the grip art round, 14 Dec; Media/GripRod.tga), and an added-light
	-- copy of it that brightens it hovered and held
	g.rod = g:CreateTexture(nil, "OVERLAY", nil, 1)
	ns.Media(g.rod, "GripRod")
	g.over = g:CreateTexture(nil, "OVERLAY", nil, 2)
	ns.Media(g.over, "GripRod")
	g.over:SetBlendMode("ADD")
	look(g)
	g:SetScript("OnEnter", function(self)
		look(self)
		if not self.drag then
			ns.Tip(self, "Drag to resize", { { key = "Double-click to reset", dim = true } })
		end
	end)
	g:SetScript("OnLeave", function(self)
		look(self)
		GameTooltip_Hide()
	end)
	g:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" then
			return
		end
		GameTooltip_Hide() -- the tip would trail the cursor through the drag
		local now = GetTime()
		if self.last and now - self.last <= L.mm.grip.double then
			self.last = nil
			endGlide(self)
			ns.SaveMapSplit(nil)
			local B = L.mmBox
			if B then
				glideTo(self, L.SplitHeight(L.mm.grip.split, B.room), L.mm.grip.reset)
			end
			return
		end
		self.last = now
		startDrag(self)
	end)
	g:SetScript("OnMouseUp", function(self)
		local d = self.drag
		stopDrag(self)
		if d and d.moved then
			self.last = nil -- a drag's click never starts a double-click
		end
	end)
	g:SetScript("OnHide", function(self)
		stopDrag(self)
		endGlide(self)
	end)
end
