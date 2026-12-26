-- Clean Quest Log: the list's header and the header component (ns.Header; Map mode's band over the map uses it too).
-- The list's: the search glass, All and Ready (Ready: quests ready to turn in), your zone's pin, the sort button, the fold button. The cog
-- (ns.BuildCog, UI/Header/TitleBar.lua) is built here too, after the header.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local W8 = "Interface\\Buttons\\WHITE8X8"

local A = ns.HeadBox
local U = ns.U

----------------------------------------
-- The header component: fill, foot line; where its row puts things
----------------------------------------
local function width(fs)
	return (fs:GetText() or "") == "" and 0 or fs:GetStringWidth() / L.k
end

-- A header from x over w (window units) with its fill and foot line, a child of parent (the window when nil).
local function header(x, w, parent)
	local f = ns.frame
	local H = L.head
	local h = CreateFrame("Frame", nil, parent or f)
	ns.Place(h, f, x, H.y, w, H.cap + H.line)
	h:EnableMouse(true)
	local fill = h:CreateTexture(nil, "BACKGROUND")
	fill:SetTexture(W8)
	fill:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
	fill:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0)
	fill:SetHeight(U(H.cap))
	ns.PaintGradient(fill, C.headTop, C.headBottom)
	ns.BarArt(h) -- its stone (UI/Frame/BarArt.lua)
	ns.PlaceBarArt(h, x, w, H.cap)
	local line = h:CreateTexture(nil, "BORDER")
	ns.Media(line, "CapLine")
	ns.PaintVertex(line, C.capLine)
	line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
	line:SetHeight(U(H.line))
	h.fill, h.line = fill, line
	return h
end
ns.Header = header

-- Where a header's row puts something: x units in from the header's left, on the centre line.
local function at(region, h, x)
	ns.Anchor(region, "LEFT", h, "TOPLEFT", U(x), -U(L.head.mid))
end
ns.HeadAt = at

----------------------------------------
-- All and Ready: one control in two parts (round 60, 23 Dec 2026, docs/decisions/header.md), a dark well with the chosen part
-- lit as the pin and the sort button are (HeadBox.lua)
----------------------------------------
-- The words of the chosen part gold; the pointer's light over its half, a press darker with its words lower.
local function tabLook(b)
	local c = b.on and C.gold or b.over and C.headHover or C.headLabel
	ns.Ink(b.label, c)
	A.PaintVeil(b)
	local H = L.head
	local down = b.down and L.btnPress or 0
	ns.Anchor(b.label, "LEFT", b, "LEFT", U(H.tab.pad), -U(H.ink * H.font + down))
	ns.Anchor(b.count, "LEFT", b, "LEFT", U(b.countX or 0), -U(H.ink * H.sec + down))
end

-- A part: its label, then its count.
local function tab(on, text, onClick, tip)
	local H = L.head
	local b = CreateFrame("Button", nil, on)
	b.raise = 2 -- over what lights the chosen one
	b:SetHeight(U(H.ctl))
	b.label = ns.Text(b, H.font, C.headLabel)
	b.label:SetText(text)
	b.count = ns.Text(b, H.sec, C.headSec)
	ns.Paint(function()
		tabLook(b)
	end)
	ns.Press(b, tabLook, tip)
	b:SetScript("OnClick", onClick)
	return b
end

-- Its count, and whether it is the chosen one: the light goes to it at once.
local function setTab(b, on, count)
	local H, lit = L.head, F.listTabs.lit
	b.on = on
	b.count:SetText(count)
	b.countX = H.tab.pad + width(b.label) + H.gap
	b:SetWidth(U(ns.Whole(b.countX + width(b.count) + H.tab.pad)))
	tabLook(b)
	if on and lit.over ~= b then
		lit.over = b
		lit:SetAllPoints(b)
	end
end

-- Right to left from the pin; the well spans the two.
local function buildTabs(ctl)
	local f = CreateFrame("Frame", nil, ctl)
	F.listTabs = f
	A.Field(f)
	f.lit = A.Lit(f, L.head.tab.light)
	F.all = tab(f, "All", function()
		ns.SetFilter("all")
	end, function(self)
		ns.Tip(self, "All quests", { { key = "Quests", value = ns.M and (ns.M.count .. " of " .. ns.M.max) or "0" } })
	end)
	F.ready = tab(f, "Ready", function() -- no icon: the word says it (the user, 15 Dec 2026)
		ns.SetFilter("ready")
	end, function(self)
		local M = ns.M
		local xp = M and M.readyXP or 0 -- none told: at the highest level without Questie
		ns.Tip(self, "Ready to turn in", { { key = "Quests", value = tostring(M and M.readyN or 0) },
			xp > 0 and { key = "Experience", value = "+" .. ns.Logic.Fmt(xp) .. " XP" } or nil })
	end)
	F.ready:SetPoint("RIGHT", F.hereSwitch, "LEFT", -U(L.listHead.foldGap), 0)
	F.all:SetPoint("RIGHT", F.ready, "LEFT", 0, 0)
	f:SetPoint("TOPLEFT", F.all, "TOPLEFT", 0, 0)
	f:SetPoint("BOTTOMRIGHT", F.ready, "BOTTOMRIGHT", 0, 0)
	ns.LevelNew(f)
