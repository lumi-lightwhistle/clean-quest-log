-- Clean Quest Log: Map mode's "Blizzard's block" rewards (MM3, db.mapRewards "bz" / "bzc"; the mock's rewardsBlock,
-- mm.css .rwb / .slot): a dark tile under a "Rewards" band, "You will receive:" with the XP, money and items in two
-- columns of slots, "Choose one of these:" with the choices, and with "bzc" the chain's end (Logic.BzChainEnd). In the
-- page's flow (its last block) or pinned under the page's scroll area (db.mapRwPin "pin"). Built on first use.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local floor, max = math.floor, math.max
local K = ns.PageKit

local U = ns.U

local GROUND, BAND = "questlog-reward-tile-vertical", "questlog-reward-header-top"
local NAMEFRAME = "Interface\\QuestFrame\\UI-QuestItemNameFrame"
local XP_ICON = "Interface\\Icons\\XP_Icon"
local MONEY_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local NO_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

----------------------------------------
-- The block's frame and its parts (pooled slots and labels)
----------------------------------------
-- An item's tooltip: the selected quest's own reward from the log, another quest's (the chain's end) by item ID.
local function slotTip(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = false
	local own = it.questID == nil or it.questID == ns.S.sel
	if own and GameTooltip.SetQuestLogItem and it.kind and it.index then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, ns.S.sel)
	end
	if not ok and it.itemID and GameTooltip.SetItemByID then
		pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID)
	end
	GameTooltip:Show()
end

-- A slot: the icon on a 1-unit rim (black, or the item's quality), a name plate (UI-QuestItemNameFrame's three
-- pieces at the slot's height) and its text.
local function makeSlot(parent)
	local R, h = L.reward.slice, L.bz.rw.slot
	local s = h / (R.b - R.t)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(U(h))
	b.rim = b:CreateTexture(nil, "BORDER")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(U(h - 2), U(h - 2))
	b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", U(1), -U(1))
	b.rim:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.rim:SetSize(U(h), U(h))
	local function piece(c0, c1)
		local t = b:CreateTexture(nil, "BORDER")
		t:SetTexture(NAMEFRAME)
		t:SetTexCoord(c0 / 128, c1 / 128, R.t / 64, R.b / 64)
		t:SetHeight(U(h))
		return t
	end
	b.left, b.mid, b.right = piece(R.l, R.cl), piece(R.cl, R.cr), piece(R.cr, R.r)
	b.left:SetWidth(U((R.cl - R.l) * s))
	b.left:SetPoint("TOPLEFT", b, "TOPLEFT", U(h + L.bz.rw.plateL), 0)
	b.right:SetWidth(U((R.r - R.cr) * s))
	b.right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	b.mid:SetPoint("TOPLEFT", b.left, "TOPRIGHT", 0, 0)
	b.mid:SetPoint("BOTTOMRIGHT", b.right, "BOTTOMLEFT", 0, 0)
	b.text = ns.Text(b, L.bz.rw.font, C.white)
	b.text:SetPoint("LEFT", b.left, "LEFT", U(L.bz.rw.textL), 0)
	b:SetScript("OnEnter", slotTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	ns.ArmRightBack(b) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return b
end

-- The fade over the page's text at a pinned block's seam: bzFade at the seam, clear at the top.
local function makeFade(f)
	local t = f:CreateTexture(nil, "OVERLAY")
	t:SetColorTexture(1, 1, 1, 1)
	local c = C.bzFade
	if not ns.Gradient(t, "VERTICAL", c[1], c[2], c[3], c[4], c[1], c[2], c[3], 0) then -- alpha
		t:SetColorTexture(c[1], c[2], c[3], c[4])
	end
	t:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 0)
	t:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 0)
	t:SetHeight(U(L.bz.rw.fade))
	t:Hide()
	return t
end

