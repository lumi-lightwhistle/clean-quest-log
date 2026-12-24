-- Clean Quest Log: the window's textures, pure (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md): what each
-- part of the window can wear, the saved fields each part's picks are kept in, and the colours a texture is drawn in, all made
-- from the look's panel colour and its gold. Sizes: Core/Layout/Textures.lua; saving: Settings/Textures.lua.
local _, ns = ...
local Logic = ns.Logic

local min, max = math.min, math.max

----------------------------------------
-- What there is to pick, in the settings page's order: { key, name, short name (under a heading that says whose) }
----------------------------------------
Logic.TEX_LOOKS = { { "coll", "Collections", "Collections" }, { "book", "Old book", "Old book" }, { "smooth", "Smooth", "Smooth" },
	{ "lionTop", "Alliance lion", "Lion" }, { "lionSide", "Alliance lion, side", "Side lion" }, { "lionBanner", "Alliance banner", "Banner" },
	{ "signTop", "Horde crest", "Crest" }, { "signSide", "Horde crest, side", "Side crest" }, { "signBanner", "Horde banner", "Banner" } }
Logic.TEX_SIDES = { "Neutral", "Alliance", "Horde" } -- whose they are, three each
Logic.TEX_HEADS = { { "map", "Zone map" }, { "paper", "Old paper" }, { "carve", "Carved lines" }, { "line", "Simple" } }
Logic.HEAD_PICTURES = { map = true, paper = true } -- those with a picture behind the name

-- The looks that are Collections with a picture worked into its stone (round 67): each one's file in Media/.
Logic.TEX_ART = { book = "ListBook", lionTop = "ListLionTop", lionSide = "ListLionSide", lionBanner = "ListLionBanner",
	signTop = "ListSignTop", signSide = "ListSignSide", signBanner = "ListSignBanner" }

----------------------------------------
-- Each part's saved fields: its look, how strong it is, how much darker, and what else there is to pick of it
----------------------------------------
Logic.TEX_FIELDS = {
	list = { look = "texList", dark = "texListDark" },
	heads = { look = "texHeads", strong = "texHeadsStrong", mark = "headMark", at = "headMarkAt" },
	open = { strong = "texOpenStrong", dark = "texOpenDark", maps = "openMaps", pics = "openPics" },
	choose = { strong = "chooseStrong" },
}

-- What is the same for everyone (round 66, the user's own picks of 23 Dec 2026).
Logic.TEX_FIXED = {
	list = { strong = 100 },
	chain = { look = "coll", strong = 100, dark = 15 },
	plate = { look = "coll", strong = 100, dark = 30 },
	title = { dark = 30 },
}

function Logic.TexFixed(part, what)
	return Logic.TEX_FIXED[part][what]
end

-- How strong the black over a texture is at `dark` percent.
function Logic.TexDark(dark)
	return dark / 100 * 0.7
end

-- How bright the list's own ground is at `dark` percent (1: the game's stone as it is), and an opened zone's (round 66: two
-- darknesses, the user's ask; at 50 the zone's is what it was when the list's was all there was).
function Logic.ListLight(dark)
	return 1.34 * (1 - 0.8 * dark / 100)
end

function Logic.OpenLight(dark)
	return 0.66 ^ (dark / 50) * (1 - 0.7 * dark / 100)
end

-- How strong one of the shades of an opened zone's ground (L.openZone) is at `dark` percent: `a` at 50, as if laid twice at 100.
function Logic.OpenDark(a, dark)
	return 1 - (1 - a) ^ (dark / 50)
end

