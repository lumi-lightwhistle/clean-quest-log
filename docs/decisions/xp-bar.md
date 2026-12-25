# Decisions: the XP bar

The XP bar in the window's foot, word for word: its look in the game's style, earned and ready XP, colours, dividers,
ends, the hover text and the tooltip.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
6. **XP tooltips:** one owner, the bar's hit area, picks the bar or the ready tooltip by the pointer's x, with 1.5
   units of hysteresis at the ready box's ends; the ready box takes no mouse.

## Design round build D: the XP bar (12 Dec 2026; `BUILD-PICKS.md` build D)
The user's picks: the look **X3 Ice**, the level moment **as they changed it**, the bar's text **on hover (R4)** and
the tooltip **T1**. Mock `dr.js` `LOOKS.X3`, `DRV`, `ctext`, `tipLines`; `dr.css` `.march`, `.glint`, `.lsweep`,
`.cpulse`; renders `design-round\renders\tip\T1_*.png`. The marching dashes are the user's own ask, so they override
the "no looping glints" rule for the dashes; the motion stays calm. Codex review owed after 16 Dec.

Superseded parts: `docs/history/decisions-archive.md`, Design round build D: the XP bar (items 1-3 and the dashes and diamond of item 8: see The XP bar: earned + ready only).

4. **R4**: the centre text shows only while the pointer is on the bar, on a soft dark plate (`rgba(8,6,4,.8)`, 13
   past the text each side, its ends fading over 9). It appears at once; the mock faded it in over .12 s.
5. **T1**: one tooltip for the whole bar (`Logic.XPTip5`, `ns.XPTooltip5`): "Level N" and the XP, a mini bar,
   Earned, Ready to turn in · N, the selected quest, a rule, then "After turning in" / "Then to level N+1" (or "Turn
   them in to reach level N+1"). The part under the pointer (earned, ready, the selected quest's dashes) is lit and
   opened up: earned adds "P% of level N · M to go", ready lists its quests largest first, the selected quest adds
   "Selected · done, hand it in / not done yet [· it would level you]". One owner, `ns.XPHover`, now takes a list of
   parts: the part the pointer was on is tested first, 1.5 wider, so every edge keeps the test pass's hysteresis.
6. **Not as the mock** (the ready-XP part superseded 12 Dec, see "The chain pane" item 9): the ready XP and its
   count are the bar's (a ready selected quest is the dashed part, not
   in "Ready to turn in", as the FINAL tooltip had it; the mock counted it in both). The opened-up lines are indented
   with four spaces and keep the tooltip's font size (the mock: 12 units and 10.5). The mini bar (180 tooltip pixels)
   is flat strips without the mock's thin grey edge; its selected part is the mock's dashed fill as a flat colour.
   The lit row's light is our own frame over the tooltip (nothing is added to GameTooltip). The notch round the
   crest's point and the dashed diamond are redrawn at X3's stroke and dashes but stand still (the mock marched them).
7. `xp_fill_b` is no longer used; deleted at the user's word (12 Dec), with `xp_notch` and `xp_diamond`.
8. **Changed by the user, 12 Dec, after seeing it in game** (the dashes looked jittery; the hover plate unwanted):
   - R4's plate is gone: the centre text just shows on hover and hides off it (`C.xpfPlate`, `L.xpf.plate` dropped).

## Footer round F6: the XP bar inlaid in the lip (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\footer-round\`)
The user's ask: take back the XP bar section's height for the description box and make the bar part of the window's
bottom edge. Canvas https://claude.ai/artifact/AyhTvQtWzMaMrCbrS7cTrZ; the user picked **F6 "Inlaid in the lip"**,
then (round 3) "make the glyph flush with the right edge, try and maintain current day sizes".

Superseded parts: `docs/history/decisions-archive.md`, Footer round F6: the XP bar inlaid in the lip (items 1-6, the channel and the crest: see the later XP bar sections).

## The painted theme removed, the XP bar rebuilt (13 Dec 2026; the user, via the build-A session; screenshots of the bar and the list's left edge)
Superseded parts: `docs/history/decisions-archive.md`, The painted theme removed, the XP bar rebuilt (items 2-4, the XP bar's channel, crest and posts: see The XP bar in the game's look).

## The XP bar's intervals and square ends (13 Dec 2026; `..\CQL-session-prompts\25-xp-intervals\`)
Superseded parts: `docs/history/decisions-archive.md`, The XP bar's intervals and square ends (the wedge pick, round 1's brief and items 1-2: see The XP bar in the game's look).

3. Square ends: the selected quest's part is a plain box (no `xp_ghost_cap`; `Y.ghostR` stays, hidden) and its dashes
   turn square corners (the right end's stroke runs half a stroke past the top and the bottom); the crest notch's V
   and the crest's diamond keep their rounding. `Logic.XPBar`'s end clamp was half the fill's height (10 px: 1 XP and
   about 250 XP drew alike); it is one screen pixel now (`ns.Pixel()`), so a little XP shows at once and grows. The
   fill starts at the frame's left edge (6.1); nothing is drawn over its first units.

