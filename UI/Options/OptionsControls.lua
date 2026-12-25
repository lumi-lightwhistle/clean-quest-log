-- Clean Quest Log: the settings window's controls (round 66, docs/decisions/settings.md): the switch, the choice of words and the
-- button; the slider: OptionsSlider.lua, the picture tiles: OptionsTiles.lua. Each goes on a row (K.Row), its right edge at
-- `right` and its middle at `mid`, and is sent to where the saved settings are (Refresh; snap: at once). They answer as the
-- button goes down, and what moves in them glides (round 75; the hand: OptionsHand.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local max, min = math.max, math.min
local mix, clamp = ns.Mix, ns.Clamp
local WHITE = C.white

-- Texture t in a colour between a and b, at alpha al.
local function tint(t, a, b, k, al)
	local r, g, bl = ns.MixRGB(a, b, k)
	t:SetColorTexture(r, g, bl, al or 1)
end

local function ink(fs, a, b, k, al)
	local r, g, bl = ns.MixRGB(a, b, k)
	fs:SetTextColor(r, g, bl, al)
end
K.Tint, K.InkBetween = tint, ink

-- A texture that moves: it may stand between two pixels, so it never steps.
function K.Free(t)
	t:SetSnapToPixelGrid(false)
	t:SetTexelSnappingBias(0)
	return t
end

-- How much of a light on b is on (0 to 1), gliding with the pointer.
function K.Hot(b, draw)
	local hot = ns.Spring(0, draw, 0.01, 1, b)
	b:SetScript("OnEnter", function()
		hot:Go(1)
	end)
	b:SetScript("OnLeave", function()
		hot:Go(0)
	end)
	return hot
end

----------------------------------------
-- The switch
----------------------------------------
-- A pill, its knob at the end that is on; held, the knob is longer. All of its row flips it, or its part of r (r.area).
function K.Toggle(r, spec, right, mid)
	local T, d = O.toggle, O.toggle.h - 2 * O.toggle.inset
	local b = K.Frame("Button", r, right - T.w, mid - T.h / 2, T.w, T.h)
	local track, knob = {}, {}
	for i = 1, 2 do
		track[i] = K.Put(K.Solid(b, "ARTWORK", OC.off), b, i == 1 and 0 or T.w - T.h, 0, T.h, T.h)
		K.Round(track[i], b)
		knob[i] = K.Free(K.Solid(b, "OVERLAY", WHITE))
		knob[i]:SetSize(P(d), P(d))
		K.Round(knob[i], b, true)
	end
	track[3] = K.Put(K.Solid(b, "ARTWORK", OC.off), b, T.h / 2, 0, T.w - T.h, T.h)
	knob[3] = K.Free(K.Solid(b, "OVERLAY", WHITE))
	knob[3]:SetPoint("LEFT", knob[1], "CENTER")
	knob[3]:SetPoint("RIGHT", knob[2], "CENTER")
	knob[3]:SetHeight(P(d))
	local x, hold
	local function draw()
		local k, s = clamp(x.x, 0, 1), hold.x * O.press.knob
		for _, t in ipairs(track) do
			tint(t, OC.off, OC.fill, k)
		end
		for i, t in ipairs(knob) do
			tint(t, OC.knobOff, WHITE, k)
			t:SetShown(i == 1 or s > 0.05)
		end
		local at = clamp(mix(T.inset, T.w - T.inset - d - s, x.x), 2, T.w - 2 - d - s)
		knob[1]:SetPoint("LEFT", P(at), 0)
		knob[2]:SetPoint("LEFT", P(at + s), 0)
	end
	x, hold = ns.Spring(0, draw, 0.002, 1, b), ns.Spring(0, draw, 0.01, 1, b)
	K.Presses(b, function(self)
		local v = not K.Value(spec)
		return K.HoldPick(spec, function()
			local over = K.Over(self)
			hold:Go(over and 1 or 0)
			if over then
				return v
			end
		end, function()
			hold:Go(0)
		end)
	end, function()
		K.Pick(spec, not K.Value(spec))
	end)
	function b.Next(way, keys)
		if keys then
			return way > 0
		end
	end
	K.ReachOver(b, r, right - T.w, mid - T.h / 2, T.w, T.h, true)
	K.Takes(r, b, b)
	function b:Refresh(snap)
		self.on = K.Value(spec) and true or false
		x:Go(self.on and 1 or 0, snap)
		draw()
	end
	r.sw = b
	return K.Add(b, spec)
end

----------------------------------------
-- A choice of words, side by side, a mark on the picked one that glides to the next
----------------------------------------
-- What row r's note says: `words` while a choice is pointed at; else its own (OptionsRows.lua; Edit mode's rows have none).
function K.Says(r, words)
	if r.Say then
		r.Say(words)
	end
