-- Clean Quest Log: Edit mode's "All colours" (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): the kinds of thing that have a
-- colour of their own, each with what it is now, and its name when it isn't the theme's; a click opens its swatches in place. The
-- first is the quests', which have several each: a click opens the settings there. Pointing at one outlines what it is on, wherever
-- it is on screen.
local _, ns = ...
local L, C = ns.Layout, ns.C
local OC, A = C.opt, C.optA
local E, K = ns.Edit, ns.Opt
local B, G, S = L.edit.box, L.edit.all, L.edit.sw
local WHITE = C.white

local box
local rows = {} -- { p, frame parts }
local groups = {} -- { text, before = the row it stands over }

----------------------------------------
-- One kind
----------------------------------------
local function lay()
	local y = B.head + G.top
	for _, r in ipairs(rows) do
		local cap = groups[r.p.key]
		if cap then
			cap:SetPoint("LEFT", box, "TOPLEFT", K.P(B.x), -K.P(y + G.groupMid))
			y = y + G.group
		end
		local h = box.open == r and G.open or G.row
		K.Put(r, box, 2, y, B.w - 4, h)
		y = y + h
	end
	box.PlaceFoot(y + G.foot)
end

local function dress(r)
	local on = box.open == r
	r.band:SetShown(on)
	r.hot:SetShown(r.over and not on or false)
	r.says:SetShown(on or r.changed or false)
	K.Ink(r.label, WHITE, (on or r.over) and 1 or A.text)
	if r.swatches then
		r.swatches:SetShown(on)
	end
end

local function open(r)
	if r.p.opens then
		ns.OpenOptions("Theme", 2, "normal")
		return
	end
	local was = box.open
	box.open = was ~= r and r or nil
	if was then
		dress(was)
	end
	K.ShutWheel()
	if box.open and not r.swatches then
		r.swatches = E.Swatches(r, r.p, B.x - 3, G.swatch, r.says)
		ns.LevelNew(r.swatches)
	end
	dress(r)
	lay()
	K.Refresh()
	E.Fit() -- taller now
end

-- The quests': three kinds' names, and whether any is the player's own.
local QUESTS = { key = "quests", group = "Words", name = "Quest colours", opens = true }
local function quests()
	local own, rgb, changed = ns.LookWorn().own or {}, {}, false
	for i, kind in ipairs({ "hard", "normal", "easy" }) do
		rgb[i] = { ns.KindRGB(kind, 2) }
	end
	for key in pairs(own) do
		changed = changed or ns.Logic.OwnColor(key).kind ~= nil
	end
	return rgb, "Changed", not changed
end

local function row(p)
	local r = CreateFrame("Button", nil, box)
	r.p = p
	r.band = K.Fill(r, OC.accent, 0.14)
	r.hot = K.Fill(r, OC.accent, A.hot)
	local chip = K.Frame("Frame", r, B.x - 2, (G.row - S.chip) / 2, S.chip, S.chip)
	r.chip = E.Chip(chip, S.chip, S.chipEdge)
	r.label = K.Text(r, B.label, p.name, G.name - 2, G.row / 2, WHITE, A.text)
	r.says = K.RightWords(r, B.say, B.w - 27, G.row / 2, OC.accent, 1)
	r:SetScript("OnEnter", function(self)
		self.over = true
		dress(self)
	end)
	r:SetScript("OnLeave", function(self)
		self.over = nil
		dress(self)
	end)
	r:SetScript("OnClick", open)
	function r:Refresh() -- before its swatches', which say the one pointed at
		local rgb, name, first
		if p.opens then
			rgb, name, first = quests()
		else
			rgb, name, first = E.ColorNow(p)
		end
		self.chip.Fill(rgb)
		self.says:SetText(name)
		self.changed = not first
		dress(self)
	end
	return K.Add(r, { label = p.name })
end

-- The kind whose things are outlined now: the one pointed at, else the one that is open; nil: none, or the list is shut.
function E.KindShown()
	if not (box and box:IsShown()) then
		return nil
	end
	for _, r in ipairs(rows) do
		if r:IsMouseOver() then
			return r.p.key
		end
	end
	return box.open and box.open.p.key
end

----------------------------------------
-- The box
----------------------------------------
function E.BuildAll(parent)
	box = E.Shell(parent, "All colours")
	for i = 0, #ns.Logic.OWN_COLORS do
		local p = ns.Logic.OWN_COLORS[i] or QUESTS
		if not p.with then
			if p.group then
				groups[p.key] = K.Text(box, G.groups, p.group, B.x, 0, WHITE, A.cap)
			end
			rows[#rows + 1] = row(p)
		end
	end
	E.Foot(box, true, K.DEFAULTS, B.reset)
	K.Defaults(box.more, function()
		K.ShutWheel()
	end)
	K.Add(box.undo, { label = "Undo" })
	box.rows, box.specs, box.colours = rows, {}, true
	for _, r in ipairs(rows) do
		dress(r)
	end
	lay()
	return box
end
