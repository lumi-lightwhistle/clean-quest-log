-- Clean Quest Log: lines of colours (round 82, 25 Dec 2026, docs/decisions/settings.md), on Settings > Theme colours and > Quest names: what
-- something is, where it is seen, the colour it has. A click opens a line: under it nine colours to pick from, "More", the game's colour
-- wheel, and Reset, back to the theme's or the set's own. One is open at a time. Pointed at, a colour shows on the log.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local S = O.colour
local hex = Logic.HexRGB

----------------------------------------
-- A colour of the player's own (p: Logic.OwnColor)
----------------------------------------
-- As it is saved, "rrggbb", or nil: the theme's, the set's.
function K.OwnHex(p)
	local worn = ns.LookWorn()
	local own = p.kind and worn.quests or not p.kind and worn.own
	return own and own[p.key] or nil
end

local function plain(p)
	if p.kind then
		return Logic.QuestTone(ns.LookWorn().names, p.kind.key, p.part)
	end
	return ns.ThemeColor(p.chip or p.keys:match("%S+"))
end

-- The one it has.
function K.ColorNow(p)
	local own = K.OwnHex(p)
	return own and hex(own) or plain(p)
end

-- What a row of colours for it reads and writes.
local function specOf(p)
	return { label = "Colour", get = function()
		return Logic.HexOf(K.ColorNow(p))
	end, set = function(v)
		K.ShutWheel()
		ns.SetColor(p.key, v ~= Logic.HexOf(plain(p)) and v or nil)
	end, try = function(v)
		return { look = false, part = p.key, v = v }
	end }
end

----------------------------------------
-- A row of them
----------------------------------------
local function swatch(row, spec, v, rgb, x)
	local size = S.chip
	local b = K.Frame("Button", row, x, 0, size, size)
	b.value = v
	local ring = ns.Round(b, "BACKGROUND", 0, "BadgePillEdge")
	ns.HangRound(ring, ns.Px(S.out + S.ring), ns.Px(S.r + S.out + S.ring))
	local box = K.Box(b, S.r, "BORDER")
	box.Paint(rgb, OC.chip)
	local on, dn, hot
	local function draw()
		local i = O.press.pick * dn.x
		box.At(i, i, size - 2 * i, size - 2 * i)
		local a = ns.Mix(A.knob * hot.x, 1, on.x)
		ns.ShadeRound(ring, function()
			return OC.gold[1], OC.gold[2], OC.gold[3], a
		end)
	end
	hot = K.Hot(b, function()
		draw()
	end)
	on, dn = ns.Spring(0, draw, 0.01, 1, b), ns.Spring(0, draw, 0.01, 1, b)
	function b.Dress(is, snap)
		b.on = is
		on:Go(is and 1 or 0, snap)
		draw()
	end
	b:HookScript("OnEnter", function(self)
		K.Point("try", K.TryOf(spec, self.value))
	end)
	b:HookScript("OnLeave", function()
		K.Point("try", nil)
	end)
	K.Presses(b, function(self)
		return K.HoldPick(spec, function()
			local over = K.Over(self)
			dn:Go(over and 1 or 0)
			return over and self.value or nil
		end, function()
			dn:Go(0)
		end)
	end, function(self)
		K.Pick(spec, self.value)
	end)
	K.Reach(b, S.gap / 2, S.gap / 2, S.over / 2, S.over / 2)
	return b
end

-- In line r at y: `label`, the colours `list` ({ value, rgb } each); wheel: whose colour "More" is for (nil: there is no more).
local function colours(r, label, y, spec, list, wheel)
	local row = K.Frame("Frame", r.more, r.x, y, O.page.w, S.chip)
	K.Text(row, O.font.more, label, 0, S.chip / 2, OC.page)
	row.list = {}
	local step = S.chip + S.gap
	for i, c in ipairs(list) do
		local b = swatch(row, spec, c[1], c[2], S.label + (i - 1) * step)
		K.PassHover(r, b)
		row.list[i] = b
	end
	if wheel then
		row.more = K.Word(row, O.font.more, "More", S.label + #list * step, S.chip / 2, S.chip, true, function()
			K.OpenWheel(wheel, K.ColorNow(wheel))
		end)
		K.PassHover(r, row.more)
		row:HookScript("OnHide", function()
			K.ShutWheel(wheel)
		end)
	end
	function row:Refresh(snap)
		local v = K.Value(spec)
		for _, b in ipairs(self.list) do
			b.Dress(b.value == v, snap)
		end
	end
	return K.Add(row, spec)
