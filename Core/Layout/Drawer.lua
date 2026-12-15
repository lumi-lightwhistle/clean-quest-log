-- Clean Quest Log: the drawer's boxes in layout units (the chain pane, its rows, the map, the selection panel);
-- part of ns.Layout (Core/Layout.lua).
local _, ns = ...

local TY = ns.Type
local L = ns.Layout

----------------------------------------
-- Drawer: the chain pane, its rows, the selection panel
----------------------------------------
-- The pane (over Map mode's map; L.PlaceMapChain moves it): the sub-header `sub` (labels `padL` / `padR` in), then
-- the scroll area, on the frame plate under a lighter shade than the window's (`shade`, top and foot; the chain panel
-- round 2, 14 Dec 2026: lighter steps over a darker shelf). The sub-header: "Quest chain" at `font`, "Step N of M" a
-- size down at `sec`, on a darker band with a grey `rule` hairline under it, full in the middle and fading to both
-- ends (the user, 14 Dec 2026). Boxes sit 2.5 left of the brief's (docs/decisions.md).
L.wing = { x = 831.6, y = 30.7, w = 254.6, h = 504.5, shade = { 0.22, 0.32 },
	sub = { h = 22, padL = 10, padR = 10, font = TY.body, sec = TY.small, shade = 0.5,
		rule = { h = 0.556, a = 0.55 } }, wheel = 62 }
-- A chain row: `h` high, `inset` in from each side, `y0` below the sub-header, `foot` after the last. Bead at `bead`;
-- the title at `title.x` / `y`, leaving `room` for the XP (icon + white number `xp.r` from the right, `clear` before
-- the title), `rest` on a done row; "NPC · Zone" at `sub`; `pick`: the picked row's gold edge. `party`: Clean Quest
-- Tracker's party icon and count at the "NPC · Zone" line's right end, `r` from the row's right (the line is cut
-- `clear` short). Only your step's row and the picked one have the second line (ns.ChainLine); the others are `h1`
-- high with the party count left of the XP (`party.clear`).
-- Titles at `body`, second lines at `small` (the user, 14 Dec 2026: titles a size up again, second lines kept).
L.chainRow = { h = 31, h1 = 19, y0 = 3, foot = 10, inset = 4, bead = { cx = 10, cy = 9 },
	title = { x = 21, y = 3.2, font = TY.body, room = 52, rest = 6 }, xp = { r = 6, y = 3.8, font = TY.body, icon = 12, iconGap = 2.5, clear = 4 },
	sub = { x = 21, y = 17.6, font = TY.small }, pick = 1.2, party = { r = 6, icon = 11, gap = 1.5, font = TY.small, clear = 5 } }
-- The chain's beads (the cog's "Step beads"): "flat" (default) a tick when done, "num" numbered (`small` font past 9);
-- `halo` on yours, the rail stops past it; rail `gap` short, dashes `on` / `off` from yours on; `box`: art's square.
L.chainBeads = { num = { size = 12, halo = 2.5, rail = 1.5, gap = 0, on = 3, off = 2, ahead = "dim", font = 7.5,
	small = 6.8, route = 1, art = { done = "BeadNumDone", cur = "BeadNumCurrent", ahead = "BeadNumLater" },
	box = { done = 14.4, cur = 19.2, ahead = 14.4 } }, flat = { size = 8, halo = 2.4, rail = 1.5, gap = 1.5, on = 3,
	off = 2, ahead = "ahead", route = 0.75, art = { done = "BeadDoneTick", cur = "BeadCurrentHalo",
	ahead = "BeadLater" }, box = { done = 9.6, cur = 14.4, ahead = 9.6 } } }
