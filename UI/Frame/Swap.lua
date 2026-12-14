-- Clean Quest Log: Swap, Blizzard's way of showing the picked quest (the user, 14 Dec 2026; the mock's panelHTML and
-- swapOpen, CQL-session-prompts/29-map-mode/site/mm.js): with Map mode's "Where the picked quest goes" on "swap" the
-- panel shows the list alone; picking a quest puts its page in the list's place (the whole box) and the header's row
-- gives way to a red Back button, which (or Esc) brings the list back. "split" (the default) is the list over the page.
-- Owns S.swapOpen (not saved); the boxes are Core/Layout/MapMode.lua's (L.SetSwap).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local shown -- the view PlaceSwap last showed (nil: split, as built)

----------------------------------------
-- The view
----------------------------------------
-- nil (split), "list" (swap, the list shows) or "page" (swap, the picked quest's page shows).
function ns.SwapView()
	if ns.MapSel() ~= "swap" then
		return nil
	end
	return ns.S.swapOpen and "page" or "list"
end

-- True while the quest's page stands in the list's place.
function ns.SwapOpen()
	return ns.S.swapOpen == true and ns.MapSel() == "swap"
end

-- Lays the panel out for the view; noDraw leaves the draws to the caller. True when laid out.
local function relayout(noDraw)
	if not (ns.frame and L.SetSwap(ns.SwapView(), ns.MapSplit())) then
		return false
	end
	ns.Relayout(noDraw)
	return true
end

----------------------------------------
-- Opening and going back
----------------------------------------
-- Swap: the page takes the list's place (a no-op in split or when it already shows). True when the panel moved.
function ns.OpenSwap(noDraw)
	if ns.MapSel() ~= "swap" or ns.S.swapOpen then
		return false
	end
	ns.S.swapOpen = true
	if F.search then
		F.search:ClearFocus() -- the search box goes under the Back button's row
	end
	return relayout(noDraw)
end

-- Back: the list again, the whole box.
function ns.SwapBack()
	if not ns.S.swapOpen then
		return
	end
	ns.S.swapOpen = false
	relayout()
end

-- A pick (a list click, OpenQuest, the row menu): selects the quest and, with swap, opens its page, in one draw.
function ns.PickQuest(id, force)
	local moved = ns.OpenSwap(true)
	local ok = ns.SelectQuest(id, force or moved)
	if moved and not ok then
		ns.Relayout()
	end
	return ok
end

----------------------------------------
-- The Back button (built the first time the page shows) and what each view shows (from ns.Relayout)
----------------------------------------
local function buildBack()
	local W = L.mm.swap.back
	local b = ns.RedButton(F.listHead, W.w, W.h, "Back", L.buttons.font)
	F.swapBack = b
	b:SetScript("OnClick", ns.SwapBack)
	ns.LevelNew(b)
	return b
end

-- The list, the grip and the page for the laid-out view (L.mmBox.swap); the Back button in the header's row where the
-- search glass starts. Nothing changes while the view stays.
function ns.PlaceSwap()
	local view = L.mmBox and L.mmBox.swap
	if view == shown then
		return
	end
	shown = view
	F.list:SetShown(view ~= "page")
	F.page:SetShown(view ~= "list")
	if F.mmGrip then
		F.mmGrip:SetShown(view == nil)
	end
	local b = F.swapBack or (view == "page" and buildBack())
	if b then
		if view == "page" then
			local W, H = L.mm.swap.back, L.head
			ns.Place(b, ns.frame, L.listHead.tabX, H.y + (H.cap - W.h) / 2, W.w, W.h)
		end
		b:SetShown(view == "page")
	end
end
