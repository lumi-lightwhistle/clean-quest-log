-- Clean Quest Log: the rewards' items (the approved "Quest log polish" picture, round 44 part 3, 22 Dec 2026,
-- docs/decisions/page-rewards.md): each in a soft slot, its icon rounded with a ring in its quality's colour; the ones
-- you choose from together in one soft box under "Choose 1 of 2", what you always get under "Also". The compact strip's
-- bare icons are made here too (placed in PageRewardsPin.lua). Dark on the pinned plate (ctx.lite), brown on the
-- parchment, where a block that can't be pinned goes.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.PageKit
local floor, ceil, min = math.floor, math.ceil, math.min

local U = ns.U
local RW = L.rw
local S, G, LB = RW.slot, RW.group, RW.label

local MASK = "Interface\\Common\\common-iconmask" -- the game's own rounded item icon
local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
local WHITE = "Interface\\Buttons\\WHITE8X8"

----------------------------------------
-- The game's tooltip on an item: the quest log's, else the item's, else its name
----------------------------------------
-- True when the tooltip has lines (a call can return without error and fill nothing while the item loads).
local function filled() return not GameTooltip.NumLines or GameTooltip:NumLines() > 0 end

local function itemTip(self)
	local it = self.item
	if not it then
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local ok = false
	if GameTooltip.SetQuestLogItem and it.kind and it.index then
		ok = pcall(GameTooltip.SetQuestLogItem, GameTooltip, it.kind, it.index, ns.S.sel) and filled()
	end
	if not ok and it.itemID and GameTooltip.SetItemByID then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT") -- afresh: after an empty fill this client ignores what follows
		ok = pcall(GameTooltip.SetItemByID, GameTooltip, it.itemID) and filled()
	end
	if not ok and it.name then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
		GameTooltip:SetText(it.name, qc and qc.r or 1, qc and qc.g or 1, qc and qc.b or 1)
		ok = true
	end
	GameTooltip:SetShown(ok)
end

----------------------------------------
-- An item's button: its icon, ring, glow, count, and a light under the pointer
----------------------------------------
-- Rounds the textures as the game rounds its item icons, each over `box`.
local function round(b, box, ...)
	if not b.CreateMaskTexture then
		return
	end
	local m = b:CreateMaskTexture()
	m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(box)
	for i = 1, select("#", ...) do
		(select(i, ...)):AddMaskTexture(m)
	end
end

-- An item's button on `content`, its icon `size` square, `x` in from its left.
local function itemButton(content, size, x)
	local b = CreateFrame("Button", nil, content)
	b.icon = b:CreateTexture(nil, "ARTWORK", nil, 1)
	b.icon:SetSize(U(size), U(size))
	b.icon:SetPoint("LEFT", b, "LEFT", U(x), 0)
	local function round1(layer, tex, grow)
		local t = b:CreateTexture(nil, layer)
		t:SetTexture(tex)
		t:SetPoint("CENTER", b.icon, "CENTER", 0, 0)
		t:SetSize(U(size + 2 * grow), U(size + 2 * grow))
		return t
	end
	b.glow = round1("BORDER", GLOW, size * S.glow)
	b.glow:SetBlendMode("ADD")
	b.ring = round1("ARTWORK", WHITE, S.ring)
	b.lit = round1("HIGHLIGHT", WHITE, 0)
	b.lit:SetBlendMode("ADD")
	b.lit:SetVertexColor(1, 1, 1, S.lit)
	round(b, b.ring, b.ring)
	round(b, b.icon, b.icon, b.lit)
	b.count = ns.Text(b, L.type.small, { 1, 1, 1 })
	b.count:SetJustifyH("RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", -U(RW.countR), U(RW.countB))
	b:SetScript("OnEnter", itemTip)
	b:SetScript("OnLeave", K.HideTip)
	b:SetScript("OnHide", K.ShutTip)
	b:SetScript("OnClick", ns.ItemClick) -- Shift links, Ctrl tries on; a plain click does nothing
	ns.ArmRightBack(b) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return b
end