local function block()
	if F.rwBz then
		return F.rwBz
	end
	local W = L.bz.rw
	local f = CreateFrame("Frame", nil, F.pageContent)
	F.rwBz = f
	f.fill = f:CreateTexture(nil, "BACKGROUND", nil, -2)
	f.fill:SetAllPoints(f)
	f.fill:SetColorTexture(C.bzGround[1], C.bzGround[2], C.bzGround[3], 1)
	f.ground = f:CreateTexture(nil, "BACKGROUND", nil, -1)
	f.ground:SetAllPoints(f)
	if not ns.Atlas(f.ground, GROUND) then
		f.ground:Hide()
	end
	f.band = f:CreateTexture(nil, "BORDER")
	ns.Atlas(f.band, BAND)
	f.band:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.band:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	f.band:SetHeight(U(W.band))
	f.title = ns.Text(f, W.bandFont, C.bzBand, ns.MORPHEUS)
	f.title:SetJustifyH("CENTER")
	f.title:SetPoint("CENTER", f.band, "CENTER", 0, 0)
	f.title:SetText("Rewards")
	f.line = f:CreateTexture(nil, "BORDER")
	f.line:SetColorTexture(C.bzEndLine[1], C.bzEndLine[2], C.bzEndLine[3], C.bzEndLine[4])
	f.line:SetHeight(U(W.endLine))
	f.fade = makeFade(f)
	f.slots, f.labs = {}, {}
	f:Hide()
	return f
end

