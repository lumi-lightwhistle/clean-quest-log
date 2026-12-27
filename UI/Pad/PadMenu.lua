-- Clean Quest Log: a quest's, a zone's or a reward's menu with a controller (round 83, docs/decisions/gamepad.md): the game's own look (UI/List/SortPanel.lua),
-- our frame, as the game's menu takes the controller in code that ours may not run. What is in it: ns.RowEntries (UI/List/RowMenu.lua) and
-- ns.ItemEntries. Under what it is for, over it where there is no room.
local _, ns = ...
local C = ns.C
local L = ns.Layout
local F = ns.F
local P = ns.Pad
local U = ns.U

local menu -- P.menu once made
local rows, lines = {}, {}

----------------------------------------
-- Making it
----------------------------------------
local function build()
	menu = CreateFrame("Frame", nil, ns.frame)
	P.menu = menu
	menu:EnableMouse(true)
	menu.raise = L.pad.menu.raise
	menu:SetFrameLevel(ns.frame:GetFrameLevel() + menu.raise)
	menu:Hide()
	ns.MenuGround(menu)
	menu.title = ns.Text(menu, L.sort.font, C.gold)
	local watch = ns.Elsewhere("menu", P.ShutMenu, menu)
	menu:SetScript("OnShow", function()
		watch(true)
	end)
	menu:SetScript("OnHide", function(self)
		watch(false)
		self:Hide() -- gone with the window: shut when that comes back
	end)
end

local function row(i)
	local b = rows[i]
	if not b then
		b = CreateFrame("Button", nil, menu)
		b.hot = b:CreateTexture(nil, "BACKGROUND")
		b.hot:SetAllPoints()
		ns.PaintSolid(b.hot, C.gold)
		b.hot:SetAlpha(L.pad.menu.hot)
		b.hot:Hide()
		b.label = ns.Text(b, L.sort.font, C.white)
		b.label:SetPoint("LEFT", b, "LEFT", U(L.pad.menu.words), 0)
		b:SetScript("OnEnter", function(self)
			self.hot:Show()
		end)
		b:SetScript("OnLeave", function(self)
			self.hot:Hide()
		end)
		b:SetScript("OnClick", function(self)
			local run = self.run
			P.ShutMenu()
			run()
		end)
		rows[i] = b
	end
	return b
end

local function line(i)
	local t = lines[i]
	if not t then
		t = menu:CreateTexture(nil, "ARTWORK")
		t:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
		lines[i] = t
	end
	return t
end

----------------------------------------
-- Opening and shutting
----------------------------------------
local function fill(entries)
	local S, M = L.sort, L.pad.menu
	local y, w, n, m = S.inset.top, M.w, 0, 0
	menu.first = nil
	for _, e in ipairs(entries) do
		if e.line then
			m = m + 1
			line(m).y = y
			y = y + S.line
		else
			local text, at = menu.title, nil
			if e.title then
				text:SetPoint("LEFT", menu, "TOPLEFT", U(M.words), -U(y + S.row / 2))
			else
				n = n + 1
				at = row(n)
				text = at.label
				at.y, at.run = y, e.run
				at:SetEnabled(not e.off)
				ns.Ink(text, e.off and C.count or C.white)
				menu.first = menu.first or not e.off and at or nil
			end
			text:SetText(e.title or e.text)
			w = math.max(w, text:GetStringWidth() / L.k + 2 * M.words)
			y = y + S.row
		end
	end
	for i, b in ipairs(rows) do
		b:SetShown(i <= n)
		if i <= n then
			ns.Place(b, menu, 0, b.y, w, S.row) -- from edge to edge: the pointer lies on its start, not on its words
		end
	end
	for i, t in ipairs(lines) do
		t:SetShown(i <= m)
		if i <= m then
			ns.Place(t, menu, M.words, t.y, w - 2 * M.words, S.line)
		end
	end
	menu:SetSize(U(w), U(y + S.inset.top))
end

-- For `owner`: under its right end, or over it.
function P.OpenMenu(owner, entries)
	if not menu then
		build()
	end
	menu:Hide()
	fill(entries)
	if not menu.first then
		return
	end
	local M = L.pad.menu
	local room = owner:GetBottom() * owner:GetEffectiveScale() - ns.frame:GetBottom() * ns.frame:GetEffectiveScale()
	local over = room < menu:GetHeight() * menu:GetEffectiveScale()
	menu:ClearAllPoints()
	menu:SetPoint(over and "BOTTOMRIGHT" or "TOPRIGHT", owner, over and "TOPRIGHT" or "BOTTOMRIGHT", -U(M.x), over and U(M.y) or -U(M.y))
	ns.SetTreeLevel(menu, ns.frame:GetFrameLevel() + menu.raise)
	menu:Show()
end

function P.ShutMenu()
	if menu then
		menu:Hide()
	end
end

----------------------------------------
-- A reward
----------------------------------------
-- Tried on, or named in the chat box being typed in (one opened for it from here would break the game's own typing: quirks/gamepad.md).
function ns.ItemEntries(it)
	local link = it.itemID and ns.ItemLink(it.itemID)
	return {
		{ title = it.name or "" },
		{ text = "Try on", off = not (link and C_Item.IsDressableItemByID(it.itemID)), run = function()
			DressUpLink(link)
		end },
		{ text = "Link in chat", off = not (link and ns.ChatBox()), run = function()
			ChatFrameUtil.InsertLink(link)
		end },
	}
end
