# Themes plan: four painted frames (the user's decisions are in; next, the Codex review)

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

## 4. XP bar: the two behaviour changes

1. **Green goal marker**: a small tick at the rail's right end, lit only when `levelUp` (earned + ready >= needed).
   Selected-but-incomplete XP never lights it. Example: 5,992 + 3,975 < 27,300, so off.
2. **Dashed outline inset**: today it spans the selection plus 1 unit each side (`x = s0 - 1`, `w + 2`). The brief
   wants it inside the rail at an even inset (about 2 px at the client's scale), hidden when too narrow.
   **For every theme, `classic` included** (decision 3), so `classic`'s goldens change in the XP rail only.

## 5. Milestones (one per session; `docs/STATUS.md` hands over)

| | Work | Gate |
|---|---|---|
| T0 | Default art round: paint, check side by side, export TGAs; an artifact that shows the set assembled at game size, Full and Trimmed, next to the user's image | User approves the Default set |
| T1 | Code: `ThemeArt.lua`, the setting and picker, drawer and XP skins, green marker, outline inset; Default wired. Offline tests; in game: full restart, a 0 px change check on the content rects for `classic` and each switch | In-game screenshot of Default + XP states |
| T2-T4 | Alliance, Horde, Elune: art round, then TGAs only (no layout code) | User approves each set |
| T5 | XP state matrix (brief section 5), Codex code review, 4 in-game screenshots, asset list with sizes | Done |

Process: this plan goes through the Codex review loop until "Verdict: Go" before T1's code; T0 is art only.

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
