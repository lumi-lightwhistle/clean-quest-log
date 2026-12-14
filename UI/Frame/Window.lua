-- Clean Quest Log: the window (ButtonFrameTemplate), its opaque face, frame levels, and the drag with its saved
-- position. BuildFrame builds the rest in order (FrameArt, TitleBar, UI/Popups/Toast.lua).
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
	if F.xpf then
		ns.SetTreeLevel(F.xpf.top, base + 22)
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

-- Saves the window's place after a move.
function ns.SaveWindowPoint()
	savePoint(ns.frame)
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

-- The title row and what follows the window's width: the close box, the cog, the lock, the maximise button, the title
-- knots, the seams and Classic's line over the headers. The title, the toast, the NineSlice, the stone and its edges
-- follow by themselves.
function ns.PlaceTitleRow()
	local f = ns.frame
	if F.close then
		ns.Place(F.close, f, L.close.x, L.close.y, L.close.w, L.close.h)
	end
	if F.cog then
		ns.Place(F.cog, f, L.cog.x, L.cog.y, L.cog.w, L.cog.h)
	end
	if F.lock then
		ns.Place(F.lock, f, L.lock.x, L.lock.y, L.lock.w, L.lock.h)
	end
	if ns.PlaceTitleButtons then
		ns.PlaceTitleButtons() -- Map mode's maximise (UI/Frame/Mode.lua)
	end
	for i, x in ipairs({ L.knots.x1, L.knots.x2 }) do
		if F.knots and F.knots[i] then
			ns.Place(F.knots[i], f, x, L.knots.y, L.knots.w, L.knots.h)
		end
	end
	ns.PlaceSeams()
	if F.headTopLine then
		local S = L.sec
		ns.Place(F.headTopLine, f, S.xl, L.head.topLine, S.xr - S.xl, L.head.line)
	end
end
