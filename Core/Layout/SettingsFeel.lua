-- Clean Quest Log: how the settings answer the hand (round 75, 24 Dec 2026, docs/decisions/settings-feel.md): how long a rest is before
-- pointing does something, how far a press goes in, how far past itself a control takes the mouse. Pixels of the approved
-- picture, as the rest of L.opt (Core/Layout/Settings.lua). The movement itself: Core/Motion.lua.
local _, ns = ...
local O = ns.Layout.opt

----------------------------------------
-- How long, how far
----------------------------------------
-- Seconds. try: on a choice before the log shows it, `next` when one was tried less than `warm` ago; back: off it before the log
-- is as saved again; light, unlight: on a setting before the rest goes dark, and off it before it comes back; view: before the log
-- turns to what shows it; ready: open before the list's second copy is made.
O.rest = { try = 0.11, next = 0.06, back = 0.14, warm = 0.3, light = 0.15, unlight = 0.2, view = 0.2, ready = 0.45 }

-- Elsewhere than on a lit row a control takes the mouse `reach` over and under itself, a slider `side` past its ends.
O.reach = 8
O.slider.side = 18

-- knob: how much longer a switch's gets while held; ring: how much bigger a slider's; pick: how far in the mark on a choice goes;
-- tile: how far in a picture goes, a share of its shorter side and a pixel's share, and how dark it gets; word: how dark a word does.
O.press = { knob = 7, ring = 2, pick = 2, tile = { 0.018, 0.6, 0.2 }, word = 0.35 }

-- The value a slider comes with: the hand is held a little there, at most `catch` px and `share` of a step to either side; two clicks
-- within `twice` seconds and `near` px of each other set it.
O.usual = { share = 0.9, catch = { 3, 8 }, twice = 0.36, near = 9 }

-- A page's slide into place as it comes, the speed it sets off with, and the share of the way there at which its words are first
-- seen; near: how nearly the settings cover both sides when the list or the chain changes behind them.
O.turn = { slide = 8, kick = 0.4, from = 0.42, near = 8 }

-- The outline of the window's next size, while Window size is in the hand.
O.outline = { w = 3, a = 0.9 }
