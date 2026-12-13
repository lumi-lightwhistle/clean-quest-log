-- Clean Quest Log: the selection panel's motion (the user's pick, 13 Dec 2026: "Glide + fade" from the panel review,
-- claude.ai/artifact/Jc84eBXRjEGDKCDWn6Enr5). On a chain, when what the panel shows changes (a picked step, a picked
-- place, another quest), its top eases to the new height (1 - (1 - t)^3 over Layout tray.motion.dur seconds), the
-- chain's scroll area ending at its seam all the way; its words fade out over `fadeOut` seconds, then the new ones
-- are drawn in place and fade in over `fadeIn` (3p^2 - 2p^3), running on past the box's end; the words never move
-- (the user, 13 Dec 2026: no shift, a longer fade in). A change mid-way runs on from where the panel is. One
-- OnUpdate, set only while it moves. The pane opening, the first draw and a quest with no chain draw at once.
local _, ns = ...
local L = ns.Layout
local F = ns.F

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Placing
------------------------------------------------------------------------------------------------------------------------
-- The panel's box: `top` down, `h` high, its card `cardY` down, its seam at seamY (nil: none, no chain). On a chain the
-- rows' scroll area ends at the seam.
function ns.PlaceTray(top, h, cardY, seamY)
	local T = L.tray
	ns.Place(F.tray, ns.frame, T.x, top, T.w, h)
	F.trayPlate:SetTexCoord(L.PlateCoords(T.w, h))
	F.trayCard:SetSize(U(T.w), U(math.max(h - cardY, 1)))
	F.trayBox = { x = T.x, y = top, w = T.w, h = h }
	F.traySeamY = seamY
	ns.PlaceSeams()
	if seamY and F.drawerArea then
		F.drawerArea:SetPoint("BOTTOMRIGHT", F.drawerBody, "BOTTOMRIGHT", 0, U(L.wing.y + L.wing.h - seamY))
	end
end

------------------------------------------------------------------------------------------------------------------------
-- The motion
------------------------------------------------------------------------------------------------------------------------
-- key: what the panel shows; h: its height now; from, to, t: the run; a0: the old words' alpha when it began; draw:
-- the new words, drawn at the run's turn.
local mo = {}
local mover

local function ease(p)
	return 1 - (1 - p) ^ 3
end

local function setCard(a)
	F.trayCard:SetAlpha(a)
	if F.tabArea then -- the chain's tabs' lists, the panel's own child (UI/Drawer/TrayTabs.lua)
		F.tabArea:SetAlpha(a)
	end
	F.trayCard:ClearAllPoints()
	F.trayCard:SetPoint("TOPLEFT", F.tray, "TOPLEFT", 0, 0)
end

local function tick(self, el)
	local M = L.tray.motion
	local was = mo.t
	mo.t = mo.t + el
	if was < M.dur then -- the box: till dur
		mo.h = mo.from + (mo.to - mo.from) * ease(math.min(1, mo.t / M.dur))
		local top = L.sec.b0 - mo.h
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

-- What the panel shows now (key; nil: no chain, which ends any run and shows the card), the height it needs (h) and
-- how to draw it (draw). Draws now, or at the run's turn when what it shows changed while it is on screen; returns
-- the height to place the panel at now.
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
		mover:SetScript("OnUpdate", tick)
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