end

-- The row for one of the player's own colours.
local function ownRow(r, label, y, p)
	local list = {}
	for i, v in ipairs(p.swatches) do
		v = Logic.OwnHex(p.key, v)
		list[i] = { v, hex(v) }
	end
	return colours(r, label, y, specOf(p), list, p)
end

----------------------------------------
-- The lines, one under the other from p.y
----------------------------------------
-- Each of `lines`: Name(r): makes what it is called; Tones(): its colours now, the one it is known by first; Ink(tones): what it is called in
-- those; note: where it is seen; light, view (K.Points); rows: { { label, p or { spec, list } } ... }; keys: what Reset lets go; lead: { words, a page they lead to }. D: { a
-- line's height, where the note starts }.
function K.ColourLines(p, lines, D)
	local h, top, list = D[1], p.y, {}
	local out = O.set.out
	local now -- the open one
	local function place()
		local y = top
		for _, r in ipairs(list) do
			local k = r.open.x
			K.Put(r, p, -out[1], y, r.w, h + r.extra * k)
			r.more:SetShown(k > 0 or r.open.to > 0)
			r.more:SetAlpha(k)
			r.shut:SetAlpha(1 - k)
			r.base = k
			r.hot.draw()
			y = y + h + r.extra * k
		end
	end
	local function openLine(r, snap)
		now = r
		K.ShutWheel()
		for _, other in ipairs(list) do
			if other == r then
				other.Fill()
			end
			other.open:Go(other == r and 1 or 0, snap)
		end
		place()
		K.Refresh()
	end
	for i, d in ipairs(lines) do
		local r = K.Frame("Frame", p, -out[1], top + (i - 1) * h, O.page.w + out[1] + out[2], h)
		r.w, r.x, r.right, r.view = O.page.w + out[1] + out[2], out[1], out[1] + O.page.w, d.view
		r:SetClipsChildren(true)
		K.Points(r, d.light)
		r.extra = #d.rows * (S.over + S.chip) + S.foot + (d.lead and O.set.say + S.over or 0)
		r.open = ns.Spring(0, place, 0.002, 1, p)
		r.head = K.Frame("Button", r, 0, 0, r.w, h)
		K.PassHover(r, r.head)
		d.Name(r.head, r.x, h / 2)
		r.shut = CreateFrame("Frame", nil, r)
		r.shut:SetAllPoints()
		K.Text(r.shut, O.font.say, d.note, r.x + D[2], h / 2, OC.soft)
		local chip = K.Box(r.shut, S.r, "BORDER")
		chip.At(r.right - S.chip, (h - S.chip) / 2, S.chip, S.chip)
		r.more = CreateFrame("Frame", nil, r)
		r.more:SetAllPoints()
		function r.Fill() -- once, as it is first opened
			if r.reset then
				return
			end
			r.reset = K.Word(r.more, O.font.more, "Reset", r.right, h / 2, h, true, function()
				K.Change({}, function()
					K.Kept()
					for _, key in ipairs(d.keys) do
						ns.SetColor(key, nil)
					end
				end)
				K.Refresh()
			end, true)
			r.reset.raise = 5
			K.PassHover(r, r.reset)
			r.rows = {}
			for n, one in ipairs(d.rows) do
				local y = h + (n - 1) * (S.over + S.chip) + S.over
				r.rows[n] = one[2].spec and colours(r, one[1], y, one[2].spec, one[2].list) or ownRow(r, one[1], y, one[2])
			end
			if d.lead then
				local y = h + #d.rows * (S.over + S.chip) + S.over + O.set.say / 2
				K.PassHover(r, K.Leads(r.more, K.Text(r.more, O.font.say, d.lead[1], r.x, y, OC.soft), d.lead[2]))
			end
			ns.LevelNew(r)
		end
		local function go()
			openLine(now ~= r and r or nil)
		end
		K.Presses(r.head, go, go)
		local melt = K.Melts(r, function(tones)
			chip.Paint(tones[1], OC.chip)
			if d.Ink then
				d.Ink(tones)
			end
		end)
		function r.Draw(snap)
			melt(d.Tones(), snap)
			if r.reset then
				r.reset.Can(d.Changed())
			end
		end
		list[i] = r
	end
	p.y, p.lines = top + #lines * h, list
	K.Live(p, "Lines", function(snap)
		for _, r in ipairs(list) do
			r.Draw(snap)
		end
	end)
	place()
end
