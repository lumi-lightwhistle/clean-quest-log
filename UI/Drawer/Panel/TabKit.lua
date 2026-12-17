-- Clean Quest Log: the chain panel's drawing kit: pools of font strings, textures, item buttons and hover boxes a tab
-- draws with, and the helpers that place them (units). TrayTabs.lua and TrayLists.lua draw the tabs with them.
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

local function hideAll(o) -- a region, or a table of them
	if o.Hide then
		o:Hide()
		return
	end
	for _, t in pairs(o) do
		t:Hide()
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
			hideAll(list[i])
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
	return fs, K.PlaceText(fs, p.parent, s, size, c, top, rowFont, left, right, room)
end

function K.Move(p, fs, x, y)
	fs.textMemo = nil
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

-- One item button s square; dim: earned; back: behind a fanned choice; mute: no mouse (a choice's stack).
local function item(p, it, x, y, s, dim, back, mute)
	local b = K.Get(p, "item")
	b.item = (not (back or mute)) and it or nil
	b:EnableMouse(not (back or mute))
	K.FillItem(b, it)
	b.icon:SetDesaturated(dim and true or false)
	local v = (dim and (back and 0.35 or 0.62)) or (back and 0.5 or 1)
	b.icon:SetVertexColor(v, v, v, 1)
	b.count:SetText("")
	ns.Place(b, p.parent, x, y, s, s)
	return b
end
K.Item = item

local function itemLink(id)
	local get = rawget(_G, "GetItemInfo") or (C_Item and C_Item.GetItemInfo)
	if type(get) ~= "function" then
		return nil
	end
	local ok, _, link = pcall(get, id)
	return ok and link or nil
end

-- An item button clicked: the game's own modified click (HandleModifiedItemClick: Shift links it in an open chat box,
-- Ctrl tries it on), as every item in the game. An item the client hasn't loaded has no link yet: with a modifier
-- held it is asked for once and the click finished if it arrives within `wait` seconds (a modifier still held).
local asked, WAIT = {}, 2
function K.ItemClick(self)
	local it, handle = self.item, rawget(_G, "HandleModifiedItemClick")
	if not (it and it.itemID and type(handle) == "function") then
		return
	end
	local id = it.itemID
	local link = itemLink(id)
	if link then
		handle(link)
		return
	end
	local held, now = rawget(_G, "IsModifierKeyDown"), rawget(_G, "GetTime")
	if not (type(held) == "function" and held() and type(now) == "function" and Item and Item.CreateFromItemID) then
		return
	end
	local first = asked[id] == nil
	asked[id] = now()
	if not first then
		return
	end
	local ok, obj = pcall(Item.CreateFromItemID, Item, id)
	if ok and obj and obj.ContinueOnItemLoad then
		pcall(obj.ContinueOnItemLoad, obj, function()
			local at = asked[id]
			asked[id] = nil
			local l = itemLink(id)
			if l and at and now() - at <= WAIT then
				handle(l)
			end
		end)
	end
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


-- A "+N" hover's list: `head` in gold, then each item in its quality colour, with its step on the right when `steps`.
function K.ItemsTip(head, entries, steps)
	local gc = C.gold
	GameTooltip:AddLine(head, gc[1], gc[2], gc[3])
	for _, e in ipairs(entries) do
		local it, c = e.it or e, K.ItemColour(e.it or e)
		if steps then
			GameTooltip:AddDoubleLine(K.ItemName(it), "Step " .. e.g.n, c[1], c[2], c[3], 0.67, 0.67, 0.67)
		else
			GameTooltip:AddLine(K.ItemName(it), c[1], c[2], c[3])
		end
	end
end

-- The places box's hover: each zone, dungeon or raid with its steps.
function K.PlacesTip(box)
	return function()
		local g = C.gold
		GameTooltip:AddLine(box.key == "zones" and (#box.list == 1 and "Zone" or "Zones") or box.label, g[1], g[2], g[3])
		for _, pl in ipairs(box.list) do
			local kind = pl.k == 2 and "Raid" or (pl.k == 1 and "Dungeon" or nil)
			GameTooltip:AddDoubleLine(pl.name .. (kind and (" " .. K.Code(C.gold) .. kind .. "|r") or ""),
				ns.Logic.StepRange(pl.steps), 1, 1, 1, 0.67, 0.67, 0.67)
		end
	end
end

----------------------------------------
-- The tabs' height
----------------------------------------
-- The chain tabs' height for chain (Logic.TabsH), kept in F.tabsH for the draw, with the reward groups it read
-- (F.tabsGroups, `unnamed` when an item had no name yet); K.BodyH the list tabs' body under it.
function K.TabsHeight(chain)
	local groups, count = ns.Logic.RewardGroups(chain, ns.Questie.PanelItems, chain.current)
	local unnamed = false
	for _, g in ipairs(groups) do
		for _, it in ipairs(g.items) do
			unnamed = unnamed or (not it.name and it.itemID ~= nil)
		end
	end
	ns.F.tabsGroups = { chain = chain, groups = groups, count = count, unnamed = unnamed }
	local lead, before = ns.Logic.LeadReward(groups, chain.total)
	ns.F.tabsH = ns.Logic.TabsH(lead, ns.Logic.AlongCount(before), L.tray, L.mm.chain.edge)
	return ns.F.tabsH
end

-- The Overview's number strip, raised L.mm.chain.edge over a drawer that stops short of the map's foot (its foot
-- line inside the panel): centred over the foot you see. A moved box re-places it without a draw (ns.ShiftTray).
function K.PlaceStrip()
	if ns.F.tabStrip then
		local short = ns.MapChainShort()
		ns.Place(ns.F.tabStrip, ns.F.tabOver, 0, short and -L.mm.chain.edge or 0, L.tray.w, L.tray.tabs.bodyH)
	end
end

function K.BodyH()
	local T = L.tray
	return T.tabs.bodyH - (T.h - (ns.F.tabsH or T.h))
end
