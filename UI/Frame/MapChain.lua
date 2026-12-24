-- Clean Quest Log: Map mode's quest chain (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM2; the mock's chainHTML,
-- mapOverlays and pageInner tabs). The setting (ns.MapChain): "near", a drawer over the map by the list (the default);
-- "far", the same from the map's other edge; "tab", Quest | Chain tabs on the page. The drawer is the chain pane
-- (UI/Drawer/) in Layout's chain box (L.MapChainBox), 236 wide and as tall as its content (never past the map), in the
-- layer over Blizzard's docked map. Open with the pane's wish (S.want, saved) or the Chain tab (S.mmTab); the page's
-- chain header (UI/Page/PageChain.lua) and the row menu's "Show quest chain" open it in every place, and with
-- Auto-open chains on, every quest opened (below). The map's chain button went 17 Dec 2026 (the user: the page's line and
-- the menu do its job). A quest with no chain shows a "Chain · none" tab.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U

----------------------------------------
-- The place and whether the chain shows
----------------------------------------
function ns.MapChainPlace()
	return L.mmChain or ns.MapChain()
end

-- True while Map mode's chain shows: a quest in a chain, Questie ready, and the wish (drawers) or the Chain tab (on the
-- page: not while Swap's list stands in its place, UI/Frame/Swap.lua).
function ns.MapChainOpen()
	if not (ns.InMapMode() and ns.PaneCan() and ns.HasChain()) then
		return false
	end
	if ns.MapChainPlace() == "tab" then
		return ns.S.mmTab == "chain" and ns.SwapView() ~= "list"
	end
	return ns.S.want == true
end

