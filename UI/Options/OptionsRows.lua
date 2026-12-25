-- Clean Quest Log: what a settings page is made of (round 82, 25 Dec 2026, docs/decisions/settings.md), one under the other from its top,
-- each from where the last ended (p.y): the page's name and what it is; a setting, its name and what it is on the left and its control at
-- the right, or under them; a group's name. What a setting changes stays bright on the log while it is pointed at (`light`:
-- OptionsDark.lua). Sizes: L.opt (Core/Layout/Settings.lua).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local S, WIDE = O.set, O.page.w

----------------------------------------
-- The page's name, a group's
----------------------------------------
-- Returns the words' lines.
function K.Title(p, name, words)
	local T = O.title
	K.Text(p, O.font.title, name, 0, T.h / 2, OC.title)
	local lines, foot = K.Lines(p, O.font.sub, words, 0, T.h + T.gap, T.line, WIDE + T.more, OC.soft)
	p.y = foot + T.under
	return lines
end

-- Words at p's right end, their middle at y.
function K.RightWords(p, size, text, y, c)
	local t = K.Text(p, size, text, 0, y, c)
	t:ClearAllPoints()
	t:SetPoint("RIGHT", p, "TOPLEFT", P(WIDE), -P(y) - ns.U(O.ink * size))
	return t
end

-- What the next lines are, and `more` at the right; `under` them.
function K.Head(p, name, more, under)
	local y = p.y + S.name / 2
	K.Text(p, O.font.head, name, 0, y, OC.name)
	if more then
		K.RightWords(p, O.font.say, more, y, OC.soft)
	end
	p.y = p.y + S.name + under
end

-- The same small, with a thin line over it.
function K.Group(p, name, more)
	local G = O.group
	K.Put(K.Solid(p, "BORDER", OC.line), p, 0, p.y + G.over, WIDE, 1)
	local y = p.y + G.over + 1 + G.down + G.name / 2
	K.Text(p, O.font.say, name, 0, y, OC.dim)
	if more then
		K.RightWords(p, O.font.say, more, y, OC.soft)
	end
	p.y = y + G.name / 2 + G.under
end

-- Words `t` of a page lead to another page.
function K.Leads(p, t, page)
	local b = CreateFrame("Button", nil, p)
	b:SetAllPoints(t)
	local hot
	hot = K.Hot(b, function()
		K.InkBetween(t, OC.soft, OC.gold, hot.x)
	end)
	b:SetScript("OnClick", function()
		ns.OpenOptions(page)
	end)
	return b
end

-- A page whose settings all need something that isn't there: what, by a gold line; all that is put on it after that is faint.
function K.Needs(p, words)
	local N = O.needs
	local top = p.y - N.up
	local _, foot = K.Lines(p, O.font.sub, words, N.x, top + N.pad, N.line, WIDE - N.x, OC.need)
	K.Put(K.Solid(p, "ARTWORK", OC.gold), p, 0, top, N.bar, foot + N.pad - top)
	p.y, p.faint = foot + N.pad + N.under, N.dim
end

-- draw(snap) whenever something changes while `parent` is on show (K.Refresh).
function K.Live(parent, label, draw)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(1, 1)
	r:SetPoint("TOPLEFT")
	function r:Refresh(snap)
		draw(snap)
	end
	return K.Add(r, { label = label })
end

