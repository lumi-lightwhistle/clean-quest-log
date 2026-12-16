-- Clean Quest Log: the settings window's controls, as Clean Quest Tracker draws them (its UI/Options.lua): the pill
-- switch, the slider with its step buttons and value box, the choice buttons and the boxed note. Each builds a row on a
-- page with UI/Options/OptionsKit.lua's helpers and gives it a Refresh.
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt

local solid = K.Solid
local ARROW, ARROW_FILE = "common-dropdown-icon-next", "Interface\\ChatFrame\\ChatFrameExpandArrow"
local BLACK, WHITE = { 0, 0, 0 }, C.white

----------------------------------------
-- Controls
----------------------------------------
-- A pill switch w x h, its knob `inset` from the ends: two round ends and a middle in solid colours. sw:SetOn(on).
function K.Pill(parent, P)
	local sw = CreateFrame("Button", nil, parent)
	sw:SetSize(U(P.w), U(P.h))
	local parts = {}
	for i, point in ipairs({ "LEFT", "RIGHT" }) do
		parts[i] = solid(sw, "ARTWORK", OC.trackOff)
		parts[i]:SetSize(U(P.h), U(P.h))
		parts[i]:SetPoint(point)
		K.Round(parts[i], sw)
	end
	parts[3] = solid(sw, "ARTWORK", OC.trackOff)
	parts[3]:SetPoint("TOPLEFT", U(P.h / 2), 0)
	parts[3]:SetPoint("BOTTOMRIGHT", -U(P.h / 2), 0)
	local knob = solid(sw, "OVERLAY", WHITE)
	knob:SetSize(U(P.h - 2 * P.inset), U(P.h - 2 * P.inset))
	K.Round(knob, sw)
	function sw:SetOn(on)
		local c = on and OC.trackOn or OC.trackOff
		for _, t in ipairs(parts) do
			t:SetColorTexture(c[1], c[2], c[3], 1)
		end
		knob:ClearAllPoints()
		knob:SetPoint(on and "RIGHT" or "LEFT", on and -U(P.inset) or U(P.inset), 0)
		local k = on and WHITE or OC.knobOff
		knob:SetColorTexture(k[1], k[2], k[3], 1)
	end
	return sw
end

local function toggle(page, spec)
	local r = K.Row(page, spec, K.RowH(spec))
	K.Labels(page, r, spec, O.row.toggle)
	local sw = K.Pill(r, O.pill)
	sw:SetPoint("RIGHT", -U(O.row.padX), 0)
	K.PassHover(r, sw)
	local function flip()
		spec.set(not spec.get())
		K.Refresh()
	end
	sw:SetScript("OnClick", flip)
	r:SetScript("OnClick", flip)
	r.sw = sw
	function r:Refresh()
		sw:SetOn(spec.get() and true or false)
	end
	return r
end

local function stepButton(r, dir, onClick)
	local S = O.slider.step
	local b = CreateFrame("Button", nil, r)
	b:SetSize(U(S.w), U(S.h))
	solid(b, "BACKGROUND", BLACK, A.stepFill):SetAllPoints()
	local edges = K.Outline(b, WHITE, A.stepEdge)
	local arrow = b:CreateTexture(nil, "ARTWORK")
	arrow:SetSize(U(S.arrow), U(S.arrow))
	arrow:SetPoint("CENTER")
	ns.Atlas(arrow, ARROW, ARROW_FILE)
	if dir < 0 then
		arrow:SetTexCoord(1, 0, 0, 1)
	end
	arrow:SetVertexColor(1, 1, 1, OC.note)
	b:SetScript("OnEnter", function()
		arrow:SetVertexColor(1, 1, 1, OC.text)
		K.Recolor(edges, OC.accent, A.stepHot)
	end)
	b:SetScript("OnLeave", function()
		arrow:SetVertexColor(1, 1, 1, OC.note)
		K.Recolor(edges, WHITE, A.stepEdge)
	end)
	b:SetScript("OnClick", onClick)
	K.PassHover(r, b)
	return b
end

