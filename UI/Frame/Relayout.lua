-- Clean Quest Log: re-places everything Map mode's lay-out moves (ns.Relayout, after L.SetMapLayout). The tests check it
-- against a fresh build.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

----------------------------------------
-- Re-placing (the build's own placements, in Boot's order)
----------------------------------------
local function fitPlate(plate, w, h)
	if plate then
		plate:SetTexCoord(L.PlateCoords(w, h))
	end
end

-- The list's art: QuestLogBackground across the list at its own aspect.
local function listArt()
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestLogBackground")
	local h = L.list.h
	if info and info.width and info.width > 0 then
		h = L.list.w * info.height / info.width
	end
	F.listArt:SetSize(U(L.list.w), U(h))
end

-- The chain pane and its panel at Layout wing / tray (Map mode's chain box, Core/Layout/MapMode.lua).
function ns.PlaceDrawer(f)
	f = f or ns.frame
	local W, T = L.wing, L.tray
	ns.Place(F.drawer, f, W.x, W.y, W.w, W.h)
	ns.Place(F.drawerBody, F.drawer, 0, 0, W.w, W.h)
	fitPlate(F.drawerPlate, W.w, W.h)
	F.drawerContent:SetWidth(U(W.w))
	local box = F.trayBox
	if box then -- placed by ns.PlaceTray's last draw: its foot on the chain box's (L.TrayFoot)
		box.x, box.w = T.x, T.w
		if F.traySeamY then -- on a chain: its own height, its top from the lip
			box.y = L.TrayFoot() - box.h
		else -- no chain: from under the map down to the lip
			box.h = L.TrayFoot() - box.y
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
end

-- Every placement Map mode's lay-out moves, then the draws that read them (noDraw: the caller draws, ns.PickQuest).
function ns.Relayout(noDraw)
	local f = ns.frame
	if not f then
		return
	end
	local H, LH = L.head, L.listHead
	f:SetSize(U(L.win.w), U(L.win.h))
	ns.PlaceTitleRow()
	ns.PlaceBox(F.list, f, L.list)
	listArt()
	ns.Place(F.listArea, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	ns.PlaceBox(F.page, f, L.page)
	ns.Place(F.pageArea, f, L.ps.x, L.ps.y, L.ps.w, L.ps.h)
	F.pageContent:SetSize(U(L.ps.w), U(L.ps.h))
	ns.Place(F.listHead, f, LH.x, H.y, LH.w, H.cap + H.line)
	ns.PlaceBox(F.footer, f, L.foot)
	fitPlate(F.footerPlate, L.foot.w, L.foot.h)
	F.footer:SetShown(ns.XPShow()) -- the XP bar off: no footer (its seam: ns.PlaceSeams)
	ns.PlaceBox(F.pageStrip, f, L.strip)
	local B = L.buttons
	for key, b in pairs({ abandon = F.abandon, track = F.track, share = F.share }) do
		ns.Place(b, f, B[key].x, B.y, B[key].w, B.h)
	end
	if F.toast then
		F.toast:SetSize(U(L.toast.w), U(L.toast.h))
	end
	ns.PlaceDrawer(f)
	ns.PlaceMapMode() -- Map mode's band, map host and grip (UI/Frame/Mode.lua)
	ns.PlaceSwap() -- what Swap's view shows (UI/Frame/Swap.lua)
	if ns.M and not noDraw then
		ns.RenderList()
		ns.RenderPage()
		ns.RenderXP()
		ns.RenderDrawer()
		ns.RenderButtons()
	end
end
