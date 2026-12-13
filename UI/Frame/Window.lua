-- Clean Quest Log: the window (ButtonFrameTemplate) and its opaque face, frame levels, and the drag with its saved
-- position (PLAN.md 4.3). BuildFrame builds the rest in today's order: the art (UI/Frame/FrameArt.lua), the title
-- bar and badge (UI/Header/TitleBar.lua) and the toast (UI/Popups/Toast.lua). The wide window (build 2): while the
-- chain pane is open the window is Layout `wide.dx` wider, its right side moved out (ns.SetWide).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Levels (PLAN.md 4.3): window L; face L+10 (L+9 was the drop shadow's, now free; L+1..L+8, the sliding drawer's
-- until build 2, are free too); NineSlice (with the gild drawn in it) L+11; every other child L+12 and up (the pane
-- headers, the chain pane and the tray included); the book
-- and, in Classic, the ring's corner L+13 / L+14 (over the list's header); the sections' seams L+20 (over the panes'
-- edges, under the popup); the popup above the rest. The XP bar's top layer (its crest, glows, centre text and hit
-- frame) sits at L+22, over the footer seam and the frame's bottom rail, as the F6 mock draws it (12 Dec 2026). (The
-- painted themes' art at L+21 went with them, 13 Dec 2026.) Re-run whenever L changes.
------------------------------------------------------------------------------------------------------------------------
function ns.ApplyLevels()
	local f = ns.frame
	if not f then
		return
	end
	local base = f:GetFrameLevel()
	F.level = base
	local special = {}
	ns.SetTreeLevel(F.face, base + 10)
	special[F.face] = true
	if f.NineSlice then
		ns.SetTreeLevel(f.NineSlice, base + 11)
		special[f.NineSlice] = true
	end
	if F.popup then
		special[F.popup] = true
	end
	if F.seams then
		special[F.seams] = true
	end
	if F.resize then
		special[F.resize] = true
	end
	if F.ring then
		special[F.ring] = true
	end
	for _, child in ipairs({ f:GetChildren() }) do
		if not special[child] then
			ns.SetTreeLevel(child, base + 12)
		end
	end
	if F.ring then
		ns.SetTreeLevel(F.ring, base + 13)
	end
	if F.seams then
		ns.SetTreeLevel(F.seams, base + 20)
	end
	if F.resize then
		ns.SetTreeLevel(F.resize, base + 21) -- M3's handles, over the seams
	end
	if F.xpf then
		ns.SetTreeLevel(F.xpf.top, base + 22)
	end
	if F.resize and F.resize.corner then
		ns.SetTreeLevel(F.resize.corner, base + 26) -- M4's corner grip, over the XP bar's crest and its hover frames
	end
	if F.popup then
		ns.SetTreeLevel(F.popup, base + 30)
	end
end

-- A frame made after the window (a pooled row) gets its level from the same rule: its parent's level + 1.
function ns.LevelNew(frame)
	local parent = frame:GetParent()
	if parent then
		ns.SetTreeLevel(frame, parent:GetFrameLevel() + 1)
	end
end

------------------------------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------------------------------
local function savePoint(f)
	local point, _, rel, x, y = f:GetPoint(1)
	if point then
		ns.SavePoint(point, rel, x, y)
	end
end

local function cursorInTitle(f)
	local _, y = GetCursorPosition()
	local top = f:GetTop()
	if not (y and top) then
		return false
	end
	y = y / f:GetEffectiveScale()
	return top - y <= U(L.titleDrag.h)
end

-- After a move or a resize (UI/Frame/Resize.lua): saves the window's place. A wide window is saved by its top left
-- (a drag re-anchors it to the nearest point of the wide frame), so a reload (or a close with L / x) puts the shut
-- window's left edge where the wide one's was.
function ns.SaveWindowPoint()
	local f = ns.frame
	if F.wide then
		local left, top = f:GetLeft(), f:GetTop()
		if left and top then
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		F.wideMoved = true -- shutting keeps the dragged place (ns.SetWide)
	end
	savePoint(f)
end

