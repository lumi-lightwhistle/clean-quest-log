-- Clean Quest Log: the list's header and the header component (ns.Header; Map mode's band over the map uses it too).
-- The list's: the search glass, the All | Ready tabs (Ready: quests ready to turn in), the fold button. The cog
-- (ns.BuildCog, UI/Header/TitleBar.lua) is built here too, after the header.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local W8 = "Interface\\Buttons\\WHITE8X8"

local U = ns.U

----------------------------------------
-- The header component: fill, foot line, tabs, divider
----------------------------------------
local function fade(tex, rgb, topA, bottomA)
	tex:SetTexture(W8)
	ns.Gradient(tex, "VERTICAL", rgb[1], rgb[2], rgb[3], bottomA, rgb[1], rgb[2], rgb[3], topA)
end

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

local function divider(h)
	local d = h:CreateTexture(nil, "ARTWORK")
	ns.PaintSolid(d, C.headDivider)
	d:SetSize(U(L.head.divider.w), U(L.head.divider.h))
	return d
end

-- Where a header's row puts something: x units in from the header's left (right with fromRight), on the centre line;
-- text a little lower, so its capitals centre on it.
local function at(region, h, x, fromRight)
	local y = L.head.mid -- units down from a header's top
	if region.isText == nil then
		region.isText = region:GetObjectType() == "FontString"
	end
	if region.isText then
		local _, size = region:GetFont()
		y = y + L.head.ink * (size or 0) / L.k
	end
	if fromRight then
		ns.Anchor(region, "RIGHT", h, "TOPRIGHT", -U(x), -U(y))
	else
		ns.Anchor(region, "LEFT", h, "TOPLEFT", U(x), -U(y))
	end
end
ns.HeadAt = at

-- A tab hangs from the header's top, covering the fill and foot line (its underline sits on the line's gold).
local function tabAt(b, h, x)
	ns.Anchor(b, "TOPLEFT", h, "TOPLEFT", U(x), 0)
end

-- With `hoverFill` a tab also lights under the mouse: L.pageHead.map's hover (white) when shut, onHover
-- (gold) when chosen; `fillKey` keeps the gradient set last.
local function tabLook(b)
	local chosen = b.on and not b.off
	local hov = b.hoverFill and b.hover and not b.off
	local c = chosen and (hov and C.headOnHover or C.gold) or (b.off and C.headOff) or (b.hover and C.headHover)
		or C.headLabel
	b.label:SetTextColor(c[1], c[2], c[3])
	local key = hov and (chosen and "onHover" or "hover") or (chosen and "tabOn")
	if b.hoverFill and key and key ~= b.fillKey then
		b.fillKey = key
		fade(b.lit, key == "hover" and { 1, 1, 1 } or C.gold, unpack(L.pageHead.map[key] or L.head.tabOn))
	end
	b.lit:SetShown(key and true or false)
	b.under:SetShown(chosen)
	if b.icon then
		b.icon:SetDesaturated(b.off and true or false)
		local v = b.off and 0.6 or 1
		b.icon:SetVertexColor(v, v, v)
	end
end

-- A tab: [icon] label [count], `pad` either side, `gap` between; lit and underlined when chosen; iconW / iconH size
-- the icon (nil for none). The button covers the fill and the foot line so the underline sits over the line's gold.
local function tab(h, text, iconW, iconH, onClick)
	local H = L.head
	local b = CreateFrame("Button", nil, h)
	b:SetHeight(U(H.cap + H.line))
	local lit = b:CreateTexture(nil, "BACKGROUND")
	lit:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	lit:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	lit:SetHeight(U(H.cap))
	local under = ns.PaintSolid(b:CreateTexture(nil, "ARTWORK"), C.gold)
	under:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -U(H.under.y))
	under:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -U(H.under.y))
	under:SetHeight(U(H.under.h))
	b.lit, b.under = lit, under
	if iconW then
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(U(iconW), U(iconH))
		b.iconW = iconW
	end
	b.label = ns.Text(b, H.font, C.headLabel)
	b.label:SetText(text)
	b.count = ns.Text(b, H.sec, C.headSec)
	ns.Paint(function()
		fade(lit, C.gold, H.tabOn[1], H.tabOn[2])
		b.fillKey = nil
		tabLook(b)
	end)
	b:SetScript("OnEnter", function(self)
		self.hover = true
		tabLook(self)
		if self.tip then
			self.tip(self)
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.hover = false
		tabLook(self)
		GameTooltip:Hide()
	end)
	b:SetScript("OnClick", onClick)
	return b
end

-- Lays a tab's parts out for its state and count; returns its width in units.
local function setTab(b, on, count, off)
	local H = L.head
	local pad = b.pad or H.pad
	b.on, b.off = on and true or false, off and true or false
	b.count:SetText(count or "")
	local x = pad
	if b.icon then
		at(b.icon, b, x)
		x = x + b.iconW + H.gap
	end
	at(b.label, b, x)
	x = x + width(b.label)
	if (count or "") ~= "" then
		x = x + H.gap
		at(b.count, b, x)
		x = x + width(b.count)
	end
	x = x + pad
	b:SetWidth(U(x))
	tabLook(b)
	return x
end

