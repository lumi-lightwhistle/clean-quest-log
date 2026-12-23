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

-- The panel: the one box the list and the page share (UI/Frame/Swap.lua).
local function panelBox()
	return L.list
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

-- What Settings > Textures lights beyond the parts below: the two bars, the zone headings in view, the foot of the list and
-- of the chain, the choices' box on the open quest.
local function foot(b, h, tag)
	return b and rect(b.x, b.y + b.h - h, b.w, h, tag)
end

local TARGET = {
	title = function()
		local T = L.tex.title
		return rect(T.x, T.y, L.win.w - T.x - T.right, T.h, "Title bar", true)
	end,
	path = function()
		return rect(L.sec.xl, L.head.y, L.sec.xr - L.sec.xl, L.head.cap, "Path and tabs", true)
	end,
	heads = function(page)
		if page then
			return boxOf(panelBox(), "Zone headings: in the list (Back shows it)")
		end
		for _, rows in ipairs({ F.listHeld and F.listHeld:IsVisible() and F.listHeld.rows or {}, F.rows }) do
			for _, row in ipairs(rows) do
				local b = row:IsVisible() and row.kind == "zone" and frameBox(row)
				if b and b.y >= L.list.y and b.y + b.h <= L.list.y + L.list.h then
					return boxOf(b, "Zone headings")
				end
			end
		end
		return boxOf(L.list, "Zone headings")
	end,
	open = function(page)
		if page then
			return boxOf(panelBox(), "Opened zone: in the list (Back shows it)")
		end
		local P = L.list
		for _, bed in ipairs(F.openBeds) do
			local b = bed:IsVisible() and frameBox(bed)
			local top, foot = b and math.max(b.y, P.y) or 0, b and math.min(b.y + b.h, P.y + P.h) or 0
			if foot - top > L.row.h then
				return rect(b.x, top, b.w, foot - top, "Opened zone")
			end
		end
		return boxOf(P, "Opened zone: open one to see it")
	end,
	listFoot = function(page)
		if page then
			return boxOf(panelBox(), "Foot of the list (Back shows it)")
		end
		return foot(L.list, L.foots.room, "Foot of the list")
	end,
	choose = function(page)
		local b = page and ns.ChooseBox()
		return b and boxOf(frameBox(b), "Reward choice box")
			or boxOf(page and L.page or panelBox(), "On a quest that lets you pick a reward")
	end,
	frame = function()
		return rect(0, 0, L.win.w, L.win.h, "The whole window")
	end,
	map = function()
		return L.mmBox and boxOf(L.mmBox.map, "Map")
	end,
	panel = function(page)
		local tag = page and "The quest, in the list's place" or "Where a quest opens: in the list's place"
		return boxOf(panelBox(), tag)
	end,
	list = function(page)
		if page then
			return boxOf(panelBox(), "Quest list (Back shows it)")
		end
		return boxOf(L.list, "Quest list")
	end,
	page = function(page)
		if not page then
			return boxOf(panelBox(), "Quest page (opens here)")
		end
		return boxOf(L.page, "Quest page")
	end,
	rewards = function(page)
		if not page then
			return boxOf(panelBox(), "Quest page (opens here)")
		end
		local pin = F.rwPin and F.rwPin:IsVisible() and frameBox(F.rwPin)
		return boxOf(pin or L.page, pin and "Rewards" or "Quest page: its rewards", true)
	end,
	chain = function(page)
		local place = ns.MapChain()
		if place == "tab" then
			return boxOf(not page and panelBox() or L.page, "Quest chain (a tab on the quest)")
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
	light.fill = K.Solid(light, "BACKGROUND", OC.accent, OC.litFill)
	light.fill:SetAllPoints()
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

function TARGET.chainFoot(page)
	local b = ns.DrawerIsOpen() and L.wing or TARGET.chain(page) -- as high as its steps, when it is open
	return b and foot(b, L.foots.room * L.tex.chain / L.tex.wide, "Foot of the chain")
end

-- Lights the part of the log for key (nil: none). Only while the log shows. bare: its edge alone, so the part's own shade
-- shows as it is (Settings > Textures).
function ns.OptionsLight(key, bare)
	local f = ns.frame
	local get = key and TARGET[key]
	local b = get and f and f:IsVisible() and get(ns.SwapView and ns.SwapView() == "page")
	if not b then
		if light then
			light:Hide()
		end
		return
	end
	if not light then
		build()
	end
	light.fill:SetShown(not bare)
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
