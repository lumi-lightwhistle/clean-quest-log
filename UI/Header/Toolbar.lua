-- Clean Quest Log: the pane headers (header-ux round 2, built 11 Dec 2026 as "build 1: headers"; they replace the
-- toolbar row): one header component on top of the list and of the page. The list's: the All | Ready tabs (Ready
-- filters the list to quests ready to turn in), the search box, the fold button (- / +). The page's: the selected
-- quest's zone and level, and the Map button at the right end (it opens and shuts the chain pane, which widens the
-- window: build 2). The chain pane's own header is built from the same component (ns.Header, UI/Drawer). Also the
-- cog, beside the close box in the title bar. The cog's menu is in Settings/Ideas.lua.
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

-- The headers' centre line for the frame picked: units down from a header's top (L.head.mid).
function ns.HeadMid()
	local id, detail = ns.Theme()
	local mid = L.head.mid
	return id == "classic" and mid.classic or mid[detail]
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

local function tabLook(b)
	local c = (b.on and not b.off) and C.gold or (b.off and C.headOff) or (b.hover and C.headHover) or C.headLabel
	b.label:SetTextColor(c[1], c[2], c[3])
	b.lit:SetShown(b.on and not b.off)
	b.under:SetShown(b.on and not b.off)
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

-- Lays a tab's parts out for its state and count; returns its width in units.
local function setTab(b, on, count, off)
	local H = L.head
	b.on, b.off = on and true or false, off and true or false
	b.count:SetText(count or "")
	local x = H.pad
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
	x = x + H.pad
	b:SetWidth(U(x))
	tabLook(b)
	return x
end

------------------------------------------------------------------------------------------------------------------------
-- Building: the two headers, Classic's top line, the cog
------------------------------------------------------------------------------------------------------------------------
local function buildSearch(h)
	local sb = CreateFrame("EditBox", "CleanQuestLogSearchBox", h, "SearchBoxTemplate")
	F.search = sb
	local s = L.search
	sb:SetAutoFocus(false)
	sb:SetHeight(U(s.h))
	sb:SetFont(ns.FRIZ, U(s.font), "")
	sb:SetTextColor(1, 1, 1)
	-- Inside the box: glass, text and placeholder at the mock's insets (the frame starts artL right of the box).
	if sb.searchIcon then
		sb.searchIcon:ClearAllPoints()
		sb.searchIcon:SetSize(U(s.icon.w), U(s.icon.w))
		sb.searchIcon:SetPoint("LEFT", sb, "LEFT", U(s.icon.x - s.artL), 0)
	end
	sb:SetTextInsets(U(s.textL - s.artL), U(s.textR), 0, 0)
	if sb.Instructions then
		sb.Instructions:SetText("Search")
		sb.Instructions:SetFont(ns.FRIZ, U(s.font), "")
		sb.Instructions:SetTextColor(s.hint[1], s.hint[2], s.hint[3])
		sb.Instructions:ClearAllPoints()
		sb.Instructions:SetPoint("TOPLEFT", sb, "TOPLEFT", U(s.textL - s.artL), 0)
		sb.Instructions:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -U(s.textR), 0)
	end
	sb:HookScript("OnTextChanged", function(self)
		if ns.SetSearch then
			ns.SetSearch(self:GetText() or "")
		end
	end)
	sb:SetScript("OnEscapePressed", function(self)
		if (self:GetText() or "") ~= "" then
			self:SetText("")
		else
			self:ClearFocus()
		end
	end)
	sb:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	if sb.clearButton then
		sb.clearButton:HookScript("OnClick", function()
			sb:SetText("")
			sb:SetFocus()
		end)
	end
end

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
	buildSearch(h)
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
	h.divider = divider(h)
	F.mapBtn = tab(h, "Map", PH.icon, PH.icon, function(self)
		if not self.off and ns.PaneCan() then
			ns.SetDrawer(not ns.DrawerIsOpen())
			if GameTooltip.IsOwned and GameTooltip:IsOwned(self) then
				self.tip(self) -- the tooltip under the pointer follows: "Close the map" once it opened
			end
		end
	end)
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

-- The cog, beside the close box: the same red face, a gold cog.
local function buildCog()
	local f = ns.frame
	local cog = ns.RedSquare(f, L.cog, "GlyphCog")
	F.cog = cog
	ns.PlaceBox(cog, f, L.cog)
	cog:SetScript("OnEnter", function(self)
		ns.Tip(self, "Options")
	end)
	cog:SetScript("OnLeave", GameTooltip_Hide)
	cog:SetScript("OnClick", function(self)
		if ns.OpenIdeaMenu then
			ns.OpenIdeaMenu(self)
		end
	end)
end

function ns.BuildToolbar()
	buildListHead()
	buildPageHead()
	buildTopLine()
	buildCog()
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
	right = right - H.divider.w
	at(h.divider, h, right)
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

-- The list's header for the current model, filter and ideas; allOn (from Logic.Rows): every zone shown is open, so
-- the fold button shuts them (minus), else it opens them (plus).
function ns.RenderToolbar(allOn)
	local M = ns.M
	local LH, H = L.listHead, L.head
	local h = F.listHead
	local ready = ns.S.flt == "ready"
	local x = LH.tabX - LH.x
	tabAt(F.all, h, x)
	x = x + setTab(F.all, not ready, M and (M.count .. "/" .. M.max) or "0/0")
	at(h.divider, h, x)
	x = x + H.divider.w
	tabAt(F.ready, h, x)
	x = x + setTab(F.ready, ready, tostring(M and M.readyN or 0))
	local right = LH.w - LH.endGap - H.ctl
	at(F.fold, h, right)
	if allOn ~= nil then
		F.fold.allOn = allOn
		ns.Media(F.fold.glyph, allOn and "GlyphMinus" or "GlyphPlus")
	end
	-- The search box takes the rest (its frame is moved by the template art's overhang).
	local s = L.search
	local x0, x1 = x + LH.searchGap, right - LH.foldGap
	local search = ns.Idea("search")
	F.search:SetShown(search)
	at(F.search, h, x0 + s.artL)
	F.search:SetWidth(U(x1 - x0 - s.artL - s.artR))
	if not search then
		F.search:ClearFocus()
		if (F.search:GetText() or "") ~= "" then
			F.search:SetText("") -- a hidden box mustn't keep filtering the list
		end
	end
	F.headTopLine:SetShown(not ns.ThemeOn())
	ns.RenderPageHead()
end
