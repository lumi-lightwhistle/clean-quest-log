-- Clean Quest Log: Map mode, the window's one layout (CQL-session-prompts/29-map-mode/BUILD-PLAN.md; Lumi's mode was
-- removed 14 Dec 2026): the breadcrumb band over the map, the map's host (Blizzard's map docks into it,
-- UI/Map/MapDock.lua) and Blizzard's maximise button; and laying the window out (ns.Arrange, ns.ApplyMode).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local U = ns.U

----------------------------------------
-- The title bar's maximise button (Blizzard's own)
----------------------------------------
-- Already maximised underneath the dock: release in place. Never schedule a second open over a pending one.
local function bigMap()
	local D = ns.MapDock
	if ns.InCombat() then
		ns.Print("The world map can be expanded after combat.")
		return
	elseif D.Busy() and not D.Docked() then
		ns.Print("The map is still opening. Click again when it appears.")
		return
	end
	local w = D.Here()
	if w and w:IsShown() then
		if D.Maxed(w) then
			D.HandOver()
		else
			ns.Print("Use the world map key to expand the map.")
		end
		return
	end
	local ui = F.mapCtx and F.mapCtx.ui
	ns.Hide()
	SetCVar("miniWorldMap", "0")
	if ui then
		C_Map.OpenWorldMap(ui)
	else
		C_Map.OpenWorldMap()
	end
end

local function buildMax(f)
	local b = CreateFrame("Button", nil, f)
	b.padSkip = true -- the game's map goes full screen by its own key
	F.maxBtn = b
	b:SetScript("OnEnter", function(self)
		ns.Tip(self, "Maximise", { { key = "The world map, full screen", dim = true } })
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", bigMap)
	ns.HeadBox.TitleButton(b, "GlyphMax", L.mm.max.glyph)
end

-- While the map is docked Blizzard's own button stands there (F.arrow, lent: UI/Map/MapDockPanel.lua): ours is drawn over it
-- and its art is clear; its clicks stay its own.
function ns.CoverArrow()
	if F.arrow then
		F.arrow:SetAlpha(0)
	end
	F.maxCover:SetShown(F.arrow ~= nil)
end

local function buildCover()
	F.maxCover = ns.TitleCover(F.maxBtn, "GlyphMax", L.mm.max.glyph, function()
		return F.arrow and F.arrow.MaximizeButton
	end)
	ns.CoverArrow()
end

----------------------------------------
-- The quest list's hide arrow (round 40, the user's picks 21 Dec 2026: docs/decisions/frame.md "Hiding the quest list")
----------------------------------------
-- Blizzard's spellbook page arrow in the map's foot corner by the panel (L.mmBox.hide), over Blizzard's map corner
-- shadow, as their side-panel toggle sits (theirs stays hidden: UI/Map/MapDock.lua). It points the way the window's
-- edge goes: left to hide a list on the right, right to bring it back (mirrored with the list on the left). It lives
-- in the layer over the docked map (F.mmOver, UI/Drawer/Pane/MapChain.lua), under the chain's drawer (ns.LevelMapOver).
local ARROW = "Interface\\Buttons\\UI-SpellbookIcon-%sPage-%s"
local HILIGHT = "Interface\\Buttons\\UI-Common-MouseHilight"

-- "Prev" (the arrow points left) or "Next" for the list shown or hidden on its side.
function ns.ListArrow(hidden, side)
	return (hidden == (side ~= "left")) and "Next" or "Prev"
end

local function hideTip(self)
	ns.Tip(self, ns.ListHidden() and "Show quest list" or "Hide quest list",
		{ { key = "Stays as you leave it", dim = true } })
end

-- The corner's shadow: its atlas at its own size (else L.mm.hide.shadow's), mirrored for a corner on the map's left;
-- on the layer's own frame, so under the chain's drawer (its children) as it is under the map's.
local function buildShadow(over)
	local sh = over:CreateTexture(nil, "BACKGROUND")
	if not ns.Atlas(sh, "MapCornerShadow-Right") then
		sh:Hide()
		return nil
	end
	sh.info = C_Texture.GetAtlasInfo("MapCornerShadow-Right")
	sh.coords = sh.GetTexCoord and { sh:GetTexCoord() } or {} -- the atlas's corners (UL, LL, UR, LR); GetAtlasInfo gives none on this client
	return sh
