-- Clean Quest Log: the settings' pages about the quest list (round 82, 25 Dec 2026, docs/decisions/settings.md): Background, the picture behind it
-- and what lies behind an open zone's quests; Zone bars, how they look and how a dungeon's is marked; List size, three sizes, then
-- each size by itself. Their pictures: ListTiles.lua.
local _, ns = ...
local L = ns.Layout
local O, OC = L.opt, ns.C.opt
local K = ns.Opt
local P = K.P
local T = O.list

local STEP = T.w + T.gap

----------------------------------------
-- Background
----------------------------------------
-- The five, by what is saved of them; the last two are a side's emblem, which stands in one of three ways.
local WHO = { { "coll", "Stone" }, { "book", "Old book" }, { "smooth", "Plain" }, { "lion", "Alliance" }, { "sign", "Horde" } }
local HOW = { { "Top", "In the middle" }, { "Side", "At the side" }, { "Banner", "On a flag" } }
local lastHow = "Top" -- how it stood last, for the one picked next

-- The side whose emblem is saved, and how it stands; nil: no side's.
local function emblem()
	local side, how = ns.KeptSetting("texList"):match("^(%l+)(%u%l+)$")
	lastHow = how or lastHow
	return side, how
end

local function lookOf(who)
	return (who == "lion" or who == "sign") and who .. lastHow or who
end

