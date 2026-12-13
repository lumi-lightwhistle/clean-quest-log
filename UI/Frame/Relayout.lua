-- Clean Quest Log: re-placing everything a pane width moves (the pane-size round's M3, 13 Dec 2026; split out of
-- UI/Frame/Resize.lua): ns.Relayout puts each box L.SetWidths (and M4's L.SetHeight) sets where the build puts it,
-- read as the build reads it, and ns.ApplyWidths / ns.ApplyHeight set new sizes and re-place at once. The tests check
-- a re-layout against a fresh build.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Re-placing at new widths (the build's own placements, in Boot's order)
------------------------------------------------------------------------------------------------------------------------
local function fitPlate(plate, w, h)
	if plate then
		plate:SetTexCoord(L.PlateCoords(w, h))
	end
end

-- The list's art: QuestLogBackground across the list at its own aspect (UI/List/ListPane.lua's build).
local function listArt()
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestLogBackground")
	local h = L.list.h
	if info and info.width and info.width > 0 then
		h = L.list.w * info.height / info.width
	end
	F.listArt:SetSize(U(L.list.w), U(h))
end

local function placeDrawer(f)
	local W, H, T = L.wing, L.head, L.tray
	local top = H.cap + H.line
	ns.Place(F.drawer, f, W.x, W.y, W.w, W.h)
	ns.Place(F.drawerBody, F.drawer, 0, top, W.w, W.h - top)
	fitPlate(F.drawerPlate, W.w, W.h - top)
	F.drawerContent:SetWidth(U(W.w))
	local box = F.trayBox
	if box then -- placed by the panel's last draw (ns.PlaceTray): its foot on the lip (sec.b0, which a height moves)
		box.x, box.w = T.x, T.w
		if F.traySeamY then -- on a chain: its own height, its top from the lip
			box.y = L.sec.b0 - box.h
		else -- no chain: from under the map down to the lip
			box.h = L.sec.b0 - box.y
		end
		ns.Place(F.tray, f, T.x, box.y, T.w, box.h)
		fitPlate(F.trayPlate, T.w, box.h)
		F.trayCard:SetWidth(U(T.w))
	else
		ns.PlaceBox(F.tray, f, T)
		fitPlate(F.trayPlate, T.w, T.h)
		F.trayCard:SetSize(U(T.w), U(T.h))
	end
	if F.trayTabs then
		local TB = T.tabs
		F.trayTabs:SetSize(U(T.w), U(T.h))
		ns.Place(F.tabOver, F.trayTabs, 0, TB.body, T.w, TB.bodyH)
		ns.Place(F.tabArea, F.tray, 0, TB.body, T.w, TB.bodyH)
		F.tabContent:SetWidth(U(T.w))
	end
	local slab = F.mapStripLabel
	if slab then
		local w = W.w * L.map.slab.w
		slab:SetWidth(U(w))
		if slab.band then
			slab.band:SetWidth(U(w * 0.68))
		end
	end
end

-- Every placement a pane width or the height moves, then the draws that read the widths (rows, page text, bar, drawer, buttons).
function ns.Relayout()
	local f = ns.frame
	if not f then
		return
	end
	local H, LH, PH, W = L.head, L.listHead, L.pageHead, L.wing
	f:SetSize(U(ns.IsWide() and L.wide.w or L.win.w), U(L.win.h))
	ns.PlaceWide() -- the close box, the cog, the lock, the knots, the seams, the line over the headers, the handles
	ns.PlaceBox(F.list, f, L.list)
	listArt()
	ns.Place(F.listArea, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	ns.PlaceBox(F.page, f, L.page)
	ns.Place(F.pageArea, f, L.ps.x, L.ps.y, L.ps.w, L.ps.h)
	F.pageContent:SetSize(U(L.ps.w), U(L.ps.h))
	ns.Place(F.listHead, f, LH.x, H.y, LH.w, H.cap + H.line)
	ns.Place(F.pageHead, f, PH.x, H.y, PH.w, H.cap + H.line)
	ns.Place(F.wingHead, f, W.x, H.y, W.w, H.cap + H.line)
	ns.PlaceBox(F.footer, f, L.foot)
	fitPlate(F.footerPlate, L.foot.w, L.foot.h)
	ns.PlaceBox(F.pageStrip, f, L.strip)
	local B = L.buttons
	for key, b in pairs({ abandon = F.abandon, track = F.track, share = F.share }) do
		ns.Place(b, f, B[key].x, B.y, B[key].w, B.h)
	end
	if F.xp then -- classic's old bar, hidden since F6
		ns.PlaceBox(F.xp.labels, f, L.xpl)
		ns.PlaceBox(F.xp.bar, f, L.xpb)
	end
	if F.toast then
		F.toast:SetSize(U(L.toast.w), U(L.toast.h))
	end
	placeDrawer(f)
	if ns.M then
		ns.RenderList()
		ns.RenderPage()
		ns.RenderXP()
		ns.RenderDrawer()
		ns.RenderButtons()
	end
end

-- New widths, placed and drawn at once.
function ns.ApplyWidths(w)
	L.SetWidths(w.list, w.page, w.chain)
	ns.Relayout()
end

-- A new height (M4, the corner grip), placed and drawn at once.
function ns.ApplyHeight(h)
	L.SetHeight(h)
	ns.Relayout()
end
