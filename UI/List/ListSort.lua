-- Clean Quest Log: the list header's sort button (round 54, 23 Dec 2026, docs/decisions/list-sort.md), between your zone's pin
-- and the fold button: a click opens the panel to sort the list from (SortPanel.lua), a right-click puts it back in the
-- game's order. Lit gold, as the pin, while the list is sorted. How it is drawn: K.HeadSquare (HereArt.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.ListKit
local U = ns.U

----------------------------------------
-- The button
----------------------------------------
local function paint(b, fresh)
	if K.PaintHeadSquare(b, ns.Sorting() ~= nil, fresh) then
		K.PaintHeadIcon(b, b.icon)
	end
end

-- None while its panel is open: it would lie over it.
local function tip(b)
	if F.sortPanel and F.sortPanel:IsShown() then
		return
	end
	local on = ns.Sorting() ~= nil
	ns.Tip(b, "Sort the list", { { key = "Now", value = on and "Your order" or "The game's order" },
		on and { key = "Right-click", value = "The game's order" } or nil })
end

-- A child of the All tab, as the pin (ns.BuildHereSwitch), after it: it moves, fades and hides with the tabs.
function ns.BuildSortButton()
	local b = CreateFrame("Button", nil, F.all)
	F.sortButton = b
	K.HeadSquare(b)
	b:SetPoint("LEFT", F.hereSwitch, "RIGHT", U(L.listHead.foldGap), 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.icon, "SortIcon")
	b.icon:SetSize(U(L.sort.icon), U(L.sort.icon))
	b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	K.HoverHeadSquare(b, paint, tip)
	b:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			ns.ClearSorting()
			ns.RefreshOptions()
			tip(self)
		else
			GameTooltip:Hide()
			K.ToggleSortPanel()
		end
	end)
	ns.Paint(function()
		paint(b, true)
	end)
end

-- Lit or dim as the list is sorted now, the open panel's marks with it (ns.RenderToolbar, after every list draw).
function ns.PaintSortButton()
	if F.sortButton then
		paint(F.sortButton)
		K.FillSortPanel()
	end
end