-- "Where it goes", in the sixth picture's place while an emblem is picked: three words with a dot before each.
local function where(p, x, y)
	local W = T.where
	local f = K.Frame("Frame", p, x + W.x, y, T.w - W.x, W.name + #HOW * W.line)
	K.Text(f, O.font.seg, "Where it goes", 0, W.name / 2, OC.name)
	local spec = K.Spec({ "texList", get = function()
		return select(2, emblem())
	end, values = function(how)
		return { texList = (emblem() or "lion") .. how }
	end })
	local list = {}
	for i, c in ipairs(HOW) do
		local b = K.Frame("Button", f, 0, W.name + (i - 1) * W.line, T.w - W.x, W.line)
		local rim, hole, dot = K.Solid(b, "BACKGROUND", OC.toggle.knob, 1, 1), K.Solid(b, "BACKGROUND", OC.toggle.ground, 1, 2), K.Solid(b, "BACKGROUND", OC.gold, 1, 3)
		for n, t in ipairs({ rim, hole, dot }) do
			local size = W.dot - 4 * (n - 1)
			t:SetSize(P(size), P(size))
			t:SetPoint("CENTER", b, "LEFT", P(W.dot / 2), 0)
			K.Round(t, b)
		end
		b.label = K.Text(b, O.font.more, c[2], W.words, W.line / 2)
		b.value = c[1]
		local on, hot
		local function draw()
			K.Tint(rim, OC.toggle.knob, OC.gold, on.x)
			dot:SetAlpha(on.x)
			K.InkBetween(b.label, { ns.MixRGB(OC.page, OC.title, hot.x) }, OC.gold, on.x)
		end
		hot = K.Hot(b, function()
			draw()
		end)
		on = ns.Spring(0, draw, 0.01, 1, b)
		b:HookScript("OnEnter", function()
			K.Point("try", K.TryOf(spec, c[1]))
		end)
		b:HookScript("OnLeave", function()
			K.Point("try", nil)
		end)
		K.Presses(b, function(self)
			return K.HoldPick(spec, function()
				return K.Over(self) and c[1] or nil
			end)
		end, function()
			K.Pick(spec, c[1])
		end)
		function b.Dress(is, snap)
			b.on = is
			on:Go(is and 1 or 0, snap)
			draw()
		end
		list[i] = b
	end
	f.list = list
	local there
	there = ns.Spring(0, function()
		f:SetShown(there.x > 0 or there.to > 0)
		f:SetAlpha(there.x)
	end, 0.01, 1, p)
	K.Live(p, "Where", function(snap)
		local side, how = emblem()
		there:Go(side and 1 or 0, snap)
		there.draw()
		for _, b in ipairs(list) do
			b.Dress(b.value == how, snap)
		end
	end)
	return f
end

function K.BackgroundPage(p)
	K.Title(p, "Background", "The picture behind your quest list.")
	local spec, list = K.Spec({ "texList", get = function()
		return emblem() or ns.KeptSetting("texList")
	end, values = function(who)
		return { texList = lookOf(who) }
	end }), {}
	for i, c in ipairs(WHO) do
		local b = K.Tile(p, spec, c[1], (i - 1) % 3 * STEP, p.y + math.floor((i - 1) / 3) * T.dy, T.w, T.h, true)
		K.GroundTile(b, function()
			return lookOf(c[1])
		end)
		list[i] = K.Named(b, c[2], O.font.tile, T.says + O.tile.line / 2)
	end
	K.Tiles(p, spec, list, 3)
	p.where = where(p, 2 * STEP, p.y + T.dy)
	p.y = p.y + T.dy + T.h + T.says + O.tile.line + T.under
	K.Setting(p, "listLight", "list")
	K.Group(p, "Behind the quests of an open zone", "0% is off")
	K.Setting(p, "openMapStrong", "open:map")
	K.Setting(p, "openPicStrong", "open:pic")
end

----------------------------------------
-- Zone bars
----------------------------------------
-- A dungeon's, a raid's and a battleground's mark: two choices under one name.
local function marks(p)
	local M, G = T.marks, O.seg.h
	local h = O.set.name + O.set.gap + O.set.say + 2 * (M.over + G)
	local r = K.Band(p, h, "marks")
	local y = K.Words(r, { label = "Dungeon mark", note = "Tells you a bar is a dungeon, a raid or a battleground" }, r.y, O.page.w)
	for _, field in ipairs({ "headMark", "headMarkAt" }) do
		local spec = K.Spec(field)
		y = y + M.over
		K.Text(r, O.font.seg, spec.label, r.x, y + G / 2, OC.page)
		K.Choice(r, spec, r.x + M.label, y, O.page.w - M.label)
		y = y + G
	end
	p.y = p.y + h + O.set.after
end

function K.BarsPage(p)
	local B = T.bars
	K.Title(p, "Zone bars", "Your quests are sorted by zone.\nEach zone has a bar with its name on it.")
	local spec, list = K.Spec("texHeads"), {}
	for i, c in ipairs(spec.o) do
		local b = K.Tile(p, spec, c[1], 0, p.y + (i - 1) * (B.h + B.gap), O.page.w, B.h)
		K.BarTile(b, c[1], c[2])
		list[i] = b
	end
	K.Tiles(p, spec, list, 1)
	p.y = p.y + #list * (B.h + B.gap) - B.gap + B.under
	K.Setting(p, "texHeadsStrong", "bars")
	K.Setting(p, "zoneHigh", "yours", { note = 455 })
	marks(p)
end

----------------------------------------
-- List size
----------------------------------------
local function rows(fields)
	return function(leaf)
		for _, field in ipairs(fields) do
			K.Setting(leaf, field, "list", O.thin)
		end
	end
end

function K.SizePage(p)
	local S = T.sizes
	local lines = K.Title(p, "List size", "How big your quest list is, and how much space is in it.\nTo make everything bigger, go to Window.")
	K.Leads(p, lines[#lines], "Window")
	local spec, list = { label = "Size", get = ns.ListSizeName, values = function(name)
		return ns.LIST_SIZES[name]
	end }, {}
	for i, c in ipairs({ { "compact", "Small" }, { "standard", "Normal" }, { "roomy", "Big" } }) do
		local b = K.Tile(p, spec, c[1], (i - 1) * STEP, p.y, T.w, S.h)
		K.SizeTile(b, c[1])
		list[i] = K.Named(b, c[2], O.font.tile, O.tile.says + O.tile.line / 2)
	end
	K.Tiles(p, spec, list, #list)
	p.y = p.y + S.h + O.tile.says + O.tile.line + S.under
	K.Head(p, "Or change one thing at a time", nil, S.head)
	K.Tabs(p, { { "Zone bars", rows({ "headText", "headHeight", "zoneGap" }) },
		{ "Quests", rows({ "questText", "listGap", "questPad", "questIndent" }) } }, 2)
end
