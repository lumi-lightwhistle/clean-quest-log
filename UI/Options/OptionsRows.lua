-- Clean Quest Log: how a settings page is laid out (24 Dec 2026, docs/decisions/settings.md): one setting to a row, its name and what
-- it is on the left, its control at the far right, a thin line under it, lit from window edge to window edge while it is pointed
-- at; or two settings side by side. Groups have a name over them, a page's parts their names across its top. What a setting needs and
-- hasn't got is said in place of its note. Sizes: L.opt (Core/Layout/Settings.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local S = O.set
local mix, clamp = ns.Mix, ns.Clamp
local WHITE = C.white

----------------------------------------
-- A group's name, a line across
----------------------------------------
-- Its middle at y; note: beside it. Returns the note.
function K.Head(p, x, y, name, note)
	local t = K.Text(p, O.font.head, name, x, y, WHITE, A.head)
	return note and K.Text(p, O.font.say, note, x + K.WordsW(t) + O.head.gap, y + O.head.down, WHITE, A.headNote)
end

-- Between two of a page's groups; bold: a thicker, brighter one.
function K.Across(p, y, bold)
	return K.Put(K.Solid(p, "BORDER", bold and OC.line or OC.sideLine), p, 0, y, O.wide, bold and O.edge or S.line)
end

----------------------------------------
-- A setting's row
----------------------------------------
-- A slider's spec: the field's own range. more: whatever else the spec has (label, note, show, gate, needs, peek).
function K.Num(field, more)
	local n, spec = ns.NUMS[field], more or {}
	spec.field, spec.min, spec.max, spec.step = field, n.min, n.max, n.step
	return spec
end

function K.Percent(v)
	return v .. "%"
end

-- At x, y on page p, w wide, lit `out` past its sides. spec: a control's, with its label and its note (a function: asked each time it
-- is said), gate and needs. last: no line under it.
local function row(p, spec, x, y, w, out, last)
	local r = K.Frame("Frame", p, x, y, w, S.h)
	local mid = S.h / 2
	r.spec, r.w, r.h, r.mid, r.area = spec, w, S.h, mid, { -out, 0, w + 2 * out, S.h }
	K.Reach(r, out, out, 0, 0)
	r.label = K.Text(r, O.font.name, spec.label, 0, mid - S.name, WHITE, A.name)
	r.note = K.Text(r, O.font.say, "", 0, mid + S.say, WHITE, A.say)
	local function ink()
		K.Ink(r.label, WHITE, r.off and A.dim or mix(A.name, 1, r.hot.x))
	end
	-- What its note says: `words` (a choice pointed at), else its own; while it can't be used, what it needs.
	function r.Say(words)
		r.off = spec.gate and not spec.gate() or false
		r.said = words
		local note = spec.note
		r.note:SetText(r.off and spec.needs or words or type(note) == "function" and note() or note)
		K.Ink(r.note, WHITE, r.off and A.why or words and A.mid or A.say)
		ink()
	end
	K.Lights(r, w, S.h, out, ink)
	K.Peeks(r, spec.peek)
	if spec.lights then -- what it changes is outlined on the log meanwhile (OptionsLight.lua)
		r:HookScript("OnEnter", function()
			K.Glow(spec.lights)
		end)
		r:HookScript("OnLeave", function()
			if not K.Over(r) then
				K.Glow(nil)
			end
		end)
	end
	if not last then
		K.Put(K.Solid(r, "BORDER", OC.sideLine), r, 0, S.h - S.line, w, S.line)
	end
	r.Say()
	return r
end

-- The whole page's width; and half of it, on the left (side 1) or the right (2).
function K.Setting(p, y, spec, last)
	return row(p, spec, 0, y, O.wide, S.out, last)
end

function K.Cell(p, side, y, spec, last)
	return row(p, spec, side == 1 and 0 or S.column, y, S.cell, S.cellOut, last)
end

-- Its control, at its right end.
function K.Switch(r)
	return K.Toggle(r, r.spec, r.w, r.mid)
end

function K.Words(r, widths)
	return K.Choice(r, r.spec, r.w, r.mid, widths, S.seg)
end

function K.Slide(r)
	local half = r.w < O.wide
	return K.Slider(r, r.spec, r.w, r.mid, half and S.cellTrack or S.track, S.value, half and S.cellGap or S.gap)
end

----------------------------------------
-- A picture's name under it, lit with it
----------------------------------------
-- `down` from b's foot to its middle; b.Name(on, hot): K.Tile's.
function K.Named(b, name, size, down)
	b.says = K.Text(b, size, name)
	b.says:ClearAllPoints()
	b.says:SetPoint("CENTER", b, "BOTTOM", 0, -P(down))
	function b.Name(on, hot)
		K.InkBetween(b.says, WHITE, OC.accent, on, mix(mix(A.tileName, A.head, hot), 1, on))
	end
	return b
end

----------------------------------------
-- A page's parts: their names across its top, a line gliding under the one on show
----------------------------------------
-- defs: as K.Stack's (OptionsTurn.lua), each with its name and, or its own says it, its note. leaf.Part(n, snap) shows one; the page
-- keeps the one it was left on. Returns the stack.
function K.Parts(leaf, defs)
	local T = O.parts
	local box = K.Stack(leaf, defs)
	local list, x = {}, 0
	local at, wide
	local mark = K.Free(K.Solid(leaf, "ARTWORK", OC.accent))
	local function draw()
		mark:SetPoint("TOPLEFT", P(at.x), -P(T.line))
		mark:SetSize(P(wide.x), P(T.thick))
		for _, b in ipairs(list) do
			local k = clamp(1 - math.abs(at.x - b.x) / O.turn.mark, 0, 1)
			K.InkBetween(b.label, WHITE, OC.accent, k, mix(A.part + A.hover * b.hot.x, 1, k))
		end
	end
	at, wide = ns.Spring(0, draw, 0.15, 1, leaf), ns.Spring(1, draw, 0.15, 1, leaf)
	function leaf.Part(n, snap)
		local l = box.Open(n, snap)
		if defs[n].note and not l.note then
			l.note = K.PartNote(l, defs[n].note)
		end
		at:Go(list[n].x, snap)
		wide:Go(list[n].w, snap)
		draw()
	end
	for i, d in ipairs(defs) do
		local b = K.Frame("Button", leaf, x, T.y - T.h / 2, 1, T.h)
		b.label = K.Text(b, O.font.part, d.name, 0, T.h / 2, WHITE, A.part)
		b.x, b.w = x, K.WordsW(b.label)
		K.Put(b, leaf, x, T.y - T.h / 2, b.w, T.h)
		K.Reach(b, T.gap / 2, T.gap / 2, 0, 0)
		b.hot = K.Hot(b, draw)
		local function go()
			if box.now ~= i then
				K.Rest()
				K.Untip()
				leaf.Part(i)
				K.Win.Settle()
			end
		end
		K.Presses(b, go, go)
		list[i], x = b, x + b.w + T.gap
	end
	leaf.parts = list
	leaf.Part(1, true)
	return box
end

-- A part's note, at the page's far right (a part with its own says it itself).
function K.PartNote(p, text)
	local t = K.Text(p, O.font.say, text, 0, 0, WHITE, A.headNote)
	t:ClearAllPoints()
	t:SetPoint("RIGHT", p, "TOPLEFT", P(O.wide), -P(O.parts.note))
	return t
end
