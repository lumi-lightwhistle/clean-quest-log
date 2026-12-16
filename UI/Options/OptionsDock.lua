-- Clean Quest Log: where the settings window sits (docked beside the log, ns.PlaceOptions) and the light it puts over
-- the log: pointing at a setting edges the part of the log it changes in bronze, with its name on a chip (the mock's
-- light, as Clean Quest Tracker shades the part of its tracker a setting changes).
-- Ported from Clean Quest Tracker 0.10.1; tools/cqt_drift.py compares the two.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local O, OC, A = L.opt, C.opt, C.optA
local U = ns.U
local K = ns.Opt

----------------------------------------
-- Docking
----------------------------------------
-- Beside the log, `dock` from its right edge; on its left when the screen has no room on the right; with no room
-- either side, on the right pulled back onto the screen (over the log's edge). Runs as it opens and when the log moves.
function ns.PlaceOptions()
	local f, panel = ns.frame, F.options
	if not (panel and f) then
		return
	end
	local left, right = f:GetLeft(), f:GetRight()
	local need = U(O.dock + O.w)
	local x, side = U(O.dock), "right"
	if left and right then
		local screen = UIParent:GetRight() * UIParent:GetEffectiveScale() / f:GetEffectiveScale()
		if right + need > screen then
			if left - need >= 0 then
				x, side = -U(O.dock), "left"
			else
				x = U(O.dock) - (right + need - screen)
			end
		end
	end
	panel:ClearAllPoints()
	if side == "right" then
		panel:SetPoint("TOPLEFT", f, "TOPRIGHT", x, 0)
		panel:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", x, 0)
	else
		panel:SetPoint("TOPRIGHT", f, "TOPLEFT", x, 0)
		panel:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", x, 0)
	end
end

----------------------------------------
-- The light: the part of the log a setting changes, by its spec's `light` key
----------------------------------------
local function rect(x, y, w, h, tag, under)
	return { x = x, y = y, w = w, h = h, tag = tag, under = under }
end

local function boxOf(b, tag, under)
	return rect(b.x, b.y, b.w, b.h, tag, under)
end

-- The panel: the list and the page together (with Swap, the one box both share).
local function panelBox()
	local li, pg = L.list, L.page
	local y0, y1 = math.min(li.y, pg.y), math.max(li.y + li.h, pg.y + pg.h)
	return { x = li.x, y = y0, w = li.w, h = y1 - y0 }
end

-- A shown frame's box in the log's units.
local function frameBox(fr)
	local f = ns.frame
	local l, t, r, b = fr:GetLeft(), fr:GetTop(), fr:GetRight(), fr:GetBottom()
	if not (l and f:GetLeft()) then
		return nil
	end
	return { x = (l - f:GetLeft()) / L.k, y = (f:GetTop() - t) / L.k, w = (r - l) / L.k, h = (t - b) / L.k }
end

local TARGET = {
	frame = function()
		return rect(0, 0, L.win.w, L.win.h, "The whole window")
	end,
	map = function()
		return L.mmBox and boxOf(L.mmBox.map, "Map")
	end,
	panel = function(swap, page)
		local tag = not swap and "Where a quest opens: under the list"
			or page and "The quest, in the list's place" or "Where a quest opens: in the list's place"
		return boxOf(panelBox(), tag)
	end,
	list = function(swap, page)
		if swap and page then
			return boxOf(panelBox(), "Quest list (Back shows it)")
		end
		return boxOf(L.list, "Quest list")
	end,
	head = function(swap, page)
		local H, LH = L.head, L.listHead
		return rect(LH.x, H.y, LH.w, H.cap + H.line,
			(swap and page) and "The list's header (Back shows it)" or "The list's header")
	end,
	page = function(swap, page)
		if swap and not page then
			return boxOf(panelBox(), "Quest page (opens here)")
		end
		return boxOf(L.page, "Quest page")
	end,
	rewards = function(swap, page)
		if swap and not page then
			return boxOf(panelBox(), "Quest page (opens here)")
		end
		local pin = F.rwPin and F.rwPin:IsVisible() and frameBox(F.rwPin)
		return boxOf(pin or L.page, pin and "Rewards" or "Quest page: its rewards", true)
	end,
	chain = function(swap, page)
		local place = ns.MapChain()
		if place == "tab" then
			return boxOf((swap and not page) and panelBox() or L.page, "Quest chain (a tab on the quest)")
		end
		return L.mmBox and boxOf(L.MapChainBox(place), "Quest chain (opens here)")
	end,
	xp = function()
		local S, Ft = L.sec, L.foot
		if not ns.XPShow() then
			return rect(Ft.x, S.bot, Ft.w, L.win.h - S.bot, "XP bar: off, the window ends under the panes", true)
		end
		return rect(Ft.x, S.bot, Ft.w, S.b0 - S.bot, "XP bar", true)
	end,
}

local light

local function build()
	local f = ns.frame
	light = CreateFrame("Frame", nil, UIParent) -- its own strata: over Blizzard's docked map too
	F.optLight = light
	light:SetFrameStrata("DIALOG")
	light:EnableMouse(false)
	K.Solid(light, "BACKGROUND", OC.accent, OC.litFill):SetAllPoints()
	local e = O.lit.edge
	local edges = {}
	for i = 1, 4 do
		edges[i] = K.Solid(light, "BORDER", OC.accent, OC.litEdge)
	end
	edges[1]:SetPoint("TOPLEFT") edges[1]:SetPoint("TOPRIGHT") edges[1]:SetHeight(U(e))
	edges[2]:SetPoint("BOTTOMLEFT") edges[2]:SetPoint("BOTTOMRIGHT") edges[2]:SetHeight(U(e))
	edges[3]:SetPoint("TOPLEFT") edges[3]:SetPoint("BOTTOMLEFT") edges[3]:SetWidth(U(e))
	edges[4]:SetPoint("TOPRIGHT") edges[4]:SetPoint("BOTTOMRIGHT") edges[4]:SetWidth(U(e))
	local chip = CreateFrame("Frame", nil, light)
	light.chip = chip
	chip:SetHeight(U(O.lit.chip))
	K.Solid(chip, "BACKGROUND", OC.window, A.chip):SetAllPoints()
	K.Outline(chip, OC.accent, A.chipEdge)
	chip.text = K.Text(chip, O.font.chip, 1, OC.accent)
	chip.text:SetPoint("LEFT", U(O.lit.chipX), 0)
	light:SetScale(f:GetScale())
end

-- Lights the part of the log for key (nil: none). Only while the log shows.
function ns.OptionsLight(key)
	local f = ns.frame
	local get = key and TARGET[key]
	local b = get and f and f:IsVisible() and get(ns.MapSel() == "swap", ns.SwapView and ns.SwapView() == "page")
	if not b then
		if light then
			light:Hide()
		end
		return
	end
	if not light then
		build()
	end
	light:SetScale(f:GetScale())
	light:ClearAllPoints()
	light:SetPoint("TOPLEFT", f, "TOPLEFT", U(b.x), -U(b.y))
	light:SetSize(U(b.w), U(b.h))
	local chip = light.chip
	chip.text:SetText(b.tag)
	chip:SetWidth(chip.text:GetStringWidth() + U(2 * O.lit.chipX))
	chip:ClearAllPoints()
	if b.under then
		chip:SetPoint("TOPLEFT", light, "BOTTOMLEFT", 0, -U(O.lit.chipGap))
	else
		chip:SetPoint("BOTTOMLEFT", light, "TOPLEFT", 0, U(O.lit.chipGap))
	end
	light:Show()
end