-- A slider: the step buttons either side of the track, the value box at the end. The track takes a click or a drag.
local function slider(page, spec)
	local S = O.slider
	local r = K.Row(page, spec, K.RowH(spec))
	K.Labels(page, r, spec, O.row.label)
	local box = CreateFrame("Frame", nil, r)
	box:SetSize(U(S.box.w), U(S.box.h))
	box:SetPoint("RIGHT", -U(O.row.padX), 0)
	solid(box, "BACKGROUND", OC.valBox, A.valFill):SetAllPoints()
	K.Outline(box, WHITE, A.valEdge)
	local value = K.Text(box, O.font.val, OC.text)
	value:SetPoint("CENTER")
	value:SetJustifyH("CENTER")
	local function set(v)
		if v ~= spec.get() then
			spec.set(v)
			K.Refresh()
		end
	end
	local more = stepButton(r, 1, function()
		set(math.min(spec.max, spec.get() + spec.step))
	end)
	more:SetPoint("RIGHT", box, "LEFT", -U(S.gap), 0)
	local track = CreateFrame("Button", nil, r)
	track:SetSize(U(S.track), U(S.h))
	track:SetPoint("RIGHT", more, "LEFT", -U(S.gap), 0)
	local line = solid(track, "BACKGROUND", WHITE, A.track)
	line:SetPoint("LEFT")
	line:SetPoint("RIGHT")
	line:SetHeight(U(S.line))
	local filled = solid(track, "BORDER", OC.accent, A.filled)
	filled:SetPoint("LEFT")
	filled:SetHeight(U(S.line))
	local ring = solid(track, "OVERLAY", OC.accent, A.ring, 1)
	ring:SetSize(U(S.ring), U(S.ring))
	K.Round(ring, track)
	local knob = solid(track, "OVERLAY", WHITE, 1, 2)
	knob:SetSize(U(S.knob), U(S.knob))
	knob:SetPoint("CENTER", ring)
	K.Round(knob, track)
	-- The drag measures the pointer against the track's place on screen at the press (pixels): Scale rescales and
	-- moves this window as it goes, and the track read afresh each frame fed that back into the value.
	local from
	local function fromCursor()
		local share = math.max(0, math.min(1, (GetCursorPosition() - from.x) / from.w))
		set(spec.min + share * (spec.max - spec.min)) -- the setter snaps it to the step
	end
	local function stop(self)
		from = nil
		self:SetScript("OnUpdate", nil)
	end
	local dragStep = ns.Guard("settings slider", fromCursor, stop) -- an error ends the drag (ST1)
	track:SetScript("OnMouseDown", function(self)
		local left, w, es = self:GetLeft(), self:GetWidth(), self:GetEffectiveScale()
		if not (left and w and w > 0) then
			return
		end
		from = { x = left * es, w = w * es }
		-- the drag's handler before the first value: a value that hides the track stops the drag (stop clears both)
		self:SetScript("OnUpdate", dragStep)
		dragStep(self, 0)
	end)
	track:SetScript("OnMouseUp", stop)
	track:SetScript("OnHide", stop)
	K.PassHover(r, track)
	local less = stepButton(r, -1, function()
		set(math.max(spec.min, spec.get() - spec.step))
	end)
	less:SetPoint("RIGHT", track, "LEFT", -U(S.gap), 0)
	r.less, r.more, r.track = less, more, track
	function r:Refresh()
		local v = spec.get()
		local share = (v - spec.min) / (spec.max - spec.min)
		value:SetText(v .. (spec.unit or ""))
		filled:SetWidth(math.max(U(1), U(S.track * share)))
		ring:ClearAllPoints()
		ring:SetPoint("CENTER", track, "LEFT", U(S.track * share), 0)
	end
	return r
end