function ns.BuildFrame()
	local f = CreateFrame("Frame", "CleanQuestLogFrame", UIParent, "ButtonFrameTemplate")
	ns.frame = f
	F.window = f
	f:SetSize(U(L.win.w), U(L.win.h))
	f:SetScale(1 / L.k)
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:Hide()
	local p = ns.db.point
	f:ClearAllPoints()
	if p and p[1] then
		f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
	else
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	end
	if f.Inset then
		f.Inset:Hide()
	end

	-- The face: an opaque, mouse-enabled frame over the window's rectangle. Every region the template drew on the
	-- window frame itself moves to it (font strings go to the chrome frame instead), so nothing under it (the drawer)
	-- draws or takes input inside the window.
	local face = CreateFrame("Frame", nil, f)
	F.face = face
	face:SetAllPoints(f)
	face:EnableMouse(true)
	local chrome = CreateFrame("Frame", nil, f)
	F.chrome = chrome
	chrome:SetAllPoints(f)
	chrome:EnableMouse(false)
	F.faceRegions = {}
	for _, region in ipairs({ f:GetRegions() }) do
		if region:IsObjectType("FontString") then
			region:SetParent(chrome)
		else
			region:SetParent(face)
			F.faceRegions[#F.faceRegions + 1] = region
		end
	end
	face:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" and ns.Unlocked() and cursorInTitle(f) then -- only while the lock is open (M3)
			F.moving = true
			f:StartMoving()
		end
	end)
	face:SetScript("OnMouseUp", function()
		if F.moving then
			F.moving = false
			f:StopMovingOrSizing()
			ns.SaveWindowPoint()
		end
	end)

	ns.BuildFrameStone(f, face)
	ns.BuildTitleBar(f, face)
	ns.BuildFrameGild(f, chrome)
	ns.BuildRing(f)
	ns.BuildToast(f)
	return f
end

------------------------------------------------------------------------------------------------------------------------
-- The wide window (build 2, 12 Dec 2026; mock P): the chain pane sits inside the window, which grows to the right
------------------------------------------------------------------------------------------------------------------------
function ns.IsWide()
	return F.wide == true
end

-- Widens (on) or narrows the window at once, keeping its left edge. Opening remembers the shut anchor and pins the
-- window by its top-left; shutting puts the shut anchor back (so a wide window the screen clamped leaves no shift),
-- unless the player dragged the wide window: then its new left and top are kept and saved. Nothing happens when
-- the width already matches.
function ns.SetWide(on)
	local f = ns.frame
	on = on and true or false
	if not f or (F.wide == true) == on then
		return
	end
	if on then
		F.shutPoint = { f:GetPoint(1) }
		F.wideMoved = false
		local left, top = f:GetLeft(), f:GetTop()
		if left and top then
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
	end
	-- A dragged wide window may be anchored anywhere (the drag re-anchors it): its left and top are read before the
	-- width changes.
	local left, top = f:GetLeft(), f:GetTop()
	F.wide = on
	f:SetWidth(U(on and L.wide.w or L.win.w))
	if not on then
		local p = F.shutPoint
		if F.wideMoved or not (p and p[1]) then
			if left and top then
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
				savePoint(f)
			end
		else
			f:ClearAllPoints()
			f:SetPoint(p[1], p[2] or UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
		end
		F.shutPoint, F.wideMoved = nil, nil
	end
	ns.PlaceWide()
end

-- What hangs off the window's right side or its centre follows the width: the close box and the cog (+dx), Classic's
-- title knots (+dx / 2), the seams, Classic's line over the headers and a painted theme's art. The title and the
-- toast are anchored to the window's top centre and follow by themselves; the NineSlice, the stone and its edges
-- stretch.
function ns.PlaceWide()
	local f = ns.frame
	local dx = ns.IsWide() and L.wide.dx or 0
	if F.close then
		ns.Place(F.close, f, L.close.x + dx, L.close.y, L.close.w, L.close.h)
	end
	if F.cog then
		ns.Place(F.cog, f, L.cog.x + dx, L.cog.y, L.cog.w, L.cog.h)
	end
	if F.lock then
		ns.Place(F.lock, f, L.lock.x + dx, L.lock.y, L.lock.w, L.lock.h)
	end
	for i, x in ipairs({ L.knots.x1, L.knots.x2 }) do
		if F.knots and F.knots[i] then
			ns.Place(F.knots[i], f, x + dx / 2, L.knots.y, L.knots.w, L.knots.h)
		end
	end
	if ns.PlaceSeams then
		ns.PlaceSeams()
	end
	if F.headTopLine then
		local S = L.sec
		ns.Place(F.headTopLine, f, S.xl, L.head.topLine, S.xr + dx - S.xl, L.head.line)
	end
	if ns.PlaceResize then
		ns.PlaceResize()
	end
end
