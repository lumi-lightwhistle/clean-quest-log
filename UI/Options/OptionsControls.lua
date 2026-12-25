-- Clean Quest Log: the settings' controls (rounds 66 and 82, docs/decisions/settings.md): the switch, the choice of words, a word to click
-- and a button; the slider: OptionsSlider.lua, the pictures: OptionsTiles.lua. Each is sent to where the saved settings are (Refresh;
-- snap: at once). They answer as the button goes down, and what moves in them glides (round 75; the hand: OptionsHand.lua). What is
-- picked is gold; what is only tried, a lighter ground under white words.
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
	fs:SetTextColor(r, g, bl, al or 1)
end
K.Tint, K.InkBetween = tint, ink

-- A texture that moves: it may stand between two pixels, so it never steps.
function K.Free(t)
	t:SetSnapToPixelGrid(false)
	t:SetTexelSnappingBias(0)
	return t
end

-- Colours that go over into the next ones, seen on frame `on`: paint(colours) draws them. Returns its Go(colours, snap).
function K.Melts(on, paint)
	local from, to, now, x
	x = ns.Spring(1, function()
		for i, c in ipairs(to) do
			now[i] = { ns.MixRGB(from[i], c, x.x) }
		end
		paint(now)
	end, 0.01, 1, on)
	return function(new, snap)
		local moves = false
		for i, c in ipairs(to or new) do
			moves = moves or c[1] ~= new[i][1] or c[2] ~= new[i][2] or c[3] ~= new[i][3]
		end
		if not to or moves then
			from, to, now = to and now or new, new, {}
			x:Go(0, true)
		end
		x:Go(1, snap)
		x.draw()
	end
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
-- Its knob at the end that is on; held, the knob is longer. All of its row flips it.
function K.Toggle(r, spec, right, mid)
	local T, S = O.toggle, OC.toggle
	local b = K.Frame("Button", r, right - T.w, mid - T.h / 2, T.w, T.h)
	local rim, knob = K.Box(b, T.r), K.Box(b, T.kr, "ARTWORK")
	local x, hold
	local function draw()
		local k, s = clamp(x.x, 0, 1), hold.x * O.press.knob
		local edge, c = { ns.MixRGB(S.edge, S.on, k) }, { ns.MixRGB(S.knob, OC.gold, k) }
		rim.Paint(S.ground, edge)
		knob.Paint(c, c)
		knob.At(clamp(mix(T.inset, T.on - s, x.x), T.edge, T.w - T.edge - T.knob - s), T.inset, T.knob + s, T.knob)
	end
	rim.At(0, 0, T.w, T.h)
	ns.PlaceRound(rim[2], b, ns.Px(T.edge), ns.Px(T.edge), ns.Px(T.w - 2 * T.edge), ns.Px(T.h - 2 * T.edge), ns.Px(T.r - T.edge))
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
	return K.Add(b, spec)
end

