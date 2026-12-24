-- Clean Quest Log: Settings > Quest list (the user's pick, 24 Dec 2026, docs/decisions/settings.md), in three parts. Background: the picture
-- behind the whole list, and what lies behind an open zone's quests; Zone headings: their look, how strong it is, the mark on a
-- dungeon's, a raid's and a battleground's: both shown on an example list (ListSample.lua), where each of them can be seen. Size and
-- spacing: three sizes, then each size by itself, on the player's own; the one pointed at is lit there (OptionsLight.lua). Every picture
-- is a piece of the real list at its real size (ListPiece.lua); the background's, all of it, small (ListTiles.lua).
local _, ns = ...
local L = ns.Layout
local Logic = ns.Logic
local O = L.opt
local K = ns.Opt
local T = O.list

local EDGE = ns.C.optA.pic

----------------------------------------
-- Background
----------------------------------------
-- The five, by what is saved of them; the last two are a side's emblem, which stands in one of three ways.
local WHO = { { "coll", "Stone" }, { "book", "Old book" }, { "smooth", "Plain" }, { "lion", "Alliance" }, { "sign", "Horde" } }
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

local function background(p)
	local B = T.backs
	local spec, list = { label = "Background", get = function()
		return emblem() or ns.KeptSetting("texList")
	end, values = function(who)
		return { texList = lookOf(who) }
	end }, {}
	for i, c in ipairs(WHO) do
		local b = K.Tile(p, spec, c[1], nil, (i - 1) * (B.w + B.gap), B.y, B.w, B.h, EDGE)
		K.Paint.back(b, function()
			return lookOf(c[1])
		end, B.w)
		list[i] = K.Named(b, c[2], O.font.label, B.says)
	end
	K.Tiles(p, spec, list)
	K.Words(K.Cell(p, 1, B.rows, { label = "Emblem", note = function()
		return emblem() == "sign" and "How the crest is shown" or "How the lion is shown"
	end, gate = emblem, needs = "For Alliance and Horde", get = function()
		return select(2, emblem())
	end, values = function(how)
		local side = emblem()
		return { texList = side and side .. how or ns.KeptSetting("texList") }
	end, o = { { "Top", "Centre" }, { "Side", "Side" }, { "Banner", "Banner" } } }, true), { 98, 80, 98 })
	K.Slide(K.Cell(p, 2, B.rows, K.Num("texListDark", { label = "Darkness", note = "Of the background", show = K.Percent }), true))
	K.Across(p, B.line, true)
	K.Head(p, 0, B.head, "Open zones", "What lies behind the quests of a zone you have open")
	local I, low = K.INSIDE, B.open + O.set.h
	K.Switch(K.Cell(p, 1, B.open, { field = I.maps.field, label = I.maps.label, note = "Behind each zone's quests" }))
	K.Switch(K.Cell(p, 2, B.open, { field = I.pics.field, label = I.pics.label, note = "Behind dungeon, raid and PvP quests" }))
	K.Slide(K.Cell(p, 1, low, K.Num("texOpenDark", { label = "Darkness", note = "Behind the quests", show = K.Percent, gate = I.dark.gate,
		needs = I.dark.needs }), true))
	K.Slide(K.Cell(p, 2, low, K.Num("texOpenStrong", { label = "Picture strength", note = "Of maps and paintings", show = K.Percent,
		gate = I.strong.gate, needs = I.strong.needs }), true))
end

----------------------------------------
-- Zone headings
----------------------------------------
local MARKS = { { "icon right", "Icon at the right" }, { "word right", "Word at the right" }, { "icon name", "Icon by the name" },
	{ "word name", "Word by the name" } }

local function markOf(v)
	local as, at = v:match("(%l+) (%l+)")
	return { headMark = as, headMarkAt = at }
end

-- What a picture of headings wears: the sizes everyone starts with, so it is always whole; `more`.
local function worn(more)
	local v = {}
	for _, set in ipairs({ ns.LIST_SIZES.standard, more }) do
		for field, n in pairs(set) do
			v[field] = n
		end
	end
	return v
end

-- Two to a line: list `name` in each, of choices `all` ({ value, name }); values(v): what one is drawn with; simple(v): whether that is
-- "Simple", whose names start further left.
local function pairOf(p, spec, all, name, H, values, simple)
	local list = {}
	for i, c in ipairs(all) do
		local x, y = (i - 1) % 2 * (H.w + H.gap), H.y + math.floor((i - 1) / 2) * H.dy
		local b = K.Tile(p, spec, c[1], nil, x, y, H.w, H.h, EDGE)
		b.Draw = ns.ListPiece(b.pic, name, function()
			return worn(values(c[1]))
		end, function()
			local cut = T.cut[simple(c[1]) and "simple" or "band"]
			return cut[1], H.top and cut[2] or 0
		end)
		list[i] = K.Named(b, c[2], O.font.label, H.says)
	end
	K.Tiles(p, spec, list, 2)
end

local function headings(p)
	local H = T.heads
	pairOf(p, { field = "texHeads", label = "Zone headings" }, Logic.TEX_HEADS, "pair", H, function(look)
		return { texHeads = look, headMark = ns.KeptSetting("headMark"), headMarkAt = ns.KeptSetting("headMarkAt") }
	end, function(look)
		return look == "line"
	end)
	K.Slide(K.Setting(p, H.row, K.Num("texHeadsStrong", { label = "Strength", note = "How much the headings stand out", show = K.Percent,
		gate = K.HEADS.strong.gate, needs = K.HEADS.strong.needs }), true))
	K.Across(p, H.line, true)
	K.Head(p, 0, H.head, "Dungeons, raids and PvP", "How their headings are marked")
	pairOf(p, { label = "Mark", get = function()
		return ns.KeptSetting("headMark") .. " " .. ns.KeptSetting("headMarkAt")
	end, values = markOf }, MARKS, "mark", T.marks, function(v)
		local with = markOf(v)
		with.texHeads = ns.KeptSetting("texHeads")
		return with
	end, function()
		return ns.KeptSetting("texHeads") == "line"
	end)
end

----------------------------------------
-- Size and spacing
----------------------------------------
-- A heading's height as it is drawn: what is saved is how much more than it comes with.
local function high(v)
	return math.floor((L.zone.simple and ns.Px(L.simple.h) or L.zone.base) + v + 0.5)
end

local SIZES = {
	{ "Zone headings", { { "headText", "Text size", "The zone's name" }, { "headHeight", "Height", "How tall each bar is", high },
		{ "zoneGap", "Gap between zones", "Space between bars" } } },
	{ "Quests", { { "questText", "Text size", "The quest's name" }, { "listGap", "Gap between quests", "Space between names" },
		{ "questPad", "Gap to headings", "Space above and below" }, { "questIndent", "Indent", "How far in they start" } }, "open" },
}

local function sizes(p)
	local S = T.sizes
	local spec, list = { label = "Size", get = ns.ListSizeName, values = function(name)
		return ns.LIST_SIZES[name]
	end }, {}
	for i, c in ipairs({ { "compact", "Compact" }, { "standard", "Standard" }, { "roomy", "Roomy" } }) do
		local b = K.Tile(p, spec, c[1], nil, (i - 1) * (S.w + S.gap), S.y, S.w, S.h, EDGE)
		b.Draw = ns.ListPiece(b.pic, "sizes", function()
			return ns.LIST_SIZES[c[1]]
		end, function()
			return 0, 0
		end)
		list[i] = K.Named(b, c[2], O.font.label, S.says)
	end
	K.Tiles(p, spec, list)
	K.Across(p, S.line, true)
	for side, g in ipairs(SIZES) do
		K.Head(p, side == 1 and 0 or O.set.column, S.head, g[1])
		for i, c in ipairs(g[2]) do
			K.Slide(K.Cell(p, side, S.rows + (i - 1) * O.set.h, K.Num(c[1], { label = c[2], note = c[3], show = c[4], peek = g[3],
				lights = K.ListLight(c[1]) }), i == #g[2]))
		end
	end
	p.note = K.PartNote(p, "")
	K.Live(p, "Size", function()
		p.note:SetText(ns.ListSizeName() and "Pick a size, or set each part yourself" or "Your own sizes. Pick a picture to go back to it.")
	end)
end

----------------------------------------
-- The page
----------------------------------------
local EXAMPLE = "Shown on an example list until you leave this part."

function K.ListPage(page)
	K.Parts(page, {
		{ name = "Background", note = "The picture behind your whole quest list", hint = EXAMPLE, shows = "grounds", build = background },
		{ name = "Zone headings", note = "The bar with each zone's name", hint = EXAMPLE, shows = "heads", build = headings },
		{ name = "Size and spacing", hint = K.TRY, shows = "list", build = sizes },
	})
end