end

----------------------------------------
-- Building: the list's header, the top line, the cog
----------------------------------------
-- The fold button: shuts every zone (a minus), or opens them all when any is shut (a plus: ns.ToggleAll). Drawn as the pin and
-- the sort button (the user, 23 Dec 2026, docs/decisions/header.md), never lit: it has no on or off. Its tip says what a click
-- does now (ns.RenderToolbar says it again when that changes under the mouse).
local function foldTip(self)
	ns.Tip(self, self.allOn and "Collapse all" or "Expand all")
end

local function foldLook(b, fresh)
	if A.PaintSquare(b, false, fresh) then
		A.PaintIcon(b, b.glyph)
	end
end

local function buildFold(ctl)
	local fold = CreateFrame("Button", nil, ctl)
	F.fold = fold
	A.Square(fold)
	fold.glyph = fold:CreateTexture(nil, "ARTWORK")
	ns.Media(fold.glyph, "GlyphMinus")
	fold.glyph:SetSize(U(L.sort.icon), U(L.sort.icon))
	ns.Press(fold, foldLook, foldTip)
	fold:SetScript("OnClick", function()
		ns.ToggleAll()
	end)
	ns.Paint(function()
		foldLook(fold, true)
	end)
end

local function buildListHead()
	local LH = L.listHead
	local h = header(LH.x, LH.w)
	F.listHead = h
	-- The list's controls (all that is on the header's fill) on one frame, placed on h: Swap's page takes the header's row
	-- for its Back button, so they hide as one (UI/Frame/Swap.lua), and Swap's motion fades them as one (SwapMotion.lua).
	local ctl = CreateFrame("Frame", nil, h)
	ctl:SetAllPoints(h)
	F.listCtl = ctl
	buildFold(ctl)
	-- the rest from it leftwards, each hung on the one before, foldGap apart
	ns.BuildSortButton() -- UI/List/ListSort.lua
	ns.BuildHereSwitch() -- your zone first's pin (UI/List/ListHere.lua)
	buildTabs(ctl)
	ns.BuildSearch(ctl)
end

-- A foot line's twin at the headers' top, over the stone, across the window.
local function buildTopLine()
	local f = ns.frame
	local t = F.listHead:CreateTexture(nil, "BORDER")
	F.headTopLine = t
	ns.Media(t, "CapLine")
	ns.PaintVertex(t, C.capLine)
	local S = L.sec
	ns.Place(t, f, S.xl, L.head.topLine, S.xr - S.xl, L.head.line)
end

function ns.BuildToolbar()
	buildListHead()
	buildTopLine()
	ns.BuildCog()
end

----------------------------------------
-- Rendering: the list's header (from ns.RenderList, with allOn)
----------------------------------------
-- The fold button's size and left from the header's left: under the close box, its right edge; else endGap from the
-- end. Its right edge is the header's end (the page's Back bar ends there too, SwapBar.lua).
function ns.ListHeadFold()
	local LH, size, X = L.listHead, L.head.ctl, L.close
	if LH.x + LH.w >= L.sec.xr - 0.01 then
		return size, X.x + X.w - LH.x - size
	end
	return size, LH.w - LH.endGap - size
end

-- The list's controls x units over (Swap's motion, UI/Frame/SwapGlide.lua): the fold with all that hangs on it, the search's
-- glass and its field (F.searchWell; F.search is only the box you type in, and hangs in the field).
function ns.ShiftListCtl(x)
	local h, X = F.listHead, F.searchX
	local _, right = ns.ListHeadFold()
	at(F.fold, h, right + x)
	if X then
		at(F.searchBtn, h, X[1] + x)
		at(F.searchWell, h, X[1] + x)
	end
end

-- The list's header for the current model and filter; allOn (from Logic.Rows): every zone shown is open, so the
-- fold button shows minus, else plus.
function ns.RenderToolbar(allOn)
	local M = ns.M
	local LH = L.listHead
	local h = F.listHead
	local ready = ns.S.flt == "ready"
	local _, right = ns.ListHeadFold()
	at(F.fold, h, right)
	if allOn ~= nil and allOn ~= F.fold.allOn then
		F.fold.allOn = allOn
		ns.Media(F.fold.glyph, allOn and "GlyphMinus" or "GlyphPlus")
		if GameTooltip:IsOwned(F.fold) then
			foldTip(F.fold)
		end
	end
	setTab(F.all, not ready, M and (M.count .. "/" .. M.max) or "0/0")
	setTab(F.ready, ready, tostring(M and M.readyN or 0))
	local faint = ns.ListSampled() and LH.faint or 1 -- they count the player's own quests: not the settings' example's
	F.all:SetAlpha(faint)
	F.ready:SetAlpha(faint)
	-- The search: the glass at the left, its field from there to the pin's gap while open.
	F.searchX = { LH.tabX - LH.x, right - 2 * (LH.foldGap + L.head.ctl) - LH.foldGap }
	ns.PlaceSearch()
	ns.PaintHereSwitch()
	ns.PaintSortButton()
end
