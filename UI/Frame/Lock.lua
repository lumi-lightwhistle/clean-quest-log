-- Clean Quest Log: the lock beside the cog (shut whenever the window opens). While it is open the title strip moves
-- the window (UI/Frame/Window.lua). The window's size is Map mode's own (Core/Layout/MapMode.lua): nothing resizes it.
local _, ns = ...
local L = ns.Layout
local F = ns.F

----------------------------------------
-- The lock
----------------------------------------
function ns.Unlocked()
	return F.unlocked == true
end

local function lockTip(self)
	if ns.Unlocked() then
		ns.Tip(self, "Unlocked", { { key = "Drag the title to move the window. Click to lock.", dim = true } })
	else
		ns.Tip(self, "Locked", { { key = "Click to move the window.", dim = true } })
	end
end

function ns.SetUnlocked(on)
	on = on and true or false
	F.unlocked = on
	if not F.lock then
		return
	end
	ns.Media(F.lock.glyph, on and "GlyphUnlock" or "GlyphLock")
	F.lock.Light(on)
	if F.lock:IsMouseOver() then
		lockTip(F.lock)
	end
end

function ns.BuildLock()
	local f = ns.frame
	local lock = CreateFrame("Button", nil, f)
	F.lock = lock
	ns.PlaceBox(lock, f, L.lock)
	lock:SetScript("OnEnter", lockTip)
	lock:SetScript("OnLeave", GameTooltip_Hide)
	lock:SetScript("OnClick", function()
		ns.SetUnlocked(not ns.Unlocked())
	end)
	ns.HeadBox.TitleButton(lock, "GlyphLock", L.lock.glyph, "GlyphUnlock")
	f:HookScript("OnHide", function()
		ns.SetUnlocked(false) -- shut whenever the window opens again
	end)
	ns.SetUnlocked(false)
end
