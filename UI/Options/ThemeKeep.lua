-- Clean Quest Log: keeping a theme's changed colours (24 Dec 2026, docs/decisions/colours.md, "Save colours"): the buttons Save
-- colours and Back to defaults, on the Theme page and in Edit mode's boxes, and the question another theme asks while there are
-- colours that aren't saved. What is saved and what waits: Settings/Looks.lua.
local _, ns = ...
local L, C = ns.Layout, ns.C
local Logic = ns.Logic
local O, OC, A = L.opt, C.opt, C.optA
local K = ns.Opt
local P = K.P
local T = O.keep
local WHITE = C.white

K.DEFAULTS = "Back to defaults"

local function worn()
	return Logic.LookName(ns.Look())
end

-- A button's words and line: faint while there is nothing for it to do, in the accent's colour while it is lit.
local function dress(b, can, lit)
	b.can = can
	b.Dim(can and 1 or A.dim)
	b.Lit(lit, A.mid)
end

local function tip(b, title, fn)
	b:HookScript("OnEnter", function(self)
		K.Tip(self, title, fn())
	end)
	b:HookScript("OnLeave", K.Untip)
end

----------------------------------------
-- Save colours: lit while there is something to save; first: run before it (nil: nothing)
----------------------------------------
function K.SaveColours(parent, x, y, w, h, size, first)
	local b
	b = K.Button(parent, "Save colours", x, y, w, h, false, size, A.mid, function()
		if b.can then
			if first then
				first()
			end
			K.Kept()
			K.NoUndo()
			ns.SaveLook()
			b.said = true
			K.Refresh()
		end
	end)
	function b:Refresh()
		local can = ns.LookUnsaved()
		self.said = not can and self.said or nil
		self.text:SetText(self.said and "Saved" or "Save colours")
		dress(self, can, can)
	end
	b:HookScript("OnHide", function(self)
		self.said = nil
	end)
	tip(b, "Save colours", function()
		return b.can and "They stay with " .. worn() .. ", also after you try another theme" or "Nothing new to save in " .. worn()
	end)
	return K.Add(b, { label = "Save colours" })
end

----------------------------------------
-- Back to defaults: the worn theme's own colours again; asks first, as Reset all settings does
----------------------------------------
-- b: a button (K.Button); first: run before it (nil: nothing).
function K.Defaults(b, first)
	local function ask(on)
		b.asking = on
		pcall(on and b.RegisterEvent or b.UnregisterEvent, b, "GLOBAL_MOUSE_DOWN")
		b.text:SetText(on and "Click again to reset" or K.DEFAULTS)
	end
	b:SetScript("OnClick", function(self)
		if not self.can then
			return
		elseif not self.asking then
			ask(true)
			return
		end
		ask(false)
		if first then
			first()
		end
		K.Kept()
		K.Change({}, ns.ClearLook)
		K.Refresh()
	end)
	b:HookScript("OnHide", function()
		ask(false)
	end)
	b:SetScript("OnEvent", function(self)
		if not self:IsMouseOver() then
			ask(false)
		end
	end)
	function b:Refresh()
		dress(self, ns.LookChanged(ns.Look()), false)
	end
	tip(b, K.DEFAULTS, function()
		return b.can and "Every colour as " .. worn() .. " comes" or worn() .. " has its own colours now"
	end)
	return K.Add(b, { label = K.DEFAULTS })
end

----------------------------------------
-- Another theme picked while there are colours that aren't saved: save them, let them go, or stay
----------------------------------------
local cover -- over the whole settings window, the question on it
local seen -- how much of it is there
local asked -- true till it is answered

local function build(parent)
	cover = K.Frame("Button", parent, O.edge, O.edge, O.w - 2 * O.edge, O.h - 2 * O.edge)
	cover.raise = 60
	K.Fill(cover, K.BLACK, T.shade)
	local function shut()
		if asked then
			asked = nil
			ns.TryLook() -- the log no longer shows the one asked about
			K.Still()
			seen:Go(0)
		end
	end
	cover:SetScript("OnClick", shut)
	cover:SetScript("OnHide", function(self)
		seen:Go(0, true)
		self:Hide()
		shut()
	end)
	local f = K.Frame("Frame", cover, T.x - O.edge, T.y - O.edge, T.w, T.h)
	f:EnableMouse(true)
	seen = ns.Spring(0, function()
		local k = seen.x
		cover:SetShown(k > 0 or seen.to > 0)
		cover:SetAlpha(k)
		f:SetPoint("TOPLEFT", P(T.x - O.edge), -P(T.y - O.edge + math.floor((1 - k) * O.turn.slide + 0.5)))
	end, 0.004, 1, parent)
	K.Ground(f)
	cover.title = K.Text(f, O.font.brand, "", T.pad, T.mid, OC.accent)
	K.Rule(f, O.edge, T.head, T.w - 2 * O.edge)
	cover.line = K.Text(f, O.font.label, "", T.pad, T.line, WHITE, A.text)
	cover.note = K.Text(f, O.font.note, "", T.pad, T.note, WHITE, A.mid)
	local y, x = T.h - T.pad - T.btnH, T.w - T.pad - T.save
	local function switch(save)
		return function()
			local key = cover.key
			K.NoUndo()
			if save then
				ns.SaveLook()
			end
			ns.SetLook(key)
			shut()
			K.Refresh()
		end
	end
	cover.save = K.Button(f, "Save and switch", x, y, T.save, T.btnH, true, O.font.back, 1, switch(true))
	cover.drop = K.Button(f, "Switch without saving", x - T.gap - T.drop, y, T.drop, T.btnH, false, O.font.back, A.mid, switch(false))
	cover.stay = K.Button(f, "Cancel", T.pad, y, T.stay, T.btnH, false, O.font.back, A.mid, shut)
	ns.LevelNew(cover)
end

-- Wears theme `key`, asking first when there is something to lose; parent: the settings window's full page.
function K.PickTheme(parent, key)
	if key == ns.Look() or not ns.LookUnsaved() then
		ns.SetLook(key)
		return
	end
	if not cover then
		build(parent)
	end
	cover.key = key
	cover.title:SetText("Switch to " .. Logic.LookName(key) .. "?")
	cover.line:SetText("Your new colours in " .. worn() .. " aren't saved")
	cover.note:SetText("Saved colours are back whenever you pick " .. worn() .. " again")
	asked = true
	seen:Go(1)
	seen.draw()
end

-- The question, while it waits for its answer (nil: none does).
function K.ThemeAsked()
	return asked and cover or nil
end