----------------------------------------
-- Filling the block
----------------------------------------
-- What the block shows for quest q with details e: { xp, money, receive = items, choose = items, ends = the chain's
-- end row (bzc) or nil }; nil when there is nothing to show.
local function spec(q, e)
	local receive = {}
	for _, it in ipairs(e.rewards or {}) do
		receive[#receive + 1] = it
	end
	local s = { xp = q.xp or 0, money = e.money or 0, receive = receive, choose = e.choices or {} }
	if ns.MapRewards() == "bzc" then
		local Q = ns.Questie
		s.ends = Logic.BzChainEnd(Q.Chain(q.id), Q.PanelItems, Q.RepOf, C.code.gold)
	end
	if s.xp == 0 and s.money == 0 and #receive == 0 and #s.choose == 0 and not s.ends then
		return nil
	end
	return s
end

-- A label at y (units from the block's top), w the block's width; returns its height.
local function label(f, n, y, w, text)
	local W = L.bz.rw
	local fs = f.labs[n]
	if not fs then
		fs = ns.Text(f, W.font, C.bzLabel)
		f.labs[n] = fs
	end
	fs:SetText(text)
	fs:SetWidth(U(max(0, w - 2 * W.pad)))
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", f, "TOPLEFT", U(W.pad), -U(y))
	fs:Show()
	return W.font
end

-- The slots for `list` ({ icon, text, rgb, item }) in two columns from y; returns the next slot's index and the height.
local function slots(f, n, y, w, list)
	local W = L.bz.rw
	local sw = (w - 2 * W.pad - W.gapX) / 2
	for i, s in ipairs(list) do
		local b = f.slots[n]
		if not b then
			b = makeSlot(f)
			f.slots[n] = b
		end
		n = n + 1
		local col, row = (i - 1) % 2, floor((i - 1) / 2)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", U(W.pad + col * (sw + W.gapX)), -U(y + row * (W.slot + W.gapY)))
		b:SetWidth(U(sw))
		b.icon:SetTexture(s.icon or NO_ICON)
		local rim = s.rim or { 0, 0, 0 }
		b.rim:SetColorTexture(rim[1], rim[2], rim[3], 1)
		b.text:SetText(s.text or "")
		b.text:SetWidth(U(max(0, sw - W.slot - W.plateL - W.textL - 2)))
		local c = s.rgb or C.white
		b.text:SetTextColor(c[1], c[2], c[3])
		b.item = s.item
		b:Show()
	end
	local rows = math.ceil(#list / 2)
	return n, rows > 0 and (rows * W.slot + (rows - 1) * W.gapY) or 0
end

-- An item as a slot: its icon on its quality's rim, its name in that colour.
local function itemSlot(it)
	local c = it.quality and C.itemName[it.quality]
	local name = it.name or ""
	if (it.count or 1) > 1 then
		name = it.count .. " " .. name
	end
	return { icon = it.texture, text = name, rgb = c, rim = c, item = it }
end

local function itemSlots(items)
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = itemSlot(it)
	end
	return out
end

-- Lays the block out w wide from spec s; returns its height. The heights don't depend on w (a refill at another width
-- moves only the slots).
local function fill(f, w, s)
	local W = L.bz.rw
	f:SetWidth(U(w))
	local y, n, nl, h = W.band, 1, 1, 0
	local receive = {}
	if s.xp > 0 then
		receive[#receive + 1] = { icon = XP_ICON, text = Logic.Fmt(s.xp) }
	end
	if s.money > 0 then
		receive[#receive + 1] = { icon = MONEY_ICON, text = ns.MoneyText(s.money) }
	end
	for _, it in ipairs(s.receive) do
		receive[#receive + 1] = itemSlot(it)
	end
	local groups = { { "You will receive:", receive }, { "Choose one of these:", itemSlots(s.choose) } }
	for _, g in ipairs(groups) do
		if #g[2] > 0 then
			y = y + W.labT + label(f, nl, y + W.labT, w, g[1]) + W.labB
			nl = nl + 1
			n, h = slots(f, n, y, w, g[2])
			y = y + h
		end
	end
	f.line:SetShown(s.ends ~= nil)
	if s.ends then
		y = y + W.endT
		f.line:ClearAllPoints()
		f.line:SetPoint("TOPLEFT", f, "TOPLEFT", U(W.pad), -U(y))
		f.line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -U(W.pad), -U(y))
		y = y + W.endLine + W.endPad
		y = y + label(f, nl, y, w, s.ends.text)
		nl = nl + 1
		if #s.ends.items > 0 then
			y = y + W.labB
			n, h = slots(f, n, y, w, itemSlots(s.ends.items))
			y = y + h
		end
	end
	for i = n, #f.slots do
		f.slots[i]:Hide()
	end
	for i = nl, #f.labs do
		f.labs[i]:Hide()
	end
	y = y + W.foot
	f:SetHeight(U(y))
	return y
end

----------------------------------------
-- In the page: flow or pinned
----------------------------------------
-- The page's flow: the block from the content's left edge, the page's width, the page's foot under it.
local function placeFlow(ctx, top, s)
	local f = block()
	f:SetParent(F.pageContent)
	f:SetFrameLevel(F.pageContent:GetFrameLevel() + 1)
	f.fade:Hide()
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", F.pageContent, "TOPLEFT", 0, -U(top))
	f.spec = s
	f:Show()
	return fill(f, L.ps.w, s)
end

-- Rewards as Blizzard's block. Pinned (db.mapRwPin "pin") when the page above it keeps L.bz.rw.minPage: the block sits
-- at the page's foot, over the strip's seam, and ctx.pinH says how much of the scroll area it takes; else in the flow.
function K.AddRewardsBz(ctx)
	local s = spec(ctx.q, ctx.e)
	if not s then
		return
	end
	if ns.MapRwPin() == "pin" then
		local f = block()
		local h = fill(f, L.page.w, s)
		local foot = L.page.y + L.page.h
		if foot - h - L.ps.y >= L.bz.rw.minPage then
			f:SetParent(F.page)
			f:SetFrameLevel(F.pageContent:GetFrameLevel() + 1) -- its fade over the page's text
			f.spec = nil
			ns.Place(f, ns.frame, L.page.x, foot - h, L.page.w, h)
			f.fade:Show()
			f:Show()
			ctx.pinH = h
			return
		end
	end
	K.Add(ctx, L.bz.rw.mt, -L.ps.padB, placeFlow, "bzRewards", s)
end

-- Before a render: the block hidden (an add shows it again). After the stack: a flowed block narrows to stop
-- L.lbar.gap before the page's bar (in the right margin's middle, PagePane.lua) when the page scrolls (overflow).
function K.HideBz()
	if F.rwBz then
		F.rwBz:Hide()
		F.rwBz.placeMemo = nil
	end
end

function K.FitBz(overflow)
	local f = F.rwBz
	if overflow and f and f.spec and f:IsShown() then
		local P = L.ps
		fill(f, P.w - (P.padR / 2 + P.bar.w / 2) - L.lbar.gap, f.spec)
	end
end
