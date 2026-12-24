-- Clean Quest Log: the settings window's controls (round 66, docs/decisions/settings.md): the switch, the slider with its
-- value, the choice of words, the button and the picture tile. Each goes on a row (K.Row), its right edge at `right` and
-- its middle at `mid`, and is redrawn from the saved settings (Refresh).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local max, min = math.max, math.min
local WHITE = C.white

----------------------------------------
-- The switch
----------------------------------------
-- A pill, its knob at the end that is on.
function K.Toggle(r, spec, right, mid)
	local T = O.toggle
	local b = K.Frame("Button", r, right - T.w, mid - T.h / 2, T.w, T.h)
	local track, knob = {}, K.Solid(b, "OVERLAY", WHITE)
	for i = 1, 2 do
		track[i] = K.Put(K.Solid(b, "ARTWORK", OC.off), b, i == 1 and 0 or T.w - T.h, 0, T.h, T.h)
		K.Round(track[i], b)
	end
	track[3] = K.Put(K.Solid(b, "ARTWORK", OC.off), b, T.h / 2, 0, T.w - T.h, T.h)
	knob:SetSize(P(T.h - 2 * T.inset), P(T.h - 2 * T.inset))
	K.Round(knob, b)
	b:SetScript("OnClick", function()
		K.Pick(spec, not K.Value(spec))
	end)
	K.PassHover(r, b)
	function b:Refresh()
		local v = K.Value(spec) and true or false
		self.on = v
		K.Recolor(track, v and OC.fill or OC.off, 1)
		K.Recolor({ knob }, v and WHITE or OC.knobOff, 1)
		knob:ClearAllPoints()
		knob:SetPoint(v and "RIGHT" or "LEFT", v and -P(T.inset) or P(T.inset), 0)
	end
	r.sw = b
	return K.Add(b, spec)
end

----------------------------------------
-- The slider: a track that takes a click or a drag, the value in a box
----------------------------------------
-- track: how wide it is; box: how wide its value's; gap between. spec: min, max, step and show(v), its value in words.
function K.Slider(r, spec, right, mid, track, box, gap)
	local S = O.slider
	local val = K.Frame("Frame", r, right - box, mid - S.boxH / 2, box, S.boxH)
	K.Fill(val, OC.value, 1)
	K.Edge(val, WHITE, A.value)
	local words = K.Text(val, O.font.value, "", nil, nil, WHITE, A.text)
	local b = K.Frame("Button", r, right - box - gap - track, mid - S.h / 2, track, S.h)
	local y = math.floor(S.h / 2 - S.line / 2)
	K.Put(K.Solid(b, "BACKGROUND", WHITE, A.track), b, 0, y, track, S.line)
	local full = K.Solid(b, "BORDER", OC.fill)
	K.Put(full, b, 0, y, 1, S.line)
	local ring, knob = K.Solid(b, "OVERLAY", OC.ring, 1, 1), K.Solid(b, "OVERLAY", WHITE, 1, 2)
	ring:SetSize(P(S.knob), P(S.knob))
	knob:SetSize(P(S.knob - 2 * S.ring), P(S.knob - 2 * S.ring))
	knob:SetPoint("CENTER", ring)
	K.Round(ring, b)
	K.Round(knob, b)
	local function set(v)
		v = max(spec.min, min(spec.max, math.floor((v - spec.min) / spec.step + 0.5) * spec.step + spec.min))
		if v ~= K.Value(spec) then
			K.Pick(spec, v)
		end
	end
	-- The drag measures the pointer against the track's place on screen at the press: Scale moves this window as it goes,
	-- and the track read afresh each frame fed that back into the value.
	local from
	local function follow()
		set(spec.min + (GetCursorPosition() - from.x) / from.w * (spec.max - spec.min))
	end
	local function stop(self)
		from, K.held = nil, nil
		self:SetScript("OnUpdate", nil)
		if r.Leave then
			r.Leave()
		end
	end
	local drag = ns.Guard("settings slider", follow, stop) -- an error ends the drag
	b:SetScript("OnMouseDown", function(self)
		local x, w, es = self:GetLeft(), self:GetWidth(), self:GetEffectiveScale()
		if not (x and w and w > 0) then
			return
		end
		from, K.held = { x = x * es, w = w * es }, true
		self:SetScript("OnUpdate", drag) -- before the first value: one that hides the track ends the drag
		drag(self, 0)
	end)
	b:SetScript("OnMouseUp", stop)
	b:SetScript("OnHide", stop)
	b:EnableMouseWheel(true)
	b:SetScript("OnMouseWheel", function(_, d)
		set(K.Value(spec) + d * spec.step)
	end)
	K.PassHover(r, b)
	function b:Refresh()
		local v = K.Value(spec)
		local at = track * (v - spec.min) / (spec.max - spec.min)
		self.value, self.words = v, words
		words:SetText(spec.show and spec.show(v) or tostring(v))
		full:SetShown(at > 0)
		full:SetWidth(P(max(at, 1)))
		ring:SetPoint("CENTER", self, "TOPLEFT", P(at), -P(S.h / 2))
	end
	r.track = r.track or b
	return K.Add(b, spec)
end

