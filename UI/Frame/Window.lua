-- Clean Quest Log: the window (ButtonFrameTemplate) and its opaque face, frame levels, and the drag with its saved
-- position (PLAN.md 4.3). BuildFrame builds the rest in today's order: the art (UI/Frame/FrameArt.lua), the title
-- bar and badge (UI/Header/TitleBar.lua) and the toast (UI/Popups/Toast.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Levels (PLAN.md 4.3): window L; drawer subtree L+1..L+8; face L+10 (L+9 was the drop shadow's, now free);
-- NineSlice (with the gild drawn in it) L+11; every other child L+12 and up; the sections' seams L+20 (over the
-- panes' edges, under the popup); the popup above the rest. A painted theme (THEMES-PLAN.md 8.3) adds its art at
-- L+21, over the panes' outer edges and the seams, and lifts the title, close box, toolbar and toast to L+22 over
-- it; classic moves nothing. Re-run whenever L changes.
------------------------------------------------------------------------------------------------------------------------
function ns.ApplyLevels()
	local f = ns.frame
	if not f then
		return
	end
	local base = f:GetFrameLevel()
	F.level = base
	local special = {}
	if F.drawer then
		ns.SetTreeLevel(F.drawer, base + 1)
		special[F.drawer] = true
	end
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
	if F.themeArt then
		special[F.themeArt] = true
	end
	for _, child in ipairs({ f:GetChildren() }) do
		if not special[child] then
			ns.SetTreeLevel(child, base + 12)
		end
	end
	if F.seams then
		ns.SetTreeLevel(F.seams, base + 20)
	end
	if F.themeArt then
		ns.SetTreeLevel(F.themeArt, base + 21)
		if ns.ThemeOn() then
			for _, fr in ipairs(ns.ThemeRaised()) do
				ns.SetTreeLevel(fr, base + 22)
			end
		end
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
		if button == "LeftButton" and cursorInTitle(f) then
			F.moving = true
			f:StartMoving()
		end
	end)
	face:SetScript("OnMouseUp", function()
		if F.moving then
			F.moving = false
			f:StopMovingOrSizing()
			savePoint(f)
		end
	end)

	ns.BuildFrameStone(f, face)
	ns.BuildTitleBar(f, face)
	ns.BuildFrameGild(f, chrome)
	ns.BuildBadge(chrome, f)
	ns.BuildToast(f)
	return f
end