## The XP bar in the game's look (14 Dec 2026)
- The user's pick H1 + N1 (mock: CQL-session-prompts/xp-game-bar): the game's XP bar height (fill 10 = its 18 px; the user: no gap, part of the frame), the footer cut to
  the bar's height (the seam on its top, its foot on the lip; the window 558 -> 554.4, the panes unmoved), its
  twenty dividers and frame lines, its purple (0.58, 0, 0.55) on the client's UI-StatusBar texture. Kept: ice blue ready
  part, the dashed selected part. "Remove the glyph": no crest, diamond, halo, pulse or level sweep; turning green is
  the only sign that the ready or selected XP would level you. The crest/tooth/fill TGAs are now unused (not deleted).

- D4 dividers (14 Dec): `xp_divider`, bronze from the seam to the lip, 5 px wide, whole screen pixels.
- E10 ends (14 Dec): built, then dropped the same day: drawn ends overlapped the frame (the user).

## The XP bar: earned + ready only (14 Dec 2026)
The user, after the XP colour round (https://claude.ai/artifact/NJr9mmdkaB1NYCs9ruKnfF, source
`..\CQL-session-prompts\xp-colour-swarm\v2\`; plan `..\CQL-session-prompts\xp-colour-swarm\BUILD-PLAN.md`). Supersedes
the selected-quest parts of "Design round build D", "Footer round F6" and every later XP bar section (the dashed part,
its ghost fill, the green dashes, the "(+N XP)" in the centre text, the tooltip's selected row, the march and glint).
- The selected quest is not on the bar at all. The bar shows two things: your XP (earned) and the XP your completed
  quests will give you (ready). The ready part turns green when earned + ready reaches the level's max (it levels
  you). Selecting a quest no longer redraws the bar.
- Colours "Rested & ice" with a lime level-up: earned `#1f4fbf`, ready `#3fc0e8`, levels you `#a8f07a` (1.55:1 over
  the ice, the clearest step of the round). The tooltip's swatches and mini bar match.
- Texture: a soft rounded tube in the style of ElvUI's Melli (the user's pick), as CQL's own `xp_bar.tga`, drawn by
  `tools/themes/xp_final.py` from a profile we wrote (EllesmereUI's file is all rights reserved: nothing taken from
  it). It replaces the client's UI-StatusBar on the bar.
- Where the colours meet: a feather 24 screen px wide (13.3 units at 1.8), centred on the earned part's end, never
  more than 1.4 x the shorter part; none with no ready XP. Green when levelling (it fades blue into lime).
- Shimmer: the "glass top light" only, still: white, added, .20 fading to nothing over 4 screen px a pixel under the
  fill's top, over the whole fill. Nothing on the bar moves (the user's no-unseen-animation rule).
- Dividers: hairlines, a dark .55 and a light .07 screen pixel per segment, over the fill's rows ("Bronze posts", the D4
  posts, was a choice until round 66: `settings.md`).
- Centre text on hover: just the numbers ("13,354 / 21,300"). (At the highest level there is no bar since 25 Dec 2026, below.)
- The Spark idea is dropped (its switch, textures, colours, layout key; a saved `spark` is ignored): 13 ideas now.
  `UI/Footer/XPDash.lua`, `xp_dash.tga` and `xp_glint.tga` are deleted (`ns.XPPixel` moved to `XPBar.lua`).

## The tooltip's full-width bar and darker back (21 Dec 2026)
The user asked: the mini bar stopped well short of the tooltip's right edge, and the map and quest list showed through.
- The mini bar and the rule span the text column (first line's left to its value's right), stretched once the tooltip
  is laid out; `L.xpf.tip.bar` (180) is now the least. Replaces the fixed 180 of item 6.
- A darker sheet of the tooltip's own tint (`C.xpfTipBack`, .85) under this tooltip only: our frame on UIParent, nothing
  set on Blizzard's tooltip; hidden with the pointer, or with the bar when the window shuts under it.

## The XP bar with the quest list hidden (21 Dec 2026; round 40, `frame.md` "Hiding the quest list")
The user: "make sure that the quest XP bar at the bottom reflects that width and doesn't break in terms of its
relativity"; the pick "XP bar dividers: Same spacing".
- The bar follows the window: its parts, numbers, join and hover are the level's share of the narrow
  bar. Its dividers keep the full bar's step (`L.xpf.step`, a twentieth of it), so 13 show on the narrow bar.

## No bar at the highest level (25 Dec 2026)
The user: "whenever you are level 60 or max, the XP bar doesn't show. And whenever you hit level 60, the XP bar should go away. And then make
sure the setting toggle ... will reflect that, or at least indicate to the user that they are level 60, and they can't turn it back on".
- No bar, footer or seam: the window closes up as with the switch off. Reached with the log open, it goes at once (no motion); shut, it is
  gone by the time it opens. The highest level is the game's own (`GetMaxPlayerLevel`), so a raised cap brings the bar back.
- Settings > Window > XP bar shows off and faint, "You are at the highest level, so there is no XP to show" (two lines: one ran under the switch) in place of its note.
- What is saved isn't touched: settings are for every character, and one still levelling keeps the bar as picked.
- Gone with it: the level 60 stone (`xp_stone60`, its source and recipe), the bar's "Maximum level". The chain's own "Maximum level" stays.