end

local function buildHide()
	local b = CreateFrame("Button", nil, F.mmOver)
	F.listToggle = b
	b:RegisterForClicks("LeftButtonUp")
	b:SetHighlightTexture(HILIGHT, "ADD")
	F.listShadow = buildShadow(F.mmOver)
	b:SetScript("OnEnter", hideTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", function(self)
		ns.SetListHidden(not ns.ListHidden())
		if self:IsMouseOver() then
			hideTip(self) -- its new words under the pointer
		end
	end)
end

-- The arrow's art for the list's state, its box and the shadow's, and C1's seam and join (none with the list hidden;
-- the panel's own parts: ns.PlaceSwap), from ns.PlaceMapMode: only when one of them changed.
local function placeHide(B)
	local b, m, right = F.listToggle, B.map, B.side == "right"
	local key = table.concat({ tostring(B.hidden), B.side, B.hide.x, B.hide.y, L.k }, "|")
	if b.key == key then
		return
	end
	b.key = nil
	F.seamParts[1]:SetShown(not B.hidden)
	F.headJoin:SetShown(not B.hidden)
	local dir = ns.ListArrow(B.hidden, B.side)
	if b.dir ~= dir then
		b.dir = dir
		b:SetNormalTexture(ARROW:format(dir, "Up"))
		b:SetPushedTexture(ARROW:format(dir, "Down"))
	end
	ns.PlaceBox(b, ns.frame, B.hide)
	local sh = F.listShadow
	if sh then
		local info, S = sh.info, L.mm.hide.shadow
		local w, h = info.width or S.w, info.height or S.h
		ns.Place(sh, ns.frame, right and m.x + m.w - w or m.x, m.y + m.h - h, w, h)
		local q = sh.coords
		if #q == 8 then -- mirrored: the right corners where the left were
			if right then
				sh:SetTexCoord(unpack(q))
			else
				sh:SetTexCoord(q[5], q[6], q[7], q[8], q[1], q[2], q[3], q[4])
			end
		end
	end
	b.key = key
end

-- Whether the quest list is hidden: as the player left it, but not while the settings have it out (UI/Frame/Lend.lua).
function ns.ListHidden()
	return not ns.Lent("out") and ns.ListKeptHidden()
end

-- The window laid out again at once (the user: instant) where the list is hidden and it isn't laid out so, or the other way round. It keeps
-- the map where it is on screen: its left edge with the list on the right, its right edge with the list on the left. True when laid out.
function ns.SettleList()
	local f = ns.frame
	if L.mmBox.hidden == ns.ListHidden() or not f then
		return false
	end
	local right = ns.Setting("mapSide") == "left" and f:GetRight()
	ns.ApplyMode()
	local now = right and f:GetRight()
	if now then
		local left, top = f:GetLeft(), f:GetTop()
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (right - now), top)
		ns.SaveWindowPoint()
	end
	return true
end

-- The player hides or shows the quest list: saved. True when the window was laid out.
function ns.SetListHidden(on)
	ns.LeaveList()
	ns.SaveListHidden(on)
	return ns.SettleList()
end

