-- Clean Quest Log: the pane headers (header-ux round 2, built 11 Dec 2026 as "build 1: headers"; they replace the
-- toolbar row): one header component on top of the list and of the page. The list's: the search glass at the left
-- (13 Dec 2026, the user's: after Clean Quest Tracker's, it grows over the header), the All | Ready tabs at the right
-- (Ready filters the list to quests ready to turn in), the fold button (- / +). The page's: the selected
-- quest's zone and level, and the Map button at the right end (the design round's B1 tab since build C, 12 Dec 2026:
-- no rule before it, a fill under the mouse; it opens and shuts the chain pane, which widens the window: build 2). The
-- chain pane's own header is built from the same component (ns.Header, UI/Drawer). The cog beside the close box is
-- built here too, by UI/Header/TitleBar.lua's ns.BuildCog, after the headers (its menu: Settings/Ideas.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local W8 = "Interface\\Buttons\\WHITE8X8"
local MAP_ICON = "Interface\\AddOns\\Questie\\Icons\\map_scroll.png" -- Questie's own map scroll, as the mock's Map

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The header component: a frame over the section's top with its fill and foot line; tabs; the divider
------------------------------------------------------------------------------------------------------------------------
-- A vertical gradient of one colour from alpha topA to bottomA.
local function fade(tex, rgb, topA, bottomA)
	tex:SetTexture(W8)
	local ok = false
	if CreateColor then
		ok = pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(rgb[1], rgb[2], rgb[3], bottomA),
			CreateColor(rgb[1], rgb[2], rgb[3], topA))
	end
	if not ok and tex.SetGradientAlpha then
		pcall(tex.SetGradientAlpha, tex, "VERTICAL", rgb[1], rgb[2], rgb[3], bottomA, rgb[1], rgb[2], rgb[3], topA)
	end
end

-- Text width in units.
local function width(fs)
	return (fs:GetText() or "") == "" and 0 or fs:GetStringWidth() / L.k
end

-- A header from x over w (window units): the fill (cap high) and the foot line under it; a child of parent (the
-- window when nil), placed on the window.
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
	ns.SetGradient(fill, C.headTop, C.headBottom)
	local line = h:CreateTexture(nil, "BORDER")
	ns.Media(line, "CapLine")
	line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
	line:SetHeight(U(H.line))
	h.fill, h.line = fill, line
	return h
end
ns.Header = header

-- The 1-px rule between neighbouring tabs, on a header.
local function divider(h)
	local d = h:CreateTexture(nil, "ARTWORK")
	local c = C.headDivider
	d:SetColorTexture(c[1], c[2], c[3], c[4])
	d:SetSize(U(L.head.divider.w), U(L.head.divider.h))
	return d
end

-- The headers' centre line: units down from a header's top (L.head.mid).
function ns.HeadMid()
	return L.head.mid
end

-- Where a header's row puts something: its left edge x units in from the header's left (its right edge in from the
-- right with fromRight), on the centre line; text a little lower, so its capitals centre on it.
local function at(region, h, x, fromRight)
	local y = ns.HeadMid()
	if region:GetObjectType() == "FontString" then
		local _, size = region:GetFont()
		y = y + L.head.ink * (size or 0) / L.k
	end
	region:ClearAllPoints()
	if fromRight then
		region:SetPoint("RIGHT", h, "TOPRIGHT", -U(x), -U(y))
	else
		region:SetPoint("LEFT", h, "TOPLEFT", U(x), -U(y))
	end
end
ns.HeadAt = at

-- A tab hangs from the header's top (it covers the fill and the foot line: its underline sits on the line's gold).
local function tabAt(b, h, x)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", h, "TOPLEFT", U(x), 0)
end

-- A tab with `hoverFill` (the Map tab, B1) also lights under the mouse: L.pageHead.map's hover (white) when shut,
-- onHover (gold) when chosen; `fillKey` keeps the gradient set last.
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

