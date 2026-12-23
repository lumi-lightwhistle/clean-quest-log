-- Clean Quest Log: re-places everything Map mode's lay-out moves (ns.Relayout, after L.SetMapLayout). The tests check it
-- against a fresh build.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

----------------------------------------
-- Re-placing (the build's own placements, in Boot's order)
----------------------------------------
-- The chain pane at Layout wing (Map mode's chain box, Core/Layout/MapMode.lua); what is in it: UI/Drawer/.
function ns.PlaceDrawer(f)
	local W = L.wing
	ns.Place(F.drawer, f or ns.frame, W.x, W.y, W.w, W.h)
	ns.PlacePane()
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
	ns.PlaceSurface(F.listSurf, L.list.w, L.list.h)
	ns.Place(F.listArea, f, L.ls.x, L.ls.y, L.ls.w, L.ls.h)
	ns.PlaceBox(F.page, f, L.page)
	ns.Place(F.pageArea, f, L.ps.x, L.ps.y, L.ps.w, L.ps.h)
	F.pageContent:SetSize(U(L.ps.w), U(L.ps.h))
	ns.Place(F.listHead, f, LH.x, H.y, LH.w, H.cap + H.line)
	ns.PlaceBarArt(F.listHead, LH.x, LH.w, H.cap)
	ns.PlaceBox(F.footer, f, L.foot)
	F.footer:SetShown(ns.XPShow()) -- the XP bar off: no footer (its seam: ns.PlaceSeams)
	ns.PlaceBox(F.pageStrip, f, L.strip)
	local B = L.buttons
	for key, b in pairs({ abandon = F.abandon, track = F.track, share = F.share,
		stepBack = F.stepBack }) do
		ns.Place(b, f, B[key].x, B.y, B[key].w, B.h)
	end
	if F.toast then
		F.toast:SetSize(U(L.toast.w), U(L.toast.h))
	end
	ns.PlaceDrawer(f)
	ns.PlaceMapMode() -- Map mode's band and map host (UI/Frame/Mode.lua)
	ns.PlaceSwap() -- what Swap's view shows (UI/Frame/Swap.lua)
	if ns.M and not noDraw then
		ns.RenderList()
		ns.RenderPage()
		ns.RenderXP()
		ns.RenderDrawer()
		ns.RenderButtons()
	end
end
