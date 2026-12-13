-- Clean Quest Log: the selection panel's chips, item buttons and party count (UI/Drawer/Tray.lua draws the rest; split
-- from it on 12 Dec 2026 when the picked step's From | To grew it past 400 lines): K.TrayChips, a dungeon or group
-- chip from the row's left edge; K.TrayItems, the item buttons (choices, a divider, the rest; quality borders, the
-- game's tooltips); K.TrayParty, the other members on a picked step (the user's pick A, 13 Dec 2026).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local C = ns.C
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua
local U = ns.U

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local POOR = { 0x9d / 255, 0x9d / 255, 0x9d / 255 } -- an item whose quality isn't known yet (the mock's --q)

------------------------------------------------------------------------------------------------------------------------
-- The chips and the item buttons
------------------------------------------------------------------------------------------------------------------------
local function hideFrom(pool, n)
	for i = n, #pool do
		pool[i]:Hide()
		pool[i].item = nil
	end
end

-- The chips, left to right from the row's left edge.
function K.TrayChips(chips, top)
	local T = L.tray
	local H = T.chip
	local x = T.padL
	for i, ch in ipairs(chips) do
		local c = F.trayChips[i] or K.MakePanelChip(F.trayCard)
		F.trayChips[i] = c
		c.icon:ClearAllPoints()
		if ns.SetIcon(c.icon, ch.icon) then -- the swirl: bigger than its box, centred on it (Layout swirl)
			c.icon:SetSize(U(H.icon * L.swirl), U(H.icon * L.swirl))
			c.icon:SetPoint("CENTER", c, "LEFT", U(H.padX + H.icon / 2), 0)
		else
			c.icon:SetSize(U(H.icon), U(H.icon))
			c.icon:SetPoint("LEFT", c, "LEFT", U(H.padX), 0)
		end
		c.text:SetText(ch.text)
		local w = H.padX + H.icon + H.gap + K.Width(c.text) + H.padX
		w = math.min(w, T.w - T.padR - x)
		ns.Place(c, F.trayCard, x, top, w, H.h)
		c:Show()
		x = x + w + H.between
	end
	hideFrom(F.trayChips, #chips + 1)
end

-- The item buttons from the row's left edge, `gap` apart: the choose-one items, then the rest `split` apart with a
-- faint `div` line centred in that gap (take B, the user, 13 Dec 2026). No "or" between them since then (F.trayOr
-- went with it): the label says "one of" (Logic.GiveSplit). Returns their width.
function K.TrayItems(choose, fixed, top)
	local T = L.tray
	local I = T.item
	local x, n = T.padL, 0
	local D = I.div
	F.trayItemDiv:Hide()
	local function add(it, split)
		if split then
			local prev = x - I.gap -- the last choice's right edge
			ns.Place(F.trayItemDiv, F.trayCard, prev + (I.split - D.w) / 2, top + (I.size - D.h) / 2, D.w, D.h)
			F.trayItemDiv:Show()
			x = prev + I.split
		end
		n = n + 1
		local b = F.trayIcons[n] or K.MakeItemButton(F.trayCard)
		F.trayIcons[n] = b
		b.item = it
		b.icon:SetTexture(it.texture or QUESTION)
		local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
		local c = qc and { qc.r, qc.g, qc.b } or POOR
		b.border:SetVertexColor(c[1], c[2], c[3], 1)
		b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
		ns.Place(b, F.trayCard, x, top, I.size, I.size)
		b:Show()
		x = x + I.size + I.gap
	end
	for _, it in ipairs(choose) do
		add(it, false)
	end
	for i, it in ipairs(fixed) do
		add(it, i == 1 and #choose > 0)
	end
	hideFrom(F.trayIcons, n + 1)
	return n > 0 and (x - I.gap - T.padL) or 0
end

------------------------------------------------------------------------------------------------------------------------
-- A picked step's party: the chain rows' icon and count left of the level, names on hover
------------------------------------------------------------------------------------------------------------------------
local PARTY_ICON = "PartyIcon" -- Clean Quest Tracker's Media/PartyIcon.tga, as the rows

local function partyEnter(self)
	local pt = self.party
	if not pt then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine("On this step", C.gold[1], C.gold[2], C.gold[3])
	for _, m in ipairs(pt.who) do
		local cc = m.file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.file]
		local d = C.trayLabel
		GameTooltip:AddDoubleLine(m.name, m.class or "", cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1, d[1], d[2],
			d[3])
	end
	local d = C.trayLabel
	GameTooltip:AddLine(#pt.who >= pt.size and "The whole party" or (#pt.who .. " of " .. pt.size .. " in your party"),
		d[1], d[2], d[3])
	GameTooltip:Show()
end

local function partyLeave(self)
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
end

-- The count (F.trayText.party, made with the card's other text), its icon and hover box.
function K.MakeTrayParty(card)
	local Pa = L.tray.party
	F.trayPartyIcon = card:CreateTexture(nil, "ARTWORK")
	ns.Media(F.trayPartyIcon, PARTY_ICON)
	F.trayPartyIcon:SetSize(U(Pa.icon), U(Pa.icon))
	local hit = CreateFrame("Frame", nil, card)
	F.trayPartyHit = hit
	hit:EnableMouse(true)
	hit:SetScript("OnEnter", partyEnter)
	hit:SetScript("OnLeave", partyLeave)
	hit:Hide()
	K.MakeTrayClose(card)
end

------------------------------------------------------------------------------------------------------------------------
-- A pick's close X: lets the picked step or place go, as a second click on it does (the user, 13 Dec 2026)
------------------------------------------------------------------------------------------------------------------------
function K.MakeTrayClose(card)
	local b = CreateFrame("Button", nil, card)
	F.trayClose = b
	for _, a in ipairs({ { "SetNormal", "RedButton-Exit", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up" },
		{ "SetPushed", "RedButton-exit-pressed", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down" },
		{ "SetHighlight", "RedButton-Highlight", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight" } }) do
		if ns.HasAtlas(a[2]) then -- the window's own close art (UI/Header/TitleBar.lua)
			b[a[1] .. "Atlas"](b, a[2])
		else
			b[a[1] .. "Texture"](b, a[3])
		end
	end
	b:SetScript("OnClick", function()
		ns.S.pick, ns.S.obj = nil, nil
		ns.RenderDrawer()
	end)
	b:Hide()
end

-- The X at the badge line's right (top: the line's top) when on; returns the room it takes from `right`.
function K.TrayClose(on, top, right)
	local X, B = L.tray.close, L.tray.badge
	F.trayClose:SetShown(on and true or false)
	if not on then
		return 0
	end
	ns.Place(F.trayClose, F.trayCard, right - X.size, top + (math.max(B.font, B.status) - X.size) / 2, X.size, X.size)
	return X.size + X.gap
end

-- The party pt ({ who, size } or nil) on the badge line at `top`, ending at `right` (units); returns the room it takes.
function K.TrayParty(pt, top, rowFont, right)
	local T = L.tray
	local Pa, B = T.party, T.badge
	local fs = F.trayText.party
	F.trayPartyHit.party = pt
	if not pt then
		K.TrayPut(fs, nil)
		F.trayPartyIcon:Hide()
		F.trayPartyHit:Hide()
		return 0
	end
	local c = #pt.who >= pt.size and C.partyFull or C.party
	local w = K.TrayPut(fs, tostring(#pt.who), B.status, c, top, rowFont, nil, right)
	F.trayPartyIcon:ClearAllPoints()
	F.trayPartyIcon:SetPoint("RIGHT", fs, "LEFT", -U(Pa.gap), 0)
	F.trayPartyIcon:SetVertexColor(c[1], c[2], c[3], 1)
	F.trayPartyIcon:Show()
	local room = w + Pa.gap + Pa.icon
	ns.Place(F.trayPartyHit, F.trayCard, right - room - Pa.pad, top - Pa.pad, room + 2 * Pa.pad, rowFont + 2 * Pa.pad)
	F.trayPartyHit:Show()
	return room
end