----------------------------------------
-- A choice of words, side by side, a mark on the picked one that glides to the next
----------------------------------------
-- At x, y on r, `wide` in all: the parts as wide as each other, or (fit) as their words are; wide nil: as wide as they need. h: how high.
-- Pointing at one shows it on the log. Held, it can be slid along the words. font: its words' size, pad: the room round them.
function K.Choice(r, spec, x0, y0, wide, h, fit, font, pad)
	local G, S = O.seg, OC.seg
	h, font, pad = h or G.h, font or O.font.seg, pad or G.pad
	local f = CreateFrame("Frame", nil, r)
	local segs, at, need, most = {}, G.line, 0, 0
	local widths = {}
	local ruler = K.Text(f, font)
	for i, opt in ipairs(spec.o) do
		ruler:SetText(opt[2])
		widths[i] = math.ceil(K.WordsW(ruler)) + 2 * pad
		need, most = need + widths[i], max(most, widths[i])
	end
	ruler:Hide()
	local n = #widths
	wide = wide or need + 2 * G.line
	local room = wide - 2 * G.line
	for i, w in ipairs(widths) do
		widths[i] = (fit or most * n > room) and w + (room - need) / n or room / n
	end
	local ground, mark = K.Box(f, G.r), ns.Round(f, "BORDER", 1)
	local x, w, dn, draw
	local function part(i, opt)
		local b = CreateFrame("Button", nil, f)
		b.value, b.text = opt[1], opt[2]
		b.x, b.w = at, widths[i]
		K.Put(b, f, at, G.line, b.w, h - 2 * G.line)
		local light = K.Fill(b, WHITE, 1)
		b.label = K.Text(b, font, opt[2])
		b.div = i > 1 and K.Put(K.Solid(b, "BACKGROUND", S.div, 1, 1), b, 0, 0, G.line, h - 2 * G.line) or nil
		b.hot = K.Hot(b, function()
			draw()
		end)
		function b.Draw(from, to)
			local on = from and clamp((min(to, b.x + b.w) - max(from, b.x)) / b.w, 0, 1) or 0
			light:SetAlpha(A.hot * b.hot.x * (1 - on))
			local r1, g1, b1 = ns.MixRGB(S.word, WHITE, b.hot.x)
			ink(b.label, { r1, g1, b1 }, OC.gold, on)
		end
		b:HookScript("OnEnter", function(self)
			K.Point("try", K.TryOf(spec, self.value)) -- as things are now: a side of the map follows the list's
		end)
		b:HookScript("OnLeave", function()
			K.Point("try", nil)
		end)
		K.Presses(b, function(self)
			if spec.moves then
				return { move = function()
					dn:Go(K.Over(self) and 1 or 0)
				end, up = function()
					dn:Go(0)
					if K.Over(self) then
						K.Pick(spec, self.value)
					end
				end }
			end
			return K.HoldPick(spec, function()
				for _, s in ipairs(segs) do
					if K.Over(s) then
						dn:Go(1)
						return s.value
					end
				end
				dn:Go(0)
			end, function()
				dn:Go(0)
			end)
		end, function(self)
			K.Pick(spec, self.value)
		end)
		segs[i], at = b, at + b.w
	end
	function draw()
		local from, to = max(x.x, G.line), min(x.x + w.x, wide - G.line)
		for _, b in ipairs(segs) do
			b.Draw(f.on and from, to)
		end
		local i = dn.x * O.press.pick
		if f.on and to - from > 2 * i + 1 then
			ns.PlaceRound(mark, f, ns.Px(from + i), ns.Px(G.line + i), ns.Px(to - from - 2 * i), ns.Px(h - 2 * G.line - 2 * i), ns.Px(G.r - 1),
				from > G.line + 0.5, to < wide - G.line - 0.5)
			ns.ShadeRound(mark)
		end
		for _, t in ipairs(mark) do
			t:SetAlpha(f.on and 1 or 0)
		end
	end
	x, w = ns.Spring(0, draw, 0.15, 1, f), ns.Spring(0, draw, 0.15, 1, f)
	dn = ns.Spring(0, draw, 0.01, 1, f)
	for i, opt in ipairs(spec.o) do
		part(i, opt)
	end
	K.Put(f, r, x0, y0, wide, h)
	ground.At(0, 0, wide, h)
	ground.Paint(S.ground, S.edge)
	ns.ShadeRound(mark, function(k)
		local r1, g1, b1 = ns.MixRGB(S.on[1], S.on[2], k)
		return r1, g1, b1, 1
	end)
	for _, b in ipairs(segs) do
		K.ReachOver(b)
		K.Takes(r, b, f)
	end
	f.segs, f.w = segs, wide
	function f.Next(way) -- the next one along
		local now = way > 0 and 0 or n + 1
		for i, b in ipairs(segs) do
			now = b.on and i or now
		end
		return segs[clamp(now + way, 1, n)].value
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
-- A word to click, and a small button
----------------------------------------
-- Its middle at y; gold: in gold as it rests (else soft, white under the pointer), darker while held. b.Can(on): faint and dead while it can
-- do nothing.
-- right: x is its right end.
function K.Word(parent, size, text, x, y, h, gold, click, right)
	local b = K.Frame("Button", parent, x, y - h / 2, 10, h)
	b.label = K.Text(b, size, text, 0, h / 2)
	b.w, b.can = math.ceil(K.WordsW(b.label)), true
	K.Put(b, parent, right and x - b.w or x, y - h / 2, b.w, h)
	K.Reach(b, O.reach, O.reach, 0, 0)
	local hot, dn, can
	local function draw()
		local c = { ns.MixRGB(OC.off, gold and OC.gold or OC.page, can.x) }
		c = { ns.MixRGB(c, WHITE, hot.x * can.x) }
		ink(b.label, c, K.BLACK, O.press.word * dn.x)
	end
	can = ns.Spring(1, function()
		draw()
	end, 0.01, 1, b)
	dn = ns.Spring(0, draw, 0.01, 1, b)
	hot = K.Hot(b, draw)
	function b.Can(on)
		b.can = on and true or false
		can:Go(b.can and 1 or 0)
		draw()
	end
	K.PressIn(b, dn)
	b:SetScript("OnClick", function()
		if b.can then
			click(b)
		end
	end)
	draw()
	return b
end

-- As wide as its words.
function K.Small(parent, text, x, y, click)
	local B = O.foot.ask
	local b = K.Word(parent, O.font.foot, text, x + B.pad, y, B.h, false, click)
	b.w = b.w + 2 * B.pad
	K.Put(b, parent, x, y - B.h / 2, b.w, B.h)
	K.Reach(b, 0, 0, 0, 0)
	b.label:SetPoint("LEFT", b, "TOPLEFT", P(B.pad), -P(B.h / 2) - ns.U(O.ink * O.font.foot))
	b.box = K.Box(b, B.r)
	b.box.At(0, 0, b.w, B.h)
	b.box.Paint(OC.ask.ground, OC.ask.edge)
	return b
end
