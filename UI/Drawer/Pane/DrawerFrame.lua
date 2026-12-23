-- Clean Quest Log: the quest chain's panel (over Map mode's map, UI/Frame/MapChain.lua; round 44 part 2, the approved
-- picture, 22 Dec 2026: docs/decisions/chain-panel.md): its title and Steps | Rewards (DrawerHead.lua), the steps by place
-- (UI/Drawer/Chain/) or what they give (UI/Drawer/Panel/TrayLists.lua), each scrolling (DrawerScroll.lua), and the final
-- reward at its foot (UI/Drawer/Panel/Tray.lua). Creates ns.DrawerKit, the helpers the Drawer files share.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F

local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICON_FRAME = "Interface\\Common\\WhiteIconFrame"
local HILIGHT = "Interface\\Buttons\\ButtonHilight-Square"
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local POOR = { 0x9d / 255, 0x9d / 255, 0x9d / 255 }

local U = ns.U

local K = {}
ns.DrawerKit = K
K.WHITE = WHITE
K.XP_ICON = "Interface\\Icons\\XP_Icon"
K.PARTY_ICON = "PartyIcon" -- copied from Clean Quest Tracker

----------------------------------------
-- Helpers the UI/Drawer files share
----------------------------------------
local function gradient(t, orient, a, b) -- a, b: { r, g, b, a }
	ns.Gradient(t, orient, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
end
K.Gradient = gradient

-- The colour code that starts c in a string ("|cffrrggbb"); end it with "|r".
function K.Code(c)
	return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

-- The n-th of a pool, made by make(...) the first time it is asked for.
function K.Pooled(pool, n, make, ...)
	local it = pool[n]
	if not it then
		it = make(...)
		pool[n] = it
	end
	return it
end

-- Hides the pool from the n-th on; `clear`: a field each hidden one drops.
function K.HideFrom(pool, n, clear)
	for i = n, #pool do
		pool[i]:Hide()
		if clear then
			pool[i][clear] = nil
		end
	end
end

function K.Width(fs)
	return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()) / L.k
end

function K.Fit(fs, text, room)
	fs:SetWidth(0)
	fs:SetText(text)
	local w = math.max(0, math.min(K.Width(fs), room))
	fs:SetWidth(U(w))
	return w
end

-- Shows fs with `text` at line `top` in `anchor` (units): a smaller font on a line of `rowFont` (default: its own size)
-- shares its baseline; it ends at `right`, else starts at `left`; `room` (default 9999) cuts it. Returns its width.
-- A shown fs asked for the same again keeps what it has (fs.textMemo; K.Move, the one other mover, clears it).
function K.PlaceText(fs, anchor, text, size, c, top, rowFont, left, right, room, family)
	local m = fs.textMemo
	if m and m.anchor == anchor and m.text == text and m.size == size and m.c == c and m.r == c[1] and m.g == c[2]
		and m.b == c[3] and m.top == top and m.rowFont == rowFont and m.left == left and m.right == right
		and m.room == room and m.family == family and m.k == L.k and fs:IsShown() then
		if ns.Checks.Text then
			ns.Checks.Text(fs, m)
		end
		return m.w
	end
	fs.textMemo = nil
	ns.SetFontSize(fs, size, family)
	fs:SetTextColor(c[1], c[2], c[3])
	fs:ClearAllPoints()
	local y = top + ((rowFont or size) - size) * L.tray.base
	local w = K.Fit(fs, text, room or 9999)
	local point, x = right and "TOPRIGHT" or "TOPLEFT", U(right or left)
	fs:SetPoint(point, anchor, "TOPLEFT", x, -U(y))
	fs:Show()
	m = m or {}
	fs.textMemo = m
	m.anchor, m.text, m.size, m.c, m.top, m.rowFont, m.left, m.right = anchor, text, size, c, top, rowFont, left, right
	m.room, m.family, m.k, m.w, m.point, m.x, m.y = room, family, L.k, w, point, x, -U(y)
	m.r, m.g, m.b = c[1], c[2], c[3] -- a look changes the values inside c (Core/Paint.lua)
	return w
end