-- A tab (the mock's .seg): [icon] label [count], `pad` either side, `gap` between; lit and underlined when chosen.
-- iconW / iconH: an icon before the label (nil for none). The button covers the fill and the foot line, so its
-- underline can sit over the line's gold.
local function tab(h, text, iconW, iconH, onClick)
	local H = L.head
	local b = CreateFrame("Button", nil, h)
	b:SetHeight(U(H.cap + H.line))
	local lit = b:CreateTexture(nil, "BACKGROUND")
	lit:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	lit:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	lit:SetHeight(U(H.cap))
	fade(lit, C.gold, H.tabOn[1], H.tabOn[2])
	local under = b:CreateTexture(nil, "ARTWORK")
	under:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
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

-- Lays a tab's parts out for its state and count; returns its width in units (`pad`: the tab's own, else the header's).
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

------------------------------------------------------------------------------------------------------------------------
-- Building: the two headers, Classic's top line, the cog
------------------------------------------------------------------------------------------------------------------------
local function buildListHead()
	local LH = L.listHead
	local h = header(LH.x, LH.w)
	F.listHead = h
	-- All | Ready: what the list shows.
	F.all = tab(h, "All", nil, nil, function()
		ns.SetFilter("all")
	end)
	F.all.tip = function(self)
		ns.Tip(self, "All quests", { { key = "Quests", value = ns.M and (ns.M.count .. " of " .. ns.M.max) or "0" } })
	end
	h.divider = divider(h)
	F.ready = tab(h, "Ready", LH.ready.w, LH.ready.h, function()
		ns.SetFilter("ready")
	end)
	ns.ReadyIcon(F.ready.icon)
	F.ready.tip = function(self)
		local M = ns.M
		ns.Tip(self, "Ready to turn in", {
			{ key = "Quests", value = tostring(M and M.readyN or 0) },
			{ key = "Experience", value = "+" .. ns.Logic.Fmt(M and M.readyXP or 0) .. " XP" },
		})
	end
	ns.BuildSearch(h) -- the glass and its well (UI/Header/Search.lua)
	-- The fold button: shuts every zone, or opens them all when any is shut (Logic.ToggleAll).
	local fold = ns.RedSquare(h, { w = L.head.ctl, h = L.head.ctl, glyph = L.head.glyph }, "GlyphMinus")
	F.fold = fold
	fold:SetScript("OnClick", function()
		if ns.ToggleAll then
			ns.ToggleAll()
		end
	end)
	fold:SetScript("OnEnter", function(self)
		ns.Tip(self, self.allOn and "Collapse all" or "Expand all")
	end)
	fold:SetScript("OnLeave", GameTooltip_Hide)
end

local function buildPageHead()
	local PH = L.pageHead
	local h = header(PH.x, PH.w)
	F.pageHead = h
	h.zone = ns.Text(h, L.head.font, C.headLabel)
	h.level = ns.Text(h, L.head.sec, C.headSec)
	-- The Map button: the design round's B1 tab (build C), lit while the pane is open, a fill under the mouse.
	F.mapBtn = tab(h, "Map", PH.icon, PH.icon, function(self)
		if not self.off and ns.PaneCan() then
			ns.SetDrawer(not ns.DrawerIsOpen())
			if GameTooltip.IsOwned and GameTooltip:IsOwned(self) then
				self.tip(self) -- the tooltip under the pointer follows: "Close the map" once it opened
			end
		end
	end)
	F.mapBtn.pad, F.mapBtn.hoverFill = PH.map.pad, true
	local icon = F.mapBtn.icon
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Questie") then
		icon:SetTexture(MAP_ICON)
	else
		ns.Media(icon, "ChainLink")
	end
	F.mapBtn.tip = function(self)
		if not self.off then
			ns.Tip(self, ns.DrawerIsOpen() and "Close the map" or "Open the map")
		else
			local why = ns.Questie.QuestieReady() and "No quest selected." or "The map and chain need Questie."
			ns.Tip(self, "Map", { { key = why, dim = true } })
		end
	end
end

-- Classic has no line at the headers' top (a painted frame's header band ends in its own, at 30.4): a foot line's
-- twin over the stone, across both headers.
local function buildTopLine()
	local f = ns.frame
	local t = F.listHead:CreateTexture(nil, "BORDER")
	F.headTopLine = t
	ns.Media(t, "CapLine")
	local S = L.sec
	ns.Place(t, f, S.xl, L.head.topLine, S.xr - S.xl, L.head.line)
