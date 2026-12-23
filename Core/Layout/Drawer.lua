-- Clean Quest Log: the quest chain's boxes in layout units: its header on the page and its panel over the map (round 49,
-- the user's picks, 23 Dec 2026: docs/decisions/chain-panel.md; the numbers are the approved pictures' pixels); part of
-- ns.Layout (Core/Layout.lua).
local _, ns = ...

local TY = ns.Type
local L = ns.Layout
local px = ns.Px

----------------------------------------
-- The bands and the groove both are made of
----------------------------------------
-- A band (UI/Frame/ChainBand.lua: the page's header, each half of the panel's strip): `h` high, its words' middle `mid` down, its
-- foot line `line` of that,
-- `lineHot` brighter under the pointer; the light there eased over `fade` s, `press` of it while pressed. Its ground `top` as
-- bright at its top, `foot` darker by its foot, and dark just inside the top (`inset`).
-- pic: the step's own map, `size` the whole of it wide, what it was picked for `at` from the left, `dim` times as bright as in the list, coming in over
-- the shares `come` of the width (`half` strong at the middle one); a painting `paint.w` wide, itself coming in over `come` and
-- `go`ing; out: a map that ends inside the band is gone `clear` before its edge, over `go`. shade: over it from `from` to whole at `to`, and `a` strong under the words, from `before` them to `after` their
-- start; ends: the right end from `from` on `a` darker.
L.chainBand = { h = px(52), mid = px(24), font = TY.body, line = px(2), lineHot = 0.25, fade = 0.12, press = 0.6, top = 1.1, foot = 0.255,
	inset = { h = px(7), a = 0.38 },
	pic = { size = px(1004), at = px(286), dim = 1.65, come = { 0.2, 0.36, 0.5 }, half = 0.42,
		out = { clear = px(14), go = px(70) }, paint = { w = px(300), dim = 1.48, come = px(70), go = px(70), grey = 0.2 },
		shade = { from = 0.5, to = 0.74, before = px(64), after = px(6), a = 0.7 }, ends = { from = 0.78, a = 0.14 } } }
