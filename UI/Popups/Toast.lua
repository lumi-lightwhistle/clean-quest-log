-- Clean Quest Log: the toast over the window, built by ns.BuildFrame; ns.Toast shows a message.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U

----------------------------------------
-- Toast: centred over the window, 27 above its top, Friz (reading size), gold; fades in 0.35 s, holds 2.6 s, out.
----------------------------------------
function ns.BuildToast(f)
	local t = CreateFrame("Frame", nil, f)
	F.toast = t
	t:SetSize(U(L.toast.w), U(L.toast.h))
	t:SetPoint("TOP", f, "TOP", 0, -U(L.toast.y))
	t:EnableMouse(false)
	t.text = ns.Text(t, L.toast.font, C.gold)
	t.text:SetJustifyH("CENTER")
	t.text:SetPoint("TOP", t, "TOP", 0, 0)
	t:SetAlpha(0)
	t:Hide()
	local fade
	fade = ns.Guard("toast", function(self, dt)
		self.age = (self.age or 0) + dt
		local a = self.age
		local alpha
		if a < 0.35 then
			alpha = a / 0.35
		elseif a < 0.35 + 2.6 then
			alpha = 1
		elseif a < 0.35 + 2.6 + 0.35 then
			alpha = 1 - (a - 2.95) / 0.35
		else
			self:Hide()
			alpha = 0
		end
		self:SetAlpha(alpha)
	end, function(self) -- after an error (ST1): this toast gone, the fade ready for the next
		self:Hide()
		self:SetScript("OnUpdate", fade)
	end)
	t:SetScript("OnUpdate", fade)
end

function ns.Toast(msg)
	local t = F.toast
	if not t then
		return
	end
	t.text:SetText(msg)
	t.age = (t:IsShown() and t:GetAlpha() > 0) and 0.35 or 0
	t:Show()
	ns.lastToast = msg
end
