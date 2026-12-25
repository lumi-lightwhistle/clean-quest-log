-- Clean Quest Log: what the quest page is made of, said by the page itself to Edit mode (UI/Edit/EditParts.lua: `add`;
-- docs/decisions/edit-mode.md): its rewards and the plate they are pinned on, its headings, the names in it that can be clicked, the
-- paper. Who builds a block another way changes what is said of it here.
local _, ns = ...
local L, F = ns.Layout, ns.F

----------------------------------------
-- Its parts for Edit mode
----------------------------------------
local function rewards(B, pane, add)
	for i, g in ipairs(B.groups) do
		if g.back[5]:IsVisible() then -- its nine pieces (ns.Round): from the first corner to the last
			add("choose", i, pane, g.back[1], g.back[9])
		end
	end
	local first, last
	for _, m in ipairs(B.medals) do
		if m:IsVisible() then
			first, last = first or m, m
		end
	end
	if first then -- the XP's ring to the last one's figure
		add("medals", "row", pane, first, last.text, "medal")
	end
end

-- A line of words, as long as they are (their box is as wide as the page).
local function words(id, t, line, add)
	if t:IsVisible() then
		local it = add("page", id, "page", t, nil, line)
		it.ink, it.wide = true, math.min(t:GetStringWidth(), t:GetWidth())
	end
end

function ns.PageParts(add)
	local B, pin = F.pageBlocks, F.rwPin
	if pin and pin:IsVisible() then
		rewards(pin.B, nil, add)
		add(false, "plate", nil, pin)
	end
	rewards(B, "page", add)
	for _, key in ipairs({ "metaBtn", "giverBtn" }) do
		if B[key]:IsVisible() then
			add("page", key, "page", B[key]).ink = true
		end
	end
	words("title", B.title, nil, add)
	for i, t in ipairs(B.heads) do
		words("head" .. i, t, "page", add)
	end
	local paper = add("page", "paper", nil, F.page)
	paper.ink, paper.own = true, true -- the colour is not on it
end

-- The frame its text is cut to, how high its fade is now at the top (it has none) and at the foot, and how far down it starts (units).
function ns.PagePane()
	return F.pageArea, 0, F.pageFadeFrame:IsShown() and L.ps.fade or 0, 0
end