end

-- spec.wide: each part's width, or one for all; a part grows for words that need more, and none said, all are as wide as the longest
-- needs. Pointing at one shows it on the log, and the setting's note says what it means (the choice's third word). Held, it can be slid
-- along the words.
function K.Choice(r, spec, right, mid, h)
	local G, widths = O.seg, spec.wide
	h = h or G.h
	local f = CreateFrame("Frame", nil, r)
	local segs, wide = {}, 0
	local mark = K.Free(K.Solid(f, "BORDER", OC.accent, 1))
	local x, w, dn, draw
	if not widths then
		local t = K.Text(f, O.font.seg)
		widths = 0
		for _, opt in ipairs(spec.o) do
			t:SetText(opt[2])
			widths = max(widths, math.ceil(K.WordsW(t)) + 2 * G.pad)
		end
		t:Hide()
	end
	local function part(i, opt)
		local b = CreateFrame("Button", nil, f)
		b.value, b.text = opt[1], opt[2]
		local light = K.Fill(b, OC.accent, 1)
		b.label = K.Text(b, O.font.seg, opt[2])
		b.x, b.w = wide, max(type(widths) == "table" and widths[i] or widths, math.ceil(K.WordsW(b.label)) + 12)
		K.Put(b, f, b.x, 0, b.w, h)
		if i > 1 then
			K.Put(K.Solid(b, "ARTWORK", WHITE, A.div), b, 0, 0, G.line, h)
		end
		b.hot = K.Hot(b, function()
			draw()
		end)
		function b.Draw(from, to)
			local on = from and clamp((min(to, b.x + b.w) - max(from, b.x)) / b.w, 0, 1) or 0
			light:SetAlpha(A.hot * b.hot.x)
			ink(b.label, WHITE, OC.accent, on, mix(A.seg + A.hover * b.hot.x, 1, on))
		end
		b:HookScript("OnEnter", function(self)
			K.Point("try", K.TryOf(spec, self.value)) -- as things are now: a side of the map follows the list's
			K.Says(r, opt[3])
		end)
		b:HookScript("OnLeave", function()
			K.Point("try", nil)
			K.Says(r)
		end)
		K.Presses(b, function()
			return K.HoldPick(spec, function()
				for n, s in ipairs(segs) do
					if s:IsShown() and K.Over(s) then
						dn:Go(1)
						K.Says(r, spec.o[n][3])
						return s.value
					end
				end
				dn:Go(0)
			end, function()
				dn:Go(0)
				if not K.Over(b) then
					K.Says(r)
				end
			end)
		end, function(self)
			K.Pick(spec, self.value)
		end)
		segs[i], wide = b, wide + b.w
	end
	function draw()
		local from, to = x.x, x.x + w.x
		for _, b in ipairs(segs) do
			b.Draw(f.on and from, to)
		end
		mark:SetShown(f.on ~= nil)
		local i = dn.x * O.press.pick
		mark:SetAlpha(A.on + A.press * dn.x)
		mark:SetPoint("TOPLEFT", P(clamp(from, 0, f.w) + i), -P(i))
		mark:SetSize(P(max(1, min(to, f.w) - max(from, 0) - 2 * i)), P(h - 2 * i))
	end
	x, w = ns.Spring(0, draw, 0.15, 1, f), ns.Spring(0, draw, 0.15, 1, f)
	dn = ns.Spring(0, draw, 0.01, 1, f)
	for i, opt in ipairs(spec.o) do
		part(i, opt)
	end
	K.Put(f, r, right - wide, mid - h / 2, wide, h)
	K.Edge(f, WHITE, A.edge)
	K.ReachOver(f, r, 0, mid - h / 2, wide, h)
	for _, b in ipairs(segs) do
		K.ReachOver(b, r, 0, mid - h / 2, b.w, h)
		K.Takes(r, b, f)
	end
	f.segs, f.w, r.segs = segs, wide, segs
	function f.Next(way) -- the next one along
		local at, shown = nil, {}
		for _, b in ipairs(segs) do
			if b:IsShown() then
				shown[#shown + 1] = b.value
				at = b.on and #shown or at
			end
		end
		return shown[clamp((at or (way > 0 and 0 or #shown + 1)) + way, 1, #shown)]
	end
	function f:Refresh(snap)
		local v, was, on = K.Value(spec), self.on, nil
		for _, b in ipairs(segs) do
			b.on = b.value == v
			on = b.on and b or on
		end
		self.on = on
		if on then
			x:Go(on.x, snap or not was)
			w:Go(on.w, snap or not was)
		end
		draw()
	end
	return K.Add(f, spec)
end

----------------------------------------
-- A setting's control, as what it saves is: words to pick from, a slider or a switch
----------------------------------------
-- S: its sizes there: seg (how high words are), track, value and gap (a slider's).
function K.Control(r, spec, right, mid, S)
	if spec.o then
		return K.Choice(r, spec, right, mid, S.seg)
	elseif spec.max then
		return K.Slider(r, spec, right, mid, S.track, S.value, S.gap)
	end
	return K.Toggle(r, spec, right, mid)
end

----------------------------------------
-- A button: it goes in while it is held, and does what it says once it is let go on it
----------------------------------------
-- main: in the accent's colour (Done).
function K.Button(parent, text, x, y, w, h, main, size, a, click)
	local b = K.Frame("Button", parent, x, y, w, h)
	b.fill = K.Fill(b, OC.btn, 1)
	b.edges = K.Edge(b, WHITE, 1)
	b.text = K.Text(b, size, text)
	local line, words, lineA, wordsA, held
	local hot, dn
	local function draw()
		local r, g, bl = ns.MixRGB(OC.btn, OC.btnHot, hot.x)
		local k = 1 - O.press.btn * dn.x
		b.fill:SetColorTexture(r * k, g * k, bl * k, 1)
		K.Recolor(b.edges, line, lineA + held * dn.x)
		K.Ink(b.text, words, wordsA)
	end
	-- Its line and its words: each one's colour and alpha.
	function b.Look(c, al, c2, al2)
		line, lineA, words, wordsA = c, al, c2, al2
		held = c == OC.accent and A.held.done or A.held.btn
		draw()
	end
	-- As one that is lit (in the accent's colour) or not.
	function b.Lit(on, al)
		b.Look(on and OC.accent or WHITE, on and A.done or A.btn, on and OC.accent or WHITE, on and 1 or al or a)
	end
	-- Fainter (it can do nothing now); there or not, softly.
	local dim, see = 1, nil
	local function fade()
		b:SetShown(see.x > 0.004 or see.to > 0)
		b:SetAlpha(dim * see.x)
	end
	see = ns.Spring(1, fade, 0.004, 1, parent)
	function b.Dim(al)
		dim = al
		fade()
	end
	function b.See(on, snap)
		see:Go(on and 1 or 0, snap)
		fade()
	end
	hot = K.Hot(b, function()
		draw()
	end)
	dn = ns.Spring(0, function()
		draw()
	end, 0.01, 1, b)
	b.Lit(main)
	b:SetScript("OnClick", click)
	K.PressIn(b, dn)
	return b
end

-- Button b (words: its own) puts back what fn does, as one change, and asks first: "Click again to reset" until a second click,
-- or a click elsewhere. lit: in the accent's colour meanwhile.
function K.Resets(b, words, fn, lit)
	local watch
	local function ask(on)
		b.asking = on
		watch(on)
		b.text:SetText(on and "Click again to reset" or words)
		if lit then
			b.Lit(on)
		end
	end
	local function unask()
		ask(false)
	end
	watch = ns.Elsewhere("settings", unask, b)
	b:HookScript("OnHide", unask)
	b:SetScript("OnClick", function(self)
		if self.can == false then
			return
		end
		ask(not self.asking)
		if self.asking then
			return
		end
		K.ShutWheel()
		K.Kept()
		K.Change({}, fn) -- (the log is drawn again by it)
		K.Refresh()
	end)
end
