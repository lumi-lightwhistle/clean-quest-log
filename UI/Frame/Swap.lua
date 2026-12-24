-- Clean Quest Log: Swap, Blizzard's way of showing the picked quest (the user, 14 Dec 2026; the mock's panelHTML and
-- swapOpen, CQL-session-prompts/29-map-mode/site/mm.js; the one way since 17 Dec 2026, when "Under the list" went):
-- the panel shows the list alone; picking a quest puts its page in the list's place (the whole box) and the header's
-- row gives way to a red Back button, which (or a right-click on the quest's side) brings the list back; the rest of
-- that row (the Auto-open chains tick box, the first-time help tip): UI/Frame/SwapBar.lua. How the two cross over:
-- UI/Frame/SwapMotion.lua. Owns S.swapOpen (not saved); the boxes are Core/Layout/MapMode.lua's
-- (L.SetSwap).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local shown -- the view PlaceSwap last showed (nil: none yet, as built)
local headHidden = false -- the header's row hidden with the quest list (PlaceSwap)

----------------------------------------
-- The view
----------------------------------------
-- "list" (the list shows) or "page" (the picked quest's page shows).
function ns.SwapView()
	return ns.S.swapOpen and "page" or "list"
end

-- True while the quest's page stands in the list's place.
function ns.SwapOpen()
	return ns.S.swapOpen == true
end

-- Lays the panel out for the view; noDraw leaves the draws to the caller. True when laid out.
local function relayout(noDraw)
	if not (ns.frame and L.SetSwap(ns.SwapView())) then
		return false
	end
	ns.Relayout(noDraw)
	return true
end

----------------------------------------
-- Opening and going back
----------------------------------------
-- Swap: the page takes the list's place (a no-op when it already shows). True when the panel moved. The quest list
-- hidden: it comes back with the page (UI/Frame/Mode.lua, round 40).
function ns.OpenSwap(noDraw)
	if ns.S.swapOpen then
		return ns.ShowListForQuest(noDraw)
	end
	ns.S.swapOpen = true
	if F.search then
		F.search:ClearFocus() -- the search box goes under the Back button's row
	end
	return ns.ShowListForQuest(noDraw) or relayout(noDraw)
end

-- Back: the list again, the whole box, and the chain shut with the page (the user, 17 Dec 2026: the chain's drawer
-- no longer stays open over the map once the page is left): the drawer's wish off and saved, as the turn-in click
-- does. With another step of the chain on the page (UI/Page/PageStep.lua), first your own.
function ns.SwapBack()
	if not ns.S.swapOpen or ns.LeaveStep() then
		return
	end
	ns.S.swapOpen = false
	ns.LeaveExample() -- (the settings': its chain goes with it, nothing of it saved)
	ns.ShutChainWithPage()
	ns.DropSearch() -- one a click left as the page still came (below)
	relayout()
	ns.SwapAfterDraw()
end

-- The window shut on a page: it reopens on the list, as Back leaves it (the user, 21 Dec 2026, as Blizzard's log
-- does); not drawn, the next show draws. What the settings or Edit mode showed goes first: the player's own view, shut as it
-- would be. A hidden UI (Alt+Z, a cinematic) leaves the window shown: the page stays.
function ns.ShutSwapWithWindow()
	if ns.frame:IsShown() then
		return
	end
	ns.Opt.ShowLog(nil)
	if ns.S.swapOpen then
		ns.S.swapOpen = false
		ns.ShutChainWithPage()
	end
	if L.mmBox and L.mmBox.swap ~= "list" and L.SetSwap("list") then -- the two views share their boxes: only what shows changes
		ns.PlaceSwap()
	end
end

-- The page (true) or the list, and whether the quest list is hidden, with no sound: the settings window's pages
-- (UI/Options/OptionsShow.lua). At once, or, while the settings are there to be looked at, as a quest opens and shuts. Drawn while
-- the window shows, unless it is the `same` as there is.
function ns.ShowView(page, hidden, same)
	ns.S.swapOpen = page
	if not ns.frame:IsShown() then
		ns.ShutSwapWithWindow() -- it reopens on the list
		ns.SetListHidden(hidden, true) -- or without it, if it was hidden before the settings or Edit mode
		return
	elseif same then
		return
	end
	local how = F.options and F.options:IsVisible() and ns.SwapHushed or ns.SwapStill
	how(function()
		if not ns.SetListHidden(hidden, true) then
			L.SetSwap(ns.SwapView())
		end
		ns.Relayout()
		ns.SwapAfterDraw()
	end)
end

-- A pick (a list click, OpenQuest, the row menu): selects the quest and opens its page, in one draw; the
-- page opened: its places ringed on the map, as bright as it was (UI/Frame/MapGo.lua). A search goes once the
-- page has the list's place (the user, 22 Dec 2026): after the pick, so the rows never change under the click, and with
-- the motion on as it ends (SwapMotion.lua), so the list and the header fade as they stood.
function ns.PickQuest(id, force)
	local moved = ns.OpenSwap(true)
	local ok = ns.SelectQuest(id, force or moved)
	ns.SwapAfterDraw()
	if moved and not ok then
		ns.Relayout()
	elseif moved then
		ns.LightQuest(id, true)
	end
	if not ns.SwapMoving() then
		ns.DropSearch()
	end
	return ok
end

----------------------------------------
-- Right-click as Back (the user, 14 Dec 2026: a quick way to backtrack), anywhere on the quest's side (17 Dec 2026:
-- "a right-click anywhere in that pane"): the page, its button strip, the header's row and each of their children
-- that takes the mouse, which would otherwise swallow it (a click never reaches the parent): the turn-in and chain
-- lines, the rewards, the strip's buttons. None of them has a right-click of its own (their clicks are left-button;
-- Blizzard's reward items take none either), so each keeps its left click and its tooltip. Not: Spoken's play button
-- (another add-on's, its clicks its own) and never the docked map, where Blizzard's right-click zooms out a level
-- (MapCanvasScrollControllerMixin:OnMouseUp: NavigateToParentMap / ZoomOut) and pins use it; our hooks sit on our own
-- frames only (AGENTS.md: no Blizzard hooks). It runs ns.SwapBack, the Back button's own path, so combat is as safe as
-- that button: it only re-places our panel. With the motion on, the press shows from any of them (SwapPress.lua).
----------------------------------------
local armed

-- The press on the right button's down (SwapPress.lua: shown only with the motion on).
local function onRightDown(self, button)
	ns.SwapPressDown(self, button)
end

-- True while the pointer is on the quest's side (f, the frame that took the press, or the page, its strip or the
-- header's row): let go a little off a small child (a reward, the one-line links) and it still counts.
function ns.SwapSideOver(f)
	return f:IsMouseOver() or F.page:IsMouseOver() or F.pageStrip:IsMouseOver() or F.listHead:IsMouseOver()
end

-- Back on a right-button release still on the quest's side, while Swap's page shows; with the motion on, the page's
-- press goes Back itself (SwapPress.lua: the press shown in full, kept while the page leaves), else it is given back.
-- The right-click learnt: the first-time help tip goes for good (SwapBar.lua), after the press went Back (hiding the
-- tip first would drop a press held on it).
local function onRightUp(self, button)
	if button == "RightButton" and ns.SwapOpen() and ns.SwapSideOver(self) then
		if not ns.SwapPressTakesBack(self) then
			ns.SwapBack()
		end
		ns.LearnRightBack()
	end
	ns.SwapPressUp(self, button)
end

-- A pressed frame hidden mid-hold (a page redraw hides the rewards' block) gets no release: the press is given back.
local function onHide(self)
	ns.SwapPressLost(self)
end

-- Right-click goes Back over f (a frame of ours on the quest's side, made at any time; idempotent).
function ns.ArmRightBack(f)
	if f and not f.cqlRightBack then
		f.cqlRightBack = true
		f:HookScript("OnMouseDown", onRightDown)
		f:HookScript("OnMouseUp", onRightUp)
		f:HookScript("OnHide", onHide)
	end
end

-- The quest's side's own frames, the strip's buttons and the page's scroll grip (its drag is the left button's), once,
-- the first time the page shows; the page's links and rewards arm themselves when made (UI/Page/PageLinks.lua,
-- PageRewards*.lua).
local function armRightClick()
	if armed then
		return
	end
	armed = true
	for _, key in ipairs({ "page", "pageStrip", "listHead", "abandon", "track", "share", "stepBack",
		"pageGrip" }) do
		ns.ArmRightBack(F[key])
	end
end

-- The Back button's tooltip: the hint that right-click does the same.
local function backTip(self)
	ns.Tip(self, ns.StepOnPage() and "Back to your step" or "Back to the list",
		{ { key = "Or right-click the quest page", dim = true } })
end

-- The hint after the button (the user's pick, 14 Dec 2026, CQL-session-prompts/34-swap-back): "Back  or  [mouse]"
-- ("the quest page" after the mouse went 17 Dec 2026, the user: the Auto-open chains tick box shares the row).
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
	word:SetPoint("LEFT", b, "RIGHT", ns.U(W.gap), -ns.U(b.drop))
	mouse:SetSize(ns.U(W.glyph), ns.U(W.glyph))
	mouse:SetPoint("LEFT", word, "RIGHT", ns.U(W.word), ns.U(b.drop)) -- on the button's centre line
	F.swapOr = word
	F.swapMouse = mouse
end

----------------------------------------
-- The Back button (built the first time the page shows) and what each view shows (from ns.Relayout)
----------------------------------------
local function buildBack()
	local W = L.mm.swap.back
	local b = ns.RedButton(F.listHead, W.w, W.h, "Back", L.buttons.font)
	F.swapBack = b
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.right = true -- its press shows for both (Core/Widgets.lua)
	b.drop = L.mm.swap.drop -- the row's words this much lower: their capitals on its middle (round 60)
	ns.SetActive(b, true)
	b:SetScript("OnClick", ns.SwapBack)
	b.tip = backTip
	buildHint(b)
	ns.BuildSwapBar(b)
	ns.LevelNew(b)
	armRightClick()
	return b
end

-- The Back button in the header's row where the search glass starts, and its bar (SwapBar.lua).
local function placeBack(b)
	local W, H = L.mm.swap.back, L.head
	ns.Place(b, ns.frame, L.listHead.tabX, H.y + (H.cap - W.h) / 2, W.w, W.h)
	ns.PlaceSwapBar()
end

-- The list and the page for the laid-out view (L.mmBox.swap). Nothing else changes while the view stays; Back and its
-- bar follow the list's side (Settings: Quest list side) while the page shows. The quest list hidden (L.mmBox.hidden, round
-- 40): the panel's list, page, bar and header row hide; shown again, the laid-out view shows as if built.
function ns.PlaceSwap()
	local view = L.mmBox and L.mmBox.swap
	ns.RenderSwapBar() -- the tick box's look (a reset of the settings)
	local hidden = L.mmBox and L.mmBox.hidden or false
	if hidden ~= headHidden then
		headHidden = hidden
		F.listHead:SetShown(not hidden)
	end
	if hidden then
		ns.StopSwapMotion()
		F.list:Hide()
		F.page:Hide()
		F.pageStrip:Hide()
		shown = nil
		return
	end
	if view == shown then
		if view == "page" and F.swapBack then
			placeBack(F.swapBack)
		end
		return
	end
	local was = shown
	shown = view
	local b = F.swapBack or (view == "page" and buildBack())
	if b then
		if view == "page" then
			placeBack(b)
		end
		b:SetShown(view == "page")
	end
	-- list <-> page with the motion on: both, and the header's two sets of controls, show until it ends
	-- (UI/Frame/SwapMotion.lua); else at once. The list's controls (F.listCtl) give the page's view their row; the
	-- button bar shows with the page only (round 39, 21 Dec 2026), the list down to the footer in its place.
	ns.ArmSwapMotion()
	if not ns.SwapMove(was, view) then
		F.list:SetShown(view ~= "page")
		F.page:SetShown(view ~= "list")
		F.pageStrip:SetShown(view == "page")
		F.listCtl:SetShown(view ~= "page")
	end
end
