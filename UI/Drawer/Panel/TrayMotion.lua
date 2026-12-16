-- Clean Quest Log: the selection panel's motion (glide + fade). When what the panel shows changes, its top eases to the
-- new height (1 - (1 - t)^3 over Layout tray.motion.dur s) while the scroll area ends at its seam; its words fade out
-- over `fadeOut` s, the new ones are drawn and fade in over `fadeIn` (3p^2 - 2p^3). A change mid-way runs on from
-- where the panel is. One OnUpdate, set only while it moves. Opening, the first draw and no chain draw at once.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U
local K = ns.DrawerKit

----------------------------------------
-- The seam and the shelf (the chain panel round 2, 14 Dec 2026)
----------------------------------------
-- On a chain the panel is a shelf under the steps: the window's gold seam (GoldSeam, turned as the footer's) fills the
-- `seam` gap above it, and its plate takes the darker `shelf` shade; with no chain, the window's own shade, no seam.
local function shelf(on)
	local T, P = L.tray, L.plate
	local s = F.traySeam
	if not s then
		s = F.drawerBody:CreateTexture(nil, "OVERLAY")
		ns.Media(s, "GoldSeam")
		s:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
		s:SetPoint("TOPLEFT", F.tray, "TOPLEFT", 0, U(T.seam))
		s:SetPoint("BOTTOMRIGHT", F.tray, "TOPRIGHT", 0, 0)
		F.traySeam = s
	end
	s:SetShown(on)
	local top, foot = P.shadeTop, P.shadeBottom
	if on then
		top, foot = T.shelf[1], T.shelf[2]
	end
	if F.trayShade and F.trayShadeOn ~= on then
		F.trayShadeOn = on
		K.Gradient(F.trayShade, "VERTICAL", { 0, 0, 0, foot }, { 0, 0, 0, top })
	end
end

----------------------------------------
-- Placing
----------------------------------------
-- The panel's box: `top` down, `h` high, card `cardY` down, seam at seamY (nil: none); the scroll area ends there.
function ns.PlaceTray(top, h, cardY, seamY)
	local T = L.tray
	ns.Place(F.tray, ns.frame, T.x, top, T.w, h)
	F.trayPlate:SetTexCoord(L.PlateCoords(T.w, h))
	F.trayCard:SetSize(U(T.w), U(math.max(h - cardY, 1)))
	F.trayBox = { x = T.x, y = top, w = T.w, h = h }
	F.traySeamY = seamY
	shelf(seamY ~= nil)
	ns.PlaceSeams()
	if seamY and F.drawerArea then
		F.drawerArea:SetPoint("BOTTOMRIGHT", F.drawerBody, "BOTTOMRIGHT", 0, U(L.wing.y + L.wing.h - seamY))
	end
end

-- A chain's panel when its box moved (Map mode's drawer, sized to the panel and rows): placed on the new foot at
-- the height it has (the Overview's strip over its foot line, if it has one now), nothing drawn; false for the
-- places panel (it runs from the map down: drawn again).
function ns.ShiftTray()
	local b = F.trayBox
	if not (b and F.traySeamY) then
		return false
	end
	local top = L.TrayFoot() - b.h
	ns.PlaceTray(top, b.h, 0, top - L.tray.seam)
	ns.DrawerKit.PlaceStrip()
	return true
end

----------------------------------------
-- The motion
----------------------------------------
-- key: what the panel shows; h: height now; from, to, t: the run; a0: old words' alpha; draw: the new words.
local mo = {}
local mover

local function ease(p)
	return 1 - (1 - p) ^ 3
end

local function setCard(a)
	F.trayCard:SetAlpha(a)
	if F.tabArea then -- the chain's tabs' lists
		F.tabArea:SetAlpha(a)
	end
	F.trayCard:ClearAllPoints()
	F.trayCard:SetPoint("TOPLEFT", F.tray, "TOPLEFT", 0, 0)
end

local function tick(self, el)
	local M = L.tray.motion
	local was = mo.t
	mo.t = mo.t + el
	if was < M.dur then
		mo.h = mo.from + (mo.to - mo.from) * ease(math.min(1, mo.t / M.dur))
		local top = L.TrayFoot() - mo.h
		ns.PlaceTray(top, mo.h, 0, top - L.tray.seam)
	end
	if mo.draw and mo.t >= M.fadeOut then -- the old words are out: draw the new ones
		local draw = mo.draw
		mo.draw = nil
		draw()
	end
	local q = math.min(1, math.max(0, mo.t - M.fadeOut) / M.fadeIn)
	if mo.draw then
		setCard(mo.a0 * (1 - mo.t / M.fadeOut))
	else
		setCard(q * q * (3 - 2 * q))
	end
	if mo.t >= M.dur and q >= 1 then
		self:SetScript("OnUpdate", nil)
	end
end

-- After an error in the run (ST1): the panel at its new height, its new words drawn and whole; each part tried on its
-- own, so the part that failed can't stop the others.
local function placeEnd()
	local top = L.TrayFoot() - mo.h
	ns.PlaceTray(top, mo.h, 0, top - L.tray.seam)
end

local function tickEnd()
	local draw = mo.draw
	mo.draw, mo.t, mo.h = nil, L.tray.motion.dur, mo.to
	ns.Try("chain panel motion", placeEnd)
	if draw then
		ns.Try("chain panel motion", draw)
	end
	setCard(1)
end
local guardedTick = ns.Guard("chain panel motion", tick, tickEnd)

-- What the panel shows now (key; nil: no chain), the height it needs (h) and how to draw it (draw). Draws now, or
-- at the run's turn when it changed; returns the height to place the panel at now.
function ns.TrayMotion(key, h, draw)
	local moving = mover and mover:GetScript("OnUpdate") ~= nil
	if key == nil then
		if moving then
			mover:SetScript("OnUpdate", nil)
		end
		mo = {}
		setCard(1)
		return h
	end
	if mo.key and key ~= mo.key and L.tray.motion.dur > 0 and F.tray:IsVisible() then
		mo.key, mo.from, mo.to, mo.t = key, mo.h, h, 0
		mo.a0 = F.trayCard:GetAlpha()
		mo.draw = draw -- a draw still waiting from the run before is dropped: its words never showed
		mover = mover or CreateFrame("Frame")
		mover:SetScript("OnUpdate", guardedTick)
		return mo.h
	end
	mo.key = key
	if moving then -- the same words, new numbers (a kill credit): the run goes on to the new height
		mo.to = h
		if mo.draw then
			mo.draw = draw
		else
			draw()
		end
		return mo.h
	end
	draw()
	mo.h = h
	setCard(1)
	return h
end