-- Choice buttons, all one width (the widest word's, `seg.min` at least). A choice in spec.qo needs Questie: greyed
-- without it, and the shown pick falls back to Blizzard's ("bz").
local function choice(page, spec)
	local G = O.seg
	local r = K.Row(page, spec, K.RowH(spec))
	local holder = CreateFrame("Frame", nil, r)
	local segs, w = {}, G.min
	local needQ = {}
	for _, key in ipairs(spec.qo or {}) do
		needQ[key] = true
	end
	for i, opt in ipairs(spec.o) do
		local s = CreateFrame("Button", nil, holder)
		s.fill = solid(s, "BACKGROUND", OC.accent, A.segFill)
		s.fill:SetAllPoints()
		solid(s, "HIGHLIGHT", WHITE, A.segHover):SetAllPoints()
		s.label = K.Text(s, O.font.seg, OC.note)
		s.label:SetPoint("CENTER")
		s.label:SetJustifyH("CENTER")
		s.label:SetText(opt[2])
		w = math.max(w, s.label:GetStringWidth() / L.k + 2 * G.pad)
		if i > 1 then
			local div = solid(s, "BORDER", WHITE, A.segDiv)
			div:SetPoint("TOPLEFT")
			div:SetPoint("BOTTOMLEFT")
			div:SetWidth(U(1))
		end
		s.value, s.needQ = opt[1], needQ[opt[1]]
		s:SetScript("OnClick", function(self)
			if self.na then
				return
			end
			spec.set(self.value)
			K.Refresh()
		end)
		s:HookScript("OnEnter", function(self)
			if self.na then
				K.Tip(self, spec.needs)
			end
		end)
		s:HookScript("OnLeave", GameTooltip_Hide)
		K.PassHover(r, s)
		segs[i] = s
	end
	w = math.ceil(w)
	holder:SetSize(U(w * #segs), U(G.h))
	holder:SetPoint("RIGHT", -U(O.row.padX), 0)
	K.Outline(holder, WHITE, A.seg)
	for i, s in ipairs(segs) do
		s:SetSize(U(w), U(G.h))
		s:SetPoint("LEFT", U((i - 1) * w), 0)
	end
	K.Labels(page, r, spec, math.min(O.row.label, K.pageW - 2 * O.row.padX - w * #segs - G.pad))
	r.segs = segs
	function r:Refresh()
		local q = ns.Questie.Loaded()
		local v = spec.get()
		if needQ[v] and not q then
			v = "bz"
		end
		for _, s in ipairs(segs) do
			local on = s.value == v
			s.na = s.needQ and not q
			s:SetAlpha(s.na and A.off or 1)
			s.fill:SetShown(on)
			local c = on and OC.accent or WHITE
			s.label:SetTextColor(c[1], c[2], c[3], on and 1 or OC.note)
		end
	end
	return r
end

-- A boxed note: small labels and paragraphs. notice: the page-wide notice (an accent edge, brighter words).
function K.Inset(page, spec)
	local I = O.inset
	local box = CreateFrame("Frame", nil, page)
	box:SetPoint("TOPLEFT", 0, -U(page.y))
	box:SetWidth(U(K.pageW))
	solid(box, "BACKGROUND", BLACK, A.insetFill):SetAllPoints()
	K.Outline(box, WHITE, spec.notice and A.noticeLine or A.list)
	if spec.notice then
		local edge = solid(box, "ARTWORK", OC.accent, A.noticeEdge)
		edge:SetPoint("TOPLEFT")
		edge:SetPoint("BOTTOMLEFT")
		edge:SetWidth(U(I.edge))
	end
	local y = I.padT
	for _, part in ipairs(spec.parts) do
		if part[1] == "label" then
			local label = K.Text(box, O.font.small, OC.label)
			label:SetPoint("TOPLEFT", U(I.padX), -U(y))
			label:SetText(part[2]:upper())
			y = y + I.label
		else
			local line = K.Text(box, O.font.inset, spec.notice and A.noticeText or A.insetText, nil, true)
			line:SetWidth(U(K.pageW - 2 * I.padX))
			line:SetPoint("TOPLEFT", U(I.padX), -U(y))
			line:SetText(part[2])
			y = y + K.UnitsH(line) + I.line
		end
	end
	box:SetHeight(U(y + I.padB))
	page.y = page.y + y + I.padB
	page.list = nil
end

K.BUILD = { toggle = toggle, slider = slider, choice = choice }
