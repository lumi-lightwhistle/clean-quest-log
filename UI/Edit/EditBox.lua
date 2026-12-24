-- Clean Quest Log: how Edit mode's boxes are made (round 68, 24 Dec 2026, docs/decisions/edit-mode.md). Every one has the same
-- shape: the part's name, a grey line saying where it is seen, its colour, one or two settings, then Undo, which puts back what
-- the box was opened with, Save colours where there is a colour, and "More settings". What is in each: EditBoxes.lua; the list
-- of every colour: EditAll.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local E, K = ns.Edit, ns.Opt
local B, G = L.edit.box, L.edit.all
local P = K.P
local WHITE = C.white

----------------------------------------
-- The shell: its ground, its head, its foot
----------------------------------------
-- Words whose right edge is at x and middle at y.
local function rightText(parent, size, x, y, c, a)
	local fs = K.Text(parent, size, "", nil, nil, c, a)
	fs:ClearAllPoints()
	fs:SetPoint("RIGHT", parent, "TOPLEFT", P(x), -P(y))
	fs:SetJustifyH("RIGHT")
	return fs
end
E.RightText = rightText

function E.Shell(parent, title)
	local f = K.Frame("Frame", parent, 0, 0, B.w, B.head)
	f.raise = 40
	f:EnableMouse(true) -- the map under it takes no click or wheel
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function() end)
	f:Hide()
	K.Ground(f)
	f.title = K.Text(f, B.title, title, B.x, B.mid, OC.accent)
	K.Rule(f, O.edge, B.head - O.edge, B.w - 2 * O.edge)
	local x = K.Frame("Button", f, B.w - B.x - 11 - B.close / 2, B.mid - B.close / 2, B.close, B.close)
	x.words = K.Text(x, B.title, "x", nil, nil, WHITE, A.nav)
	x:SetScript("OnEnter", function(self)
		K.Ink(self.words, WHITE, 1)
	end)
	x:SetScript("OnLeave", function(self)
		K.Ink(self.words, WHITE, A.nav)
	end)
	x:SetScript("OnClick", function()
		E.Shut()
	end)
	f.shut = x
	return f
end

-- Undo, Save colours (colours: the box has some) and the other button, in a darker strip; f.PlaceFoot(y) puts its line at y and
-- says how high the box is.
function E.Foot(f, colours, text, w, click)
	local e = O.edge
	local foot = K.Frame("Frame", f, e, 0, B.w - 2 * e, B.foot - e)
	K.Fill(foot, OC.side, 1)
	K.Line(foot, 0, 0, B.w - 2 * e, OC.sideLine)
	local y = (B.foot - B.btnH) / 2
	f.undo = K.Button(foot, "Undo", B.x - 1 - e, y, B.undo, B.btnH, false, B.btn, A.mid, function()
		f.Undo()
	end)
	if colours then
		f.save = K.SaveColours(foot, B.x - 1 - e + B.undo + B.between, y, B.save, B.btnH, B.btn, function()
			E.ShutWheel()
		end)
		f.save.tipUnder = true -- the colours are over it
	end
	f.more = K.Button(foot, text, B.w - 14 - w - e, y, w, B.btnH, false, B.btn, 1, click)
	f.more.tipUnder = true
	K.Ink(f.more.text, OC.accent, 1)
	K.Recolor(f.more.edges, WHITE, A.edge)
	function f.PlaceFoot(at)
		K.Put(foot, f, e, at, B.w - 2 * e, B.foot - e)
		f.h = at + B.foot
		f:SetHeight(P(f.h))
	end
end

----------------------------------------
-- What Undo puts back: the theme's changes and each setting of the box, as they were when it was opened
----------------------------------------
local function copyChanges()
	local o = ns.LookChanges()
	return o and ns.Logic.LookWith(o) or nil
end

local function alike(a, b)
	local key = ns.Look()
	return ns.Logic.SameLook(ns.Logic.LookPicks(key, a), ns.Logic.LookPicks(key, b))
end

-- specs: the box's settings; colours: whether it has any.
function E.Remember(f, specs, colours)
	f.was = { look = ns.Look(), changes = copyChanges() }
	for i, spec in ipairs(specs) do
		f.was[i] = K.Value(spec)
	end
	local function changed()
		if colours and (f.was.look ~= ns.Look() or not alike(f.was.changes, ns.LookChanges())) then
			return true
		end
		for i, spec in ipairs(specs) do
			if K.Value(spec) ~= f.was[i] then
				return true
			end
		end
		return false
	end
	function f.Undo()
		E.ShutWheel()
		K.Kept()
		if colours then
			if f.was.look ~= ns.Look() then
				ns.SetLook(f.was.look)
			end
			ns.SetLookChanges(f.was.changes)
		end
		for i, spec in ipairs(specs) do
			if K.Value(spec) ~= f.was[i] then
				K.Pick(spec, f.was[i])
			end
		end
		K.Refresh()
	end
	function f.undo:Refresh()
		self.can = changed()
		self:SetAlpha(self.can and 1 or A.dim)
	end
