-- Clean Quest Log: the page's rewards (PLAN.md 4.6): the reward cells (LargeItemButtonTemplate's look), the XP and
-- money plates, money as the game writes it, and the rewards blocks (labels, the choices grid, fixed items, plates).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local floor, ceil, max = math.floor, math.ceil, math.max
local P = ns.PageText
local K = ns.PageKit -- created in UI/Page/PagePane.lua

local NAMEFRAME = "Interface\\QuestFrame\\UI-QuestItemNameFrame"
local XP_ICON = "Interface\\Icons\\XP_Icon"
local MONEY_ICON = "Interface\\Icons\\INV_Misc_Coin_01"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- Reward cells and plates
------------------------------------------------------------------------------------------------------------------------
-- A reward cell in the style of Blizzard's LargeItemButtonTemplate: icon (quality border), name plate, count.
local function makeReward(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(U(P.cell.w), U(P.cell.h))
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(U(P.plate.icon), U(P.cell.h))
	b.icon:SetPoint("LEFT", b, "LEFT", 0, 0)
	b.border = b:CreateTexture(nil, "OVERLAY")
	b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
	b.border:SetAllPoints(b.icon)
	b.frame = b:CreateTexture(nil, "BACKGROUND")
	b.frame:SetTexture(NAMEFRAME)
	b.frame:SetSize(U(128 * P.cell.h / 41), U(64 * P.cell.h / 41))
	b.frame:SetPoint("LEFT", b.icon, "RIGHT", -U(L.reward.frameL), 0)
	b.name = ns.Text(b, L.type.body, { 1, 1, 1 })
	b.name:SetWordWrap(true)
	b.name:SetPoint("LEFT", b.icon, "RIGHT", U(L.reward.nameL), 0)
	b.name:SetSize(U(P.cell.w - P.plate.icon - 12), U(P.cell.h - 4))
	b.count = ns.Text(b, L.type.body, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", -U(L.reward.countIn), U(L.reward.countIn))
	b:SetScript("OnEnter", function(self)
		local it = self.item
		if not it then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local ok = false
		if GameTooltip.SetQuestLogItem and it.kind and it.index then
			ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, ns.S.sel)
		end
		if not ok and it.itemID and GameTooltip.SetItemByID then
			pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	return b
end
K.MakeReward = makeReward

-- The XP (or money) plate, drawn as a reward cell is: icon 39.4 x 38.9 and the name frame's plate at the cell's
-- scale (38.9 / 41 a texel), joined under the icon's right edge and centred on it, the text 8 right of the icon and
-- centred too. Three pieces (QuestInfoPlayerTitleFrame's), so a long amount stretches the middle, not the ends.
local function texel()
	return P.cell.h / 41
end

local function makePlate(parent)
	local R, s = L.reward.slice, texel()
	local p = CreateFrame("Frame", nil, parent)
	p:SetHeight(U(P.cell.h))
	p.icon = p:CreateTexture(nil, "ARTWORK")
	p.icon:SetSize(U(P.plate.icon), U(P.cell.h))
	p.icon:SetPoint("LEFT", p, "LEFT", 0, 0)
	local function piece(c0, c1)
		local t = p:CreateTexture(nil, "BACKGROUND")
		t:SetTexture(NAMEFRAME)
		t:SetTexCoord(c0 / 128, c1 / 128, R.t / 64, R.b / 64)
		t:SetHeight(U((R.b - R.t) * s))
		return t
	end
	p.left, p.mid, p.right = piece(R.l, R.cl), piece(R.cl, R.cr), piece(R.cr, R.r)
	p.left:SetWidth(U((R.cl - R.l) * s))
	p.left:SetPoint("LEFT", p.icon, "RIGHT", U(R.l * s - L.reward.frameL), 0)
	p.right:SetWidth(U((R.r - R.cr) * s))
	p.right:SetPoint("RIGHT", p, "RIGHT", 0, 0)
	p.mid:SetPoint("TOPLEFT", p.left, "TOPRIGHT", 0, 0)
	p.mid:SetPoint("BOTTOMRIGHT", p.right, "BOTTOMLEFT", 0, 0)
	p.text = ns.Text(p, P.plate.font, { 1, 1, 1 })
	p.text:SetPoint("LEFT", p.icon, "RIGHT", U(L.reward.nameL), 0)
	return p
end
K.MakePlate = makePlate

function K.MAKE.labels(content)
	return K.Para(content, P.small, C.ink)
end

function K.MAKE.cells(content)
	return K.MakeReward(content)
end

function K.MAKE.plates(content)
	return K.MakePlate(content)
end

-- Money as the game writes it with coin icons: C_CurrencyInfo.GetCoinTextureString (this client), else
-- GetMoneyString, else the old global; plain "1g 2s 3c" when none is there.
local function moneyText(copper)
	local cur = rawget(_G, "C_CurrencyInfo")
	local fns = { cur and cur.GetCoinTextureString, rawget(_G, "GetMoneyString"), rawget(_G, "GetCoinTextureString") }
	for i = 1, 3 do
		local fn = fns[i]
		if type(fn) == "function" then
			local ok, text = pcall(fn, copper)
			if ok and type(text) == "string" and text ~= "" then
				return text
			end
		end
	end
	local g, sv, c = floor(copper / 10000), floor(copper / 100) % 100, copper % 100
	local out = {}
	if g > 0 then
		out[#out + 1] = g .. "g"
	end
	if sv > 0 then
		out[#out + 1] = sv .. "s"
	end
	if c > 0 or #out == 0 then
		out[#out + 1] = c .. "c"
	end
	return table.concat(out, " ")
end
ns.MoneyText = moneyText

------------------------------------------------------------------------------------------------------------------------
-- Rewards: the choices grid, then "You will (also) receive:" with fixed items and the XP and money plates
------------------------------------------------------------------------------------------------------------------------
local function label(ctx, top, text)
	return K.PlacePara(K.Next(ctx, "labels"), P.small, ctx.x0, top, ctx.W, text)
end

local function grid(ctx, top, items)
	local content, x0 = ctx.content, ctx.x0
	for n, it in ipairs(items) do
		local b = K.Next(ctx, "cells")
		local col, row = (n - 1) % 2, floor((n - 1) / 2)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0 + col * (P.cell.w + P.cell.gx)),
			-U(top + row * (P.cell.h + P.cell.gy)))
		b.item = it
		b.icon:SetTexture(it.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
		b.name:SetText(it.name or "")
		local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
		if qc then
			b.border:SetVertexColor(qc.r, qc.g, qc.b)
			b.border:Show()
		else
			b.border:Hide()
		end
		b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
		b:Show()
	end
	local rows = ceil(#items / 2)
	return rows * P.cell.h + (rows - 1) * P.cell.gy
end

local function plate(ctx, top, icon, text)
	local content, x0 = ctx.content, ctx.x0
	local p = K.Next(ctx, "plates")
	p.icon:SetTexture(icon)
	p.text:SetText(text)
	-- as wide as a cell's plate, or the text, padded, before the right end
	local R, s = L.reward.slice, texel()
	local cell = R.l * s - L.reward.frameL + (R.r - R.l) * s
	local need = L.reward.nameL + p.text:GetStringWidth() / L.k + P.plate.pad + (R.r - R.cr) * s
	p:SetWidth(U(P.plate.icon + max(cell, need)))
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top))
	p:Show()
	return P.cell.h
end

function K.AddRewards(ctx)
	local q, e = ctx.q, ctx.e
	local choices, rewards = e.choices or {}, e.rewards or {}
	local xp, money = q.xp or 0, e.money or 0
	if #choices > 0 or #rewards > 0 or xp > 0 or money > 0 then
		K.AddHeading(ctx, "Rewards")
		if #choices > 0 then
			K.Add(ctx, 0, 5, label, "label", "You will be able to choose one of these rewards:")
			K.Add(ctx, 0, 8, grid, "grid", choices)
		end
		if #rewards > 0 or xp > 0 or money > 0 then
			local also = #choices > 0 and "also " or ""
			K.Add(ctx, 0, 5, label, "label", "You will " .. also .. "receive:")
			if #rewards > 0 then
				K.Add(ctx, 0, 8, grid, "grid", rewards)
			end
			if xp > 0 then
				K.Add(ctx, 0, 0, plate, "plate", XP_ICON, Logic.Fmt(xp))
			end
			if money > 0 then
				-- under the XP plate, the cells' row gap between them (the plates are a cell's height)
				K.Add(ctx, xp > 0 and P.cell.gy or 0, 0, plate, "plate", MONEY_ICON, moneyText(money))
			end
		end
	end
end