end

function ns.BuildToolbar()
	buildListHead()
	buildPageHead()
	buildTopLine()
	ns.BuildCog() -- UI/Header/TitleBar.lua
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering: the list's header (from ns.RenderList, with allOn) and the page's (the selection, the drawer)
------------------------------------------------------------------------------------------------------------------------
-- The page's header: the selected quest's zone and level; the Map button, chosen while the drawer is open, greyed
-- when it can't open (ns.PaneCan: no Questie, no quest). Called by ns.RenderToolbar and when the pane opens or shuts.
function ns.RenderPageHead()
	local h = F.pageHead
	if not h then
		return
	end
	local PH, H = L.pageHead, L.head
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	local can = q and ns.PaneCan() or false
	local mapW = setTab(F.mapBtn, can and ns.DrawerIsOpen(), nil, not can)
	local right = PH.w - PH.endGap - mapW
	tabAt(F.mapBtn, h, right)
	h.zone:SetText(q and q.zone or "")
	h.level:SetText((q and (q.level or 0) > 0) and ("Level " .. q.level) or "")
	-- The zone gives way first: it is cut short before it reaches the level's room.
	local roomZ = right - PH.zoneL - H.pad - (h.level:GetText() ~= "" and PH.levelGap + width(h.level) or 0)
	h.zone:SetWidth(0)
	local zw = math.max(0, math.min(width(h.zone), roomZ))
	h.zone:SetWidth(U(zw))
	at(h.zone, h, PH.zoneL)
	at(h.level, h, PH.zoneL + zw + PH.levelGap)
end

-- The All | Ready tabs at their places (F.listTabsX, from ns.RenderToolbar), dx units to the right (the search slips
-- them right as its well grows over them: UI/Header/Search.lua sets F.listTabsDX).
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

-- The list's header for the current model, filter and ideas; allOn (from Logic.Rows): every zone shown is open, so
-- the fold button shuts them (minus), else it opens them (plus). The search glass leads at the tabs' old start, past
-- the book's ring (L.listHead.tabX); the tabs end foldGap before the fold button.
function ns.RenderToolbar(allOn)
	local M = ns.M
	local LH, H = L.listHead, L.head
	local h = F.listHead
	local ready = ns.S.flt == "ready"
	local right = LH.w - LH.endGap - H.ctl
	at(F.fold, h, right)
	if allOn ~= nil then
		F.fold.allOn = allOn
		ns.Media(F.fold.glyph, allOn and "GlyphMinus" or "GlyphPlus")
	end
	local allW = setTab(F.all, not ready, M and (M.count .. "/" .. M.max) or "0/0")
	local readyW = setTab(F.ready, ready, tostring(M and M.readyN or 0))
	local x = right - LH.foldGap - readyW - H.divider.w - allW
	F.listTabsX = { all = x, divider = x + allW, ready = x + allW + H.divider.w }
	ns.PlaceListTabs()
	-- The search: the glass at the left, its well from there to the tabs' end while open (UI/Header/Search.lua).
	F.searchX = { LH.tabX - LH.x, right - LH.foldGap }
	local search = ns.Idea("search")
	F.search:SetShown(search)
	if not search then
		ns.CloseSearch() -- a hidden box mustn't keep filtering the list
		F.search:ClearFocus()
		if (F.search:GetText() or "") ~= "" then
			F.search:SetText("")
		end
	end
	F.searchBtn:SetShown(search and not ns.SearchOpen())
	ns.PlaceSearch()
	F.headTopLine:Show()
	ns.RenderPageHead()
end
