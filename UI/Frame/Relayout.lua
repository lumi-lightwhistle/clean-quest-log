-- Clean Quest Log: puts every part of the window where it lies (ns.Relayout, after ns.Arrange): as the build ends, and after each
-- change of what is shown or of its side.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

----------------------------------------
-- Re-placing (the build's own placements, in Boot's order)
----------------------------------------
-- The chain's pane at L.wing; what is in it: UI/Drawer/.
function ns.PlaceDrawer(f)
	local W = L.wing
	ns.Place(F.drawer, f or ns.frame, W.x, W.y, W.w, W.h)
	ns.PlacePane()
end

local function place(f)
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
	F.footer:SetShown(ns.Setting("xpShow")) -- the XP bar off: no footer (its seam: ns.PlaceSeams)
	ns.PlaceBox(F.pageStrip, f, L.strip)
	for _, key in ipairs({ "abandon", "track", "share", "stepBack" }) do
		ns.PlaceBox(F[key], f, L.buttons[key])
	end
	ns.PlaceDrawer(f)
end

local function bare(_, fn, ...)
	fn(...)
end

-- Every part in its place, then what the view shows. One that fails costs itself (kept for /cql check): the view shows in
-- any case, or the list would stand there while all else goes by the page (S.swapOpen). building: an error goes up instead, and the
-- window stands down (App/Boot.lua). Not drawn: who laid it out says what (ns.Redraw).
function ns.Relayout(building)
	local f, try = ns.frame, building and bare or ns.Try
	if f then
		try("lay-out", place, f)
		try("map band", ns.PlaceMapMode) -- UI/Frame/Mode.lua
		try("view", ns.PlaceSwap) -- UI/Frame/Swap.lua
	end
end
