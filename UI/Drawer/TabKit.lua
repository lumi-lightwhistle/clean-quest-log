-- Clean Quest Log: the chain panel's drawing kit (the chain overview round, 13 Dec 2026; split from UI/Drawer/
-- TrayTabs.lua to keep files short): pools of font strings, textures, item buttons, rules and hover boxes a tab's body
-- draws with and hides when a draw doesn't use them, and the helpers that place them in units: a line of text, a caps
-- label, a solid box, an icon, the dungeon swirl, a hover box with its tooltip, an item button and a step's items as
-- one icon or a fanned choice. UI/Drawer/TrayTabs.lua and TrayLists.lua draw the tabs with them.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local U = ns.U

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

------------------------------------------------------------------------------------------------------------------------
-- Pools: what a body draws, made as needed and hidden when a draw doesn't use it
------------------------------------------------------------------------------------------------------------------------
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
	rail = function(parent) -- the Route tab's rail, under its beads (UI/Drawer/ChainBeads.lua)
		return parent:CreateTexture(nil, "ARTWORK", nil, -1)
	end,
	digit = function(parent) -- a numbered bead's number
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

-- A pool on `parent`: K.Get(p, kind) hands out the next of that kind (shown), K.Done(p) hides the rest.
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

------------------------------------------------------------------------------------------------------------------------
-- Drawing helpers (units in the pool's parent)
------------------------------------------------------------------------------------------------------------------------
-- A line of text at `top` (a smaller font on a line of `rowFont` drops to share its baseline, as the card's), from
-- `left`, or ending at `right`; cut to `room`. Returns the font string and its width.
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

-- Moves a font string K.Put made to x, y (units in the pool's parent).
function K.Move(p, fs, x, y)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", p.parent, "TOPLEFT", U(x), -U(y))
end

-- A caps label (9, the label colour).
function K.Caps(p, s, top, left, room)
	return K.Put(p, s:upper(), L.tray.tabs.caps, C.trayLabel, top, nil, left, nil, room)
end

-- A solid colour box; sub: its ARTWORK sublevel (a bar's edge, back, fill, the chain's part and ticks stack up).
function K.Solid(p, c, a, x, y, w, h, sub)
	local t = K.Get(p, "solid")
	t:SetDrawLayer("ARTWORK", sub or 0)
	t:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1)
	ns.Place(t, p.parent, x, y, w, h)
	return t
end

-- A file icon (XP, the handshake) s square.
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

-- A hover box with a tooltip (tip(owner) fills GameTooltip).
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

-- The colour an item's name takes on the plate (C.itemName by quality, else the game's).
function K.ItemColour(it)
	local q = it and it.quality
	local c = q and C.itemName[q]
	if c then
		return c
	end
	local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	return qc and { qc.r, qc.g, qc.b } or C.trayText
end

-- One item button s square (the game's tooltip on hover); dim: an earned one's; back: behind a fanned choice; mute:
-- no mouse (a choice's stack, whose hover lists it).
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

-- An item's name for a hover: the one it was drawn with, else the client's now (it may have loaded since), else "?".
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