----------------------------------------
-- Building: the list's header, the top line, the cog
----------------------------------------
-- The fold button's tip, for what a click does now (ns.RenderToolbar says it again when that changes under the mouse).
local function foldTip(self)
	ns.Tip(self, self.allOn and "Collapse all" or "Expand all")
end

local function buildListHead()
	local LH = L.listHead
	local h = header(LH.x, LH.w)
	F.listHead = h
	-- The list's controls (the tabs, the search, the fold button) on one frame over the header's fill, placed on h:
	-- Swap's page takes the header's row for its Back button, so they hide as one (UI/Frame/Swap.lua), and Swap's
	-- motion fades them as one (SwapMotion.lua); the search still fades its own tabs under an open well.
	local ctl = CreateFrame("Frame", nil, h)
	ctl:SetAllPoints(h)
	F.listCtl = ctl
	F.all = tab(ctl, "All", nil, nil, function()
		ns.SetFilter("all")
	end)
	F.all.tip = function(self)
		ns.Tip(self, "All quests", { { key = "Quests", value = ns.M and (ns.M.count .. " of " .. ns.M.max) or "0" } })
	end
	h.divider = divider(ctl)
	F.ready = tab(ctl, "Ready", nil, nil, function() -- no icon: the word says it (the user, 15 Dec 2026)
		ns.SetFilter("ready")
	end)
	F.ready.tip = function(self)
		local M = ns.M
		ns.Tip(self, "Ready to turn in", {
			{ key = "Quests", value = tostring(M and M.readyN or 0) },
			{ key = "Experience", value = "+" .. ns.Logic.Fmt(M and M.readyXP or 0) .. " XP" },
		})
	end
	ns.BuildSearch(ctl)
	ns.BuildHereSwitch() -- your zone first's switch, after the Ready tab (UI/List/ListHere.lua)
	ns.BuildSortButton() -- then the sort button (UI/List/ListSort.lua)
	-- The fold button: shuts every zone, or opens them all when any is shut (Logic.ToggleAll).
	local fold = ns.RedSquare(ctl, { w = L.head.ctl, h = L.head.ctl, glyph = L.head.glyph }, "GlyphMinus")
	F.fold = fold
	fold:SetScript("OnClick", function()
		if ns.ToggleAll then
			ns.ToggleAll()
		end
	end)
	fold:SetScript("OnEnter", foldTip)
	fold:SetScript("OnLeave", GameTooltip_Hide)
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
-- The All | Ready tabs at F.listTabsX, dx units right (the search slips them as its well grows: F.listTabsDX).
function ns.PlaceListTabs()
	local X, h = F.listTabsX, F.listHead
	if not X then
		return
	end
	local dx = F.listTabsDX or 0
	tabAt(F.all, h, X.all + dx)
	at(h.divider, h, X.divider + dx)
	tabAt(F.ready, h, X.ready + dx)
end

-- The list's header for the current model and filter; allOn (from Logic.Rows): every zone shown is open, so the
-- fold button shows minus, else plus. The glass leads at L.listHead.tabX; the tabs, then your zone first's switch
-- (UI/List/ListHere.lua, L.here.switchGap after Ready) and the sort button, foldGap apart and before the fold button, which sits under the close
-- box when the header reaches it (Layout listHead).
-- The fold button's size and left from the header's left: under the close box, its face's size and right edge; else
-- head.ctl, endGap from the end. Its right edge is the header's end (the page's Back bar ends there too, SwapBar.lua).
function ns.ListHeadFold()
	local LH, H = L.listHead, L.head
	if LH.x + LH.w >= L.sec.xr - 0.01 then
		local X = L.close
		local size = X.w - 2 * X.rim
		return size, X.x + X.w - X.rim - LH.x - size
	end
	return H.ctl, LH.w - LH.endGap - H.ctl
end

function ns.RenderToolbar(allOn)
	local M = ns.M
	local LH, H = L.listHead, L.head
	local h = F.listHead
	local ready = ns.S.flt == "ready"
	local size, right = ns.ListHeadFold()
	F.fold:SetSize(U(size), U(size))
	at(F.fold, h, right)
	if allOn ~= nil and allOn ~= F.fold.allOn then
		F.fold.allOn = allOn
		ns.Media(F.fold.glyph, allOn and "GlyphMinus" or "GlyphPlus")
		if GameTooltip:IsOwned(F.fold) then
			foldTip(F.fold)
		end
	end
	local allW = setTab(F.all, not ready, M and (M.count .. "/" .. M.max) or "0/0")
	local readyW = setTab(F.ready, ready, tostring(M and M.readyN or 0))
	local x = right - 2 * (LH.foldGap + H.ctl) - L.here.switchGap - readyW - H.divider.w - allW
	F.listTabsX = { all = x, divider = x + allW, ready = x + allW + H.divider.w }
	ns.PlaceListTabs()
	-- The search: the glass at the left, its well from there to the tabs' end while open.
	F.searchX = { LH.tabX - LH.x, right - LH.foldGap }
	F.search:Show()
	F.searchBtn:SetShown(not ns.SearchOpen())
	ns.PlaceSearch()
	ns.PaintHereSwitch()
	ns.PaintSortButton()
end
