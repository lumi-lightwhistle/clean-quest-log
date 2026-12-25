-- Clean Quest Log: where the quest chain's panel lies: a drawer over the map (CQL-session-prompts/29-map-mode/BUILD-PLAN.md, MM2; the
-- mock's chainHTML and mapOverlays). The setting (mapChain): "near", by the list (the default); "far", from the map's other edge.
-- The chain pane (UI/Drawer/) at L.wing, 236 wide and as tall as its content (never past the map), in
-- the layer over Blizzard's docked map, with its edge and shadow. Whether it is open: ChainState.lua. (The map's chain button went
-- 17 Dec 2026, the user: the page's line and the menu do its job; the chain in a tab on the page 24 Dec 2026: "That shouldn't be a
-- thing".)
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U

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
local function renderEdge(right, foot)
	local e, sh, pane = F.mmEdge, F.mmShadow, F.drawer
	e:SetShown(pane:IsShown())
	sh.foot:SetShown(foot)
	sh.corner:SetShown(foot)
	e.foot:SetShown(foot)
	e.tuckFoot:SetShown(not foot)
	local E = L.mm.chain
	local s = U(E.shadow.size)
	local key = (right and "right " or "left ") .. s
	if e.key == key then
		return
	end
	e.key = nil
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
	e.key = key
end

-- The pane lives in F.mmOver (built once).
local function intoOver()
	local h = F.mmOver
	F.drawer:SetParent(h)
	treeStrata(F.drawer, h:GetFrameStrata())
	ns.LevelMapOver() -- (UI/Frame/Window.lua)
end

-- The chain's panel shown or not, as it was last drawn (ns.SlideDrawer, ChainState.lua).
function ns.ShowMapChain()
	local open = ns.DrawerIsOpen()
	F.drawer:SetShown(open)
	F.mmEdge:SetShown(open)
end

-- The settings' low strip lies over the map's foot (UI/Options/): `n` px of it the drawer leaves clear, from its next draw.
local room = 0
function ns.MapChainRoom(n)
	room = ns.Px(n)
end

-- The drawer as high as its content needs, never past the map; true when that changed it.
function ns.PlaceMapChain(need)
	local h = math.min(need, L.mmBox.map.h - room)
	if math.abs(h - L.wing.h) < 0.001 then
		return false
	end
	L.wing.h = h
	ns.PlaceDrawer()
	return true
end

function ns.BuildMapChain(f)
	buildOver(f)
	buildEdge()
	intoOver()
end

-- The drawer's edge and shadow as it is placed now (ChainRender.lua, every Map mode render).
function ns.RenderMapChainBits()
	syncOver()
	renderEdge(L.wing.right, ns.MapChainShort())
end

-- Whether the drawer stops short of the map's foot (its own foot line, inside it, then a shadow below).
function ns.MapChainShort()
	return L.wing.h < L.mmBox.map.h - 1
end