-- The selection panel: on a chain `h` high (`min` at least), its foot on sec.b0, a `seam` above it (the window's gold
-- seam, turned) and the plate under the `shelf` shade (top, foot: darker than the steps'); with no chain it
-- runs up to the map and the objectives lead it (`goals`). Rows `padL` / `padR` in; `base`: per-unit drop of a smaller
-- font to share a baseline. Each line: top `y`, advance `adv`, sizes from the type scale: `badge` (status at the
-- right), `title` (Morpheus; `long` is cut), `sub` "who · where", `bar` (`rim`, `edge`), `chip`s (`between` apart),
-- `rule` (`fade` of its width, a black line `under`), `gives` (XP icon `iconGap`), `item`s (`gap` apart; money and
-- reputation right of them from `after`, first line `textY`, `lineGap`), `after` "Then turn in to ...". `foot`: to the
-- panel's foot. `obj`: a picked step's objective (`line` apart, at most `lines`, `foot` before the rule). `motion`
-- (UI/Drawer/Panel/TrayMotion.lua): a change glides the box over `dur` s; old words fade out over `fadeOut`, the new in over
-- `fadeIn`.
-- L.TrayFoot: where the panel's foot sits: the lip (sec.b0), or Map mode's chain box's foot (L.trayFoot).
function L.TrayFoot()
	return L.trayFoot or L.sec.b0
end

L.tray = { x = 831.6, y = 419.2, w = 254.6, h = 133, min = 120, padL = 10, padR = 10, foot = 6, seam = 3.4, shelf = { 0.32, 0.58 },
	base = 0.8, motion = { dur = 0.2, fadeOut = 0.07, fadeIn = 0.25 },
	badge = { y = 8, adv = 13, font = TY.tag, status = TY.small },
	-- A pick's close X: `size` square at the badge line's right, `gap` before the level.
	close = { size = 15, gap = 6 },
	title = { adv = 18.5, font = TY.heading, small = TY.heading, long = 28, count = TY.body }, -- small: a long one is cut,
	sub = { adv = 13.5, font = TY.small },
	-- A picked step (From | To): "Level N" at the badge line's right; two columns `gap` apart, each a `key` caps label,
	-- `keyAdv` on the name, `line` on its zone; your goal. `party`: icon and count `gap` apart, `before` left of the
	-- level, hover box `pad` wider.
	cols = { y = 1, adv = 39.5, gap = 8, key = TY.tag, keyAdv = 11, font = TY.small, line = 13 },
	goal = { y = 1, adv = 13, font = TY.small },
	party = { icon = 11, gap = 1.5, before = 6, pad = 2 },
	bar = { rim = 1, edge = 0.6 }, -- the no-chain objectives' bars (K.SetBar)
	chip = { y = 1, adv = 18, h = 14, padX = 4.5, icon = 10.5, gap = 3, font = TY.small, line = 0.7, between = 3 },
	rule = { y = 3, adv = 10, h = 1.111, under = 0.556, fade = 0.12 },
	gives = { adv = 14, font = TY.small, xp = TY.body, icon = 11.5, iconGap = 2 },
	item = { size = 30, gap = 4, split = 12, div = { w = 0.556, h = 20, a = 0.55 }, adv = 34, after = 10, textY = 9.5,
		lineGap = 4, font = TY.small, ring = 0.7, count = TY.tag, countIn = 1.5 },
	plain = { adv = 13.5, font = TY.small },
	obj = { y = 1, font = TY.small, line = 13, lines = 3, foot = 2.5 },
	after = { y = 3, adv = 13.5, font = TY.small },
	-- The chain's tabs (UI/Drawer/Panel/TrayTabs.lua, TrayLists.lua), shown with a chain and nothing picked. Strip: tabs at `y`,
	-- spread evenly along the rule `out` in from each end (`gapMin` at least); the rule at `ruleY`, the picked part gold, `out`
	-- past each label; body from `body`, `bodyH`
	-- high (as much less as the tabs are shorter than tray.h: K.BodyH), scrolled `wheel` a notch; `top` the first line, `adv` a line, `caps` labels.
	tabs = { y = 6, out = 4, font = TY.small, gapMin = 6, ruleY = 21, body = 27, bodyH = 100,
		wheel = 25, top = 2, adv = 13.5, caps = TY.tag,
		-- Overview: the reward `icon` (`iconY`, `nameY`, `nameGap`, `subY` down; several: the first, its name, "+N"
		-- `moreGap` after). `before`, only when earlier steps give items: caps "Along the way" at `labelY`, an icon per
		-- item (`gap` apart, `max`, then "+N") from the `label` column (`labelGap` past a longer label). `strip`: labels
		-- `keyAdv` over their numbers, the ink `inkTop` under the labels' top and `inkH` high to the icons' foot, `gap` from the
		-- full-width rule above and from the foot you see (the footer's seam, or a short drawer's foot line inside it:
		-- L.mm.chain.edge up; centred, measured in game: the user, 14 Dec 2026), the rule `lead` under the content
		-- (Logic.TabsH); a `gutter` between boxes with a `vrule` line (`vruleY`, `vruleH`); inline icon `inl`, `inlGap` before its
		-- digits.
		over = { icon = 26, iconY = 1, nameY = 2, nameGap = 5, subY = 15.5, moreGap = 4,
			before = { y = 35, labelY = 5.5, label = 92, labelGap = 8, icon = 20, iconY = 0, gap = 4, max = 4 },
			strip = { keyAdv = 11, inkTop = 1.6, inkH = 19.3, gap = 9.5, lead = 13.5, gutter = 12, vrule = 0.9, vruleY = 0.5, vruleH = 22,
				inl = 10.5, inlGap = 3, moreGap = 3 } },
		-- Route: a leg per `adv`; bead at `railX`, `railY` down (chainBeads at `route` size); a dungeon's swirl `swirl`
		-- square (the rail stops `swirlStop` short); place at `x`, "You're here" / "Done" at the right (`rightY`,
		-- `rightRoom`), "Steps a-b" `subY` down; content ends `tail` under the last leg's top.
		route = { adv = 28.5, railX = 14.5, railY = 6, swirlStop = 5.4, swirl = 10.8, swirlY = 0.6,
			x = 25, rightY = 0, rightRoom = 70, subY = 12.5, tail = 25 },
		-- Rewards: a row per step that gives items, `adv` apart: "STEP N" caps at `stepY`, "Yours" / "The end" at `subY` in
		-- a `labelW` column; icons from `x` (`gap` apart; choice + more: `split` apart with a `divH` line); a lone item's
		-- name or the group's words at `nameY`, `nameGap` right.
		rewards = { adv = 32, icon = 26, x = 58, gap = 4, split = 12, divH = 17, iconY = 0, stepY = 3, subY = 13,
			labelW = 46, nameY = 7.75, nameGap = 5 },
		-- XP & rep: the level line beside the XP number (`icon`, `iconGap`; cut `xpRoom` short); your XP bar `barY` down
		-- (`barH`, `ticks`, `tick` divider, `edge`), `xpAfter` on; the top `top` factions: name and standing (cut
		-- `nameRoom`), gain at the right (`gainRoom`), a `standH` bar at `standY`, `standAfter` on; then the rest on one
		-- line.
		gain = { xp = TY.body, icon = 11.5, iconGap = 2, xpRoom = 70, barY = 14.5, barH = 4, ticks = 15, tick = 0.6,
			edge = 0.6, xpAfter = 4, top = 3, nameRoom = 90, gainRoom = 120, standY = 13, standH = 3, standAfter = 4.5 } },
	-- No chain: "Objectives" head and "N of M done" at `y`, `adv` on; each goal with its bar (`barY`, `barH`), `row`
	-- apart (or the text, `textAdv`); a `ruleH` rule `ruleY` under the last, `card` under that.
	goals = { y = 9, head = TY.body, sec = TY.small, adv = 17.5, font = TY.small, row = 23,
		barY = 13.5, barH = 4, hitX = 4, hitY = 3,
		text = TY.small, textAdv = 16, ruleY = 3, ruleH = 0.9, card = 7 } }
-- The zone map, in the map slot at the art's own aspect. Folded: a `strip` band zoomed `stripZoom` on where to go,
-- centred `stripShift` / zoom left of the focus. `pin` square (`hot` when a picked objective's); pins within `group`
-- stack under a "+N" bead `groupX` right; spawn points within `cluster` map px are one area (padded `areaPad`, at
-- least `area` units, at most `maxPts` points a zone). An off-view pin is held `edge.e` in from the edge (`edge.m`
-- under the chips' foot) with a `edge.size` pointer `edge.off` beyond. Fold button at `fold.r` / `fold.t` (`tStrip` on
-- the strip). `me`: the player's arrow, redrawn every `tick` s.
L.map = { aspect = 683 / 1024, strip = 44, stripZoom = 2.6, stripShift = 24, pin = 12, hot = 1.25, group = 7,
	groupX = 11, cluster = 78, areaPad = 16, area = { w = 12, h = 10 }, maxPts = 400, me = 12, tick = 0.2,
	bead = { h = 12, font = TY.tag, pad = 2.5, rim = 1 },
	edge = { m = 6, e = 16, top = 8, size = 8, off = 7.5 },
	fold = { w = 20, h = 20, glyph = 12.2, r = 4, t = 4, tStrip = 12 },
	-- zone chips along the top, 4 in, 3 apart: 9 text, 4.5 / 2.8 / 2.6 padding, a 0.556 rim
	chip = { x = 4, y = 4, gap = 3, font = TY.tag, padX = 4.5, padT = 2.8, padB = 2.6, line = 0.556, keyGap = 4 },
	-- a dungeon's label at the foot: "X is inside" 10.5, the dungeon 13, "Dungeon · entrance in Y" 10
	dgn = { padT = 16, padX = 9, padB = 8, gap = 3.5, d1 = TY.small, d2 = TY.body, d3 = TY.small },
	-- "No places known for X", 7 above the foot; "Questie has no places for this quest"
	note = { b = 7, font = TY.small, padX = 7, padT = 4, padB = 3.5, line = 0.556 },
	none = { n1 = TY.body, n2 = TY.small, gap = 5, shade = 0.62 },
	-- the folded strip's label: the left 72 %, "Zone" 12 over its line 10.5
	slab = { w = 0.72, padX = 9, padT = 8, gap = 5.5, s1 = TY.body, s2 = TY.small } }

