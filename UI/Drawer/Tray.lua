-- Clean Quest Log: the rewards tray (build 2, BUILD-BRIEF section 5, the review mock's trayHTML): a two-row card
-- under the chain pane, on the frame plate. What it says comes from Logic.Tray (UI/Drawer/DrawerRules.lua); the chain's
-- rewards from Logic.ChainRewards over the Questie bridge's Q.Rewards and the items of the chain's last step.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Items: the chain's last step's, from its final details when the log has read them, else from the database's index
------------------------------------------------------------------------------------------------------------------------
-- An item's name, quality and icon as far as the client knows them (the name is nil until the item is loaded).
local function itemInfo(id)
	local name, quality, icon
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	if type(get) == "function" then
		local ok, n, _, q, _, _, _, _, _, _, ic = pcall(get, id)
		if ok then
			name, quality, icon = n, q, ic
		end
	end
	if not icon and C_Item and type(C_Item.GetItemIconByID) == "function" then
		local ok, ic = pcall(C_Item.GetItemIconByID, id)
		if ok then
			icon = ic
		end
	end
	return name, quality, icon
end

-- Asks the client to load an item once; the tray is drawn again when it arrives.
local function want(id)
	F.trayWait = F.trayWait or {}
	if F.trayWait[id] or not (Item and Item.CreateFromItemID) then
		return
	end
	F.trayWait[id] = true
	local ok, item = pcall(Item.CreateFromItemID, Item, id)
	if ok and item and item.ContinueOnItemLoad then
		item:ContinueOnItemLoad(function()
			ns.RenderTray()
		end)
	end
end

-- The items quest `id` rewards: { items = { { itemID, name, texture, quality } }, choose } or nil while unknown. A
-- final details entry (the quest is in the log and was read) gives its choices (choose one) else its rewards;
-- otherwise the database's quest -> items index, which can't tell a choice from a reward.
local function itemsOf(id)
	local e = ns.Snapshot.Details.Get(id)
	if e and e.final then
		local choose = #e.choices > 0
		local out = {}
		for _, it in ipairs(choose and e.choices or e.rewards) do
			out[#out + 1] = { itemID = it.itemID, name = it.name, texture = it.texture, quality = it.quality }
		end
		return { items = out, choose = choose }
	end
	local ids = ns.Questie.ItemsFor(id)
	if not ids then
		return nil
	end
	local out = {}
	for _, item in ipairs(ids) do
		local name, quality, icon = itemInfo(item)
		if not name then
			want(item)
		end
		out[#out + 1] = { itemID = item, name = name, texture = icon, quality = quality }
	end
	return { items = out, choose = false }
end

local function repOf(id)
	return ns.Questie.Rewards(id).rep
end

------------------------------------------------------------------------------------------------------------------------
-- Building
------------------------------------------------------------------------------------------------------------------------
local function iconEnter(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if it.itemID and GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID) then
		GameTooltip:Show()
	else
		ns.Tip(self, it.name or "Item")
	end
end

local function makeIcon(tray)
	local I = L.tray.icon
	local b = CreateFrame("Button", nil, tray)
	b:SetSize(U(I.size), U(I.size))
	b.rim = b:CreateTexture(nil, "BACKGROUND")
	b.rim:SetPoint("TOPLEFT", b, "TOPLEFT", -U(I.rim), U(I.rim))
	b.rim:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", U(I.rim), -U(I.rim))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints(b)
	b:SetScript("OnEnter", iconEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.LevelNew(b)
	return b
end

function ns.BuildTray()
	local f = ns.frame
	local T = L.tray
	local tray = CreateFrame("Frame", nil, f)
	F.tray = tray
	ns.PlaceBox(tray, f, T)
	tray:EnableMouse(true)
	tray:Hide()
	local plate, shade = ns.PlateSection(tray, T.w, T.h)
	F.trayPlate = plate
	F.trayShade = shade
	-- Each row: two left parts (the second gives way first) and a right part.
	F.trayText = {}
	for _, key in ipairs({ "l1a", "l1b", "r1", "l2a", "l2b", "r2" }) do
		F.trayText[key] = ns.Text(tray, T.row1.font, C.trayText)
	end
	F.trayText.r1:SetJustifyH("RIGHT")
	F.trayText.r2:SetJustifyH("RIGHT")
	F.trayIcons = {}
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------------------------------------------------------
-- A colour key from Logic.Tray: "ice" reads C.ice, "trayTitle.done" reads C.trayTitle.done.
local function colour(key)
	local a, b = key:match("^(%w+)%.(%w+)$")
	local c = a and C[a] and C[a][b] or C[key]
	return c or C.trayText
end

-- One font string of a row: its text, size and colour, its top at the row's top moved down so smaller text shares
-- the row's baseline.
local function put(fs, part, size, rowY, rowFont)
	ns.SetFontSize(fs, size)
	local c = colour(part[2])
	fs:SetTextColor(c[1], c[2], c[3])
	fs:ClearAllPoints()
	return rowY + (rowFont - size) * L.tray.base
end

-- Lays one row: the right part at the right (never cut), then the left parts from the left, cut to the room left.
-- iconsW: the item icons' width at the row's right end (0 for none).
local function row(n, left, right, iconsW)
	local T = L.tray
	local tray = F.tray
	local R = n == 1 and T.row1 or T.row2
	local la, lb, rt = F.trayText["l" .. n .. "a"], F.trayText["l" .. n .. "b"], F.trayText["r" .. n]
	local rightEnd = T.w - T.pad - (iconsW > 0 and iconsW + T.icon.after or 0)
	local rw = 0
	if right then
		local size = n == 1 and T.xp or (iconsW > 0 and T.label or R.font)
		local y = put(rt, right, size, R.y, R.font)
		rt:SetWidth(0)
		rt:SetText(right[1])
		rw = K.Width(rt)
		rt:SetWidth(U(rw))
		rt:SetPoint("TOPRIGHT", tray, "TOPLEFT", U(rightEnd), -U(y))
		rt:Show()
	else
		rt:Hide()
	end
	local room = rightEnd - T.pad - (right and rw + T.gap or 0)
	local used = 0
	for i, fs in ipairs({ la, lb }) do
		local part = left[i]
		local free = room - used
		if part and part[1] ~= "" and free > 0 then
			local y = put(fs, part, R.font, R.y, R.font)
			local w = K.Fit(fs, part[1], free)
			fs:SetPoint("TOPLEFT", tray, "TOPLEFT", U(T.pad + used), -U(y))
			used = used + w
			fs:Show()
		else
			fs:Hide()
		end
	end
end

local function renderIcons(items)
	local T = L.tray
	local I = T.icon
	local n = items and #items or 0
	local iw = n > 0 and n * I.size + (n - 1) * I.gap or 0
	local x0 = T.w - T.pad - iw
	for i = 1, n do
		local b = F.trayIcons[i]
		if not b then
			b = makeIcon(F.tray)
			F.trayIcons[i] = b
		end
		local it = items[i]
		b.item = it
		b.icon:SetTexture(it.texture or 134400)
		local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
		local c = qc and { qc.r, qc.g, qc.b } or C.trayLabel
		b.rim:SetColorTexture(c[1], c[2], c[3], 1)
		ns.Place(b, F.tray, x0 + (i - 1) * (I.size + I.gap), I.y, I.size, I.size)
		b:Show()
	end
	for i = n + 1, #F.trayIcons do
		F.trayIcons[i]:Hide()
		F.trayIcons[i].item = nil
	end
	return iw
end

-- Draws the tray for the selected quest (only while the pane is open).
function ns.RenderTray()
	if not (F.tray and ns.DrawerIsOpen()) then
		return
	end
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	local chain = ns.SelectedChain()
	local info = {}
	if chain then
		info.rewards = Logic.ChainRewards(chain, repOf, itemsOf)
	end
	if q then
		info.turnin = ns.Questie.Turnin(q.id)
	end
	-- the place picked on the map or in "Where to go" (build 3): the map context of this render (ChainRender.lua)
	local ctx = F.mapCtx
	local obj = ctx and ctx.sel == S.sel and ctx.tray or nil
	local t = Logic.Tray(q, chain, S.pick, info, obj)
	F.trayState = t.state
	local iw = renderIcons(t.items)
	for _, b in ipairs(F.trayIcons) do -- a hovered icon whose item changed shows the new item's tooltip
		if b:IsShown() and GameTooltip.IsOwned and GameTooltip:IsOwned(b) then
			iconEnter(b)
		end
	end
	row(1, t.l1, t.r1, 0)
	row(2, t.l2, t.r2, iw)
end
