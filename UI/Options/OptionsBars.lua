-- Clean Quest Log: the settings window's top bar (the page's name and note, the close box, the teal rim light) and its
-- foot (Reset to defaults, which asks once, and Done), as Clean Quest Tracker draws them, and the switch at the side
-- column's foot. UI/Options/OptionsWindow.lua builds them once, with the window.
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt

local reset, asking
local WHITE, BLACK = C.white, { 0, 0, 0 }

----------------------------------------
-- The top bar, the foot
----------------------------------------
function K.Button(parent, label, primary, onClick)
	local B = O.btn
	local b = CreateFrame("Button", nil, parent)
	local c = primary and OC.accent or WHITE
	b.text = K.Text(b, O.font.btn, primary and 1 or A.btnText, c)
	b.text:SetPoint("CENTER")
	b.text:SetText(label)
	b:SetSize(U(math.max(B.min, math.ceil(b.text:GetStringWidth() / L.k) + 2 * B.pad)), U(B.h))
	local fill = K.Solid(b, "BACKGROUND", OC.btn, A.btnFill)
	fill:SetAllPoints()
	local rest, hot = primary and A.hot or A.btnEdge, primary and A.doneHot or A.btnEdgeHot
	b.edges = K.Outline(b, c, rest)
	b:SetScript("OnEnter", function()
		fill:SetColorTexture(OC.btn[1], OC.btn[2], OC.btn[3], A.btnFillHot)
		K.Recolor(b.edges, c, hot)
	end)
	b:SetScript("OnLeave", function()
		fill:SetColorTexture(OC.btn[1], OC.btn[2], OC.btn[3], A.btnFill)
		K.Recolor(b.edges, c, rest)
	end)
	b:SetScript("OnClick", onClick)
	return b
end

-- Reset to defaults asks first: the button says "Click again to reset" until a second click, or a click elsewhere.
local function ask(on)
	asking = on
	if on then
		pcall(reset.RegisterEvent, reset, "GLOBAL_MOUSE_DOWN")
	else
		pcall(reset.UnregisterEvent, reset, "GLOBAL_MOUSE_DOWN")
	end
	local c = on and OC.accent or WHITE
	reset.text:SetText(on and "Click again to reset" or "Reset to defaults")
	reset.text:SetTextColor(c[1], c[2], c[3], on and 1 or A.btnText)
	K.Recolor(reset.edges, c, on and A.hot or A.btnEdge)
end

function K.BuildBars(panel)
	local bar = CreateFrame("Frame", nil, panel)
	bar:SetPoint("TOPLEFT", panel.side, "TOPRIGHT", 0, 0)
	bar:SetPoint("TOPRIGHT", -U(1), -U(1))
	bar:SetHeight(U(O.top))
	bar:EnableMouse(true)
	local rule = K.Solid(bar, "BORDER", OC.accent, A.rule)
	rule:SetPoint("BOTTOMLEFT")
	rule:SetPoint("BOTTOMRIGHT")
	rule:SetHeight(U(1))
	local rim = bar:CreateTexture(nil, "ARTWORK")
	rim:SetPoint("BOTTOMRIGHT")
	rim:SetPoint("BOTTOMLEFT", bar, "BOTTOM", -U(O.rim.from), 0)
	rim:SetHeight(U(1))
	K.Fade(rim, "HORIZONTAL", OC.teal, 0, A.rim)
	local title = K.Text(bar, O.font.title, OC.text)
	title:SetPoint("LEFT", U(O.pad), 0)
	local note = K.Text(bar, O.font.note, OC.label)
	note:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", U(O.titleNote.gap), U(O.titleNote.drop))
	local X = O.close
	local close = CreateFrame("Button", nil, bar)
	close:SetSize(U(X.size), U(X.size))
	close:SetPoint("RIGHT", -U(X.r), 0)
	K.Solid(close, "BACKGROUND", BLACK, A.closeFill):SetAllPoints()
	local edges = K.Outline(close, WHITE, A.closeEdge)
	local strokes = {}
	for _, angle in ipairs({ 45, -45 }) do
		local s = K.Solid(close, "ARTWORK", WHITE, A.stroke)
		s:SetSize(U(X.stroke), U(X.line))
		s:SetPoint("CENTER")
		s:SetRotation(math.rad(angle))
		strokes[#strokes + 1] = s
	end
	close:SetScript("OnEnter", function()
		K.Recolor(edges, OC.accent, A.hot)
		K.Recolor(strokes, OC.accent, 1)
	end)
	close:SetScript("OnLeave", function()
		K.Recolor(edges, WHITE, A.closeEdge)
		K.Recolor(strokes, WHITE, A.stroke)
	end)
	close:SetScript("OnClick", function()
		panel:Hide()
	end)

	local foot = CreateFrame("Frame", nil, panel)
	foot:SetPoint("BOTTOMLEFT", U(1), U(1))
	foot:SetPoint("BOTTOMRIGHT", -U(1), U(1))
	foot:SetHeight(U(O.foot - 1))
	K.Solid(foot, "BACKGROUND", OC.side, A.footFill):SetAllPoints()
	local footRule = K.Solid(foot, "BORDER", OC.accent, A.footRule)
	footRule:SetPoint("TOPLEFT")
	footRule:SetPoint("TOPRIGHT")
	footRule:SetHeight(U(1))
	reset = K.Button(foot, "Reset to defaults", false, function()
		if not asking then
			ask(true)
			return
		end
		ask(false)
		ns.ResetSettings() -- every setting, then the log and this window redrawn (ns.ApplyAllSettings)
		K.Refresh()
	end)
	reset:SetPoint("LEFT", U(O.btn.x), 0)
	panel.reset = reset
	reset:SetScript("OnHide", function()
		ask(false)
	end)
	reset:SetScript("OnEvent", function(self)
		if not self:IsMouseOver() then
			ask(false)
		end
	end)
	local done = K.Button(foot, "Done", true, function()
		panel:Hide()
	end)
	done:SetPoint("RIGHT", -U(O.btn.x), 0)
	return title, note
end

-- Show sections: the small switch at the side column's foot (db.showSections; redraw: the column's links after a flip, and on
-- each Refresh); Reset puts it back with the rest.
function K.SectionsSwitch(side, redraw)
	local N = O.nav
	local r = CreateFrame("Button", nil, side)
	r:SetPoint("BOTTOMLEFT")
	r:SetPoint("BOTTOMRIGHT", -U(1), 0)
	r:SetHeight(U(N.pin))
	local rule = K.Solid(r, "BORDER", OC.accent, A.pinRule)
	rule:SetPoint("TOPLEFT")
	rule:SetPoint("TOPRIGHT")
	rule:SetHeight(U(1))
	K.Solid(r, "HIGHLIGHT", WHITE, A.linkHover):SetAllPoints()
	local label = K.Text(r, O.font.pin, OC.note)
	label:SetPoint("LEFT", U(N.pinX), 0)
	label:SetText("Show sections")
	local sw = K.Pill(r, O.pinPill)
	sw:SetPoint("RIGHT", -U(N.pinR), 0)
	local function flip()
		ns.SetShowSections(not ns.ShowSections())
		r:Refresh()
	end
	r:SetScript("OnClick", flip)
	sw:SetScript("OnClick", flip)
	function r:Refresh()
		sw:SetOn(ns.ShowSections() and true or false)
		redraw()
	end
	K.controls[#K.controls + 1] = r
end
