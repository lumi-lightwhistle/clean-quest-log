-- Clean Quest Log: the window (ButtonFrameTemplate), its opaque face, frame levels, and the drag with its saved
-- position. BuildFrame builds the rest in order (FrameArt, TitleBar, UI/Popups/Toast.lua). While the chain pane is
-- open the window is Layout `wide.dx` wider (ns.SetWide).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

----------------------------------------
-- Levels: window L; face L+10; NineSlice and its gild L+11; every other child L+12 and up; the book and, in Classic,
-- the ring's corner L+13 / L+14; the sections' seams L+20; the popup above. The XP bar's top layer sits at L+22, over
-- the footer seam and the frame's bottom rail. Re-run whenever L changes.
----------------------------------------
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
		ns.SetTreeLevel(F.resize, base + 21)
	end
	if F.xpf then
		ns.SetTreeLevel(F.xpf.top, base + 22)
	end
	if F.resize and F.resize.corner then
		ns.SetTreeLevel(F.resize.corner, base + 26) -- over the XP bar's crest and its hover frames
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

----------------------------------------
-- Building
----------------------------------------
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

-- Saves the window's place after a move or resize (UI/Frame/Resize.lua). A wide window is saved by its top left, so a
-- reload puts the shut window's left edge where the wide one's was.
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

	-- The face: an opaque, mouse-enabled frame over the window's rectangle. The template's regions move to it (font
	-- strings to the chrome frame), so nothing under it (the drawer) draws or takes input inside the window.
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
		if button == "LeftButton" and ns.Unlocked() and cursorInTitle(f) then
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

----------------------------------------
-- The wide window: the chain pane sits inside the window, which grows to the right
----------------------------------------
function ns.IsWide()
	return F.wide == true
end

-- Widens (on) or narrows the window at once, keeping its left edge. Opening remembers the shut anchor; shutting puts
-- it back (so a screen-clamped wide window leaves no shift), unless the player dragged the wide window: then its new
-- left and top are kept and saved.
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
	-- A dragged wide window may be anchored anywhere: read its left and top before the width changes.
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

-- Follows the width: the close box and the cog (+dx), the title knots (+dx / 2), the seams and Classic's line over the
-- headers. The title, the toast, the NineSlice, the stone and its edges follow by themselves.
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
	if ns.PlaceTitleButtons then
		ns.PlaceTitleButtons(dx) -- the mode button; Map mode's maximise (UI/Frame/Mode.lua)
	end
	for i, x in ipairs({ L.knots.x1, L.knots.x2 }) do
		if F.knots and F.knots[i] then
			ns.Place(F.knots[i], f, x + dx / 2, L.knots.y, L.knots.w, L.knots.h)
		end
	end
	ns.PlaceSeams()
	if F.headTopLine then
		local S = L.sec
		ns.Place(F.headTopLine, f, S.xl, L.head.topLine, S.xr + dx - S.xl, L.head.line)
	end
	ns.PlaceResize()
end
