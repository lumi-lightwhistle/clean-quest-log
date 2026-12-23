-- Clean Quest Log: the window's textures, pure (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md): what each
-- part of the window can wear, the saved fields each part's picks are kept in, and the colours a texture is drawn in, all made
-- from the look's panel colour and its gold. Sizes: Core/Layout/Textures.lua; saving: Settings/Textures.lua.
local _, ns = ...
local Logic = ns.Logic

local min, max = math.min, math.max

----------------------------------------
-- What there is to pick, in the settings page's order: { key, name }
----------------------------------------
Logic.TEX_LOOKS = { { "smooth", "Smooth" }, { "coll", "Collections" }, { "book", "Deep book" } }
Logic.TEX_TITLES = { { "now", "Plain" }, { "coll", "Collections" }, { "sand", "Sandstone" } }
Logic.TEX_PATHS = { { "coll", "Collections" }, { "sand", "Sandstone" } }
Logic.TEX_HEADS = { { "line", "Thin line" }, { "map", "Zone map" }, { "paper", "Old paper" } }
Logic.TEX_OPEN = { { "plain", "Plain" }, { "faint", "Faint map" } }
Logic.TEX_FOOTS = { { "none", "Nothing" }, { "scroll", "Old scroll" }, { "roll", "Scrolls" }, { "web", "Cobwebs" },
	{ "leaf", "Leaves" }, { "curl", "Hooks" }, { "fine", "Thin curls" }, { "carve", "Carved" } }
Logic.FOOT_FINISHES = { { "sunk", "Pressed in" }, { "raised", "Raised" }, { "flat", "Flat" } }
Logic.FOOT_SHADES = { { "nat", "Natural" }, { "dark", "Dark" }, { "gold", "Gold" }, { "pale", "Pale" } }

----------------------------------------
-- Each part's saved fields: its look, how strong it is, how much darker; the art at a foot has a finish and a shade, the
-- cobwebs their own (they are drawn flat and pale in the game, the scrolls pressed in)
----------------------------------------
Logic.TEX_FIELDS = {
	list = { look = "texList", strong = "texListStrong", dark = "texListDark" },
	chain = { look = "texChain", strong = "texChainStrong", dark = "texChainDark" },
	plate = { look = "texPlate", strong = "texPlateStrong", dark = "texPlateDark" },
	heads = { look = "texHeads", strong = "texHeadsStrong" },
	open = { look = "texOpen", strong = "texOpenStrong", dark = "texOpenDark" },
	title = { look = "texTitle", strong = "texTitleStrong", dark = "texTitleDark" },
	path = { look = "texPath", strong = "texPathStrong", dark = "texPathDark" },
	listFoot = { look = "footList", strong = "footListStrong", finish = "footListFinish", shade = "footListShade",
		webFinish = "footListWebFinish", webShade = "footListWebShade" },
	chainFoot = { look = "footChain", strong = "footChainStrong", finish = "footChainFinish", shade = "footChainShade",
		webFinish = "footChainWebFinish", webShade = "footChainWebShade" },
	choose = { strong = "chooseStrong" },
}

-- The field one of a part's picks is in, for the look it has (what: "look", "strong", "dark", "finish" or "shade").
function Logic.TexField(part, what, look)
	local f = Logic.TEX_FIELDS[part]
	if look == "web" and f.webFinish then
		return what == "finish" and f.webFinish or what == "shade" and f.webShade or f[what]
	end
	return f[what]
end

-- Whether a look is a texture at all, so its strength has something to change.
local PLAIN = { smooth = true, now = true, none = true, line = true, plain = true }
function Logic.TexDraws(look)
	return not PLAIN[look]
end

-- How strong the black over a texture is at `dark` percent.
function Logic.TexDark(dark)
	return dark / 100 * 0.7
end

-- How strong one of the shades of an opened zone's ground (L.openZone) is at `dark` percent: `a` at 50, as if laid twice at 100.
function Logic.OpenDark(a, dark)
	return 1 - (1 - a) ^ (dark / 50)
end

----------------------------------------
-- The colours
----------------------------------------
local function blend(a, b, t)
	return { a[1] * t + b[1] * (1 - t), a[2] * t + b[2] * (1 - t), a[3] * t + b[3] * (1 - t) }
end

-- A look's texture colours: `ground` under a texture, `dark` what is cut into it, `light` what stands out, `pale` the
-- cobwebs', `gold` and `goldLit` the foot art's in gold. A coloured panel's are its own, darker and lighter; a grey one's are
-- warm. `own`: the stones keep their own colour (the grey looks with gold).
function Logic.TexTones(panel, gold)
	local pL, pC, pH = Logic.ToLCH(panel)
	local _, gC, gH = Logic.ToLCH(gold)
	local grey, warm = pC < 0.012, gC > 0.05 and 73 or gH
	local LCH = Logic.FromLCH
	return {
		ground = grey and LCH(pL + 0.045, gC > 0.05 and 0.03 or 0.008, warm) or LCH(pL + 0.03, pC * 1.25, pH),
		dark = LCH(pL * 0.2, pC * 0.5, pH),
		light = grey and LCH(pL + 0.3, min(0.05, gC * 0.4), warm) or LCH(pL + 0.26, pC * 1.8, pH),
		pale = LCH(0.78, 0.02, warm),
		gold = blend(gold, { 90 / 255, 51 / 255, 16 / 255 }, 0.34),
		goldLit = blend(gold, { 168 / 255, 104 / 255, 44 / 255 }, 0.52),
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

----------------------------------------
-- The art at a panel's foot: how its four maps are coloured
----------------------------------------
-- How strong for each shade: the shape itself pressed in, raised and flat; its lit slopes; its dark ones.
local AMOUNT = {
	nat = { sunk = 0.3, raised = 0.12, flat = 0.34, lit = 0.7, dark = 0.85 },
	dark = { sunk = 0.62, raised = 0.6, flat = 0.72, lit = 0.42, dark = 0.85 },
	gold = { sunk = 0.42, raised = 0.5, flat = 0.5, lit = 0.6, dark = 0.8 },
	pale = { sunk = 0.13, raised = 0.17, flat = 0.5, lit = 0.5, dark = 0.75 },
}

-- Its maps' colours and strengths, { colour, strength } each or nil: `cast` the shadow under it, `shape`, `up` the slopes that
-- face up and `down` those that face down: pressed in, up is dark and down lit; raised, the other way round, over its shadow.
-- under: rows lie over it: what is light quietens, so it never eats a word; what is dark helps them and stays.
function Logic.FootTones(finish, shade, tones, under)
	local a = AMOUNT[shade]
	local fill = shade == "gold" and tones.gold or shade == "pale" and tones.pale or shade == "dark" and tones.dark or tones.light
	local lit = shade == "gold" and tones.goldLit or shade == "pale" and tones.pale or tones.light
	if shade == "nat" and finish == "sunk" then
		fill = tones.dark
	end
	local quiet = 1
	if under then
		quiet = finish ~= "flat" and (shade == "gold" or shade == "pale") and 0.2 or 0.3
	end
	local out = { shape = { fill, a[finish] * (fill == tones.dark and 1 or quiet) } }
	if finish == "sunk" then
		out.up, out.down = { tones.dark, a.dark }, { lit, a.lit * quiet }
	elseif finish == "raised" then
		out.cast, out.up, out.down = { tones.dark, 0.6 }, { lit, a.lit * quiet }, { tones.dark, a.dark }
	end
	return out
end
