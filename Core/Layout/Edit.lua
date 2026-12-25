-- Clean Quest Log: Edit mode's sizes (round 68, 24 Dec 2026, docs/decisions/edit-mode.md). Part of ns.Layout (Core/Layout.lua).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- switch: the title bar's; the rest: the card, the boxes and the outlines (UI/Edit/)
----------------------------------------
-- switch: the words "Edit mode" and a small switch in the title bar, `right` before the cog, a thin `line` between the two; the track w
-- x h, its `knob` round and `inset` from its end (`off`: how strong while it is off); the words `words` before it. The rest are the
-- approved pictures' pixels (UI/Edit/ places with K.Put, which takes them), fonts in units. card: the strip over the map, `x` and `y` in
-- from its corner: its words, then the three views, then All colours with its three little `chips`. box: a part's settings: its head,
-- the grey line (`note`: its middle), a row of colours (`colour` high: its name's middle, the swatches' top), rows of settings (`row`
-- high, `pad` over and under them), its foot (Undo, Save colours `between` after it, the other button on the right); `beside`: how far
-- off the map's edge or the chain it stands, `up` how far over the part's middle its top is. sw: a swatch, `gap` apart, the picked one's
-- line `on` out; `own`: "Your own" 's width; kind: a quest's number's and name's swatches, `up` nearer their words, one row `step` under
-- the other; alike: a colour this near the theme's own is not offered beside it. all: All colours: a group's name, a colour, the open
-- one's swatches. mark: a thin line round a part, `out` past its words, so high round a `quest`'s or step's, a `zone`'s, a heading's
-- on the `page`, the page's XP and coins (`medal`); half: how strong what changes with it is; tag: the part's name over it; big: a part
-- this high has its name inside it; faded: the share of a pane's soft end that is no part.
L.edit = {
	switch = { w = px(46), h = px(24), right = px(24), round = px(9), knob = px(16), inset = px(4), off = 0.6, words = px(9),
		font = TY.small, line = { x = px(13), w = px(2), h = px(20), a = 0.45 } },
	card = { x = 24, y = 12, h = 56, pad = 21, right = 15, seg = 30, segPad = 15, gap = 16, first = 30, round = px(9), title = 13,
		font = 10.5, chip = 11, chipGap = 3, chipPad = 9, colors = { "ffd100", "f4e8cb", "8e1d12" } },
	box = { w = 540, x = 22, r = 20, head = 54, mid = 27, close = 40, note = 83, colour = 111, name = 19, swatch = 49, row = 52, pad = 6,
		foot = 52, btnH = 33, undo = 92, save = 158, more = 183, reset = 218, between = 10, beside = 13, up = 66, under = 13, track = 200, value = 74,
		tiles = 76, title = 14.5, say = 11.5, label = 12.5, picked = 12, btn = 11.5, line = 2 },
	sw = { size = 40, gap = 12, most = 7, alike = 0.021, on = 2, out = 5, dot = 8, ring = 11, own = 122, edge = 0.12, chip = 24, chipEdge = 0.18 },
	kind = { size = 30, gap = 6, font = 11, up = 2, step = 96 },
	all = { group = 36, groupMid = 20, row = 38, open = 98, swatch = 45, top = 2, foot = 8, name = 61, groups = 11 },
	mark = { w = 2, out = 6, quest = 30, zone = 32, page = 34, medal = L.rw.medal.d * 1.8 + 8, half = 0.5, fill = 0.09, tag = 32, tagPad = 12,
		tagGap = 5, big = 110, inside = 14, font = 12, faded = 0.6 },
}