-- A thin line fading to both ends, in one of ns.C's colours: K.SetLine places it (units), `mid` strong between its
-- ends, `ends` strong at them, each end's fade the share `fade` of its width (`last`: the right end's strength when it
-- isn't the left's).
function K.MakeLine(parent, c, layer, sub)
	local l = { c = c }
	for i = 1, 3 do
		l[i] = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
		l[i]:SetTexture(WHITE)
	end
	ns.Paint(function()
		if l.a then
			K.ShadeLine(l, l.a[1], l.a[2], l.a[3])
		end
	end)
	return l
end

function K.ShadeLine(l, ends, mid, last, c)
	c = c or l.c
	l.a = { ends, mid, last }
	for i, a in ipairs({ { ends, mid }, { mid, mid }, { mid, last or ends } }) do
		ns.Gradient(l[i], "HORIZONTAL", c[1], c[2], c[3], a[1], c[1], c[2], c[3], a[2])
	end
end

function K.SetLine(l, parent, x, y, w, h, ends, mid, fade, last)
	local f = w * fade
	for i, at in ipairs({ { x, f }, { x + f, w - 2 * f }, { x + w - f, f } }) do
		l[i]:SetShown(at[2] > 0.001) -- a size of 0 is no size to the client: hidden instead
		if at[2] > 0.001 then
			ns.Place(l[i], parent, at[1], y, at[2], h)
		end
	end
	K.ShadeLine(l, ends, mid, last)
end

local function iconEnter(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = false
	if it.kind and it.index and it.questID and GameTooltip.SetQuestLogItem then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, it.questID)
	end
	if not ok and it.itemID and GameTooltip.SetItemByID then
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID)
	end
	if ok then
		GameTooltip:Show()
	else
		ns.Tip(self, it.name or "Item")
	end
end

-- A reward's item button: ring, icon, quality border (WhiteIconFrame tinted), count, hover light.
function K.MakeItemButton(card)
	local I = L.tray.item
	local b = CreateFrame("Button", nil, card)
	b:SetSize(U(I.size), U(I.size))
	b.ring = ns.Solid(b, "BACKGROUND", 0, 0, 0, 1)
	b.ring:SetPoint("TOPLEFT", b, "TOPLEFT", -U(I.ring), U(I.ring))
	b.ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", U(I.ring), -U(I.ring))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture(ICON_FRAME)
	b.border:SetAllPoints(b)
	b.count = ns.Text(b, I.count, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -U(I.countIn), U(I.countIn))
	b:SetHighlightTexture(HILIGHT, "ADD")
	b:SetScript("OnEnter", iconEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(b)
	return b
end

-- An item button's icon and its quality border (poor grey with no quality).
function K.FillItem(b, it)
	b.icon:SetTexture(it.texture or QUESTION)
	local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
	local c = qc and { qc.r, qc.g, qc.b } or POOR
	b.border:SetVertexColor(c[1], c[2], c[3], 1)
end

----------------------------------------
-- Building: the pane: the surface, the title and tabs (DrawerHead.lua), the two views (DrawerScroll.lua), the foot
----------------------------------------
function ns.BuildDrawer()
	local W = L.wing
	F.drawerState = { open = false }
	local pane = CreateFrame("Frame", nil, ns.frame)
	F.drawer = pane
	pane:EnableMouse(true)
	pane:Hide()
	local body = CreateFrame("Frame", nil, pane)
	F.drawerBody = body
	body:SetAllPoints(pane)
	F.drawerSurf = ns.Surface(body, "BACKGROUND", -8, "chain")
	K.BuildHead(body)
	K.BuildViews(body)
	K.BuildSteps()
	ns.BuildTray()
	ns.Place(pane, ns.frame, W.x, W.y, W.w, W.h)
	ns.PlacePane()
end

-- What follows the pane's size (L.wing), after it moved or its foot came or went.
function ns.PlacePane()
	ns.PlaceSurface(F.drawerSurf, L.wing.w, L.wing.h)
	K.PlaceTabs()
	K.PlaceViews()
	K.PlaceTray()
	K.PlaceFoot()
end
