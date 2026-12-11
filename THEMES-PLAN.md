# Themes plan: four painted frames (T0 approved 11 Dec; this is amended for T1, see section 8)

Source brief: the user's handoff zip, unpacked at `..\CQL-session-prompts\6-handoff\` (`START_HERE.md`,
`docs/CLAUDE_HANDOFF.md`, `docs/ASSET_MAP.md`, `docs/IMPLEMENTATION_NOTES.md`, `references/`). Where this plan and the
brief differ, the brief wins unless a line below says the user decided otherwise. Drafted 10 Dec 2026.

## 1. Source audit (what the add-on does today)

| Area | Today | Files |
|---|---|---|
| Window | `ButtonFrameTemplate` (Blizzard NineSlice + portrait ring + close button), 836 x 558 units, scaled 1/k. Stone tiled behind (`F.rock`), `StoneEdges` on MOD, the NineSlice drawn again on ADD as the "gild", two title knots | `UI/Frame/Window.lua`, `UI/Frame/FrameArt.lua`, `Core/Layout.lua` (`win`, `fbg`, `edges`, `knots`) |
| Content boxes (locked) | list (6.1, 66) 391.9 x 434; page (406, 66) 422.2 x 434; XP labels y 502.5; XP rail (14, 516) 808 x 10; buttons y 533.2 | `Core/Layout.lua` |
| Quest chain | Already a separate drawer that slides out of the window's right side (x 574, y 70, 262 x 315, slide 250), its own NineSlice-style edges, a side tab with a seal | `UI/Drawer/DrawerFrame.lua`, `DrawerSlide.lua` |
| XP bar | Ring `XPBarFrame.tga`, mask, purple / blue fills, streak, glow, caps, a dashed outline (`Dash.tga`) for the selected quest. Logic: `levelUp = CUR + R >= MAX` (the brief's `canLevel`) already exists; a selected quest that is ready is drawn inside the blue, not added again | `UI/Footer/XPBar.lua`, `UI/Footer/XPRules.lua` |
| Settings | No theme option; 19 on/off "ideas" in the cog menu | `Settings/Settings.lua`, `Settings/Ideas.lua` |
| Textures | 32-bit uncompressed TGA, straight alpha, made by `tools/make_art.py --check` (byte-exact). New or changed TGAs need a full game restart | `Media/`, `tools/make_art.py` |

So the brief's locks hold almost for free: the content never moves, because a theme only adds textures on a new
decoration frame and hides the template's NineSlice, gild and knots. Two XP changes are new behaviour (section 4).

## 2. The art: how the sprites get made

- **Codex repaints each piece from a crop of the user's image** (`codex exec -i full.png -i crop.png`). Tested
  10 Dec on the Default top-left corner (`..\CQL-session-prompts\7-sprite-test\`): a clean, isolated sprite with
  true alpha (metal 252-253, snapped to 255), no text or leftovers, the right materials. It came out **slimmer and
  plainer than asked** (the ring lost its depth; the left rail thinner than the 15% asked), so every piece gets
  2 variants, a side-by-side against the crop at game size, and a corrected retry if needed.
- Not used as final art: crops of the reference images (the brief forbids it) or procedural vector borders.
- Drawn in code, not painted: the dashed outline (repeated dash texture, as today), the fills (flat strips sampled
  from the reference bars), the green state (a recolour of the goal tick).
- Derived, not painted, to save Codex images and keep sets consistent: edge strips cut from one painted straight
  rail per side; the quest chain's 8 border pieces from the main corners and edges at 0.75 scale.
- Paintings per theme: 4 corners (top-left holds the portrait ring, empty inside), 3 rails (top, side, bottom),
  title crest + plaque, chain side tab, XP frame with caps, goal tick, plus the concept's extras as separate
  pieces (Default: lantern, candles, quill, coins; Alliance: banners; Horde: banner, long spikes; Elune: leaf
  sprays): **about 14, about 20 with retries**.
- **Two detail levels from one painted set** (decision 2): the frame is painted at the concept's full thickness.
  **Full** draws it at that size with the extras shown; **Trimmed** draws the same corners and rails at about 85%
  size (uniform scale, so no motif is squashed) with the extras hidden. No second painting round. The
  user's ChatGPT plan allowed about 25 images per afternoon on 10 Dec, so plan one theme per sitting.
- Output: masters as PNG in `tools/art-src/themes/<theme>/`, runtime TGAs in `Media/Themes/<theme>/`, power-of-two
  canvases, authored at 4x and averaged down to 2x the on-screen size (1 unit is about 1.8 px on the user's screen).
  `make_art.py --check` gains the theme TGAs.
- XP bar art per theme comes from the brief's `xp_bar_art_direction/`: 01 classic bronze -> default,
  02 alliance bronze -> alliance, 03 horde iron -> horde, 04 elune moonlight -> elune (this settles the pairing).
- **Amended 11 Dec (T0 as built; section 8 has the detail):** each theme is one design mirrored left to right (paint
  the left-hand pieces, mirror the right); rails are each corner's own stretch carried on, never a separately painted
  strip; Default has **no extras** (the user cut them all), so Full and Trimmed differ only by scale (0.85); the top
  rail runs plain past each corner's one spike. Default's XP bar is the picked FINAL bar
  (`..\CQL-session-prompts\10-xp-bar\final\FINAL.md`), not the painted `xp_cap` / `xp_tube` / `xp_goal_tick`.

## 3. Code: one decoration layer and a theme setting

- `ns.BuildThemeArt(f)` in a new `UI/Frame/ThemeArt.lua`: a child frame of the window that takes no mouse, between
  the NineSlice's level and the content (frame levels in `Window.lua`), holding the 4 corners, 4 stretched rails,
  crest and plaque. Corners never stretch. The art may hang outside the 836 x 558 rect (it is decoration only).
- `ns.ApplyTheme(id)`: sets every texture path from one table per theme (same keys, same geometry for all four),
  hides or shows the template's NineSlice, the gild and the knots, and re-skins the drawer and the XP ring.
- `ns.db.theme` with values `classic` (today's look; the default setting, decision 1), `default`, `alliance`,
  `horde`, `elune`, and `ns.db.themeDetail` = `full` or `trimmed`; both in the cog menu (detail greyed out for
  `classic`). Saved-variable schema: two new keys, read with fallbacks, so old saves load unchanged.
- Tests: a theme table lint (every theme has every key, every path exists as a TGA of the expected size), a golden
  tree per theme, and the existing goldens unchanged for `classic`.

## 4. XP bar: the two behaviour changes (amended in section 8: FINAL replaces item 1)

1. **Green goal marker**: a small tick at the rail's right end, lit only when `levelUp` (earned + ready >= needed).
   Selected-but-incomplete XP never lights it. Example: 5,992 + 3,975 < 27,300, so off.
2. **Dashed outline inset**: today it spans the selection plus 1 unit each side (`x = s0 - 1`, `w + 2`). The brief
   wants it inside the rail at an even inset (about 2 px at the client's scale), hidden when too narrow.
   **For every theme, `classic` included** (decision 3), so `classic`'s goldens change in the XP rail only.

## 5. Milestones (one per session; `docs/STATUS.md` hands over)

| | Work | Gate |
|---|---|---|
| T0 | Default art round: paint, check side by side, export TGAs; an artifact that shows the set assembled at game size, Full and Trimmed, next to the user's image | User approves the Default set |
| T1 | Code: `ThemeArt.lua`, the setting and picker, drawer skin, Default's FINAL XP bar, the outline inset; Default wired (section 8). Offline tests; in game: full restart, a 0 px change check on the content rects for `classic` and each switch | In-game screenshot of Default + XP states |
| T2-T4 | Alliance, Horde, Elune: art round, then TGAs only (no layout code) | User approves each set |
| T5 | XP state matrix (brief section 5), Codex code review, 4 in-game screenshots, asset list with sizes | Done |

Process: this plan goes through the Codex review loop until "Verdict: Go" before T1's code; T0 is art only.
T1's section 8: Codex "Verdict: Go" in round 5, 11 Dec 2026 (`.claude/codex-reviews/2026-12-11 *manual.md`).
Decided since (11 Dec): the panes design P1 (`UI/Frame/Sections.lua`, the footer on the frame plate, the ready
tooltip) is built and stays; header-ux round 2, chain option C and panes P2 are later milestones, not T1.

## 6. The user's decisions (10 Dec 2026, word for word in `docs/decisions.md`, "Themes")

1. `classic` stays as a fifth theme and is the default setting until a painted theme is approved.
2. Every painted theme comes as Full (the concept with its extras) and Trimmed (extras off, slimmer).
3. The XP outline goes inside the bar for every theme, `classic` included.

## 7. What this cannot promise

- A pixel-for-pixel copy of the concept art: the pieces are repainted, so expect close, not identical; each set is
  approved by eye at T0.
- The concepts are AI images at about 1.5 px per unit; the sprites are painted fresh at higher resolution, so they
  will be sharper than the references, not softer.
- Codex's usage limit sets the pace of the art rounds.

## 8. T1 as amended (11 Dec 2026): what gets built

Inputs: the approved Default set (`Media/Themes/default/`, 18 TGAs; `tools/art-src/themes/default/` with
`manifest.json` and `geom-full.json` / `geom-trimmed.json`, each piece's box in window units), the XP bar FINAL
(`..\CQL-session-prompts\10-xp-bar\final\`: FINAL.md, `art/`, the mock's `site/xp.js` `rail8` with `thick`, `crest`,
colours `game`) and panes P1 as built. Out of T1: header-ux round 2 (the panes stay at v 66), chain option C and
panes P2, the leather title band.

### 8.1 Art steps (pipeline, `tools/themes/`)
- **Baked rails** (`bake.py`, new): the window is a fixed size, so each rail is one texture instead of tiles and
  fades in Lua (tiles at fractional pixels show seams). For Full and Trimmed, assemble's own rail code renders the
  rails and corners (no boss) at 3.6 px per unit (2x on screen, as the other TGAs), and each rail's box is cut from
  it reaching 2 units under each corner (the corner, drawn on top, has the same pixels there, so the join cannot
  show): `rail_top`, `rail_bottom`, `rail_side` (the left; the right is it mirrored, as T0's right rails are), each
  `_full` and `_trimmed`: 6 TGAs, power-of-two, at most 2048 wide: the last step resamples each cut (premultiplied
  Lanczos, as `export.py`) to the nearest power of two in log scale, capped at 2048 (the Trimmed bottom rail, about
  2,325 px, is squeezed 12 % along its length; the game stretches it back to its box). Before the copy, `bake.py
  --compare` composes the runtime textures as the game draws them (resampled, placed in their boxes, corners over
  the rail ends) at 1.8 px per unit and diffs them against T0's renders, zooming each join; the corner over its
  rail's last 2 units can only raise the alpha of anti-aliased edge pixels there (1 - (1 - a)^2), which the
  compare shows. The painted `edge_*` TGAs stop being used, and
  the `chain_*` ones wait for chain option C (all kept until the user says to delete). `bake.py --check` and
  `xp_final.py --check` rebuild in memory and compare bytes with the TGAs (run in T1; too heavy for prereview).
- **Geometry in Lua** (`Core/ThemeGeom.lua`, generated by `bake.py`, loaded after `Core/Layout.lua`, header "do not
  edit by hand"): per theme and detail, every piece's box `{ u, v, w, h }` in window units, read from geom-*.json
  and the bake. A test checks it against the json.
- **XP bar FINAL for the game** (`xp_final.py`, new): copies FINAL's `art/` masters into
  `tools/art-src/themes/default/xp/` and writes TGAs to `Media/Themes/default/`: the one-piece rim `xp_rim` and the
  level 60 `xp_rim60` (2048 x 128 each, from 4347 x 162: one texture, no joins), `xp_crest_off` / `_on` / `_s60`
  (128 x 128), the fills `xp_fill_p` / `_b` / `_g` and the divider `xp_div` (small, stretched), `xp_stone60`
  (the level 60 channel, tiled at 640 x 12 units as the mock), and three drawn white masks tinted in code:
  `xp_glow` (radial, for the lit crest's halo and core), `xp_notch` (the dashed V round the crest's point) and
  `xp_diamond` / `xp_diamond_fill` (the dashed diamond round the crest's stone and its fill).
- Not used for Default: `xp_cap`, `xp_tube`, `xp_goal_tick` (kept on disk until the user says).

### 8.2 Settings and the picker
- `ns.db.theme` (`classic` | `default`; more ids at T2-T4) and `ns.db.themeDetail` (`full` | `trimmed`), read with
  fallbacks in `ns.LoadSettings`: a missing or unknown value is `classic` / `full`, so old saves load unchanged and
  `classic` stays the default (decision 1). Setters `ns.SetTheme(id)` and `ns.SetThemeDetail(d)` save and call
  `ns.ApplyTheme()` live (no reload).
- The cog menu gains a "Frame" group at its end, after "Turn all on" and a divider, so the existing rows keep
  their places (`test_ideas` counts them): radio rows "Classic" and "Default", then "Full detail" and "Trimmed"
  (greyed while `classic` is picked). The test stub gains `CreateRadio` and `SetEnabled` on menu elements;
  `test_ideas`'s expected menu shape gains the rows, its "Turn all on" call finds the button by label, and it
  checks the ticks and the greying (the detail rows' enabled state is a function, so the menu's refresh after a
  theme click updates it; checked in game with the menu open).

### 8.3 `UI/Frame/ThemeArt.lua` (new, after `Sections.lua` in the .toc)
- `ns.THEMES`: per id its name, texture folder and pieces (key, texture, mirrored, draw layer). Default's main
  frame: `corner_tl`, `corner_tr`, `corner_bl`, `corner_br` (= `corner_bl` mirrored), `rail_top`, `rail_bottom`,
  `rail_left` / `rail_right` (`rail_side`, the right mirrored), `bottom_boss`, `title_plaque`, `title_crest`. Draw
  order as the mock: rails, boss, corners, plaque, crest.
- **Built lazily**: nothing is created while the theme is `classic`, so `classic`'s frame tree (the goldens) is
  unchanged. The first `ApplyTheme` to a painted theme builds the art frame `F.themeArt` (a child of the window, no
  mouse); switching back hides it. `App/Boot.lua` calls `ns.ApplyTheme()` once, after the XP bar and the drawer
  are built and before `ns.ApplyLevels`, so a saved Default is drawn on a cold login.
- `ns.ApplyTheme()`: places every piece from `ThemeGeom` for the detail level: the detail picks both the boxes and
  the textures (corners, boss, plaque and crest are shared; each rail has a `_full` and a `_trimmed` bake), hides the template's NineSlice (the gild is drawn inside it) and the title knots, then re-runs
  `ns.ApplyLevels`, `ns.ApplyFrameIdeas` (made theme-aware: `ns.RenderAll` calls it again and must not bring the
  knots back) and `ns.RenderXP`. Back to `classic`: everything as today.
- **The drawer is not skinned in T1** (changed after Codex round 1): its height follows the chain (about 80 to 422
  units, `ChainRender.lua`), and T0's chain border was cut for one height (its two corners alone are 140 units
  tall), so it can't fit short chains. The drawer keeps today's look in every theme until chain option C, which
  replaces it, brings its own border. The `chain_*` TGAs wait for that.
- **The closed drawer's tab** (34 units past the window's right edge in classic, 834 to 860) would sit under the
  painted right rail (to 850 Full, 847 Trimmed) and hide its label. In a painted theme the tab moves right by the
  rail's overhang past the window (the art's edge beside the tab, `tabEdge` measured by `bake.py`, - 836: 18.7
  Full, 15.3 Trimmed; built 11 Dec) while the drawer is closed, easing to 0
  as it opens (`DrawerSlide.lua`'s step), so it peeks out of the rail as today out of the window's edge and sits
  where it does today when open. The drawer body and its levels are unchanged. `ApplyTheme` re-anchors the tab at
  the drawer's current progress (the slide skips a drawer already at its target), and `/cql check`'s tab line takes
  the theme's closed x instead of the fixed 834.
- **Levels** (`ns.ApplyLevels`): with a painted theme the art frame sits at L+21, over the panes' and footer's outer
  edges and the seams (L+20), as the approved mock draws the left rail over the list's outer 5.9 units; the title
  chrome (badge, the moved font strings), the template's `TitleContainer` (it holds the title), the close button
  and the toolbar (All, pill, search, cog) move to L+22 so the ring, the TR elbow and the plaque stay under them;
  the toast (its text starts at v -27, the crest reaches -24.65) moves to L+22 too. With `classic` nothing moves.
- Measured on T0's renders: with the NineSlice hidden nothing of the old frame shows through the main art (the
  art is opaque over the window's edge); inside the content rect the art covers only the left 6.1-12 strip, the
  ring's arc in the toolbar band and a few corner pixels.
- The frame ideas: `gild` and `knots` have nothing to show in a painted theme (their switches stay, no effect);
  `warm`, `shade`, `edges` act on the stone as today.

### 8.4 The XP bar (replaces section 4 item 1 for painted themes)
- **`classic`**: today's bar with the decided inset outline (decision 3): the dashed box inside the bar, inset
  `Layout.outline.inset` = 1.1 units (2 px at 1.8 px per unit) on every side, hidden when its inner width is under
  2 units (the "+N" line still shows); the ghost fill and glow follow the new box. `classic`'s goldens change in
  the XP outline only. No green goal marker in `classic` (FINAL's crest replaces it in Default).
- **Default**: FINAL's bar, built lazily on first use, on P1's footer (bar only, 46 tall, no label line, the level and
  ready text stay in P1's ready tooltip). FINAL's geometry moved down 17.6 so the bar is centred in the footer
  (centre v 529.2): rim (17, 514.2) 805 x 30; fill box x 22, y 523.2, 12 tall, 771 to the notch (BW) + 6 (the
  notch); crest 28 x 28 centred (807, 529.2). Sizes in `Layout.xpf`.
- Rules (`Logic.XPBar`, a port of the mock's `bar5`, and `Logic.XPTip5` of `tip5`, pure, in `XPRules.lua`): blue =
  ready XP **without** a ready selected quest (the model's `readyXP` / `readyN` include it: taken out exactly once,
  in `Logic.XPBar` only); max XP 0 or the cap = capped; levelUp = current + that >= needed; the selected quest is always the
  dashed segment after the blue (never thinner than 3), green when it would level you; past the level (levelUp) it
  shows only in the tooltip and the centre text. `classic` keeps `Logic.XP` / `Logic.XPTip`.
- Files (as built 11 Dec): `UI/Footer/XPFinal.lua` (`ns.BuildXPF`, `ns.RenderXPF`; `ns.RenderXP` hands over to
  it in a painted theme) and `UI/Footer/XPTips.lua` (the three tooltips, moved out of `XPBar.lua` for its size).
- Drawing (the mock's order): dark channel, purple, blue (green when levelUp), the dashed segment (Dash.tga
  edges; when it reaches the crest the straight right edge is replaced by `xp_notch`), the spark (the spark idea),
  19 dividers, then the rim, the halo (levelUp), the crest (`on` when levelUp; `s60` at the cap), the dashed
  diamond (the selected quest would level you and levelUp is false), the core, the centre text: "5,992 / 27,300"
  white + "  (+1,650 XP)" #c2cfff (#b6ff9e when it would level you); at the cap "Maximum level" #e4ded2 over the
  stone rim and channel. The fills need no mask: the rim covers the channel's square left corners and the crest
  covers the notch (checked on the rim's alpha).
- Each bar has its own frames and hit areas: `classic`'s bar, its "+N" line and its ready hit frame are hidden in
  Default (and Default's in `classic`); Default's own ready hit frame over the blue / green segment reuses
  `ns.ReadyTooltip`, the rest of its bar shows `Logic.XPTip5`. No shimmer in Default (FINAL: motion off); the caps
  idea has nothing to show there.
- `Logic.ReadyTip` stays as P1 decided and built (its total excludes a ready selected quest; its level-up line counts
  all ready XP, "turning them in" including the selected one). So with a ready selected quest that is exactly the
  missing XP, Default shows the crest unlit, the dashes and diamond green, and the ready tooltip says turning them
  in takes you to the next level: the same fact, not a contradiction. Not changed in T1; a test pins it. One
  wording fix, Default only: when ready XP without the selected quest already levels you, Default draws no dashes,
  so its note about a ready selected quest drops "it's the dashed part" (an option of `Logic.ReadyTip`; `classic`'s
  text is unchanged). The option is the bar's own answer, whether `Logic.XPBar` drew dashes, so a ready selected
  quest with no known XP is covered too (Codex round 5).
- Default's bar tooltip has its own renderer with the mock's five swatches (1 purple, 2 blue, 3 dashes, 4 green
  for ready XP that levels you, 5 green dashes for a selected quest that would); tests hover both green states.
- On every render the Default bar resets what a state may have left: the crest's texture, the halo and core, the
  diamond, the notch, the dashes and the hit area.

### 8.5 Tests and checks
- New suite `tests/test_theme.lua` (break entry in `tools/break_check.py`, shown failing once): setting fallbacks;
  `classic` builds no theme objects; a cold build with Default saved draws Default, and `ns.RenderAll` after a quest
  change keeps the knots hidden; switching shows / hides the right parts and back with the pane, strip and footer
  rects unchanged; Full -> Trimmed -> Full on one live frame, asserting each rail's texture path and box; the tab's
  x closed and open per theme and detail; levels per theme (art over seams, title and toolbar over art); every
  `ThemeGeom` piece present for both details; corner, boss, plaque and crest boxes equal to geom-*.json; each baked
  rail's box equal to the crop `bake.py` records beside it (`bake.json`); every texture the table names exists as a
  power-of-two TGA. The tab test runs Classic -> Default Full -> Trimmed -> Classic with the drawer closed throughout.
- `tests/test_xp.lua`: the inset outline (`classic`), including a selection too narrow for dashes whose "+N"
  still shows; `Logic.XPBar`, `Logic.XPTip5` and the centre text on the mock's nine presets (Now, Selected is
  complete, Small quest, Near the end, Selected levels you, Ready to level, Exactly enough, Level 59, Level 60),
  plus a ready selected quest that is exactly the missing XP (green dashes, crest unlit, both tooltips' totals
  without it) and max XP 0. Hover in Default (stub): one other ready quest, so the blue hit area shows its
  tooltip; the selected quest as the only ready one, so the hit area hides; both bars' hit areas after switching
  each way. A live transition on one Default bar: ready to level (green, crest lit, halo) -> the quest handed in ->
  the next level (crest unlit, no halo, the old hit area gone).
- `/cql check` (`App/Check.lua`): the bar line checks the bar that is shown (`L.xpb` in `classic`, `Layout.xpf`'s
  rim box in Default) and adds a theme line (id, detail, art shown, NineSlice hidden).
- Goldens: the 8 `classic` states rebaselined, the diff checked to be the XP outline only; two new states,
  `default-full` (drawer open) and `default-trimmed`.
- `python tools/prereview.py --full` passes; then the copy (AGENTS.md step 4: each file compared with `cmp` against
  the installed add-on, only changed or new files copied; new files, the .toc and TGAs: **full restart**), and the
  in-game check by Claude after the user's restart: `/cql check`, Classic unchanged against a before-shot, Default
  Full and Trimmed (each rail join and the plaque zoomed, at the user's scale), the closed tab readable, hovered and
  clicked in both details, a toast over the crest, the cog's detail rows after switching with the menu open, the
  drawer open and shut over the
  painted frame, a /reload with Default saved, XP states reachable on the test character (selected incomplete, a
  selected quest that is ready); results into `docs/STATUS.md`. Until the user's restart and that check, STATUS.md
  marks the in-game items pending.
