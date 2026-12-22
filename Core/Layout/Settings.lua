-- Clean Quest Log: the settings window's boxes in layout units (Clean Quest Tracker's own numbers, its UI/Options.lua,
-- with a tighter side column so nine pages and a page's section links fit the log's height), and the two settings that
-- move the log's own boxes: the quest spacing (L.row.h) and the XP bar shown or not (the footer cut away). Part of
-- ns.Layout (Core/Layout.lua).
-- The approved mock: CQL-session-prompts/37-settings-window/site (set.css, data.js).
local _, ns = ...

local L = ns.Layout

----------------------------------------
-- The settings window: docked `dock` right of the log (left of it when the screen has no room), as tall as the log
----------------------------------------
-- `w` wide; the side column `side` wide, the top bar `top` high, the foot `foot` high; the page `pad` in from the column
-- and `bar` more on the right for its scroll bar, `gap` under the top bar and over the foot. nav: the side column's
-- group labels (`group` high, their text `groupB` over its foot), page buttons (`h` high, `step` apart), the open
-- page's section links (`link` high, `linkX` in, the lit one's tick `tickX` in and `tick` wide, the guide `guideX`
-- in), from `y` under the top bar, `gapG` between the groups; `x` the buttons' text inset; the Show sections switch
-- `pin` high at the foot. row: Clean Quest Tracker's 44 (52 with a note), text `padX` in, `labelT` / `noteT` from the
-- top, the note `noteGap` under the label, words at most `label` wide (`toggle` on a switch row). Fonts by role.
L.opt = {
	w = 790, side = 180, top = 56, foot = 52, pad = 20, bar = 10, gap = 18, footGap = 8, dock = 6,
	brand = { y = 14, gap = 3 },
	nav = { y = 8, group = 22, groupB = 4, groupX = 18, gapG = 6, h = 27, step = 28, x = 18, accent = 2, accentIn = 5,
		link = 20, linkX = 34, linkEnd = 8, tickX = 23, tick = 3, tickIn = 5, guideX = 24, guideIn = 2, after = 6,
		pin = 40, pinX = 18, pinR = 12 },
	row = { h = 44, note = 52, padX = 14, labelT = 15, noteT = 9, noteGap = 3, label = 266, toggle = 470, edge = 2 },
	groupLabel = { h = 20, gap = 18, x = 4 },
	pill = { w = 38, h = 20, inset = 3 }, pinPill = { w = 30, h = 16, inset = 2 },
	slider = { track = 140, h = 16, line = 4, knob = 12, ring = 16, gap = 8, step = { w = 20, h = 22, arrow = 10 },
		box = { w = 46, h = 24 } },
	seg = { min = 76, h = 26, pad = 14 },
	inset = { padT = 14, padX = 18, padB = 6, label = 20, line = 8, edge = 2 },
	btn = { h = 30, min = 100, pad = 18, x = 16 },
	close = { size = 28, r = 12, stroke = 13, line = 1.5 },
	rim = { from = 80 }, glow = { w = 180, h = 70, a = 0.12 },
	thumb = { w = 3, min = 24, x = 8 },
	tip = { w = 330 }, titleNote = { gap = 12, drop = 2 },
	wheel = 44, glide = 0.2,
	-- the light over the log: its edge, the name chip (`chip` high, `chipX` padded, `chipGap` over the box)
	lit = { edge = 2, chip = 18, chipX = 7, chipGap = 2 },
	-- the Colours page (round 44, 22 Dec 2026): `cols` look tiles a row, `gapX` / `gapY` apart, each a picture (172 x 104 of
	-- its own parts, OptionsLooks.lua) `pad` in from the edge over a name line `name` high; the worn one's edge `on` wide;
	-- the empty mix's "+" `plus`. chip: a part's choices, `size` boxes `gap` apart, the colour `pad` in with an edge
	-- outside it, your own `own` further on; the dot `dot` wide under the look's; the last one `r` from the row's end
	look = { cols = 6, gapX = 7, gapY = 8, pad = 3, name = 21, on = 1.5, plus = 22, dash = 5 },
	chip = { size = 24, gap = 5, pad = 3, own = 6, on = 1.5, dot = 4, dotY = 1, r = 12 },
	font = { brand = 15, version = 11, group = 10.5, nav = 14, link = 12, pin = 12, title = 19, note = 11, label = 14,
		small = 11, seg = 13, val = 12, btn = 13, inset = 12, tip = 12, chip = 11,
		look = 12 },
}

----------------------------------------
-- Quest spacing (db.listGap): a quest's row is Clean Quest Log's 18 high plus the gap (0 = today's)
----------------------------------------
L.row.base = L.row.h

function L.SetRowGap(gap)
	L.row.h = L.row.base + (tonumber(gap) or 0)
end

----------------------------------------
-- The XP bar off (db.xpShow false): the footer's section goes and the window closes up under the panes
----------------------------------------
-- After L.SetMapLayout: the lip (sec.b0) and the bar's channel (sec.foot) come up to the panes' foot (sec.bot); the
-- window, its stone and the template's bottom art come up as far. The panes, the map and the strip stay where they are.
-- Returns the units cut (0 with the bar shown). L.SetHeight puts it all back.
function L.CutFooter(cut)
	local S = L.sec
	local d = S.b0 - S.bot
	if not cut or d <= 0 then
		return 0
	end
	L.win.h, L.fbg.h, L.bot.y = L.win.h - d, L.fbg.h - d, L.bot.y - d
	S.foot, S.b0 = S.bot, S.bot
	return d
end

----------------------------------------
-- Your zone first's held panel (round 41, UI/List/ListHere.lua)
----------------------------------------
-- Its rows at the list's own size (the user, 21 Dec 2026: no larger name), `padB` under its last row, its `line`, `padA`
-- under that before the next row ("adequate padding above and below"), its `shadow` (held); "You are here" `count` before
-- its heading's count, the map's arrow `gap` before it. Held only while it takes at most `share` of the list's height. The header's switch: a head.ctl square `switchGap` right of the Ready tab.
L.here = { padB = 5, line = 1.6, padA = 5, shadow = 5, count = 8, arrow = { w = 14, h = 11.3 }, gap = 4, share = 0.5,
	switchGap = 4 }
