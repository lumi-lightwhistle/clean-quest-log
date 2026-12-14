-- Clean Quest Log: the chain panel's drawing kit: pools of font strings, textures, item buttons and hover boxes a tab
-- draws with, and the helpers that place them (units). TrayTabs.lua and TrayLists.lua draw the tabs with them.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local U = ns.U

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

----------------------------------------
-- Pools: what a body draws, made as needed and hidden when a draw doesn't use it
----------------------------------------
local MAKE = {
	text = function(parent)
		return ns.Text(parent, L.tray.tabs.font, C.trayText)
	end,
	solid = function(parent)
		return parent:CreateTexture(nil, "ARTWORK")
	end,
	icon = function(parent)
		return parent:CreateTexture(nil, "ARTWORK", nil, 1)
	end,
	swirl = function(parent)
		return parent:CreateTexture(nil, "ARTWORK", nil, 2)
	end,
	rail = function(parent)
		return parent:CreateTexture(nil, "ARTWORK", nil, -1)
	end,
	digit = function(parent)
		local fs = ns.Text(parent, L.chainBeads.num.font, C.beadDigit.ahead, nil, "OVERLAY", false)
		fs:SetJustifyH("CENTER")
		return fs
	end,
	item = function(parent)
		local b = K.MakeItemButton(parent)
		b.count:SetText("")
		return b
	end,
	rule = function(parent)
		return K.MakeRule(parent)
	end,
	hit = function(parent)
		local h = CreateFrame("Frame", nil, parent)
		h:EnableMouse(true)
		h:SetScript("OnLeave", GameTooltip_Hide)
		ns.LevelNew(h)
		return h
	end,
}

local function regions(o)
	if o.Hide then
		return { o }
	end
	local out = {}
	for _, t in pairs(o) do
		out[#out + 1] = t
	end
	return out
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
	local o = list[n] or MAKE[kind](p.parent)
	list[n] = o
	if o.Show then
		o:Show()
	end
	return o
end

function K.Begin(p)
	p.n = {}
end

function K.Done(p)
	for kind, list in pairs(p.list) do
		for i = (p.n[kind] or 0) + 1, #list do
			for _, r in ipairs(regions(list[i])) do
				r:Hide()
			end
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
	ns.SetFontSize(fs, size)
	fs:SetTextColor(c[1], c[2], c[3])
	fs:SetJustifyH(right and "RIGHT" or "LEFT")
	fs:ClearAllPoints()
	local y = top + ((rowFont or size) - size) * L.tray.base
	local w = K.Fit(fs, s, room or 9999)
	if right then
		fs:SetPoint("TOPRIGHT", p.parent, "TOPLEFT", U(right), -U(y))
	else
		fs:SetPoint("TOPLEFT", p.parent, "TOPLEFT", U(left), -U(y))
	end
	return fs, w
end

function K.Move(p, fs, x, y)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", p.parent, "TOPLEFT", U(x), -U(y))
end

function K.Caps(p, s, top, left, room)
	return K.Put(p, s:upper(), L.tray.tabs.caps, C.trayLabel, top, nil, left, nil, room)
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

-- The swirl (k 2 a raid's) over the box at x, y, s square; dim: a done dungeon's.
function K.Swirl(p, k, x, y, s, dim)
	local t = K.Get(p, "swirl")
	ns.SetIcon(t, k == 2 and "Raid" or "Dungeon")
	t:SetDesaturated(dim and true or false)
	local v = dim and 0.75 or 1
	t:SetVertexColor(v, v, v, 1)
	ns.PlaceSwirl(t, p.parent, x, y, s)
	return t
end

function K.Hit(p, x, y, w, h, tip)
	local f = K.Get(p, "hit")
	ns.Place(f, p.parent, x, y, w, h)
	f.tip = tip
	f:SetScript("OnEnter", function(self)
		if self.tip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			self.tip(self)
			GameTooltip:Show()
		end
	end)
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

-- One item button s square; dim: earned; back: behind a fanned choice; mute: no mouse (a choice's stack).
local function item(p, it, x, y, s, dim, back, mute)
	local b = K.Get(p, "item")
	b.item = (not (back or mute)) and it or nil
	b:EnableMouse(not (back or mute))
	b.icon:SetTexture(it.texture or QUESTION)
	b.icon:SetDesaturated(dim and true or false)
	local v = (dim and (back and 0.35 or 0.62)) or (back and 0.5 or 1)
	b.icon:SetVertexColor(v, v, v, 1)
	local qc = it.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[it.quality]
	local c = qc and { qc.r, qc.g, qc.b } or { 0x9d / 255, 0x9d / 255, 0x9d / 255 }
	b.border:SetVertexColor(c[1], c[2], c[3], 1)
	b.count:SetText("")
	ns.Place(b, p.parent, x, y, s, s)
	return b
end
K.Item = item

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