-- The groove (UI/Frame/Groove.lua): its art `art` across (10 of 20 px its slot, the rest its edge and shadow), `over` past what
-- lies in it at both ends (the slot 2 px), the edge `rim` strong; a piece `h` across, its art `clear` more each way, lit `gloss`
-- to one side; the soft light round your step, `a` strong: `share` of its length and `more` each way, `thick` across (`stand`: a
-- standing one's).
L.groove = { art = px(20), over = px(7), h = px(6), clear = px(1), rim = 0.5, gloss = 0.24,
	light = { a = 0.42, share = 0.72, more = px(16), thick = px(40) },
	stand = { a = 0.5, share = 0.5, more = px(12), thick = px(34) } }

----------------------------------------
-- The quest chain's header on the page (UI/Page/PageChain.lua)
----------------------------------------
-- A band; the page's text starts `padT` under it, its shade on the page `cast`. ground: where on the stone it starts; `open`
-- brighter with the chain open, `hot` under the pointer. "Step 3 of 6" at `word.x`; right of it, ending `r` from the page's
-- right side: "Next" and what comes next (`next`: their middle, `gap` between the two; `most` for both, the name cut to it),
-- and under them the bar, its middle `bar.y` down: a step `step` long, yours `mine` of that, `gap` between two (`tight` when
-- there are more than `many`), its slot's ends `edge` in all, never longer than `most`. to come `ahead` strong.
L.chainBar = { h = L.chainBand.h, padT = px(17), cast = { h = px(13), a = 0.32 }, ground = { px(431), px(130) }, open = 1.14,
	hot = 1.3, word = { x = L.ps.padL, font = L.chainBand.font }, r = L.ps.padR, most = px(262),
	next = { y = px(14.5), font = TY.small, gap = px(9) },
	bar = { y = px(36), step = px(34), mine = 54 / 34, gap = px(3), tight = px(2), many = 9, edge = px(6), ahead = 0.32,
		shown = 0.6 } }

-- Another step on the page (UI/Page/PageStep.lua): its paper `pale` of its colour gone, `bright` of its light; its words
-- fade in over `fade` s, a new quest's over `quest` s.
L.chainStep = { pale = 0.28, bright = 0.93, fade = 0.13, quest = 0.24 }

----------------------------------------
-- The chain panel: its strip, the steps by place, the finished ones folded, the final reward
----------------------------------------
-- The pane (over Map mode's map; L.PlaceMapChain moves it) on the smooth surface (UI/Frame/Surface.lua). The steps open scrolled
-- with yours `jump` under their top; a notch of the wheel goes `wheel`.
L.wing = { x = 831.6, y = 30.7, w = 254.6, h = 504.5, wheel = 62, jump = px(200) }
-- Quest chain | Rewards (UI/Drawer/Pane/DrawerHead.lua): a band `h` high in two halves, the words in the middle of each,
-- `div` between them; ground: where on the stone it starts; the half shown `on` bright, the other `off`, `hot` under the
-- pointer.
L.chainTabs = { h = L.chainBand.h, font = L.chainBand.font, div = px(1), ground = { 0, px(130) }, on = 0.78, off = 0.424, hot = 1.45 }
-- The two views' soft ends: the surface again over what scrolls, `top` and `foot` high: the foot's reaches the last
-- line shown wherever the view cuts it, so more to come always shows. Full from `full` still to go.
L.chainFade = { top = px(16), foot = px(66), full = px(20) }
-- A place over its steps (UI/Drawer/Chain/ChainHeads.lua), edge to edge as the list's headings: `h` high, the first `top` under
-- the strip, `after` between a place's last step and the next place, the steps from `under` its foot; the name at `x`, black
-- `base` behind it. Its map `size` wide in all, what it was picked for at the share `at` of the panel, coming in from the name's
-- end (`before` it; not before `least` nor after `most` of the width) over the shares `come`, `foot` darker by its foot; how bright by the
-- place's state, against the list's; its two thin lines, `top` and `foot` strong (yours: `mine`), `from` strong at the left. `more`: a Rewards heading's words at its right. A painting `w` of `size` wide, `right` clear at the
-- panel's edge, coming in over `come` and, from the name's end, over `name`; its kind's colour from `turn` before the painting's end; the kind's icon `icon` square, its
-- middle `iconR` from the edge; by state { picture, lines, icon }, the first two against the list's.
L.chainPlace = { h = px(34), top = px(8), after = px(8), under = px(6), x = px(45), r = px(14), font = TY.body, base = 0.24,
	size = px(723), at = 345 / 425, least = 0.3, most = 0.72, before = 0.02, come = { 0.14, 0.27 }, half = 0.7, foot = 0.255,
	bright = { cur = 1.48, done = 0.61, ahead = 1 },
	line = { h = px(1), top = 0.28, foot = 0.4, mineTop = 0.42, mineFoot = 0.62, from = 0.12, share = 0.7 },
	more = { font = TY.small, r = px(20) },
	paint = { w = px(236), size = px(250), right = px(50), name = { px(-30), px(34), px(130) }, half = 0.257, come = px(50), turn = px(84), past = px(4), grey = 0.25, icon = px(30),
		iconR = px(35), line = { h = px(1.8), from = 0.24, to = 0.62, foot = 0.8 },
		cur = { 1.14, 1.24, 1 }, ahead = { 1, 1, 0.92 }, done = { 0.64, 0.56, 0.55 } },
	-- a chain in one place: the place is the whole panel: `top`, `under` and `row` more for each step, `foot` under the last;
	-- black `base` behind them all, its map going on down behind the steps, `down` high, `dim` as bright as the list's, over the shares `come`
	one = { under = px(11), row = px(3), foot = px(6), base = 0.22, down = px(150), dim = 0.96,
		come = { 0.3, 0.66 }, half = 0.1, near = 0.9 } }
-- A step (UI/Drawer/Chain/ChainRows.lua), edge to edge: `h` high, its "[60]" at `x`, the name `gap` after it, their middle `mid`
-- down, `r` kept free at the right; under yours up to `sub.lines` lines of what to do, `sub.lh` each, the first's middle
-- `sub.y` under its name's (`more` under them), as far in as the name; another step's one line, when a setting shows it, the same.
-- `here`: the soft light behind yours, `a` strong at its left and at `at` of its width, gone at its right. end: under the last step. Under the pointer the light
-- `hot`, its words `lit` as bright; the step shown on the page `pick` and a line over and under it, `pickA` strong. `xp`: the XP
-- number at the right (its setting) with its icon, `gap` before it; `party`: the pill, before the XP; `clear` before both.
L.chainRow = { h = px(30), x = px(45), gap = px(6), mid = px(15), r = px(20), font = TY.body, foot = px(2),
	sub = { font = TY.small, lh = px(21), y = px(23), more = px(2), lines = 2 }, here = { a = { 0.06, 0.05 }, at = 0.55 },
	hot = 0.1, lit = 1.35, pick = 0.13, pickA = 0.55, pickLine = px(1),
	xp = { icon = 12, gap = 2.5, font = TY.small }, clear = px(10) }
-- The line down the steps (UI/Drawer/Chain/ChainBar.lua), its middle at `x`: the groove from `past` over the first step's middle
-- to as much under the last's; green down to `clear` from yours, yours `mine` long, `ahead` strong after it; at each step a mark
-- `mark` (w, h), its middle `markX` right of the line's, `markA` strong for the ones to come. With finished steps folded it comes
-- in over `rise` in their line.
L.chainLine = { x = px(24), past = px(12), inner = px(2), clear = px(11.5), mine = px(19), ahead = 0.2, gloss = 0.1, mark = { px(5.4), px(2) },
	markX = px(9.6), markA = 0.55, rise = px(30), from = px(2) }
-- The finished steps in one line (UI/Drawer/Chain/ChainFold.lua), when the chain is longer than the map is high: `h` high, black
-- `base`, its foot line `line` strong, its words' middle `mid` down (half way between the two lines: 10 px over the capitals, 10 under), the arrow's (`size` square,
-- at `arrow`) `low` under it, where the small letters' is, "9 steps done" at `x`, "in 4 places" ending `r` from the right
-- (`clear` before the party's pill); under the pointer the light `hot`, the words `lit` as bright. Opened they slide in under it
-- over `time` s, on a ground `drawer` darker, `shade` high shades inside its two ends.
L.chainFold = { h = px(36), mid = px(17), low = px(1), base = 0.2, line = 0.55, arrow = px(50), size = px(16), x = px(62), r = px(20), font = TY.body,
	hot = 0.09, lit = 1.25, clear = px(12), time = 0.25, drawer = 0.2, shade = { top = px(12), a = 0.34, foot = px(9), b = 0.22 } }
-- The panel's foot, the final reward (UI/Drawer/Panel/Tray.lua): `h` high, black `top` to `foot` over the surface, a line on
-- its top edge; the icons `icon` square from `padL` (up to `max`, `between` apart), `gap` to the words: the name `up` over the
-- middle, "Final reward" `down` under it, ending `padR` in. No item at the end: what the chain gives, from `x`. `base`: per-unit
-- drop of a smaller font to share a baseline; `item`: an item button's edge, in its quality's colour, `rim`
-- wide outside the icon, `crop` of the icon's own cut away at each side, its count.
L.tray = { h = px(60), top = 0.3, foot = 0.12, line = { h = px(1), ends = 0.2, mid = 0.75, fade = 0.2 }, padL = px(20), padR = px(20), icon = px(40), max = 4,
	between = px(9), gap = px(14), up = px(12), down = px(10), x = px(45), word = px(7), font = TY.small, base = 0.8,
	item = { size = 30, rim = px(2), crop = 5 / 64, count = TY.tag, countIn = 1.5 } }
-- The Rewards view (UI/Drawer/Panel/TrayLists.lua), scrolled `wheel` a notch: the headings the places' own, the first `top`
-- under the strip, `under` to what is under one, `next` over the one after the items. They and what is
-- under them from `x` to `r` from the right. Items: a step (in `font`) `lh` high, its middle `mid` down, "One or more of 3" `also` under
-- it, an item set in to `x`, `row` high, its icon `icon` square, its name `name` after it, `after` a step; what is yours `dim`. Experience and
-- reputation: the words' middle `mid` down, the bar's `y` (`inset` at both ends, no piece shorter than `least`), `next` from one
-- to the next (`nextX` after the experience), the pointer's box `hit` high from `over` it; what is to come `ghost` strong, `gap`
-- after what you have.
L.chainGains = { wheel = 40, top = px(8), next = px(1), under = px(7), foot = px(3), x = px(20), r = px(20), font = TY.small,
	gap = px(9),
	step = { font = TY.body, x = px(45), lh = px(31), mid = px(14), also = px(22), row = px(41), icon = px(31), name = px(15), after = px(7), dim = 0.55,
		dimWord = 0.6 },
	bar = { mid = px(8), y = px(28), inset = px(3), gap = px(2), least = px(6), next = px(45), nextX = px(49), over = px(4),
		hit = px(43) }, ghost = 0.49 }
-- The quest's places (Data/QuestiePlaces.lua): at most `maxPts` spawn points a zone.
L.map = { maxPts = 400 }

