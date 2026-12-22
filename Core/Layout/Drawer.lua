-- Clean Quest Log: the quest chain's boxes in layout units: its header on the page and its panel over the map (the
-- approved "Quest log polish" picture, round 44 part 2, 22 Dec 2026: docs/decisions/chain-panel.md); part of ns.Layout
-- (Core/Layout.lua).
local _, ns = ...

local TY = ns.Type
local L = ns.Layout

-- A size of the approved picture (its screen pixels, 1.8 a unit), in units.
local function px(n)
	return n / 1.8
end

----------------------------------------
-- The quest chain's header on the page (UI/Page/PageChain.lua) and the panel's title: one band
----------------------------------------
-- `h` high, its foot line `line` of that; under the pointer the light `lit` (top, foot alphas), eased over `fade` s,
-- `press` of it while pressed. The header: the link icon (as far from the border as the panel's levels on its other
-- side: L.wing.sub.padR), "Step 3 of 10" from `word`, the progress bar `gap` after it
-- (`min` at least) to `r` from the right; the arrow's centre `arrow.r` from the right, turned over `arrow.turn` s; its
-- shade on the page under it, `cast`; the page's text starts `padT` under it.
-- The bar: `h` high, `round` corners; `empty` the alpha of the steps to come, `inset` the shade inside their top; on the
-- steps behind you and yours the light `gloss` from the top and the shade `foot` at the foot; a notch `notch` strong at
-- each step's end, two screen pixels wide (one when a step is under `wide`, none under `least`); the step on the page
-- outlined `pick`.
L.chainBar = { h = px(46), line = px(2), lit = { 0.24, 0.13 }, fade = 0.12, press = 0.6,
	icon = { x = px(20), size = px(24) }, word = { x = px(55), font = TY.small }, padT = px(17),
	bar = { gap = px(11), min = px(64), r = px(61), h = px(12), round = px(3), empty = 0.17, inset = 0.35, gloss = 0.26,
		foot = 0.2, notch = 0.9, wide = px(12), least = px(5.4), pick = px(2) },
	arrow = { r = px(42.5), size = px(32), turn = 0.18 }, cast = { h = px(13), a = 0.32 } }

-- Another step on the page (UI/Page/PageStep.lua): its paper `pale` of its colour gone, `bright` of its light; its words
-- fade in over `fade` s, a new quest's over `quest` s.
L.chainStep = { pale = 0.28, bright = 0.93, fade = 0.13, quest = 0.24 }