-- Two or more groups of rows in one place, their names over them to pick from: { { name, build(leaf) } ... }, number `now` on show.
function K.Tabs(p, list, now)
	local T, G = O.tabs, OC.tab
	local w, tabs = WIDE / #list, {}
	local line = K.Put(K.Solid(p, "BACKGROUND", G.line), p, 0, p.y + T.h - 1, WIDE, 1)
	local function show(n, snap)
		now = n
		for i, t in ipairs(tabs) do
			t.Dress(i == n)
			t.Turn(i == n, snap)
		end
		K.Refresh()
	end
	for i, d in ipairs(list) do
		local b = K.Frame("Button", p, (i - 1) * w, p.y, w, T.h)
		local ground = K.Fill(b, G.off, 1, "BACKGROUND", 1)
		ground:SetPoint("BOTTOMRIGHT", 0, P(1))
		local lit = K.Fill(b, G.on, 1, "BACKGROUND", 2)
		local rim = K.Edge(b, G.line, 1, 1, 0, "BORDER")
		rim[2]:SetColorTexture(G.on[1], G.on[2], G.on[3], 1) -- open at its foot
		local label, hot = K.Text(b, O.font.seg, d[1]), nil
		local on
		local function draw()
			lit:SetShown(on)
			for _, t in ipairs(rim) do
				t:SetShown(on)
			end
			K.InkBetween(label, OC.dim, OC.title, on and 1 or hot.x)
		end
		hot = K.Hot(b, draw)
		function b.Dress(is)
			on = is
			draw()
		end
		local function go()
			show(i)
		end
		K.Presses(b, go, go)
		local leaf = K.Frame("Frame", p, 0, p.y + T.h + T.under, WIDE, 1)
		leaf.y, leaf.name = 0, d[1]
		d[2](leaf)
		b.leaf, b.Turn, tabs[i] = leaf, K.Turns(leaf, p, p.y + T.h + T.under), b
	end
	p.tabs, p.tabLine = tabs, line
	show(now, true)
end

----------------------------------------
-- A setting
----------------------------------------
-- A band `h` high at p.y, lit `out` past it: r, with r.x, r.y what is in it starts at.
function K.Band(p, h, light)
	local out = S.out
	local r = K.Frame("Frame", p, -out[1], p.y - out[3], WIDE + out[1] + out[2], h + 2 * out[3])
	r.w, r.h, r.x, r.y, r.right = WIDE + out[1] + out[2], h + 2 * out[3], out[1], out[3], out[1] + WIDE
	r.faint, r.deep = p.faint, (O.page.y + p.y + h / 2) / O.h -- (deep: how far down the panel it is, a share of it)
	K.Points(r, light)
	return r
end

-- Its name (`size`: of its words) and its note, w wide, from y down r; returns where they end. r.Say(ok): in place of the note what it needs, line for line ("\n"), while
-- it can't be used.
function K.Words(r, spec, y, w, size)
	r.label = K.Text(r, size or O.font.name, spec.label, r.x, y + S.name / 2, OC.name, r.faint)
	local foot = y + S.name
	if spec.note then
		r.note, foot = K.Lines(r, O.font.say, spec.note, r.x, foot + S.gap, S.say, w, OC.soft)
		local said = {}
		for i, t in ipairs(r.note) do
			said[i] = t:GetText()
			t:SetAlpha(r.faint or 1)
		end
		function r.Say(ok)
			local needs = ((spec.needs or "") .. "\n"):gmatch("(.-)\n")
			for i, t in ipairs(r.note) do
				t:SetText(ok and said[i] or not ok and needs() or "")
			end
		end
	end
	return foot
end

local function noteLines(p, spec, w)
	return spec.note and S.gap + S.say * #K.Wrap(p, O.font.say, spec.note, w) or 0
end

-- One of a faint page's: it can't be used, and shows what there is without what it needs.
local function specOf(p, one)
	local spec = K.Spec(one)
	if p.faint then
		spec.gate = function()
			return false
		end
	end
	return spec
end

-- one: what K.Spec takes. How wide its note may be, how high the row is at the least, what is under it: D (nil: as every setting).
function K.Setting(p, one, light, D)
	D = D or S
	local spec, w = specOf(p, one), D.note or S.note
	local tall = S.name + noteLines(p, spec, w)
	local h = math.max(tall, D.least or S.least)
	local r = K.Band(p, h, light)
	K.Words(r, spec, r.y + (h - tall) / 2, w, D.font)
	p.y = p.y + h + (D.under or S.under)
	return K[spec.max and "Slider" or "Toggle"](r, spec, r.right, r.y + h / 2), r
end

-- A choice of words, under its name and note, as wide as the page; fit: each as wide as it needs.
function K.Block(p, one, light, fit)
	local spec = specOf(p, one)
	local tall = S.name + noteLines(p, spec, WIDE)
	local h = tall + S.below + O.seg.h
	local r = K.Band(p, h, light)
	K.Words(r, spec, r.y, WIDE)
	p.y = p.y + h + S.after
	return K.Choice(r, spec, r.x, r.y + tall + S.below, WIDE, nil, fit), r
end
