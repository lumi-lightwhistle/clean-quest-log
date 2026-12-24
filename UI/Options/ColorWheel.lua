-- Clean Quest Log: the game's colour wheel, for a colour of the player's own (Edit mode, round 68; Settings > Theme, 24 Dec 2026;
-- docs/decisions/edit-mode.md, settings.md): the log follows it as it is turned; Cancel puts back what was there; all of it is one
-- change for Undo.
local _, ns = ...
local Logic = ns.Logic
local K = ns.Opt

----------------------------------------
-- The wheel, while it is ours
----------------------------------------
local wheel -- { p = whose colour (Logic.OwnColor), before = the settings as it opened, v = the colour it says, fn } while it is open for one of ours

local function wear(v)
	local w = wheel
	ns.SetOwnColor(w.p.key, v)
	K.Changed({}, w.before, w)
	K.Refresh()
end

local follow = CreateFrame("Frame") -- once a frame, however often the wheel says it moved
follow:Hide()
follow:SetScript("OnUpdate", ns.Guard("colour wheel", function(self)
	self:Hide()
	if wheel then
		wear(wheel.v)
	end
end))

-- What it was opened from is gone, or another colour is picked: the wheel goes, its colour stays. p: only if it is that one's.
function K.ShutWheel(p)
	local frame, was = rawget(_G, "ColorPickerFrame"), wheel
	if p and was and was.p ~= p then
		return
	end
	wheel = nil
	follow:Hide()
	if was and frame and frame:IsShown() and frame.swatchFunc == was.fn then
		frame:Hide()
	end
end

-- For p, which looks like `from` now.
function K.OpenWheel(p, from)
	local frame = rawget(_G, "ColorPickerFrame")
	if not (frame and frame.SetupColorPickerAndShow) then
		return
	end
	K.ShutWheel()
	K.Kept()
	local was = ns.LookWorn().own
	was = was and was[p.key]
	local me = { p = p, before = ns.SettingsNow({}) }
	function me.fn()
		local r, g, b = frame:GetColorRGB()
		if wheel ~= me or not me.v and Logic.HexOf({ r, g, b }) == Logic.HexOf(from) then
			return -- as it opens it says the colour it was given
		end
		me.v = Logic.HexOf({ r, g, b })
		follow:Show()
	end
	wheel = me
	frame:SetupColorPickerAndShow({ r = from[1], g = from[2], b = from[3], hasOpacity = false, swatchFunc = me.fn,
		cancelFunc = function()
			if wheel == me then
				follow:Hide()
				wear(was)
				wheel = nil
			end
		end })
end
