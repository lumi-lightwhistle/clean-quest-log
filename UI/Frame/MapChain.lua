-- Clean Quest Log: Map mode's quest chain (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM2; the mock's chainHTML,
-- mapOverlays and pageInner tabs). The setting (ns.MapChain): "near", a drawer over the map by the list (the default);
-- "far", the same from the map's other edge; "tab", Quest | Chain tabs on the page. The drawer is Lumi's chain pane
-- and selection panel moved into Layout's chain box (L.MapChainBox): the sub-header ("Quest chain", "Step N of M"), the
-- rows, the panel's tabs; 236 wide and as tall as its content (never past the map), in DIALOG strata over Blizzard's
-- docked map (HIGH). Open with the pane's wish (S.want, as Lumi's mode) or the Chain tab (S.mmTab); the map's chain
-- button, the page's "Quest chain" line and the row menu's "Show quest chain" open it in every place. A quest with no
-- chain shows a "No chain" button or a "Chain · none" tab.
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

-- True while Map mode's chain shows: a quest in a chain, Questie ready, and the wish (drawers) or the Chain tab.
function ns.MapChainOpen()
	if not (ns.InMapMode() and ns.PaneCan() and ns.HasChain()) then
		return false
	end
	if ns.MapChainPlace() == "tab" then
		return ns.S.mmTab == "chain"
	end
	return ns.S.want == true
end

-- Every "show the chain" in Map mode: the Chain tab, or the drawer (the pane's wish, saved as in Lumi's mode).
function ns.ShowChain()
	if not ns.PaneCan() then
		ns.Toast("The quest chain needs Questie")
		return
	end
	if ns.MapChainPlace() == "tab" then
		ns.S.mmTab = "chain"
		ns.RenderDrawer()
		return
	end
	ns.SetDrawer(true)
end

----------------------------------------
-- Over the map: the pane and panel moved into the chain box, above the docked map
----------------------------------------
-- Here a child never draws above its window's strata, whatever its own says (in game, 14 Dec 2026): what goes over
-- Blizzard's map (HIGH) lives in F.mmOver, a DIALOG frame on UIParent laid over the window at its scale, shown with
-- the window in Map mode. Its regions are still placed against the window (ns.Place).
local function treeStrata(frame, strata)
	frame:SetFrameStrata(strata)
	for _, child in ipairs({ frame:GetChildren() }) do
		treeStrata(child, strata)
	end
end

local function deepest(frame)
	local n = frame:GetFrameLevel()
	for _, child in ipairs({ frame:GetChildren() }) do
		n = math.max(n, deepest(child))
	end
	return n
end

local function syncOver()
	local h = F.mmOver
	h:SetScale(ns.frame:GetScale())
	h:SetShown(ns.frame:IsShown() and ns.InMapMode())
end

local function buildOver(f)
	local h = CreateFrame("Frame", nil, UIParent)
	F.mmOver = h
	h:SetFrameStrata("DIALOG")
	h:SetAllPoints(f)
	f:HookScript("OnShow", syncOver)
	f:HookScript("OnHide", syncOver)
	syncOver()
end

-- Lumi's pane and panel over the map (on: into F.mmOver) or back in the window.
function ns.OverMap(on)
	local parent = on and F.mmOver or ns.frame
	if F.overMap == parent then
		return
	end
	F.overMap = parent
	for _, frame in ipairs({ F.drawer, F.tray }) do
		frame:SetParent(parent)
		treeStrata(frame, parent:GetFrameStrata())
	end
	if on then -- the panel over the whole pane, as in the window
		local h = F.mmOver
		ns.SetTreeLevel(h, h:GetFrameLevel())
		ns.SetTreeLevel(F.tray, deepest(F.drawer) + 1)
		F.mmChainBtn:SetFrameLevel(deepest(F.tray) + 1)
	else -- equal levels draw in an order the move upsets (in game: the pane over its panel): the panel one up
		ns.ApplyLevels()
		ns.SetTreeLevel(F.tray, F.drawer:GetFrameLevel() + 1)
	end
end

-- Opens or shuts the chain in Map mode: no widening, the pane's header (zone, "World map") and map slot kept shut.
function ns.SlideMapChain(open)
	local D = F.drawerState
	if open and not D.open then
		ns.JumpChain()
	end
	D.open = open and true or false
	ns.OverMap(D.open)
	F.drawer:SetShown(D.open)
	F.tray:SetShown(D.open)
	F.wingHead:Hide()
