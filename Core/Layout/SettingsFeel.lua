-- Clean Quest Log: how the settings answer the hand (round 75, 24 Dec 2026, docs/decisions/settings-feel.md): how long a rest is before
-- pointing does something, how far a press goes in, how far past itself a control takes the mouse. Pixels of the approved
-- picture, as the rest of L.opt (Core/Layout/Settings.lua). The movement itself: Core/Motion.lua.
local _, ns = ...
local O = ns.Layout.opt

----------------------------------------
-- How long, how far
----------------------------------------
-- Seconds. try: on a choice before the log shows it, `next` when one was tried less than `warm` ago; back: off it before the log
-- is as saved again; fold, unfold: before the list folds for what is pointed at, and before it opens again; tip: a tooltip.
O.rest = { try = 0.11, next = 0.06, back = 0.14, warm = 0.3, fold = 0.11, unfold = 0.45, tip = 0.45 }

-- A row that is lit from edge to edge is one thing: all of it its one control's. Elsewhere a control takes the mouse `reach` over and
-- under itself, a slider `side` past its ends.
O.reach = 8
O.slider.side = 18

-- knob: how much longer a switch's gets while held; ring: how much bigger a slider's; pick: how far in the mark on a choice goes;
-- tile: how far in a picture goes, a share of its shorter side and a pixel's share, and how dark it gets.
O.press = { knob = 7, ring = 2.5, pick = 2, tile = { 0.018, 0.6, 0.2 }, btn = 0.35 }

-- The value a slider comes with: a small mark `w` x `h` under its track; the hand is held a little there, at most `catch` px and
-- `share` of a step to either side; two clicks within `twice` seconds and `near` px of each other set it.
O.usual = { w = 2, h = 5, gap = 4, share = 0.9, catch = { 3, 8 }, twice = 0.36, near = 9 }

-- A page's slide into place as it comes, the speed it sets off with, and the share of the way there at which its words are first
-- seen; mark: how near the mark has to be for a name to take its colour; near: how nearly the settings cover both sides when the list
-- changes behind them.
O.turn = { slide = 8, kick = 0.4, from = 0.42, mark = 60, near = 8 }

-- What a setting pointed at changes on the log (UI/Options/OptionsLight.lua): `a` strong; on the list, the whole of it `wide`; words
-- `words` high, `side` past their ends; a gap that isn't there `least` high; the quests' indent from the edge to their icons' own room;
-- the reward choice box's line `out` past it.
O.glow = { a = 0.34, wide = 594, words = 22, side = 6, least = 4, indent = 18, out = 3, level = 25 }

-- How many of the Theme page's small pictures are painted in a frame when the theme changes.
O.pics = 3

-- The outline of the window's next size, while Window size is in the hand.
O.outline = { w = 3, a = 0.9 }
