-- Clean Quest Log: the pictures on Settings > Textures (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md):
-- each choice is a tile with a piece of the real thing wearing it, in the look's own colours: a panel (UI/Frame/Surface.lua),
-- the art at its foot (FootArt.lua), a bar's stone (BarArt.lua), zone headings (UI/List/HeadMap.lua); and a sample of the
-- "Choose 1 of 2" box. The tiles are the looks' (OptionsLooks.lua). A row kind of its own (K.BUILD.textures).
local _, ns = ...
local L, C = ns.Layout, ns.C
local O, OC = L.opt, C.opt
local U = ns.U
local K = ns.Opt
local T = O.tile

local WHITE = "Interface\\Buttons\\WHITE8X8"

local TIPS = { smooth = "No texture", coll = "The stone of the game's own Collections window",
	book = "Blizzard's closed book, darker than the panel", now = "The window's own metal",
	sand = "The grey stone of the game's help window", line = "A line from the zone's name to its count",
	map = "A slice of each zone's own map",
	paper = "The same map with little colour, until you point at it", plain = "Only darker, with no picture",
	faint = "The zone's own map, faint, behind its quests", none = "No picture", scroll = "From the game's empty quest log",
	roll = "The old scroll, set into the corners", web = "From the game's empty quest log",
	leaf = "The corners of the game's shop window", curl = "The corners of the game's calendar",
	fine = "The corners of the guild achievement banner", carve = "The corners of the garrison window",
	sunk = "Sunk into the background", raised = "Standing out of the background", flat = "One even shade",
	nat = "The background's own colour", dark = "Darker than the background", gold = "The look's own gold, dimmed",
	pale = "As the cobwebs are in the game" }

----------------------------------------
-- A tile's picture: a piece of a panel, shrunk to it
----------------------------------------
-- What a panel wears now, its texture clear enough to tell in a small picture.
local function worn(panel)
	return { look = ns.Tex(panel, "look"), strong = math.max(T.least, ns.Tex(panel, "strong")), dark = ns.Tex(panel, "dark") }
end

local WORN = { "look", "strong", "dark", "foot", "finish", "shade", "footStrong" }

