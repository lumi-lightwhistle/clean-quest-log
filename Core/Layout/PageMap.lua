-- Clean Quest Log: the map behind the quest page's title (UI/Page/PageMap.lua; round 61, 23 Dec 2026,
-- docs/decisions/page-head.md): its sizes, how strong its brown and its colours are, and how those spread.
local _, ns = ...
local L = ns.Layout
local px = ns.Px

----------------------------------------
-- Its place, its two looks, and the spread
----------------------------------------
-- A strip `w` x `h` of the zone's map (the whole map `map` wide), its right end `right` past the page's words, its top `up`
-- over the page's own; the quest's place lies `at` (shares of it).
-- brown: drawn in `tone`, `a` strong, `lit` over the map's own light (the third in L.headMap.at) bright. colour: complete, its
--   own colours over that likewise, `most` at most.
-- known: what a zone is known by, right of and under where its heading's slice starts, on a map `high` high.
-- paint: a dungeon's big painting instead: `across` of its pixels, `from` its file's left, `up` over where your zone's heading
--   starts it; `lit` times its `low`.
-- spread: the colours reach `r` in `secs`.
L.pageMap = { w = px(560), h = px(176), right = px(26), up = px(26), at = { 0.76, 0.4 }, map = px(1002),
	tone = { 196 / 255, 140 / 255, 78 / 255 }, brown = { a = 0.65, lit = 230 }, colour = { a = 0.92, lit = 163, most = 1.35 },
	known = { 447, 18, high = 669 }, spread = { r = px(660), secs = 0.9 },
	paint = { w = px(420), h = px(132), from = 36, across = 319, up = 22, brown = { a = 0.5, lit = 2.05 },
		colour = { a = 0.73, lit = 1.24, most = 1.6 } } }