----------------------------------------
-- The colours
----------------------------------------
-- A look's texture colours: `ground` under a texture, `light` where a picture cut into it catches the light. A coloured panel's
-- are its own, lighter; a grey one's are warm. `own`: the stones keep their own colour (the grey looks with gold).
function Logic.TexTones(panel, gold)
	local pL, pC, pH = Logic.ToLCH(panel)
	local _, gC, gH = Logic.ToLCH(gold)
	local grey, warm = pC < 0.012, gC > 0.05 and 73 or gH
	local LCH = Logic.FromLCH
	return {
		ground = grey and LCH(pL + 0.045, gC > 0.05 and 0.03 or 0.008, warm) or LCH(pL + 0.03, pC * 1.25, pH),
		light = grey and LCH(pL + 0.3, min(0.05, gC * 0.4), warm) or LCH(pL + 0.26, pC * 1.8, pH),
		own = grey and gC > 0.05,
	}
end

-- What a stone's grey picture is tinted, `lit` times as bright: its own colour in the game, or the look's ground as light as
-- the stone is. (The picture's light is `mean` on the whole, so the tint is that much more.)
function Logic.TileTint(tile, tones, lit)
	local c, k = tile.rgb, (lit or 1) / tile.mean
	local r, g, b = c[1], c[2], c[3]
	if not tones.own then
		local up = Logic.Grey(c) - Logic.Grey(tones.ground)
		r, g, b = tones.ground[1] + up, tones.ground[2] + up, tones.ground[3] + up
	end
	return { max(0, min(1, r * k)), max(0, min(1, g * k)), max(0, min(1, b * k)) }
end

-- What a carved heading lies on (round 70; V: L.headCarve): the colour at its left and at its right, solid. A zone's: one stone in every
-- theme, a hint of the list's own `stone` in it, much lighter than that; more so open. One `tint` (a dungeon's, a raid's, a
-- battleground's): that all across, deeper than a zone's, so they are told apart by light too; where the list is much that colour itself,
-- lighter and none of it greyed. k: Strength; under 1, a zone's less light, theirs nearer it.
function Logic.CarvedGround(V, stone, tint, open, mine, k)
	local at, own = open and 2 or 1, Logic.Lightness(stone)
	local bare, under = Logic.Between(V.stone, stone, V.keep), max(V.least, own - (mine and V.mine or 0))
	local function plain(n)
		return Logic.AtLightness(bare, min(V.most, under + V.plain[at][n] * k))
	end
	if not tint then
		return plain(1), plain(2)
	end
	local l, grey = max(V.least, own), Logic.AtLightness({ 1, 1, 1 }, Logic.Lightness(tint))
	local apart = Logic.Apart(Logic.AtLightness(stone, l + V.near.on), Logic.AtLightness(Logic.Between(tint, grey, V.soft), l + V.near.at))
	local near = max(0, min(1, (V.near.from - apart) / (V.near.from - V.near.to)))
	local c = Logic.Between(tint, grey, V.soft * (1 - near))
	local function side(n)
		return Logic.Between(plain(n), Logic.AtLightness(c, min(V.top[at][n], l + V.near.up * near + V.own[at][n])), k)
	end
	return side(1), side(2)
end

-- Your zone's card (round 53, UI/List/HereArt.lua): its stone's tint, warmed towards the parchment's brown where the stone
-- keeps its own colour; and that brown at its lightest, which the picture behind its quests is drawn in (else the ground's own); an opened zone's (UI/List/OpenZone.lua) is deeper.
local WARM, INK, OPEN_INK = { 1.15, 1.01, 0.86 }, { 1, 0.82, 0.66 }, { 1, 0.758, 0.5 }

function Logic.CardTint(tile, tones, lit)
	local c = Logic.TileTint(tile, tones, lit)
	if tones.own then
		c[1], c[2], c[3] = min(1, c[1] * WARM[1]), c[2] * WARM[2], c[3] * WARM[3]
	end
	return c
end

function Logic.CardInk(tones, open)
	if tones.own then
		return open and OPEN_INK or INK
	end
	local g = tones.ground
	local top = max(g[1], g[2], g[3], 0.001)
	return { 0.5 + 0.5 * g[1] / top, 0.5 + 0.5 * g[2] / top, 0.5 + 0.5 * g[3] / top }
end