----------------------------------------
-- A choice of words, side by side; the picked one lit
----------------------------------------
-- What row r's note says: `words`, brighter, while a choice is pointed at; else its own.
function K.Says(r, words)
	if r.note then
		r.note:SetText(words or r.spec.note)
		K.Ink(r.note, WHITE, words and A.mid or A.note)
	end
end

-- widths: each part's, or one for all; a part grows for words that need more. right: its right edge (or, with `left`, where it
-- starts). Pointing at one shows it on the log, and the setting's note says what it means (the choice's third word).
function K.Choice(r, spec, right, mid, widths, h, left)
	local G = O.seg
	h = h or G.h
	local f = CreateFrame("Frame", nil, r)
	local segs, x = {}, 0
	for i, opt in ipairs(spec.o) do
		local b = CreateFrame("Button", nil, f)
		b.value, b.text = opt[1], opt[2]
		b.fill = K.Fill(b, OC.accent, A.on)
		K.Fill(b, OC.accent, A.hot, "HIGHLIGHT")
		b.label = K.Text(b, O.font.seg, opt[2])
		local w = max(type(widths) == "table" and widths[i] or widths, math.ceil(K.WordsW(b.label)) + 12)
		K.Put(b, f, x, 0, w, h)
		if i > 1 then
			K.Put(K.Solid(b, "ARTWORK", WHITE, A.div), b, 0, 0, G.line, h)
		end
		b:SetScript("OnEnter", function(self)
			K.Point("try", K.TryOf(spec, self.value)) -- as things are now: a side of the map follows the list's
			K.Says(r, opt[3])
		end)
		b:SetScript("OnLeave", function()
			K.Point("try", nil)
			K.Says(r)
		end)
		b:SetScript("OnClick", function(self)
			K.Pick(spec, self.value)
		end)
		K.PassHover(r, b)
		segs[i], x = b, x + w
	end
	K.Put(f, r, left and right or right - x, mid - h / 2, x, h)
	K.Edge(f, WHITE, A.edge)
	f.segs, f.w, r.segs = segs, x, segs
	function f:Refresh()
		local v = K.Value(spec)
		for _, b in ipairs(segs) do
			local on = b.value == v
			b.on = on
			b.fill:SetShown(on)
			K.Ink(b.label, on and OC.accent or WHITE, on and 1 or A.seg)
		end
	end
	return K.Add(f, spec)
end

----------------------------------------
-- A button
----------------------------------------
-- main: in the accent's colour (Done).
function K.Button(parent, text, x, y, w, h, main, size, a, click)
	local b = K.Frame("Button", parent, x, y, w, h)
	local c = main and OC.accent or WHITE
	b.fill = K.Fill(b, OC.btn, 1)
	b.edges = K.Edge(b, c, main and A.done or A.btn)
	b.text = K.Text(b, size, text, nil, nil, c, main and 1 or a)
	b:SetScript("OnEnter", function()
		K.Recolor({ b.fill }, OC.btnHot, 1)
	end)
	b:SetScript("OnLeave", function()
		K.Recolor({ b.fill }, OC.btn, 1)
	end)
	b:SetScript("OnClick", click)
	return b
end

----------------------------------------
-- A picture tile: its picture is the caller's (b.pic, cut to it); the edge says it is picked, or under the pointer
----------------------------------------
-- edge: how strong its line is at rest. spec: as a choice's; `v` the one it stands for; tip: its name.
function K.Tile(parent, spec, v, tip, x, y, w, h, edge)
	local T = O.tile
	local b = K.Frame("Button", parent, x, y, w, h)
	b.value, b.try = v, K.TryOf(spec, v)
	b.pic = K.Frame("Frame", b, 0, 0, w, h)
	b.pic:SetClipsChildren(true)
	local line = CreateFrame("Frame", nil, b)
	line:SetAllPoints()
	line.raise = 20 -- over its picture
	line:SetFrameLevel(b:GetFrameLevel() + 20)
	b.edges = K.Edge(line, WHITE, edge or A.tile, T.edge, T.edge, "OVERLAY")
	function b.Dress()
		local on = b.on or false
		if b.dressed ~= on then
			b.dressed = on
			K.SizeEdge(b.edges, line, on and T.on or T.edge, on and T.on or T.edge)
		end
		K.Recolor(b.edges, (on or b.hot) and OC.accent or WHITE, on and 1 or b.hot and A.tileHot or edge or A.tile)
	end
	b:SetScript("OnEnter", function(self)
		self.hot = true
		self.Dress()
		K.Point("try", self.try)
		if tip then
			K.Tip(self, tip)
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.hot = nil
		self.Dress()
		K.Point("try", nil)
		GameTooltip_Hide()
	end)
	b:SetScript("OnClick", function()
		K.Pick(spec, v)
	end)
	return b
end

-- A row of them as one control: which is picked, and each one's picture as things are now (b.Draw).
function K.Tiles(r, spec, list)
	local g = CreateFrame("Frame", nil, r)
	g:SetSize(1, 1)
	g:SetPoint("TOPLEFT")
	g.tiles, r.tiles = list, list
	for _, b in ipairs(list) do
		K.PassHover(r, b)
	end
	function g:Refresh()
		local v = K.Value(spec)
		for _, b in ipairs(list) do
			b.on = b.value == v
			b.Dress()
			if b.Draw then
				b.Draw()
			end
		end
	end
	return K.Add(g, spec)
end
