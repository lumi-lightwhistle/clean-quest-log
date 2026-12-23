-- Clean Quest Log: the settings window's parts, drawn as Clean Quest Tracker draws its own (its UI/Options.lua): the
-- drawing helpers, the section labels, the rows (a switch, a slider, a choice, a boxed note) and the greyed state. The
-- window (UI/Options/OptionsWindow.lua) builds its pages (UI/Options/OptionsPages.lua) with these, on first use.
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U

local K = {}
ns.Opt = K
K.controls = {} -- every built row with a Refresh: all are redrawn after any change (a gate reads other settings)
K.pageW = O.w - O.side - 2 * O.pad - O.bar

local W8 = "Interface\\Buttons\\WHITE8X8"
local CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local BLACK, WHITE = { 0, 0, 0 }, C.white

----------------------------------------
-- Drawing helpers
----------------------------------------
function K.Solid(parent, layer, c, a, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	t:SetColorTexture(c[1], c[2], c[3], a or 1)
	return t
end
local solid = K.Solid

-- A colour fading from alpha a to alpha b across a texture ("HORIZONTAL": left to right; "VERTICAL": bottom to top);
-- the average on a client without gradients.
function K.Fade(t, dir, c, a, b)
	t:SetTexture(W8)
	if not ns.Gradient(t, dir, c[1], c[2], c[3], a, c[1], c[2], c[3], b) then
		local mid = (a + b) / 2
		t:SetColorTexture(c[1], c[2], c[3], mid)
	end
end

-- A one-unit line inside a frame's edges; returns the four.
function K.Outline(frame, c, a, layer, w)
	local e, W = {}, U(w or 1)
	for i = 1, 4 do
		e[i] = solid(frame, layer or "BORDER", c, a)
	end
	e[1]:SetPoint("TOPLEFT") e[1]:SetPoint("TOPRIGHT") e[1]:SetHeight(W)
	e[2]:SetPoint("BOTTOMLEFT") e[2]:SetPoint("BOTTOMRIGHT") e[2]:SetHeight(W)
	e[3]:SetPoint("TOPLEFT") e[3]:SetPoint("BOTTOMLEFT") e[3]:SetWidth(W)
	e[4]:SetPoint("TOPRIGHT") e[4]:SetPoint("BOTTOMRIGHT") e[4]:SetWidth(W)
	return e
end

function K.Recolor(edges, c, a)
	for _, t in ipairs(edges) do
		t:SetColorTexture(c[1], c[2], c[3], a)
	end
end

-- Clips a texture to a circle (the switch's ends and knob, the slider's knob).
function K.Round(t, owner)
	pcall(function()
		local m = owner:CreateMaskTexture()
		m:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
	end)
end

-- Friz at `size`, white (or c) at alpha a; wrap: wraps at its width.
function K.Text(parent, size, a, c, wrap)
	local fs = ns.Text(parent, size, nil, nil, "OVERLAY")
	c = c or WHITE
	fs:SetTextColor(c[1], c[2], c[3], a or 1)
	fs:SetWordWrap(wrap and true or false)
	return fs
end

-- The game's tooltip centred over a part, the words wrapped (a greyed row says what it needs).
function K.Tip(owner, text)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(text, 1, 1, 1, 1, true)
	GameTooltip:Show()
end

function K.Light(key, bare)
	if ns.OptionsLight then
		ns.OptionsLight(key, bare)
	end
end

function K.Refresh()
	for _, r in ipairs(K.controls) do
		r:Refresh()
	end
end

-- A frame's height in units.
function K.UnitsH(fs)
	return math.ceil(fs:GetStringHeight() / L.k)
end

----------------------------------------
-- Sections and rows: a section label, then its rows in one bordered list, shaded in turn. page.y runs down in units.
-- Hovering a row, or any part of it, edges it in bronze and lights the part of the log it changes (K.Light).
-- part: the section belongs to the one before it: no link of its own in the side column.
----------------------------------------
function K.Group(page, title, side, part)
	if page.y > 4 then
		page.y = page.y + O.groupLabel.gap
	end
	if title and title ~= "" then
		if not part then
			page.sections[#page.sections + 1] = { title = title, offset = page.y }
		end
		local label = K.Text(page, O.font.small, OC.label)
		label:SetPoint("TOPLEFT", U(O.groupLabel.x), -U(page.y))
		label:SetText(title:upper())
		if side then
			local note = K.Text(page, O.font.small, OC.label)
			note:SetPoint("TOPRIGHT", page, "TOPLEFT", U(K.pageW - O.groupLabel.x), -U(page.y))
			note:SetJustifyH("RIGHT")
			if type(side) == "function" then -- one that changes (the Colours page's "Began as ...")
				note:SetTextColor(OC.accent[1], OC.accent[2], OC.accent[3], A.sideNote)
				K.controls[#K.controls + 1] = { Refresh = function()
					note:SetText(side())
				end }
			else
				note:SetText(side)
			end
		end
		page.y = page.y + O.groupLabel.h
	end
	page.list, page.rowIndex = nil, 0
end

function K.CloseList(page)
	if page.list then
		page.list:SetHeight(U(page.y - page.list.top))
	end
end

local function listOf(page)
	if not page.list then
		local list = CreateFrame("Frame", nil, page)
		list:SetPoint("TOPLEFT", 0, -U(page.y))
		list:SetWidth(U(K.pageW))
		local border = CreateFrame("Frame", nil, page) -- over the rows, which would cover it
		border.raise = 10
		border:SetAllPoints(list)
		border:SetFrameLevel(list:GetFrameLevel() + 10)
		K.Outline(border, WHITE, A.list, "OVERLAY")
		list.top = page.y
		page.list = list
	end
	return page.list
end

function K.Row(page, spec, h)
	local list = listOf(page)
	page.rowIndex = page.rowIndex + 1
	local r = CreateFrame("Button", nil, list)
	r:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -U(page.y))
	r:SetSize(U(K.pageW), U(h))
	solid(r, "BACKGROUND", BLACK, page.rowIndex % 2 == 1 and A.row1 or A.row2):SetAllPoints()
	r.tint = solid(r, "BACKGROUND", OC.accent, A.tint, 1)
	r.tint:SetAllPoints()
	r.edge = solid(r, "ARTWORK", OC.accent, A.rowEdge)
	r.edge:SetPoint("TOPLEFT")
	r.edge:SetPoint("BOTTOMLEFT")
	r.edge:SetWidth(U(O.row.edge))
	r.tint:Hide()
	r.edge:Hide()
	function r.Enter()
		r.tint:Show()
		r.edge:Show()
		K.Light(spec.light, spec.bare)
	end
	function r.Leave()
		if r:IsMouseOver() then
			return
		end
		r.tint:Hide()
		r.edge:Hide()
		K.Light(nil)
	end
	r:SetScript("OnEnter", r.Enter)
	r:SetScript("OnLeave", r.Leave)
	r.page, r.top, r.spec = page, page.y, spec
	page.y = page.y + h
	K.CloseList(page)
	return r
end

function K.PassHover(r, part)
	part:HookScript("OnEnter", r.Enter)
	part:HookScript("OnLeave", r.Leave)
end

-- The label and its note on the left, `w` wide at most; a row whose words wrap past its height grows (and the rows
-- after it move down). Returns the note's font string.
function K.Labels(page, r, spec, w)
	local R = O.row
	local note
	local title = K.Text(r, O.font.label, OC.text, nil, true)
	title:SetPoint("TOPLEFT", U(R.padX), -U(spec.note and R.noteT or R.labelT))
	title:SetWidth(U(w))
	title:SetText(spec.label)
	local need = R.noteT + K.UnitsH(title) + R.noteT
	if spec.note then
		note = K.Text(r, O.font.note, OC.note, nil, true)
		note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -U(R.noteGap))
		note:SetWidth(U(w))
		note:SetText(spec.note)
		need = need + R.noteGap + K.UnitsH(note)
	end
	local extra = need - r:GetHeight() / L.k
	if extra > 0 then
		r:SetHeight(r:GetHeight() + U(extra))
		page.y = page.y + extra
		K.CloseList(page)
	end
	return note
end

function K.RowH(spec)
	return spec.note and O.row.note or O.row.h
end

----------------------------------------
-- The greyed state: a row whose spec.gate says no, or that needs Questie (spec.questie) without it, is dimmed, takes
-- no clicks, and names what it needs in a tooltip (spec.needs); hovering it still lights its part of the log.
----------------------------------------
function K.Enabled(spec)
	if spec.questie and not ns.Questie.Loaded() then
		return false
	end
	return not spec.gate or spec.gate() and true or false
end

local function gate(r, spec)
	local blocker = CreateFrame("Frame", nil, r)
	blocker.raise = 30
	blocker:SetAllPoints()
	blocker:SetFrameLevel(r:GetFrameLevel() + 30)
	blocker:EnableMouse(true)
	blocker:Hide()
	blocker:SetScript("OnEnter", function(self)
		r.Enter()
		K.Tip(self, spec.needs)
	end)
	blocker:SetScript("OnLeave", function()
		GameTooltip_Hide()
		r.Leave()
	end)
	r.blocker = blocker
	local refresh = r.Refresh
	function r:Refresh()
		refresh(self)
		local on = K.Enabled(spec)
		self:SetAlpha(on and 1 or A.off)
		blocker:SetShown(not on)
	end
end

-- Adds one spec to a page; a row joins K.controls (and its gate, when it has one).
function K.Build(page, spec)
	if spec.kind == "inset" then
		K.Inset(page, spec)
		return
	end
	local r = K.BUILD[spec.kind](page, spec)
	if spec.gate or spec.questie then
		gate(r, spec)
	end
	K.controls[#K.controls + 1] = r
	return r
end