-- Tile b's picture, w x h units: now() gives what the panel wears, where across it the piece starts and how wide it is; its
-- top the panel's, or (up) its foot the panel's, or so far over it. b.Draw() draws it again when one of those changed.
local function surface(b, panel, w, h, up, now)
	local W, H = O.panel[panel][1], O.panel[panel][2]
	local p = CreateFrame("Frame", nil, b)
	p:SetClipsChildren(true)
	local s = ns.Surface(p, "BACKGROUND", -8, panel)
	s.lift = up and T.lift or nil
	b.surf = s
	function b.Draw()
		local pick, x, wide, from = now()
		local key = { x, from }
		for _, f in ipairs(WORN) do
			key[#key + 1] = tostring(pick[f])
		end
		key = table.concat(key, " ")
		if b.drawn == key then
			return
		end
		b.drawn = key
		local grow = wide / w
		p:SetScale(1 / grow)
		p:SetPoint("TOPLEFT", U(O.look.pad * grow), -U(O.look.pad * grow))
		p:SetSize(U(wide), U(h * grow))
		local y = up and H - h * grow - (from or 0) or 0
		s.pick, s.k = pick, nil -- drawn afresh, in these
		ns.PlaceSurface(s, W, H, x, wide, y, y + h * grow)
	end
	return p
end

----------------------------------------
-- Each kind of picture: PICTURE[kind](b, spec, key, w, h)
----------------------------------------
local PICTURE = {}

-- A panel in each of its textures.
function PICTURE.panel(b, spec, key, w, h)
	surface(b, spec.part, w, h, false, function()
		local pick = worn(spec.part)
		pick.look = key
		return pick, 0, T.cut
	end)
end

-- The art at the foot of the list or the chain, on the panel as it is: each shape; or the one picked, in each finish or shade.
-- Both on a panel as wide as the list (the chain's art is the same, smaller).
local PANEL_OF = { listFoot = "list", chainFoot = "chain" }

function PICTURE.foot(b, spec, key, w, h)
	local part = spec.part
	surface(b, "list", w, h, true, function()
		local pick = worn(PANEL_OF[part])
		local shape = spec.what == "look" and key or ns.Tex(part, "look")
		pick.foot, pick.footStrong = shape, math.max(T.least, ns.Tex(part, "strong"))
		pick.finish, pick.shade = ns.Tex(part, "finish", shape), ns.Tex(part, "shade", shape)
		if spec.what ~= "look" then
			pick[spec.what] = key
		end
		local cut = (spec.what == "look" and T.foots or T.bits)[shape]
		return pick, cut[1], cut[2], cut[3]
	end)
end

-- A bar as it is, its words on it: the title bar's metal or the path row's fill under each stone.
function PICTURE.bar(b, spec, key, w, h)
	local p = CreateFrame("Frame", nil, b)
	p:SetPoint("TOPLEFT", U(O.look.pad), -U(O.look.pad))
	p:SetSize(U(w), U(h))
	local title = spec.part == "title"
	local under = p:CreateTexture(nil, "BACKGROUND", nil, -8)
	under:SetTexture(WHITE)
	under:SetAllPoints()
	ns.Paint(function()
		if title then
			under:SetVertexColor(ns.TitleMetal())
		else
			ns.SetGradient(under, C.headTop, C.headBottom)
		end
	end)
	local art = ns.BarPicture(p, spec.part, key)
	local words = ns.Text(p, L.title.font, title and C.titleText or C.headLabel)
	words:SetPoint("CENTER")
	words:SetText(title and "Quest Log" or "World  >  Kalimdor")
	function b.Draw()
		art:Draw(w, h)
	end
end

-- Two of your zones' headings, their quests under them: first the one with the most colour to lose, then as in your list.
local function sampleZones()
	local M, out = ns.M, {}
	for _, zone in ipairs(M and M.zones or {}) do
		if ns.HasHeadMap(zone) then
			local z = { zone, M.byZone[zone], T.vivid[ns.HeadPlace(zone).ui] or 0 }
			local best = z[3] > (out[1] and out[1][3] or 0)
			table.insert(out, best and 1 or #out + 1, z)
		end
	end
	for i = #out, 3, -1 do
		out[i] = nil
	end
	for _, ui in ipairs({ 1450, 1448 }) do -- Moonglade, Felwood
		local info = #out < 2 and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(ui)
		if info and info.name and not (out[1] and out[1][1] == info.name) then
			out[#out + 1] = { info.name, {} }
		end
	end
	return out
end

-- The names of a zone's quests, `most` at most, the first row's top at y; where the last one ends.
local function questNames(holder, list, most, y)
	for i = 1, math.min(most, #list) do
		local q = list[i]
		local name = ns.Text(holder, L.row.font)
		name:SetPoint("LEFT", holder, "TOPLEFT", U(L.quest.x), -U(y + L.row.h / 2))
		name:SetText(q.title)
		ns.Paint(function()
			name:SetTextColor(ns.QuestTitleRGB(q))
		end)
		y = y + L.row.h
	end
	return y
end

function PICTURE.heads(b, _, key, w, h)
	local W = T.head
	local on = surface(b, "list", w, h, false, function()
		return worn("list"), 0, W
	end)
	local y, ph = L.listPad.top, h * W / w
	local holder = CreateFrame("Frame", nil, on)
	holder:SetAllPoints(on)
	b.heads = {}
	for _, z in ipairs(sampleZones()) do
		if y < ph then
			local row = ns.HeadingPicture(holder, key, z[1], math.max(1, #z[2]), W - O.panel.list[1])
			row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -U(y))
			b.heads[#b.heads + 1] = row
			y = questNames(holder, z[2], 2, y + L.zone.h + L.zone.below)
			y = y + (#z[2] > 0 and L.zone.after or L.zone.above)
		end
	end
end

-- One of them opened, on what lies behind its quests.
function PICTURE.open(b, _, key, w, h)
	local W, z = T.head, sampleZones()[1]
	local on = surface(b, "list", w, h, false, function()
		return worn("list"), 0, W
	end)
	if not z then
		return
	end
	local holder = CreateFrame("Frame", nil, on)
	holder:SetAllPoints(on)
	local row = ns.HeadingPicture(holder, "map", z[1], math.max(1, #z[2]), W - O.panel.list[1])
	row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -U(L.listPad.top))
	local y = L.listPad.top + L.zone.h
	questNames(holder, z[2], 2, y + L.zone.below)
	b.bed = ns.OpenZonePicture(holder, key, row, W, y + L.headMap.over, L.zone.below + 2 * L.row.h)
	local back = b.Draw
	function b.Draw()
		back()
		b.bed.Draw()
	end
end

----------------------------------------
-- The tiles
----------------------------------------
-- spec: part and what of it is picked ("look", "finish", "shade"), its choices `o` ({ key, name }), pic: the kind of picture.
function K.BUILD.textures(page, spec)
	local S, size = O.look, T[spec.pic == "foot" and spec.what ~= "look" and "bit" or spec.pic]
	local keys, names = {}, {}
	for i, c in ipairs(spec.o) do
		keys[i], names[c[1]] = c[1], c[2]
	end
	local g = K.TileGrid(page, keys, function(parent, key, w, h)
		local b = K.Tile(parent, key, names[key], w, h)
		PICTURE[spec.pic](b, spec, key, w - 2 * S.pad, h - S.pad - S.name)
		return b
	end, function(b)
		K.DressTile(b, b.key == ns.Tex(spec.part, spec.what), b.hot)
		b.Draw()
	end, function(key)
		ns.SetTex(spec.part, spec.what, key)
		K.Refresh()
	end, function(b)
		K.Light(spec.light, true)
		K.ColourTip(b, b.name:GetText(), TIPS[b.key])
	end, size)
	for _, b in ipairs(g.tiles) do
		b:HookScript("OnLeave", function()
			K.Light(nil)
		end)
	end
	function g.Enter()
		K.Light(spec.light, true)
	end
	function g.Leave()
		K.Light(nil)
	end
	page.y = page.y + T.gap -- the sliders under them
	return g
end

----------------------------------------
-- A sample of the "Choose 1 of 2" box, on the rewards' own panel
----------------------------------------
function K.BUILD.chooseSample(page, spec)
	local S, G = O.choose, L.rw.group
	local f = CreateFrame("Frame", nil, page)
	f:SetPoint("TOPLEFT", 0, -U(page.y))
	f:SetSize(U(K.pageW), U(S.h))
	f:SetClipsChildren(true)
	local under = CreateFrame("Frame", nil, f)
	under:SetAllPoints()
	f.surf = ns.Surface(under, "BACKGROUND", -8, "plate")
	ns.PlaceSurface(f.surf, K.pageW, S.h)
	K.Outline(f, C.white, C.optA.lookEdge, "OVERLAY")
	local on = CreateFrame("Frame", nil, under)
	on:SetSize(U(S.w), U(S.box))
	on:SetPoint("CENTER")
	f.box = ns.ChooseBoxPicture(on)
	ns.PlaceRound(f.box.back, on, 0, 0, S.w, S.box, G.round)
	ns.PlaceRound(f.box.rim, on, 0, 0, S.w, S.box, G.round)
	local label = ns.Text(on, L.rw.label.font, C.rwPlateCap)
	label:SetPoint("LEFT", on, "TOPLEFT", U(S.pad), -U(S.top + S.label / 2))
	label:SetText("Choose 1 of 2")
	local w = (S.w - 2 * S.pad - S.gap) / 2
	for i = 0, 1 do
		local x, y = S.pad + i * (w + S.gap), S.top + S.label + 6
		local slot = ns.Round(on, "BORDER", 0)
		ns.ShadeRound(slot, function()
			local c = C.rwSlot.fill
			return c[1], c[2], c[3], c[4]
		end)
		ns.PlaceRound(slot, on, x, y, w, S.slot, L.rw.slot.round)
		local icon = on:CreateTexture(nil, "ARTWORK")
		icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		ns.Place(icon, on, x + 2, y + 2, S.icon, S.icon)
		local name = ns.Text(on, L.rw.label.font, C.rwRing[2])
		name:SetPoint("LEFT", icon, "RIGHT", U(S.text), 0)
		name:SetText(i == 0 and "One reward" or "Or another")
	end
	f:EnableMouse(true)
	f:SetScript("OnEnter", function()
		K.Light(spec.light, true)
	end)
	f:SetScript("OnLeave", function()
		K.Light(nil)
	end)
	page.y = page.y + S.h + T.gap
	page.list = nil
	function f.Refresh() end
	return f
end