-- Every "show the chain" in Map mode: the Chain tab, or the drawer (the pane's wish, saved).
function ns.ShowChain()
	if not ns.PaneCan() then
		ns.Print("The quest chain needs Questie.")
		return
	end
	if ns.MapChainPlace() == "tab" then
		ns.S.mmTab = "chain"
		if not ns.OpenSwap() then -- Swap's list: the page (and its Chain tab) takes its place, drawn
			ns.RenderDrawer()
		end
		return
	end
	ns.SetDrawer(true)
end

-- The page's tab, not drawn ("quest" or "chain"): the settings window's pages (UI/Options/OptionsShow.lua).
function ns.SetMapTab(tab)
	ns.S.mmTab = tab
end

-- The Quest tab in the Chain tab's place, not drawn (a step clicked in the chain shows on the page, DrawerSlide.lua).
function ns.TurnToQuestTab()
	if ns.MapChainPlace() == "tab" then
		ns.S.mmTab = "quest"
	end
end

-- Every "hide the chain" (the page's chain header, the panel's title): back to the Quest tab, or the drawer shut (the
-- wish, saved).
function ns.HideChain()
	if ns.MapChainPlace() == "tab" then
		ns.S.mmTab = "quest"
		ns.RenderDrawer()
		return
	end
	ns.SetDrawer(false)
end

-- The chain shut with Swap's page (its Back), not drawn: the Chain tab back to Quest, the drawer's wish off and saved.
function ns.ShutChainWithPage()
	ns.S.mmTab = "quest"
	ns.DropDrawerWant()
	ns.ResetStep() -- a clicked place and your turn-in's mark go with the page too
end

----------------------------------------
-- Auto-open chains (the user, 17 Dec 2026, docs/decisions/chain.md): with the switch on, every quest picked or stepped
-- to (ns.SelectQuest: a click, Up / Down, the menu, OpenQuest) shows its chain; a quest with none shows none. Shutting
-- it (the chain header, the turn-in line, Back) holds for that quest only: the next one opens it again.
----------------------------------------
-- The chain's wish on and saved, or the Chain tab, for the selected quest; not drawn (the caller draws).
function ns.AutoOpenChain()
	if not (ns.AutoChain() and ns.InMapMode() and ns.HasChain()) then
		return
	end
	if ns.MapChainPlace() == "tab" then
		ns.S.mmTab = "chain"
	else
		ns.WantDrawer()
	end
end

-- The switch flipped (the Back bar's tick box, the settings): on, the chain opens for the quest shown; both agree.
function ns.AutoChainChanged()
	if ns.SettingsChain() then
		ns.RenderSwapBar() -- shown for the settings: nothing of the player's own changes
	elseif ns.frame and ns.frame:IsShown() and ns.AutoChain() then
		ns.AutoOpenChain()
		ns.RenderDrawer()
	elseif not ns.AutoChain() and ns.SwapView() == "list" then
		ns.S.mmTab = "quest" -- the next page opens on Quest, as with the switch off
	end
	ns.RenderSwapBar()
	if ns.RefreshOptions then
		ns.RefreshOptions()
	end
end

----------------------------------------
-- Over the map: the pane and panel moved into the chain box, above the docked map
----------------------------------------
-- Here a child never draws above its window's strata, whatever its own says (in game, 14 Dec 2026): what goes over
-- Blizzard's docked map lives in F.mmOver, a toplevel frame on UIParent laid over the window at its scale, shown with
-- the window in Map mode. Its regions are still placed against the window (ns.Place). It shares the window's strata,
-- raised just after the map (the window's one stack, ns.Stack in UI/Frame/Window.lua).
local function treeStrata(frame, strata)
	frame:SetFrameStrata(strata)
	for _, child in ipairs({ frame:GetChildren() }) do
		treeStrata(child, strata)
	end
end

local function syncOver()
	local h = F.mmOver
	h:SetScale(ns.frame:GetScale())
	h:SetShown(ns.frame:IsShown())
end

local function buildOver(f)
	local h = CreateFrame("Frame", nil, UIParent)
	F.mmOver = h
	h:SetFrameStrata(f:GetFrameStrata())
	h:SetToplevel(true)
	h:SetAllPoints(f)
	f:HookScript("OnShow", syncOver)
	f:HookScript("OnHide", syncOver)
	syncOver()
end

-- The drawer's depth over the map (the chain panel rounds, 14 Dec 2026: "Shadow + thin line", then "Flush, tucked
-- under"; the line a metal edge, lit at its top, since round 44): a line on the map side, and on the foot when the
-- drawer stops short of the map's foot, in F.mmEdge (a frame in F.mmOver over the pane, shown with it); no line on the
-- footer, a tuck shade instead (under the frame's top line none since round 44: the panel's title is one band with the
-- page's chain header). SoftShadow on the map side and below, on the pane. renderEdge picks the sides.
-- A vertical gradient on WHITE8X8 from `a` at the foot to `b` at the top ({ r, g, b, a }; newer clients take colours).
local function vgrad(t, a, b)
	t:SetTexture("Interface\\Buttons\\WHITE8X8")
	ns.Gradient(t, "VERTICAL", a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
end

local function buildEdge()
	local pane, E = F.drawer, L.mm.chain
	local e = CreateFrame("Frame", nil, F.mmOver)
	F.mmEdge = e
	e:SetAllPoints(pane)
	e.foot, e.side = ns.PaintSolid(e:CreateTexture(nil, "OVERLAY"), C.edgeFoot), ns.MetalEdge(e, "OVERLAY")
	e.foot:SetHeight(U(E.edge))
	e.tuckFoot = e:CreateTexture(nil, "ARTWORK") -- black, fading away from the footer
	e.tuckFoot:SetHeight(U(E.tuck.h))
	vgrad(e.tuckFoot, { 0, 0, 0, E.tuck.a }, { 0, 0, 0, 0 })
	local sh = {}
	for _, key in ipairs({ "side", "foot", "corner" }) do
		local t = pane:CreateTexture(nil, "BACKGROUND", nil, -8)
		ns.Media(t, "SoftShadow")
		t:SetVertexColor(0, 0, 0, E.shadow.a)
		sh[key] = t
	end
	F.mmShadow = sh
end

-- The line and shadow for the drawer's place: right, on the map's right edge (its open side the left); foot, whether
-- it stops short of the map's foot (a line and shadow below; else the tuck). Anchored again only when the side moves.
local function renderEdge(show, right, foot)
	local e, sh, pane = F.mmEdge, F.mmShadow, F.drawer
	e:SetShown(show and pane:IsShown())
	sh.side:SetShown(show)
	sh.foot:SetShown(show and foot)
	sh.corner:SetShown(show and foot)
	e.foot:SetShown(foot)
	e.tuckFoot:SetShown(not foot)
	local E = L.mm.chain
	local s = U(E.shadow.size)
	local key = (right and "right " or "left ") .. s
	if not show or e.key == key then
		return
	end
	e.key = key
	local near, far = right and "LEFT" or "RIGHT", right and "RIGHT" or "LEFT"
	for _, k in ipairs({ "foot", "tuckFoot" }) do
		e[k]:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 0)
		e[k]:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
	end
	for i, t in ipairs(e.side) do -- the lit half, the darker one under it
		t:ClearAllPoints()
		t:SetWidth(U(E.edge))
		t:SetPoint(i == 1 and "TOP" .. near or "BOTTOM" .. near, pane, i == 1 and "TOP" .. near or "BOTTOM" .. near, 0, 0)
		t:SetPoint(i == 1 and "BOTTOM" .. near or "TOP" .. near, pane, near, 0, 0)
	end
	-- the texture's top-left is the panel's corner; its first row runs out along an edge, its first column down
	local px = 1 / 32
	local t = sh.side
	t:ClearAllPoints()
	t:SetPoint("TOP" .. far, pane, "TOP" .. near, 0, 0)
	t:SetPoint("BOTTOM" .. far, pane, "BOTTOM" .. near, 0, 0)
	t:SetWidth(s)
	t:SetTexCoord(right and 1 or 0, right and 0 or 1, 0, px)
	t = sh.foot
	t:SetPoint("TOPLEFT", pane, "BOTTOMLEFT", 0, 0)
	t:SetPoint("TOPRIGHT", pane, "BOTTOMRIGHT", 0, 0)
	t:SetHeight(s)
	t:SetTexCoord(0, px, 0, 1)
	t = sh.corner
	t:ClearAllPoints()
	t:SetPoint("TOP" .. far, pane, "BOTTOM" .. near, 0, 0)
	t:SetSize(s, s)
	t:SetTexCoord(right and 1 or 0, right and 0 or 1, 0, 1)
end

-- The pane lives in F.mmOver (built once).
local function intoOver()
	local h = F.mmOver
	F.drawer:SetParent(h)
	treeStrata(F.drawer, h:GetFrameStrata())
	ns.LevelMapOver() -- (UI/Frame/Window.lua)
end

-- The chain's panel shown or not, as its state has it.
function ns.ShowMapChain()
	local open = F.drawerState.open
	F.drawer:SetShown(open)
	if F.mmEdge then
		F.mmEdge:SetShown(open and ns.MapChainPlace() ~= "tab")
	end
end

-- Opens or shuts the chain. Shut by Back, its panel goes with the page it leaves with (UI/Frame/SwapGlide.lua).
function ns.SlideMapChain(open)
	local D = F.drawerState
	if open and not D.open then
		ns.JumpChain()
	end
	D.open = open and true or false
	if D.open or not ns.SwapTakesChain() then
		ns.ShowMapChain()
	end
end

-- The settings' low strip lies over the map's foot (UI/Options/): `n` px of it the drawer leaves clear, from its next draw.
local room = 0
function ns.MapChainRoom(n)
	room = ns.Px(n)
end

-- The chain box for the content's height (a drawer), placed; true when it moved.
function ns.PlaceMapChain(need)
	local place = ns.MapChainPlace()
	local box = L.MapChainBox(place, need)
	if place ~= "tab" then
		box.h = math.min(box.h, L.mmBox.map.h - room)
	end
	if math.abs(box.h - L.wing.h) < 0.001 and box.x == L.wing.x and box.w == L.wing.w then
		return false
	end
	L.PlaceMapChain(box)
	ns.PlaceDrawer()
	return true
end

----------------------------------------
-- The page's tabs (tab)
----------------------------------------
local function tabButton(strip, key)
	local b = CreateFrame("Button", nil, strip)
	b.key = key
	b.label = ns.Text(b, ns.Type.body, C.ink, nil, "OVERLAY", false)
	b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.rule = b:CreateTexture(nil, "ARTWORK")
	b.rule:SetColorTexture(C.link[1], C.link[2], C.link[3], 1)
	b.rule:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
	b.rule:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	b.rule:SetHeight(U(L.mm.chain.tabs.rule))
	b:SetScript("OnClick", function(self)
		if self.none then
			return
		end
		ns.S.mmTab = self.key
		ns.RenderDrawer()
	end)
	b:SetScript("OnEnter", function(self)
		if self.none then
			local q = ns.M and ns.S.sel and ns.M.byId[ns.S.sel]
			ns.Tip(self, "No quest chain", { { key = (q and q.title or "This quest") .. " is a single quest", dim = true } })
		end
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.ArmRightBack(b) -- on the page: a right-click goes Back, as anywhere on it (UI/Frame/Swap.lua)
	return b
end

local function buildTabs(f)
	local strip = CreateFrame("Frame", nil, f)
	F.mmTabs = strip
	strip.line = strip:CreateTexture(nil, "BORDER")
	strip.line:SetColorTexture(unpack(C.mmTabLine))
	strip.line:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", U(L.mm.chain.tabs.x), 0)
	strip.line:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", -U(L.mm.chain.tabs.x), 0)
	strip.line:SetHeight(1)
	strip.quest = tabButton(strip, "quest")
	strip.chain = tabButton(strip, "chain")
	strip:Hide()
end

function ns.BuildMapChain(f)
	buildOver(f)
	buildEdge()
	intoOver()
	buildTabs(f)
end

-- The page's strip: "Quest" | "Chain · step N of M" ("Chain · none", greyed, with no chain); the shown one underlined.
local function renderTabs(place, chain, open)
	local strip = F.mmTabs
	local box = L.mmBox and L.mmBox.tabs
	if place ~= "tab" or not (box and ns.S.sel) or ns.SwapView() == "list" then
		strip:Hide()
		return
	end
	local T = L.mm.chain.tabs
	ns.Place(strip, ns.frame, box.x, box.y, box.w, box.h)
	strip.quest.label:SetText("Quest")
	strip.chain.label:SetText(chain and ("Chain \194\183 step %d of %d"):format(chain.current, chain.total)
		or "Chain \194\183 none")
	strip.chain.none = chain == nil or not ns.PaneCan()
	local x = T.x
	for _, b in ipairs({ strip.quest, strip.chain }) do
		local on = (b.key == "chain") == open
		local w = b.label:GetStringWidth() / L.k + 2 * T.pad
		ns.Place(b, strip, x, 0, w, box.h)
		local c = b.none and C.mmTabNone or (on and C.ink or C.meta)
		b.label:SetTextColor(c[1], c[2], c[3], c[4] or 1)
		b.rule:SetShown(on)
		x = x + w + T.gap
	end
	strip:Show()
end

-- Draws the tabs and the drawer's edge for the selected quest (ChainRender.lua, every Map mode render).
function ns.RenderMapChainBits(chain)
	if not F.mmTabs then
		return
	end
	syncOver()
	local place = ns.MapChainPlace()
	local open = ns.DrawerIsOpen()
	renderTabs(place, chain, open)
	local B = L.mmBox
	local right = (B and B.side == "right") == (place ~= "far")
	renderEdge(place ~= "tab" and B ~= nil, right, ns.MapChainShort())
end

-- Whether the drawer stops short of the map's foot (its own foot line, inside it, then a shadow below).
function ns.MapChainShort()
	local B = L.mmBox
	return B ~= nil and L.wing.y + L.wing.h < B.map.y + B.map.h - 1
end