end

----------------------------------------
-- A box from its definition (E.BOXES)
----------------------------------------
-- A setting's row: its name on the left, its control on the right (E.Control's).
-- A long one's (spec.under) goes under its name. Returns how high it is.
local function setting(f, y, spec)
	local h = spec.under and 2 * B.row - 4 or B.row
	local r = K.Row(f, { peek = f.def.peek }, y, B.w, h)
	r.label = K.Text(r, B.label, spec.label, B.x, B.row / 2, WHITE, A.text)
	spec.control(r, spec, B.w - B.r, h - B.row / 2)
	if spec.o then -- what a choice means is said as it is pointed at
		for i, b in ipairs(r.segs) do
			local means = spec.o[i][3]
			if means then
				b:HookScript("OnEnter", function(self)
					K.Tip(self, spec.o[i][2], means)
				end)
				b:HookScript("OnLeave", GameTooltip_Hide)
			end
		end
	end
	return h
end

-- A part with a line of its own: its name, what is picked on the right, then what to pick from under them.
local function section(f, y, label)
	K.Text(f, B.label, label, B.x, y + B.name, WHITE, A.text)
	return rightText(f, B.picked, B.w - 27, y + B.name, OC.accent, 1)
end

-- Up to four in one row, more in rows of three, up to the right with the rows' names (def.sides) before them. def.w, def.h: each
-- one's size, when it isn't the usual. Returns how much higher they are than one row of the usual.
local function pictures(f, y, def)
	local says = section(f, y, def.label)
	local T, list, many = O.list, {}, #def.choices
	local per = many <= 4 and many or 3
	local w = def.w or math.min(T.w, math.floor((B.w - 2 * B.x - (per - 1) * T.gap) / per))
	local h = def.h or T.h
	local x = def.sides and B.w - B.x - per * w - (per - 1) * T.gap or B.x
	for i, c in ipairs(def.choices) do
		local across, down = (i - 1) % per, math.floor((i - 1) / per)
		local top = y + B.swatch + down * (h + T.gap)
		if def.sides and across == 0 then
			K.Text(f, B.label, def.sides[down + 1], B.x, top + h / 2, WHITE, A.mid)
		end
		list[i] = K.Tile(f, def, c[1], c[2], x + across * (w + T.gap), top, w, h)
		def.paint(list[i], c[1], w, h)
	end
	local g = K.Tiles(f, def, list)
	local draw = g.Refresh
	function g:Refresh()
		draw(self)
		for i, c in ipairs(def.choices) do
			if list[i].on then
				says:SetText(c[2])
			end
		end
	end
	return math.ceil(many / per) * (h + T.gap) - T.h - T.gap
end

function E.BuildBox(parent, def)
	local f = E.Shell(parent, def.name)
	f.def, f.specs = def, {}
	if def.peek then
		K.Peeks(f, def.peek)
	end
	K.Text(f, B.say, def.note, B.x, B.note, WHITE, A.seg)
	local y = B.colour
	for _, key in ipairs(def.colours or {}) do
		local p = ns.Logic.OwnColor(key)
		local says = section(f, y, p.with and p.name or "Colour")
		E.Swatches(f, p, B.x - 1, y + B.swatch, says)
		y = y + B.colour
	end
	if def.tiles then
		f.specs[1] = def.tiles
		y = y + B.tiles + B.swatch + pictures(f, y, def.tiles)
	end
	y = y - B.pad - 1 -- the line under the colours, or under the grey line
	if def.rows then
		K.Line(f, O.edge, y, B.w - 2 * O.edge, OC.sideLine)
		y = y + O.edge + B.pad
		for _, spec in ipairs(def.rows) do
			if spec.group then
				K.Text(f, G.groups, spec.group, B.x, y + G.groupMid, WHITE, A.cap)
				y = y + G.group
			end
			f.specs[#f.specs + 1] = spec
			y = y + setting(f, y, spec)
		end
		y = y - 2 + B.pad
	end
	E.Foot(f, def.colours, "More settings \226\128\186", B.more, function()
		ns.OpenOptions(def.page, def.tab)
	end)
	f.PlaceFoot(y)
	K.Add(f.undo, { label = "Undo" })
	return f
end
