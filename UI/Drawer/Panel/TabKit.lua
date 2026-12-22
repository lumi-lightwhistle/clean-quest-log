-- Clean Quest Log: the chain panel's drawing kit: pools of font strings, textures, item buttons, lines and hover boxes,
-- and the helpers that place them (units). The Rewards view (TrayLists.lua) and the final reward (Tray.lua) draw with them.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- Pools: what a body draws, made as needed and hidden when a draw doesn't use it
----------------------------------------
local MAKE = {
	text = function(parent)
		return ns.Text(parent, L.chainGains.font, C.trayText)
	end,
	solid = function(parent)
		return parent:CreateTexture(nil, "ARTWORK")
	end,
	stone = function(parent)
		return parent:CreateTexture(nil, "ARTWORK", nil, 0)
	end,
	icon = function(parent)
		return parent:CreateTexture(nil, "ARTWORK", nil, 1)
	end,
	item = function(parent)
		local b = K.MakeItemButton(parent)
		b.count:SetText("")
		return b
	end,
	line = function(parent)
		return K.MakeLine(parent, C.chainRule)
	end,
	hit = function(parent)
		local h = CreateFrame("Frame", nil, parent)
		h:EnableMouse(true)
		h:SetScript("OnLeave", GameTooltip_Hide)
		ns.LevelNew(h)
		return h
	end,
}

-- A line's three pieces or one region.
local function eachOf(o, fn)
	for _, t in ipairs(o.Hide and { o } or o) do
		fn(t)
	end
end

-- A pool on `parent`: K.Get(p, kind) hands out the next of that kind, K.Done(p) hides the rest.
function K.Pool(parent)
	return { parent = parent, n = {}, list = {} }
end

function K.Get(p, kind)
	local n = (p.n[kind] or 0) + 1
	p.n[kind] = n
	local list = p.list[kind] or {}
	p.list[kind] = list
	local o = K.Pooled(list, n, MAKE[kind], p.parent)
	if o.Show then
		o:Show()
	end
	return o
end

function K.Begin(p)
	for kind in pairs(p.n) do
		p.n[kind] = nil
	end
end

function K.Done(p)
	for kind, list in pairs(p.list) do
		for i = (p.n[kind] or 0) + 1, #list do
			eachOf(list[i], function(t)
				t:Hide()
			end)
			list[i].item, list[i].tip = nil, nil
		end
	end
end

----------------------------------------
-- Drawing helpers (units in the pool's parent)
----------------------------------------
-- A line of text at `top` (a smaller font on a line of `rowFont` shares its baseline), from `left` or ending at
-- `right`; cut to `room`. Returns the font string and its width.
function K.Put(p, s, size, c, top, rowFont, left, right, room)
	local fs = K.Get(p, "text")
	fs:SetJustifyH(right and "RIGHT" or "LEFT")
	fs:SetAlpha(1)
	return fs, K.PlaceText(fs, p.parent, s, size, c, top, rowFont, left, right, room)
end

function K.Solid(p, c, a, x, y, w, h, sub)
	local t = K.Get(p, "solid")
	t:SetDrawLayer("ARTWORK", sub or 0)
	t:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1)
	ns.Place(t, p.parent, x, y, w, h)
	return t
end

function K.Icon(p, file, x, y, s)
	local t = K.Get(p, "icon")
	t:SetTexture(file)
	t:SetDesaturated(false)
	t:SetVertexColor(1, 1, 1, 1)
	ns.Place(t, p.parent, x, y, s, s)
	return t
end

local function hitEnter(self)
	if self.tip then
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		self.tip(self)
		GameTooltip:Show()
	end
end

function K.Hit(p, x, y, w, h, tip)
	local f = K.Get(p, "hit")
	ns.Place(f, p.parent, x, y, w, h)
	f.tip = tip
	f:SetScript("OnEnter", hitEnter) -- set each time: a pooled hit may have had another
	return f
end

function K.ItemColour(it)
	local q = it and it.quality
	local c = q and C.itemName[q]
	if c then
		return c
	end
	local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	return qc and { qc.r, qc.g, qc.b } or C.trayText
end

-- A reward's icon, s square: an item button with the game's modified clicks (ns.ItemClick); dim: earned.
function K.Reward(p, it, x, y, s, dim)
	local b = K.Get(p, "item")
	b.item = it
	K.FillItem(b, it)
	b.icon:SetDesaturated(dim and true or false)
	b:SetAlpha(dim and L.chainGains.step.dim or 1)
	b.count:SetText((it.count or 1) > 1 and tostring(it.count) or "")
	b:SetScript("OnClick", ns.ItemClick)
	ns.Place(b, p.parent, x, y, s, s)
	return b
end

function K.ItemName(it)
	if it.name then
		return it.name
	end
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	local ok, name = false, nil
	if type(get) == "function" and it.itemID then
		ok, name = pcall(get, it.itemID)
	end
	return ok and name or "?"
end