-- A quest opened while the list is hidden brings it back, its page shown (the user's pick): true when laid out
-- (ns.OpenSwap, UI/Frame/Swap.lua).
function ns.ShowListForQuest()
	return ns.ListHidden() and ns.SetListHidden(false)
end

----------------------------------------
-- The band over the map: the world path (UI/Map/MapPath.lua), the docked map's nav bar and filter button on our slots
-- (UI/Map/MapDock.lua)
----------------------------------------
local function buildBand(f)
	local band = ns.Header(0, 1, f)
	F.mmBand = band
	F.mmCrumbSlot = CreateFrame("Frame", nil, band)
	F.mmFilterSlot = CreateFrame("Frame", nil, band)
	ns.BuildPath(band)
end

----------------------------------------
-- Building and placing
----------------------------------------
function ns.BuildMapMode()
	local f = ns.frame
	local host = CreateFrame("Frame", nil, f)
	F.mmMap = host
	host:EnableMouse(true)
	local bg = host:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(host)
	ns.PaintSolid(bg, C.mapBg)
	host.note = ns.Text(host, L.head.font, C.headLabel)
	host.note:SetPoint("CENTER", host, "CENTER", 0, 0)
	host.note:Hide()
	buildBand(f)
	ns.BuildMapChain(f) -- UI/Drawer/Pane/MapChain.lua
	buildMax(f)
	buildCover(f)
	buildHide()
	ns.ApplyLevels()
	ns.LevelMapOver()
end

-- What lies over and by the map, in L.mmBox's places.
function ns.PlaceMapMode()
	local f, B, H, R = ns.frame, L.mmBox, L.head, L.mm.crumb
	ns.PlaceBox(F.mmMap, f, B.map)
	local band = F.mmBand
	ns.PlaceBox(band, f, B.band)
	local cap = B.band.h - H.line
	band.fill:SetHeight(U(cap))
	ns.PlaceBarArt(band, B.band.x, B.band.w, cap)
	-- the bar centred in the band (flush with its fill); the filter button at the band's end, centred in the fill
	-- (both at R.scale: their sizes are Blizzard's, times it here)
	local ring = B.side == "right" -- the map on the left, its band under the book's ring
	local x, Fl, s = ring and R.ring or R.pad, R.filter, R.scale
	local size = Fl.size * s
	local w = math.min(B.band.w - x - Fl.r - size - Fl.gap * s, 600)
	local y = (cap - R.bar * s) / 2
	ns.Place(F.mmCrumbSlot, band, x, y, w, R.bar * s)
	ns.PlacePath(B.band.w, cap, x, ring)
	ns.Place(F.mmFilterSlot, band, B.band.w - Fl.r - size, (cap - size) / 2, size, size)
	placeHide(B)
	ns.PlaceOptions() -- the settings lie over the map
end

----------------------------------------
-- Laying out
----------------------------------------
-- Where every part goes, by the player's picks (Core/Layout/Arrange.lua): before the window is built, and when one of them changes.
function ns.Arrange()
	L.Arrange({ side = ns.Setting("mapSide"), chain = ns.Setting("mapChain"), hidden = ns.ListHidden(), xp = ns.WantsXPBar() })
end

-- The window laid out anew, its top-left where it is, and all of it drawn: a setting that moves its parts, the quest list hidden or
-- shown, a new scale.
function ns.ApplyMode()
	local f = ns.frame
	if not f then
		return
	end
	local left, top = f:GetLeft(), f:GetTop()
	ns.Arrange()
	if left and top then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		ns.SaveWindowPoint()
	end
	ns.Relayout()
	ns.Redraw()
end

-- The highest level reached, or no longer the highest: laid out again without the XP bar, or with it, and its switch in the settings says so.
function ns.SettleXPBar()
	if ns.frame and L.foot.on ~= ns.WantsXPBar() then
		ns.ApplyMode()
		ns.Opt.Refresh()
	end
end

----------------------------------------
-- Rendering: the band over the map (from ns.RenderDrawer, which draws Map mode's map)
----------------------------------------
-- ctx: the map's (nil without a quest or without Questie).
function ns.RenderMapBand(ctx)
	local Dock = ns.MapDock
	local note = Dock.Note()
	F.mmMap.note:SetText(note or "")
	F.mmMap.note:SetShown(note ~= nil)
	ns.RenderMapRest(F.mmMap, note, ctx) -- a placeholder map under the note (UI/Map/MapPlace.lua)
	-- docked, the path follows the game's own (ns.SyncPath); while it opens there is none
	if not Dock.Busy() then
		ns.RenderPath(ns.MapCrumbs(ctx))
	elseif not Dock.Docked() then
		ns.HidePath()
	end
end
