-- Clean Quest Log: Swap, Blizzard's way of showing the picked quest (the user, 14 Dec 2026; the mock's panelHTML and
-- swapOpen, CQL-session-prompts/29-map-mode/site/mm.js): with Map mode's "Where the picked quest goes" on "swap" the
-- panel shows the list alone; picking a quest puts its page in the list's place (the whole box) and the header's row
-- gives way to a red Back button, which (or a right-click on the quest's side) brings the list back. "split"
-- (the default) is the list over the page. How the two cross over: UI/Frame/SwapMotion.lua. Owns S.swapOpen (not
-- saved); the boxes are Core/Layout/MapMode.lua's (L.SetSwap).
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
	ns.SwapAfterDraw()
end

-- A pick (a list click, OpenQuest, the row menu): selects the quest and, with swap, opens its page, in one draw; the
-- page opened: the tracker click's ping on the map (UI/Frame/MapPing.lua; the user, 16 Dec 2026).
function ns.PickQuest(id, force)
	local moved = ns.OpenSwap(true)
	local ok = ns.SelectQuest(id, force or moved)
	ns.SwapAfterDraw()
	if moved and not ok then
		ns.Relayout()
	elseif moved then
		ns.PulseQuest(id)
	end
	return ok
end

----------------------------------------
-- Right-click as Back (the user, 14 Dec 2026: a quick way to backtrack). Only on our own surfaces on the quest's
-- side: the page, its button strip and the header's row (the Back button takes both buttons). Never on the docked
-- map, where Blizzard's right-click zooms out a level (MapCanvasScrollControllerMixin:OnMouseUp: NavigateToParentMap
-- / ZoomOut) and pins use it; our hooks sit on our own frames only (AGENTS.md: no Blizzard hooks). A child that takes
-- the mouse (a reward, a link, a strip button) keeps the click. It runs ns.SwapBack, the Back button's own path, so
-- combat is as safe as that button: it only re-places our panel.
----------------------------------------
local armed

-- Back on a right-button release still over the frame, while Swap's page shows; with the motion on, the page's press
-- goes Back itself (SwapPress.lua: the press shown in full, kept while the page leaves).
local function onRightUp(self, button)
	if button == "RightButton" and ns.SwapOpen() and self:IsMouseOver() then
		if not (ns.SwapPressTakesBack and ns.SwapPressTakesBack(self)) then
			ns.SwapBack()
		end
	end
end

local function armRightClick()
	if armed then
		return
	end
	armed = true
	for _, key in ipairs({ "page", "pageStrip", "listHead" }) do
		local f = F[key]
		if f then
			f:HookScript("OnMouseUp", onRightUp)
		end
	end
end

-- The Back button's tooltip: the hint that right-click does the same.
local function backTip(self)
	ns.Tip(self, "Back to the list", { { key = "Or right-click the quest page", dim = true } })
end

-- The hint after the button (the user's pick, 14 Dec 2026, CQL-session-prompts/34-swap-back): "Back  or  [mouse]  the
-- quest page".
-- Regions of the button, so they show and hide with it and take no clicks; "or" is the label's font and size (the same
-- baseline as "Back"), the mouse on the button's centre line. No atlas: no hint (the tooltip still says it).
local function buildHint(b)
	local W = L.mm.swap.hint
	local mouse = b:CreateTexture(nil, "ARTWORK")
	if not ns.Atlas(mouse, "newplayertutorial-icon-mouse-rightbutton") then
		mouse:Hide()
		return
	end
	local word = ns.Text(b, L.buttons.font, ns.C.headLabel)
	word:SetText("or")
	word:SetPoint("LEFT", b, "RIGHT", ns.U(W.gap), 0)
	mouse:SetSize(ns.U(W.glyph), ns.U(W.glyph))
	mouse:SetPoint("LEFT", word, "RIGHT", ns.U(W.word), 0) -- the word sits on the button's centre line, so the mouse does
	local where = ns.Text(b, L.buttons.font, ns.C.headLabel)
	where:SetText("the quest page")
	where:SetPoint("LEFT", mouse, "RIGHT", ns.U(W.word), 0)
	F.swapOr = word
	F.swapMouse = mouse
	F.swapWhere = where
end

----------------------------------------
-- The Back button (built the first time the page shows) and what each view shows (from ns.Relayout)
----------------------------------------
local function buildBack()
	local W = L.mm.swap.back
	local b = ns.RedButton(F.listHead, W.w, W.h, "Back", L.buttons.font)
	F.swapBack = b
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", ns.SwapBack)
	b.tip = backTip
	buildHint(b)
	ns.LevelNew(b)
	armRightClick()
	return b
end

-- The list, the grip and the page for the laid-out view (L.mmBox.swap); the Back button in the header's row where the
-- search glass starts. Nothing changes while the view stays.
function ns.PlaceSwap()
	local view = L.mmBox and L.mmBox.swap
	if view == shown then
		return
	end
	local was = shown
	shown = view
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
	-- list <-> page with the motion on: both, and the header's two sets of controls, show until it ends
	-- (UI/Frame/SwapMotion.lua); else at once. The list's controls (F.listCtl) give the page's view their row.
	ns.ArmSwapMotion()
	if not ns.SwapMove(was, view) then
		F.list:SetShown(view ~= "page")
		F.page:SetShown(view ~= "list")
		F.listCtl:SetShown(view ~= "page")
	end
end
