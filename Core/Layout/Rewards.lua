-- Clean Quest Log: the page's rewards in layout units (ns.Layout.rw): the medallions, the items' slots, the block pinned
-- at the page's foot. Part of ns.Layout, after Core/Layout.lua; split off to keep each layout file under the size lint.
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- The rewards (UI/Page/PageRewards.lua, PageSlots.lua, PageRewardsPin.lua, PagePlate.lua)
----------------------------------------
-- Rewards (35-rewards-pin): badge `bx`/`by` off the ring's corner, digit n nudged `nx[n]`/`ny` (measured) to its centre
-- The medallion's seat in the bar (round 63): its art `seat` across, its line `out` outside the ring (rows `gy` apart clear
-- two of them); `xpCrop` cuts the XP icon's own grey edge. Its spacing: the figure `gap` past the ring and `down` a pixel,
-- its digits' middle on the ring's; medallions `gx` to `wide` apart, as wide as fits; a row of its own starts `left` in, the
-- line under the heading's first letter. As they are at 100%: L.SetMedalSize, below
L.rw = { medal = { d = 24, inset = 4.08, gap = 7.2, gx = 11, wide = 21, gy = 6, mb = 6, fig = TY.body, badge = 16, bx = 1, by = 2,
	ny = -0.3, nx = { -0.58, 0.73, 0, 0.88, 0, 0.77, 0.56, 0.71, 0.7 },
	seat = 36, out = 2.4, left = 3.2, down = 0.6, xpCrop = { 0.10, 0.90, 0.12, 0.92 } },
	-- the items (round 44 part 3, docs/decisions/page-rewards.md; PageSlots.lua): `label` ("Choose 1 of 2", "Also"),
	-- `also` the box to "Also"; `slot`: `h` high, `gx` / `gy` apart, the icon `x` in, `ring` round it, its glow `glow` of
	-- its size past it, the light under the pointer `lit`, the name `name` after it and `side` clear of the end, the light
	-- under its foot `foot` down; `group`: the box round the choices, its rim's top `lit` times as light; `strip`: the
	-- compact block's icons, `label` under their label, `side` each way of the `line` between the two
	label = { font = TY.body, h = px(23), mb = px(4) }, two = 10.5, one = 12, also = px(8), countR = 2.5, countB = 1,
	slot = { h = px(66), gx = px(12), gy = px(9), x = px(7), icon = px(54), ring = px(2.4), glow = 0.36, glowA = 0.4,
		lit = 0.14, name = px(13), side = px(10), foot = px(1.4), round = px(11) },
	group = { top = px(9), side = px(11), bottom = px(11), gx = px(9), round = px(13), lit = 1.6 },
	strip = { icon = px(50), gap = px(9), label = px(6), side = px(18), line = px(1.6) },
	-- the pinned block's gaps (the user's picks, 17 Dec 2026, docs/decisions/page-rewards.md): 9 seen above and below
	-- (`top` and `foot` less the plate's gold edge 0.7 and the page's bottom line 0.4), the heading's line `rule` over
	-- its divider, the divider `loot` over the items, the heading `drop` over medallions under it
	pin = { share = 0.5, keep = 66, top = 9.7, foot = 9.4, rule = 5, loot = px(12), drop = 5,
		plate = { edge = 1.45, up = 1.1, cast = 8, inner = 8 } } }

-- The medallions at `size` percent (Settings > Quest page; docs/decisions/medallions.md): the ring, its picture, its seat and line. The
-- figure, the badge and the room round them stay; the first one's line stays under the heading's first letter.
local WHOLE = {}
for _, key in ipairs({ "d", "inset", "by", "seat", "out" }) do
	WHOLE[key] = L.rw.medal[key]
end
local lineIn = L.rw.medal.left - L.rw.medal.out
function L.SetMedalSize(size)
	local M = L.rw.medal
	for key, v in pairs(WHOLE) do
		M[key] = v * size / 100
	end
	M.left = M.out + lineIn
end
