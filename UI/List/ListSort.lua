-- Clean Quest Log: the list header's sort button (round 54, 23 Dec 2026, docs/decisions/list-sort.md), between your zone's pin
-- and the fold button: a click opens the panel to sort the list from (SortPanel.lua), a right-click puts it back as
-- it came. Lit gold, as the pin, while you sort it another way. How it is drawn: A.Square (UI/Header/HeadBox.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.ListKit
local A = ns.HeadBox
local U = ns.U

local COMES = "Zones first, ready last" -- how the list comes (Settings/Sorting.lua)

----------------------------------------
-- The button
----------------------------------------
local function paint(b, fresh)
	if A.PaintSquare(b, ns.SortChanged(), fresh) then
		A.PaintIcon(b, b.icon)
	end
end

-- None while its panel is open: it would lie over it.
local function tip(b)
	if F.sortPanel and F.sortPanel:IsShown() then
		return
	end
	local on = ns.SortChanged()
	local game = ns.Setting("sortGroups") == "game" and ns.Setting("sortQuests") == "easy" and ns.Setting("sortReady") ~= "top"
	ns.Tip(b, "Sort the list", { { key = "Now", value = not on and COMES or game and "The game's order" or "Your order" },
		on and { key = "Right-click", value = COMES } or nil })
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
	ns.Press(b, paint, tip)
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

-- Lit or dim as you sort the list now, the open panel's marks with it (ns.RenderToolbar, after every list draw).
function ns.PaintSortButton()
	if F.sortButton then
		paint(F.sortButton)
		K.FillSortPanel()
	end
end
