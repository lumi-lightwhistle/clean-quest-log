-- Clean Quest Log: sizes of the window's textures (the textures round, 23 Dec 2026, docs/decisions/panel-texture.md), as the
-- approved page has them (its pixels, 1.8 a unit). Rules: Core/TextureRules.lua; drawing: UI/Frame/SurfaceArt.lua, FootArt.lua,
-- BarArt.lua and UI/List/HeadMap.lua. Part of ns.Layout.
local _, ns = ...

local L = ns.Layout
local px = ns.Px

----------------------------------------
-- The panels' textures and the bars'
----------------------------------------
-- `wide`: the list on that page, `chain`: the chain beside it; a panel wider than `narrow` is drawn as the list is.
-- tile: a stone that repeats every `size`, its picture's `mean` light, its own colour `rgb` in the game, where a panel's or a
--   bar's top left lies in it (`at`), how bright it is there (`lit`, else as it is).
-- shade: the Collections window's soft shadow round a panel's inside, `h` in from its top and foot (the plate's `plateH`).
-- book: the closed book as high as `high` on the list; where each panel's piece of it starts (`from`) or, the plate's, ends
--   (`foot`), in shares of it; the ground under it `lit` times its colour, `share` strong; `dim`: darker all over.
L.tex = { wide = px(597), chain = px(425), narrow = 300,
	tile = { size = px(461),
		coll = { file = "TileCollections", mean = 0.7438, rgb = { 46.4 / 255, 39.5 / 255, 29 / 255 } },
		sand = { file = "TileSandstone", mean = 0.576, rgb = { 32.2 / 255, 32.6 / 255, 30.4 / 255 } },
		at = { list = { 0, 0 }, chain = { px(120), px(60) }, plate = { px(60), px(200) }, title = { 0, px(96) },
			path = { px(200), px(210) } },
		lit = { chain = 0.78 } },
	shade = { h = px(200), plateH = px(50) },
	book = { high = px(1065), from = { list = 0, chain = 40 / 512 }, foot = 407 / 512, lit = { list = 1.05, plate = 1.06 },
		share = { chain = 0.2 }, dim = { chain = 0.07 } },
	-- the title bar's strip in the window, the shade inside its top and foot; the path's row: that inside its top
	title = { x = px(80), y = px(9.5), right = px(11), h = px(33), top = { h = px(6), a = 0.45 }, foot = { h = px(5), a = 0.3 } },
	path = { top = { h = px(6), a = 0.42 } } }

----------------------------------------
-- The art at a panel's foot
----------------------------------------
-- A shape's box on a band as wide as the list, its left half (tools/foot_art.py, BOX): from x0 to x1, `h` high, `up` over the
-- panel's foot; the other half is the same mirrored, or (`other`) has its own box. `inset`: the band ends so far before the
-- panel's right side; `room`: with rows nearer the foot than this, its light parts are quieter.
local function shape(file, x0, x1, h, up, other)
	return { file = file, x0 = px(x0), x1 = px(x1), h = px(h), up = px(up), other = other and { px(other[1]), px(other[2]) } }
end
L.foots = { inset = px(5), room = px(200),
	scroll = shape("FootScroll", 78, 298.5, 136, 34), roll = shape("FootRoll", 0, 166, 168, 0),
	web = shape("FootWeb", 0, 104, 220, 0, { 493, 597 }), leaf = shape("FootLeaf", 0, 240, 170, 0),
	curl = shape("FootCurl", 0, 182, 186, 0), fine = shape("FootFine", 0, 156, 158, 0),
	carve = shape("FootCarve", 0, 152, 208, 0) }

----------------------------------------
-- A heading's slice of its zone's map
----------------------------------------
-- The map `w` wide, its slice `over` past the heading's top and foot, `dim` bright (your zone's `mineDim`). It comes in from
-- clear at shares[1] of the heading's width to whole at shares[3] (`half` strong at shares[2]; your zone's `mine`), so the
-- name lies on the panel; `dark`: the shade at its right end, under the count: { from the end, how strong }, then to nothing
-- (your zone's under "You are here" too). line: thin lines over and under it, `a` strong, from `from` to `to`.
-- corner: a square round a corner of your card (its 9 px, Media/CardCorner*), cut out of the map there.
-- at: where some maps' slices start, by the client's map ID (a dungeon's: its area's), in the page's pixels of a map 1004 wide.
L.headMap = { w = px(1004), over = px(3), dim = 0.58, mineDim = 0.7, shares = { 0.3, 0.46, 0.66 }, half = 0.257,
	mine = { 0.28, 0.42, 0.62 }, dark = { { 0, 0.72 }, { px(96), 0 } },
	mineDark = { { 0, 0.8 }, { px(90), 0.8 }, { px(190), 0.55 }, { px(290), 0 } },
	line = { h = px(1.8), a = 0.28, from = 0.24, to = 0.62 }, corner = px(10), px = 1004,
	at = { [1427] = { 240, 184 }, [1448] = { 100, 208 }, [1449] = { 200, 240 }, [1451] = { 20, 262 }, [1452] = { 395, 452 },
		[2482] = { 370, 474 }, [1583] = { 300, 442 }, [1584] = { 215, 512 } } }
