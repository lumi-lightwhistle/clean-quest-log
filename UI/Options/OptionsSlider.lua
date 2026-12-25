-- Clean Quest Log: the settings' slider (round 66, docs/decisions/settings.md; round 75, 24 Dec 2026: how it feels): a track that takes
-- a click, a drag, the wheel or a key, its value beside it. The knob follows the hand with no steps and the log follows the
-- knob; let go, it settles on the nearest step. A small mark across the track says what it comes with: the hand is held a little there,
-- and two quick clicks set it. Window size changes only when it is let go: until then an outline shows the next size.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local max, abs = math.max, math.abs
local mix, clamp = ns.Mix, ns.Clamp

----------------------------------------
-- The outline of the window's next size (Window size)
----------------------------------------
local outline

-- v: the scale it would have, in percent; nil: gone.
local function outlined(v)
	if not outline and v then
		local f = CreateFrame("Frame", nil, UIParent)
		f:SetFrameStrata("DIALOG")
		f.edges = K.Edge(f, OC.gold, 1, O.outline.w)
		f.see = ns.Spring(0, function()
			f:SetShown(f.see.x > 0)
			f:SetAlpha(O.outline.a * f.see.x)
		end, 0.01)
		f:Hide()
		outline = f
	end
	if not outline then
		return
	end
	if v then
		local win = ns.frame
		local now, k = win:GetScale(), ns.WindowScale(v)
		local x, y = win:GetLeft(), win:GetTop() -- in the window's own units: its top left corner stays where it is
		outline:SetScale(now)
		outline:ClearAllPoints()
		outline:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
		outline:SetSize(win:GetWidth() * k / now, win:GetHeight() * k / now)
	end
	outline.see:Go(v and 1 or 0)
end