end

-- The chain box for the content's height (a drawer), placed; true when it moved.
function ns.PlaceMapChain(need)
	local place = ns.MapChainPlace()
	local box = L.MapChainBox(place, need)
	local top = L.head.cap + L.head.line
	if math.abs(box.h - (L.wing.h - top)) < 0.001 and box.x == L.wing.x and box.w == L.wing.w then
		return false
	end
	L.PlaceMapChain(box)
	ns.PlaceDrawer()
	return true
end

----------------------------------------
-- The map's chain button (drawers) and the page's tabs (tab)
----------------------------------------
local function rim(b, a)
	for _, t in ipairs(b.rim) do
		t:SetAlpha(a)
	end
end

local function buildButton()
	local Bt = L.mm.chain.btn
	local b = CreateFrame("Button", nil, F.mmOver)
	F.mmChainBtn = b
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints(b)
	b.bg:SetColorTexture(unpack(C.mmBtnBg))
	b.rim = {}
	for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
		local t = b:CreateTexture(nil, "BORDER")
		t:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		t:SetPoint(p[1], b, p[1], 0, 0)
		t:SetPoint(p[2], b, p[2], 0, 0)
		t:SetHeight(1)
		b.rim[i] = t
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	ns.Media(b.icon, "ChainLink")
	b.icon:SetSize(U(Bt.size * 0.62), U(Bt.size * 0.62))
	b.label = ns.Text(b, ns.Type.small, C.paneSec)
	b.label:SetText("No chain")
	b:SetScript("OnClick", function(self)
		if not self.none then
			ns.SetDrawer(not ns.S.want)
		end
	end)
	b:SetScript("OnEnter", function(self)
		rim(self, 1)
		local q = ns.M and ns.S.sel and ns.M.byId[ns.S.sel]
		if self.none then
			ns.Tip(self, "No quest chain", { { key = (q and q.title or "This quest") .. " is a single quest", dim = true },
				{ key = "Quests in a chain have the chain link in the list", dim = true } })
		else
			ns.Tip(self, "Quest chain", { { key = (ns.S.want and "Hide" or "Show") .. " the chain", dim = true } })
		end
	end)
	b:SetScript("OnLeave", function(self)
		rim(self, self.on and 1 or 0.45)
		GameTooltip_Hide()
	end)
end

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
	buildButton()
	buildTabs(f)
end

-- The button at the map's top corner by the list (past a drawer open there): the chain link, lit while it shows; on
-- a quest with no chain, "No chain", greyed.
local function renderButton(place, chain, open)
	local b, B, Bt = F.mmChainBtn, L.mmBox, L.mm.chain.btn
	local q = ns.S.sel
	if place == "tab" or not (q and ns.PaneCan()) then
		b:Hide()
		return
	end
	b.none, b.on = chain == nil, open
	local w = b.none and Bt.noW or Bt.size
	local edge = Bt["in"] + ((place == "near" and open) and L.mm.chain.w or 0)
	local m = B.map
	local nearRight = B.side == "right" -- the list on the right: the map's near edge is its right one
	local x = nearRight and (m.x + m.w - edge - w) or (m.x + edge)
	ns.Place(b, ns.frame, x, m.y + Bt["in"], w, Bt.size)
	b.icon:ClearAllPoints()
	if b.none then
		b.icon:SetPoint("LEFT", b, "LEFT", U(Bt.iconX), 0)
		b.label:SetPoint("LEFT", b.icon, "RIGHT", U(Bt.gap), 0)
	else
		b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
	end
	b.label:SetShown(b.none)
	b.icon:SetDesaturated(b.none)
	b.icon:SetAlpha(b.none and 0.55 or 1)
	rim(b, open and 1 or 0.45)
	b:Show()
end

-- The page's strip: "Quest" | "Chain · step N of M" ("Chain · none", greyed, with no chain); the shown one underlined.
local function renderTabs(place, chain, open)
	local strip = F.mmTabs
	local box = L.mmBox and L.mmBox.tabs
	if place ~= "tab" or not (box and ns.S.sel) then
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

-- Draws the button and the tabs for the selected quest (ChainRender.lua, every Map mode render).
function ns.RenderMapChainBits(chain)
	if not F.mmChainBtn then
		return
	end
	syncOver()
	local place = ns.MapChainPlace()
	local open = ns.DrawerIsOpen()
	renderButton(place, chain, open)
	renderTabs(place, chain, open)
end