----------------------------------------
-- The chain panel: its title, Steps | Rewards, the steps by place, the final reward
----------------------------------------
-- The pane (over Map mode's map; L.PlaceMapChain moves it) on the smooth surface (UI/Frame/Surface.lua). The title,
-- the header's band: "Quest chain" `padL` in, the steps' levels `padR` from the right. The steps
-- open scrolled with yours `jump` under their top; a notch of the wheel goes `wheel`.
L.wing = { x = 831.6, y = 30.7, w = 254.6, h = 504.5,
	sub = { h = L.chainBar.h, padL = px(22), padR = px(20), font = TY.body, sec = TY.small }, wheel = 62, jump = px(200) }
-- Steps | Rewards: `h` high; the first label `x` + `pad` in, `gap` between two (each `pad` past its label); its middle
-- `mid` down; the picked one's gold line `under` high, `up` from the foot; the thin rule on the foot.
L.chainTabs = { h = px(38), x = px(16), pad = px(6), gap = px(20), mid = px(19), font = TY.small, under = px(3), up = px(1),
	rule = { h = px(1.5), r = px(14), a = 0.42, fade = 0.12 } }
-- The two views' soft ends: the surface again over what scrolls, `top` and `foot` high: the foot's reaches the last
-- line shown wherever the view cuts it, so more to come always shows. Full from `full` still to go.
L.chainFade = { top = px(14), foot = px(66), full = px(20) }
-- A place over its steps: `h` high (the first `first`), its name at `x` (past a dungeon's swirl, `swirl` square at
-- `sx`, its art L.swirl times that), a thin line `gap` after it to `r` from the row's right, `a` strong falling to `to`
-- (under the pointer `hot` to `hotTo`); both on a line `mid` up from its foot. `after`: how far under your step's band
-- it stands.
L.chainPlace = { h = px(36), first = px(27), mid = px(13), x = px(39), r = px(12), gap = px(10), font = TY.small,
	line = px(1.5), a = 0.4, to = 0.06, hot = 0.85, hotTo = 0.2, sx = px(37.9), swirl = px(17.5), dx = px(63), after = 0 }
-- A chain row, `inset` from the panel's sides, `air` between two, from `top` under the tabs to `foot` after the last. The
-- title at `x`, `r` kept free at its right, in its kind's `font` on a line `lh` high (`each`: only yours stands out); the second line `sub` (yours and the picked one's wrap, to
-- `lines`); `pad` over and under a row's words (`sub`: under a second line; `mine`: your step's, with `out` more round its
-- band). The rail `rail` wide at `cx`, the beads on the titles' middle. The band's corners `round`, its edge the art's own
-- pixel; its alphas (your step's `mine`: top, foot, edge, under the pointer; the picked one's `pick`: ground, edge; `hot`
-- a row's under the pointer). `xp`: the XP number at the right (its setting) with its icon, `gap` before it; `party`: Clean
-- Quest Tracker's icon and count, before the XP. `clear` before both.
L.chainRow = { inset = px(10), air = px(1), top = px(6), foot = px(12), x = px(39), r = px(12), rail = px(2),
	cx = px(18), pad = { top = px(1), foot = px(1), sub = px(4) },
	mine = { top = px(5), foot = px(8), out = px(3) },
	each = { done = { font = TY.small, lh = px(27) }, current = { font = TY.body, lh = px(31) },
		ahead = { font = TY.small, lh = px(27) } },
	sub = { font = TY.small, lh = px(22), lines = 2 }, round = px(9),
	a = { mine = { 0.32, 0.15, 0.42, 0.75 }, pick = { 0.11, 0.46 }, hot = 0.11 },
	xp = { icon = 12, gap = 2.5, font = TY.body }, party = { icon = px(21), gap = px(4), font = TY.small, pad = 2 },
	clear = px(8) }
-- The chain's beads (the "Markers" setting): "flat" (default) a tick when done, "num" numbered (`small` font past 9);
-- `r`: a bead's own radius, its ring's when it is yours: the rail ends there; `box`: the art's square.
L.chainBeads = { num = { font = 7.5, small = 6.8, r = { done = px(12), cur = px(15.7), ahead = px(10.8) },
	art = { done = "BeadNumDone", cur = "BeadNumCurrent", ahead = "BeadNumLater" },
	box = { done = 14.4, cur = 19.2, ahead = 14.4 } }, flat = { r = { done = px(8), cur = px(12), ahead = px(7) },
	art = { done = "BeadDoneTick", cur = "BeadCurrentHalo", ahead = "BeadLater" },
	box = { done = 9.6, cur = 14.4, ahead = 9.6 } } }
-- The panel's foot, the final reward (UI/Drawer/Panel/Tray.lua): `h` high (none: no foot); its gold line `line` high,
-- `ends` / `mid` strong, `fade` of its width each end; `padL`, `padR` in, the icon `icon` square (up to `max`, `between`
-- apart), `gap` to the name and its second line, `lh` and `lh2` high. `base`: per-unit drop of a smaller font to share a
-- baseline; `item`: an item button's ring and count.
L.tray = { h = px(68), line = px(1.6), ends = 0.25, mid = 0.6, fade = 1 / 3, padL = px(22), padR = px(20),
	icon = px(48), max = 4, between = px(9), gap = px(13), lh = px(25), lh2 = px(23), font = TY.small, base = 0.8,
	item = { size = 30, ring = 0.7, count = TY.tag, countIn = 1.5 } }
-- The Rewards view (UI/Drawer/Panel/TrayLists.lua), scrolled `wheel` a notch: `top` to its first line, `foot` after its
-- last. `head`: a heading, `h` high, its line `gap` after the words. An item step: "Step 2", its quest `gap` after it, a
-- line `lh` high and `after` it; "Choose 1 of 3" a line `lh2` high, `also` with what is under it; a row `row` high an
-- item, its icon `icon` square, its name `name` after it; `next` to the next step; what is yours at `dim`. XP: the line
-- `lh`, the bar `barH` high with `ticks` parts, `tick` between, `edge` round it; `icon`; `next` to the next heading.
-- Reputation: a faction's line `lh`, its bar `barH`, `next` to the next one.
L.chainGains = { wheel = 40, top = px(6), foot = px(20), font = TY.small, head = { h = px(34), gap = px(12) },
	step = { lh = px(24), after = px(3), gap = px(9), lh2 = px(22), also = px(25), row = px(41), icon = px(36), name = px(11),
		next = px(13), dim = 0.62 },
	xp = { lh = px(25), barH = px(7.2), icon = px(20), iconGap = px(5), next = px(13) },
	rep = { lh = px(25), barH = px(5.4), next = px(9) }, ticks = 15, tick = 0.6, edge = 0.6 }
-- The quest's places (Data/QuestiePlaces.lua): at most `maxPts` spawn points a zone.
L.map = { maxPts = 400 }