-- An item's quality as a colour: its ring's (red when the character can't use it).
function ns.RingColor(it)
	local q = it.quality or 1
	if it.usable == false then
		return C.rwNo.ring
	end
	local qc = q > 4 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	return C.rwRing[q] or qc and { qc.r, qc.g, qc.b } or C.rwRing[1]
end

-- Fills an item's button; the glow is the plate's only (light added to parchment washes it out).
local function fill(b, it, lite)
	b.item = it
	b.icon:SetTexture(it.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
	local q, no = it.quality or 1, it.usable == false
	local tint, c = no and C.rwCantUse or C.white, ns.RingColor(it)
	b.icon:SetVertexColor(tint[1], tint[2], tint[3])
	b.ring:SetVertexColor(c[1], c[2], c[3])
	b.glow:SetVertexColor(c[1], c[2], c[3], S.glowA)
	b.glow:SetShown(lite and (no or q >= 2) or false)
	b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
	K.Retip(b)
end
K.RwFill = fill

-- The compact strip's icon: no slot, its name in the tooltip.
function K.MAKE.rwIcons(content)
	local b = itemButton(content, RW.strip.icon, 0)
	b:SetSize(U(RW.strip.icon), U(RW.strip.icon))
	return b
end

----------------------------------------
-- A slot: a soft hollow in the plate, dark under its top, a faint light under its foot
----------------------------------------
function K.MAKE.slots(content)
	local b = itemButton(content, S.icon, S.x)
	b.foot, b.back = ns.Round(b, "BACKGROUND", 0, "BadgePillEdge"), ns.Round(b, "BACKGROUND", 1)
	ns.Paint(function()
		ns.ShadeRound(b.foot, function(at)
			local c = (b.lite and C.rwSlot or C.rwSlotInk).light
			return c[1], c[2], c[3], at == 1 and c[4] or 0
		end)
		ns.ShadeRound(b.back, function(at)
			local on = b.lite and C.rwSlot or C.rwSlotInk
			local c = at == 0 and on.top or on.fill
			return c[1], c[2], c[3], c[4]
		end)
	end)
	b.name = ns.Text(b, RW.two, C.ink, nil, "OVERLAY", false)
	b.name:SetWordWrap(true)
	if b.name.SetMaxLines then
		b.name:SetMaxLines(2)
	end
	b.name:SetPoint("LEFT", b.icon, "RIGHT", U(S.name), 0)
	return b
end

local function rowsH(n, cols)
	local rows = ceil(n / cols)
	return rows * S.h + (rows - 1) * S.gy
end

-- Slots from x, top: `cols` columns across w, `gx` apart. Returns the height.
local function slots(ctx, x, top, w, items, cols, gx)
	local cw = (w - (cols - 1) * gx) / cols
	for n, it in ipairs(items) do
		local b = K.Next(ctx, "slots")
		local col, line = (n - 1) % cols, floor((n - 1) / cols)
		b.lite = ctx.lite
		ns.Place(b, ctx.content, x + col * (cw + gx), top + line * (S.h + S.gy), cw, S.h)
		ns.PlaceRound(b.back, b, 0, 0, cw, S.h, S.round)
		ns.PlaceRound(b.foot, b, 0, S.foot, cw, S.h, S.round)
		ns.SetFontSize(b.name, cols == 1 and RW.one or RW.two)
		local names = ctx.lite and C.qualityLite or C.qualityInk -- on the plate the game's bright colours
		K.Ink(b.name, ctx.lite, it.usable == false and (ctx.lite and C.rwNo.name or C.rwNo.ink) or names[it.quality or 1]
			or names[1])
		b.name:SetWidth(U(cw - S.x - S.icon - S.name - S.side))
		b.name:SetText(it.name or "")
		fill(b, it, ctx.lite)
		b:Show()
	end
	return rowsH(#items, cols)
end

----------------------------------------
-- The labels, and the box round the choices
----------------------------------------
function K.MAKE.caps(content)
	return ns.Text(content, LB.font, C.rwCap, nil, "OVERLAY", false)
end

-- A label at x, top ("Choose 1 of 2", "Also"); returns its line's height.
local function label(ctx, x, top, text)
	local fs = K.Ink(K.Next(ctx, "caps"), ctx.lite, ctx.lite and C.rwPlateCap or C.rwCap)
	fs:SetText(text)
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", ctx.content, "TOPLEFT", U(x), -U(top + LB.h / 2))
	fs:Show()
	return LB.h
end
K.RwLabel = label

-- The choices' words: a chain's step names its own ("One or more of 3").
function K.RwChoose(ctx, choices)
	return ctx.e.some or "Choose 1 of " .. #choices
end

-- The box, drawn on the block itself: under the slots, which are frames of their own. As strong as picked (Settings >
-- Textures > "Choose 1 of 2" box): 100 is its own colours' strength (C.rwGroup).
local boxes = {}

function K.MAKE.groups(content)
	local g = { back = ns.Round(content, "BACKGROUND", 1), rim = ns.Round(content, "BACKGROUND", 2, "BadgePillEdge") }
	boxes[#boxes + 1] = g
	local function strong(a)
		return min(1, a * ns.Tex("choose", "strong") / 100)
	end
	ns.Paint(function()
		ns.ShadeRound(g.back, function(at)
			local on = g.lite and C.rwGroup or C.rwGroupInk
			local a, b = on.top, on.foot
			local function mix(i)
				return a[i] + (b[i] - a[i]) * at
			end
			return mix(1), mix(2), mix(3), strong(mix(4))
		end)
		ns.ShadeRound(g.rim, function(at)
			local c = (g.lite and C.rwGroup or C.rwGroupInk).edge
			return c[1], c[2], c[3], strong(at == 0 and c[4] * G.lit or c[4]) -- a little light along its top
		end)
	end)
	function g:Hide()
		ns.HideRound(self.back)
		ns.HideRound(self.rim)
		if self.span then
			self.span:Hide()
		end
	end
	return g
end

-- The box on `on`, as on the dark plate, for a settings picture: its `back` and `rim` placed by its owner (ns.PlaceRound).
function ns.ChooseBoxPicture(on)
	local g = K.MAKE.groups(on)
	g.lite = true
	return g
end

-- The box on the page shown, as a texture that spans it (its light: UI/Options/OptionsDock.lua), or nil.
function ns.ChooseBox()
	for _, g in ipairs(boxes) do
		if g.span and g.span:IsVisible() then
			return g.span
		end
	end
	return nil
end

-- Another strength picked (Settings/Textures.lua).
function ns.RenderChooseBox()
	for _, g in ipairs(boxes) do
		ns.ShadeRound(g.back)
		ns.ShadeRound(g.rim)
	end
end

local function groupH(n)
	return G.top + LB.h + LB.mb + rowsH(n, 2) + G.bottom
end

-- The choices in their box, across the block. Returns the height.
local function group(ctx, top, choices)
	local g, h = K.Next(ctx, "groups"), groupH(#choices)
	g.lite = ctx.lite
	ns.PlaceRound(g.back, ctx.content, ctx.x0, top, ctx.W, h, G.round)
	ns.PlaceRound(g.rim, ctx.content, ctx.x0, top, ctx.W, h, G.round)
	g.span = g.span or CreateFrame("Frame", nil, ctx.content)
	ns.Place(g.span, ctx.content, ctx.x0, top, ctx.W, h)
	g.span:Show()
	local x, y = ctx.x0 + G.side, top + G.top
	y = y + label(ctx, x, y, K.RwChoose(ctx, choices)) + LB.mb
	slots(ctx, x, y, ctx.W - 2 * G.side, choices, 2, G.gx)
	return h
end

local function also(ctx, top)
	return label(ctx, ctx.x0, top, "Also")
end

-- What you always get: two columns, a lone one across the block.
local function fixed(ctx, top, items)
	return slots(ctx, ctx.x0, top, ctx.W, items, #items == 1 and 1 or 2, S.gx)
end

K.RwGroup, K.RwAlso, K.RwFixed = group, also, fixed

-- How high they stand together (units), before anything is placed.
function K.RwItemsH(choices, rewards)
	local h = 0
	if #choices > 0 then
		h = groupH(#choices) + (#rewards > 0 and RW.also + LB.h + LB.mb or 0)
	end
	return h + (#rewards > 0 and rowsH(#rewards, #rewards == 1 and 1 or 2) or 0)
end