----------------------------------------
-- The slider
----------------------------------------
function K.Slider(r, spec, right, mid)
	local S, U, D = O.slider, O.usual, OC.slider
	local range, track = spec.max - spec.min, S.w
	local words = K.Text(r, O.font.value, "", 0, mid, OC.name)
	words:ClearAllPoints()
	words:SetPoint("RIGHT", r, "TOPLEFT", P(right), -P(mid) - ns.U(O.ink * O.font.value))
	local b = K.Frame("Button", r, right - S.value - track, mid - S.h / 2, track, S.h)
	local y = S.h / 2 - S.line / 2
	local cap = S.line / 2 -- its two ends are round
	K.Put(K.Solid(b, "BACKGROUND", D.track), b, cap, y, track - S.line, S.line)
	K.Round(K.Put(K.Solid(b, "BACKGROUND", D.fill), b, 0, y, S.line, S.line), b)
	K.Round(K.Put(K.Solid(b, "BACKGROUND", D.track), b, track - S.line, y, S.line, S.line), b)
	local usual = track * (spec.default - spec.min) / range
	local full = K.Free(K.Put(K.Solid(b, "BORDER", D.fill), b, cap, y, 1, S.line))
	K.Put(K.Solid(b, "ARTWORK", D.tick), b, math.floor(usual + 0.5) - S.tick[1] / 2, (S.h - S.tick[2]) / 2, S.tick[1], S.tick[2])
	local shade, ring, knob = K.Free(K.Solid(b, "OVERLAY", K.BLACK, A.knob, 0)), K.Free(K.Solid(b, "OVERLAY", D.fill, 1, 1)), K.Free(K.Solid(b, "OVERLAY", D.knob, 1, 2))
	knob:SetPoint("CENTER", ring)
	shade:SetPoint("CENTER", ring, "CENTER", 0, -P(S.shade))
	for _, t in ipairs({ shade, ring, knob }) do
		K.Round(t, b, true)
	end

	local x, hold, hot, fall -- where the knob is; how held; how lit; what is left of the way from a click beside it to the hand
	local free, settling -- it stands between two steps: in the hand, or on its way from there to its step
	local function value(at)
		return spec.min + clamp(at / track, 0, 1) * range
	end
	local function place(v)
		return track * (v - spec.min) / range
	end
	-- What the log shows for the knob at `at`: whole steps, a strength what lies between them too.
	local function shown(at)
		local v = value(at)
		return spec.fine and v or ns.SnapNumber(spec.field, v)
	end

	local function draw()
		local at, h = clamp(x.x, 0, track), hold.x
		full:SetShown(at > cap)
		full:SetWidth(P(max(at - cap, 1)))
		ring:SetPoint("CENTER", b, "TOPLEFT", P(at), -P(S.h / 2))
		local size = S.knob + 2 * O.press.ring * h
		ring:SetSize(P(size), P(size))
		shade:SetSize(P(size), P(size))
		knob:SetSize(P(size - 2 * S.ring), P(size - 2 * S.ring))
		K.Tint(ring, D.fill, OC.gold, max(hot.x * 0.6, h))
		local v = free and ns.SnapNumber(spec.field, value(at)) or K.Value(spec)
		b.value, b.words = v, words
		words:SetText(spec.show and spec.show(v) or tostring(v))
		if settling then
			local there = not x:Moving()
			ns.HoldSetting(spec.field, not there and shown(at) or nil)
			if there then
				settling, free = nil, nil
			end
		end
	end
	x, hold = ns.Spring(0, draw, 0.05, 1, b), ns.Spring(0, draw, 0.01, 1, b)
	local follow -- while it is in the hand: puts it there
	hot = K.Hot(b, draw)
	fall = ns.Spring(0, function()
		if follow then
			follow()
		end
	end, 0.2, 1, b)

	-- The knob at `at`, and the log with it.
	local function carry(at)
		x:Go(at, true)
		if spec.field == "scale" then
			outlined(shown(at))
		else
			ns.HoldSetting(spec.field, shown(at))
		end
		draw()
	end
	-- Held a little where it comes with.
	local reach = clamp(spec.step / range * track * U.share, U.catch[1], U.catch[2])
	local function caught(at)
		local d = at - usual
		return abs(d) < reach and usual + (d < 0 and -d * d or d * d) / reach or at
	end

	-- The drag measures the pointer against the track's place on screen at the press: the log may move this window as it goes.
	local function pointer(h)
		return (GetCursorPosition() - h.x) / h.w * track
	end
	local lastAt, lastX = -1, 0 -- the press before this one
	local function start()
		local from, w, es = b:GetLeft(), b:GetWidth(), b:GetEffectiveScale()
		if not (from and w and w > 0) then
			return nil
		end
		local h = { x = from * es, w = w * es, spec = spec, before = ns.SettingsNow(spec) }
		local px, now = pointer(h), GetTime()
		local twice = now - lastAt < U.twice and abs(px - lastX) < U.near
		lastAt, lastX = twice and -1 or now, px
		if twice then
			K.Pick(spec, spec.default)
			return nil
		end
		local d = x.x - px
		h.off = abs(d) <= S.side and d or 0 -- taken by the knob: it stays as it is in the hand
		fall:Go(h.off == 0 and d or 0, true)
		fall:Go(0)
		hold:Go(1)
		free, settling = true, nil
		function follow()
			carry(clamp(caught(clamp(pointer(h) + h.off, 0, track)) + fall.x, 0, track))
		end
		function h.move()
			if not (h.old and fall:Moving()) then -- else, the press past, it moves with that, in the same frame
				follow()
			end
		end
		function h.up()
			local v = ns.SnapNumber(spec.field, value(caught(clamp(pointer(h) + h.off, 0, track))))
			follow = nil
			x.v = fall.v -- on from the speed it has
			fall:Go(0, true)
			hold:Go(0)
			outlined(nil)
			if spec.field == "scale" then
				free = nil
				K.Set(spec, v)
				return
			end
			ns.SaveHeld(spec.field, v)
			settling = true
			if not x:Go(place(v)) then
				draw()
			end
		end
		return h
	end
	K.Presses(b, start, function() end)
	function b.Next(way)
		return ns.SnapNumber(spec.field, K.Value(spec) + way * spec.step)
	end
	K.Reach(b, S.side, S.side, O.reach, O.reach)
	K.Takes(r, b, b)
	function b:Refresh(snap)
		local to = place(K.Value(spec))
		if settling and x.to ~= to then -- changed again on its way to its step: on to that, the log by itself
			free, settling = nil, nil
		end
		if not free then
			x:Go(to, snap)
		end
		draw()
	end
	return K.Add(b, spec)
end
