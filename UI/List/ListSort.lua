-- Clean Quest Log: the list header's sort button (round 54, 23 Dec 2026, docs/decisions/list-sort.md), between your zone's pin
-- and the fold button: a click opens the panel to sort the list from (SortPanel.lua), a right-click puts it back in the
-- game's order. Lit gold, as the pin, while the list is sorted. How it is drawn: A.Square (UI/Header/HeadBox.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.ListKit
local A = ns.HeadBox
local U = ns.U

----------------------------------------
-- The button
----------------------------------------
local function paint(b, fresh)
	if A.PaintSquare(b, ns.Sorting() ~= nil, fresh) then
		A.PaintIcon(b, b.icon)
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

-- Hung on the fold button's left, once; it stays while the search is open, as the pin.
function ns.BuildSortButton()
	local b = CreateFrame("Button", nil, F.listCtl)
	F.sortButton = b
	A.Square(b)
	b.right = true
	b:SetPoint("RIGHT", F.fold, "LEFT", -U(L.listHead.foldGap), 0)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.icon, "SortIcon")
	b.icon:SetSize(U(L.sort.icon), U(L.sort.icon))
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	A.Hover(b, paint, tip)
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
