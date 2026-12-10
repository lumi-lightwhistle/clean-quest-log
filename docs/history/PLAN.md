# Clean Quest Log: build plan

Plan for the Claudex loop (Claude writes, Codex reviews read-only, at most 5 rounds, build only on "Verdict: Go").
After round 5 (the last allowed), 9 Dec 2026: Codex said "Go with changes"; its four changes are applied; building
waits for the user's decision. Review history, with every earlier finding and what was done with it, is in section 10;
the append-only log is `PLAN-REVIEW-LOG.md`.

Sources: `..\Clean Quest Log - Mockup\BUILD-SPEC.md` (the hand-over; section numbers below say "spec §n"),
the mock `..\Clean Quest Log - Mockup\index.html` + `data.js` + `assets\` at `#heroic-gilded` (the mock wins over the
spec), Kerzo Classic Quest Log (reference only, nothing shipped), CleanQuestTracker (`AGENTS.md`,
`docs/agents/quirks.md`, `docs/testing.md`, `tools/`, `tests/`), and the mock's data generator
(`gen_data.py`, which holds the exact quest-chain rules the mock was built with).

## 1. Goal
A standalone WoW Forever add-on, **Clean Quest Log** (folder and TOC `CleanQuestLog`, global `CleanQuestLog`,
`## Interface: 16001`), that replaces the quest log L opens with the approved mock-up window: Kerzo's layout and
Blizzard art, Blizzard's red buttons, and all 20 flourish ideas on (11 inside the window, 9 on the frame and
toolbar), minus the cut ready-row glint. It matches the mock 1:1 in game units and does everything in spec §4.

## 2. Decisions from the user (9 Dec 2026)
1. Source `Clean Quest Log\` (the add-on root, like `Clean Quest Tracker\`), add-on `CleanQuestLog`, local git only.
   Codex reviews through `.claude/hooks/codex_plan_review.py` (claudex-loop isn't installed).
2. The user disables Kerzo. If both are loaded anyway, Clean Quest Log prints one chat notice per session and the
   L key goes to whichever add-on set its override last.
3. The cog opens a compact Blizzard drop-down (MenuUtil) with the 20 idea switches in two groups plus "Turn all on".
   No settings window in v1.
4. Share uses the real share call, enabled only in a group when the quest can be shared; grey otherwise.
5. (After M5, 9 Dec 2026.) The abandon popup stays ours (the mock's), but sits at the top centre of the screen where
   the game's own dialogs appear, not inside the window (4.9); this overrides the mock's position only.

## 3. Acceptance criteria (done means)
- A1. At `#heroic-gilded`, every key box in spec §2 is within 1 unit of the mock, confirmed by the user with a
  side-by-side 1:1 screenshot (game vs mock at "Game size"), measured with the comparison procedure in 4.2,
  including its separate check of the window's absolute size.
- A2. Every behaviour in spec §4 works in game; the report says which ones the user checked.
- A3. No Lua errors (`/console scriptErrors 1`); no taint or "blocked action" when opening the world map, using the
  L key, abandoning, or in combat (`/console taintLog 1` clean for CleanQuestLog).
- A4. Edge cases: long title ellipsises; empty quest log; quest with no chain; long chain (11/19); level-up label;
  search with no match; abandoning while filtered; Kerzo also loaded; Questie or Spoken missing.
- A5. All proof checks in section 6 pass; Codex's code inspection (at most 2 rounds) approves.
- A6. `CleanQuestLog.OpenQuest(questID)` returns `true` when it opened that quest (CleanQuestTracker calls it with
  `pcall(log.OpenQuest, questID)` and falls back to the game's log on anything else), `false` otherwise.

## 4. Approach

### 4.1 Files (the `.toc` is the load order)
```
CleanQuestLog.toc       Interface 16001; SavedVariables CleanQuestLogDB; SavedVariablesPerCharacter CleanQuestLogCharDB;
                        OptionalDeps: Questie, QuestieDB, Spoken, Spoken_Quests, TomTom, CleanQuestTracker
Core\Core.lua           namespace, defaults, saved settings + schema, event hub, slash /cql, public API, toast
Core\Layout.lua         every box from the mock in window units (one table; nothing else hard-codes positions)
Core\Logic.lua          pure rules, no frames: visible rows, right-column text, selection moves, abandon's next
                        quest, XP maths and labels, chain rows and states, drawer want/sync, CSS-style margin stacking
Data\Snapshot.lua       quest log -> plain tables (zones, quests, ready, XP, tags, goals); per-quest details cache
Data\Questie.lua        Questie bridge: NPC place, XP fallback, Kerzo-style chain walk; all calls pcall'd
UI\Art.lua              atlas/texture names with fallbacks, font objects, red 3-slice button, small widgets
UI\Frame.lua            window (ButtonFrameTemplate), book, title, close, shadow, warm/shade/edges, gild, knots, badge
UI\Toolbar.lua          All tab, count pill, search box, cog menu
UI\List.lua             virtual list (pooled rows, whole-row scrolling, slim thumb), icons, row light
UI\Page.lua             parchment page: title, chips, drop cap, goals, turn-in, chain link, text, rewards, rules,
                        burn, trim, fade-in, Spoken play button
UI\XPBar.lua            fills, ticks, outline, labels, spark, caps, shimmer, XP tooltip
UI\Drawer.lua           chain drawer, vertical tab, seal, rows/details, path, Show on map
UI\Buttons.lua          Abandon / Track / Share / Close, abandon popup
Core\Input.lua          L key override, Esc order, arrow keys, OpenQuest/Toggle wiring, Kerzo notice, /cql check
Media\*.tga             shipped stand-ins (4.14)
tests\ tools\           not installed: offline tests, luacheck, art generator, mock-box extractor
```
Every file and every TGA exists from the first install on (stubs if needed), so later changes only need `/reload`
(new files and TGAs need a full game restart: CQT quirks).

### 4.2 Units and layout source
- 1 mock px inside `.ui` = 1 game UI unit. The window is `CleanQuestLogFrame`, 836 x 558, parented to UIParent at
  scale 1, movable by its title bar, clamped to screen, position saved per account; default CENTER. Not resizable
  (the mock is one size).
- **Box extraction (M0).** A script run in the mock (local preview, `#heroic-gilded`) reads `getBoundingClientRect`
  of every element the window draws, in window units, for four states: the default (6184, ready, chained, drawer
  open), a progress quest with goals and rewards (92069), a quest with no chain (2741) and a long chain (3509). It
  saves `tools/mock-boxes.json`. `Core\Layout.lua` is written from it, and `tests\test_layout.lua` checks Layout
  against it to 0.5 units. The CSS stays the authority where the two differ.
- **Comparison procedure** (used by the extraction and by A1):
  - Mock: a fixed Browser-pane viewport at `#heroic-gilded`; wait for `document.fonts.ready`; then set each state
    explicitly instead of relying on the page's timers (the drawer opens by itself 700 ms after load, index.html
    925): select the quest, set the zone state, call `setDrawer(true)`. The drawer then opens only if the quest has
    a chain (`syncDrawer`, index.html 682-687; 92069 and 2741 have none), so the script doesn't wait for an event:
    it polls each animation frame until the drawer's rect matches the expected geometry (open for 6184 and 3509,
    closed for 92069 and 2741) and every finite animation has finished (`document.getAnimations()`, skipping the
    looping shimmer, which is measured by its static box), with a 3 s limit that fails loudly naming the state.
    The abandon popup is measured by opening it explicitly in the default state (click `#bAb`, measure, Cancel);
    since the popup moved to the top centre of the screen (4.9), only its size and inner layout follow the mock.
    The zone state is the mock's own start rule (zones holding a non-`sample` quest open, index.html 545) and is
    saved in `mock-boxes.json`, so the offline layout test feeds `data.js` through our list with the same open zones.
  - Units: every rect is divided by (`.win` rect width / 836) and taken relative to `.win`'s top-left, so browser
    zoom, device pixel ratio and any CSS scale drop out.
  - Game: the user's quests differ from the mock's, so the screenshot compares the static boxes of spec §2 (frame,
    panes, toolbar, XP labels and bar, buttons, close X, drawer with its tab) plus the first
    row's box and the 18-unit row pitch. Shot with a chained quest selected, the drawer open and at rest (1 s after
    opening). Positions are measured on **anchors**: hard edges that Layout places, at known mock positions (the
    list pane's left and top edges 6.1 and 66, the page pane's right edge 828.2, the button row's top and bottom
    533.2 and 552.6, the close button box), never the bronze trim, which overhangs the 836 x 558 rectangle by up to
    8.9 units (spec §2). For the relative layout, units per pixel come from the two anchors farthest apart (6.1 and
    828.2), so UI scale and screen resolution drop out.
  - **Absolute size, checked separately** (the relative check alone would pass a wrongly scaled window): p = physical
    screen height (`GetPhysicalScreenSize()`) / `UIParent:GetHeight()` pixels per UIParent unit. `/cql check` prints p
    and the window's 836 x 558 rectangle in screen pixels (its rect converted to UIParent units with its own scale,
    times p, measured from the screen's top-left); the user runs it and then takes the screenshot without moving the
    window, so the printed numbers are in the same image. The screenshot is read at its original size from the game's
    `Screenshots` folder (read only; if its size differs from `GetPhysicalScreenSize()`, its pixels are rescaled by
    that ratio first). Every anchor above must sit within 1 unit (p pixels) of the printed rectangle's origin + its
    mock position x p. A miss means an unexpected scale or offset, fixed before the relative comparison counts.
- Mock boxes outside the window (drawer, toast, tooltip) are converted from `.ui` coordinates (window at 10, 34).
- **Scale calibration.** The mock's frame art was cut from a screenshot of Kerzo's window, and Kerzo's own sizes hint
  that its window may not have been at scale 1 (its sort tab is 64 x 32 in its XML, 57.8 x 28.9 in the mock; its
  plus button 14 x 14 vs 14.4 x 13.9). So Layout stays in mock units and one function places everything: positions,
  sizes and font sizes x k, window scale 1 / k (k = 1 by default). k = Blizzard's native art size / the mock's
  (measured by `/cql check` on the NineSlice top bar, bottom edge and close button against the mock's 65.6, 9.4 and
  the close box). Whatever k is, the window stays 836 x 558 UIParent units on screen and nothing moves relative to
  anything else; k only makes Blizzard's art match the mock's size. (An earlier second factor c, for the overall
  size, is gone: 1:1 means exactly 836 x 558 units, which the absolute check above verifies.)
- Text: Friz `Fonts\FRIZQT__.TTF`, Morpheus `Fonts\MORPHEUS.TTF` (title 19, headings 16, drop cap); our own font
  objects at the mock's sizes; CSS `text-shadow 1px 1px 0 #000` = shadow offset (1, -1) black. Line heights from the
  CSS (`SetSpacing` = line box minus font size), tuned once against the screenshot.
- Single-line text never wraps and ellipsises (`SetWordWrap(false)` + width); widths come from Layout, so nothing
  overflows.

### 4.3 Window and frame art (spec §6; Kerzo `nucleo/inicio.xml`, `marco.lua` 1296-1424)
- `CreateFrame("Frame", "CleanQuestLogFrame", UIParent, "ButtonFrameTemplate")`, the template Kerzo uses: NineSlice
  bronze frame with the portrait ring, `Bg` = `UI-Background-Rock` tiled, `TopTileStreaks`, the close button. Its
  `Inset` is hidden. Title `SetTitle("Quest Log")`, gold (1, .82, 0).
- Book: own texture `Interface\QuestFrame\UI-QuestLog-BookIcon`, 64 x 64 at TOPLEFT (-6, 7), OVERLAY -1 (as Kerzo).
- Close button: the template's CloseButton with Kerzo's atlases (`UI-Panel-MinimizeButton-Up/Down/Highlight/
  Disabled`), placed by Kerzo's rule (`CalibrarCabeceraYCierre`) so its hit box is (812, 4.5) 21 x 21.
- **Draw order: the drawer is under an opaque window face** (the mock draws `.drawer` at z-index 1 under `.win`
  at 2, index.html 41 and 129, so only the tab shows when it is closed):
  - Face: a full-size, mouse-enabled frame over the window's 836 x 558 rectangle. Every region the template drew on
    the window frame itself (`Bg` rock, `TopTileStreaks`, anything else `GetRegions()` returns) is re-parented to
    it, with warm, shade and edges on top. It swallows clicks that hit no control (gutters included) and moves the
    window when pressed in the title strip, so nothing under it draws or takes input inside the window.
  - Levels, from the window's current level L by one function (`ApplyLevels`): the window frame itself L (draws
    nothing now); the drawer subtree L+1 to L+8, each descendant set explicitly to its parent's level + 1 (the
    drawer is at most 7 deep: drawer, body, inner panel, scroll frame, scroll child, row, row button), and pooled
    rows made later get their level from the same function when created; `Shadow` L+9 (the mock's shadow is part of
    `.win`, so it falls on the drawer's edge too); face L+10; NineSlice and gild L+11; every other child of the
    window L+12 and up: the template's own (TitleContainer with the title text, PortraitContainer, CloseButton; the
    Inset is hidden) and ours (a mouse-transparent chrome frame holding the book, knots and badge; panes, toolbar,
    XP bar, buttons). Only the window frame's own textures go to the face; a font string the template might
    put on the window frame itself moves to the chrome frame instead, so no text or control ends up under the face.
  - The window is `toplevel`. Because how a raise shifts explicitly levelled children isn't something we rely on,
    `ApplyLevels` runs at creation, on show, and on the 0.1 s ticker whenever L has changed.
- Calibration: the mock's frame art was cut from a screenshot of Kerzo's frame, so the template at 836 x 558 should
  land where the mock shows it. M1 ends with a 1:1 screenshot to confirm; any constant offset is fixed once in Layout.

### 4.4 Toolbar
- **All tab** (57.2, 38.3) 57.8 x 28.9: `Interface\QuestFrame\UI-QuestLogSortTab-Left/Middle/Right` 3-slice (Kerzo
  `registroMisiones.xml` 170-216), icon `UI-PlusButton-UP` / `UI-MinusButton-UP` 14.4 x 13.9 at x 9, "All" 12.5 gold;
  hover = `UI-PlusButton-Hilight` on ADD. The icon shows minus when every zone shown is open (search: when no
  zone is shut for the search).
- **Count pill**: `InsetFrameTemplate3` (Kerzo `marco.xml` 33), height 22.2, text 11.5 #efe9dc. Tidy on: right edge
  39.8 from the window's right, y 35.05, width = text + 2 x (7 + 4.4), gold "Quests" + " 37/40", then (badge off
  only) the ready icon 9.6 x 11.1 and the count in ice blue. Tidy off: (152.8, 35.6) 158.9 wide, "Quests 37/40 ·
  16 ready" (the ready part hidden when the badge is on).
- **Search box**: Blizzard `SearchBoxTemplate`, (124, 36.65) 170 x 19 with tidy, (321.7, 36.65) without; text Friz
  12 white, instructions "Search". Behaviour in 4.12.
- **Cog** (802.2, 32.8) 26.7 x 26.7: CleanQuestTracker's own `Media\Settings.tga` (the user's art, copied) on a dark
  slot; Kerzo's cog art is not shippable. Click opens the idea menu (4.10); tooltip "Settings / Clean Quest Log
  options".

### 4.5 List (`.list`, `.ls`, rowHTML 557, renderList 567, reveal 584)
- Pane (6.1, 66) 391.9 x 434, clipping. Fill #0d0b09, atlas `QuestLogBackground` 391.9 wide at its own aspect,
  anchored top; 1-unit inner line rgba(0,0,0,.8). Scroll area inset 4 / 2 / 4 / 0.
- **Virtual list**: about 25 pooled 18-unit row buttons over a row model from Logic; the offset is always a whole
  number of rows (wheel: 3 rows); a slim thumb (#6d5a38) at the right edge when it overflows.
- **Zone header**: padding 8, plus/minus 14.4 x 13.9 + 4, name #e4dfd2 12.5, count right (11, #8c8677, padding 12).
  Click toggles the zone (search: toggles it for this search only).
- **Quest row**: padding 24; ready icon slot 14.4 x 16.7 + 3.6 (always reserved); "[level] Title" 12.5 in the
  game's difficulty colour (`GetQuestDifficultyColor(level)`), width-limited so it ellipsises; the tracked check
  10 x 10 five units after the title's end; type icons (13 x 13, gap 3, after 8) pushed right; right column 11.5
  #9b9586 (ice when ready), rule from rowHTML: "+XP" if ready with XP; else "n/m" if exactly one goal with m > 1;
  else the tag word (or "Elite"), hidden when its icon shows it. Right text starts 10 after the title area (6 after
  icons). Title width = row width minus everything else, never negative.
- Selected row: `UI-QuestLogTitleHighlight` on ADD tinted with the difficulty colour (Kerzo
  `misionInteraccion.lua` 633-637).
- **reveal()**: after any selection, scroll so the selected row is visible; when moving down, the top is the
  smallest whole-row offset that shows it.
- Empty log: one row in the `.row.none` style, "Your quest log is empty"; no match: 'No quests match "x"'.

### 4.6 Page (`.page`, `.ps`, renderPage 593)
- Pane (406, 66) 422.2 x 434: atlas `QuestDetailsBackgrounds` stretched, 1-unit inner line rgba(0,0,0,.6). A scroll
  frame inset 0 / 2 / 8 / 0 with padding 13 / 14 / 16 / 17 holds a content frame; slim thumb rgba(64,36,8,.72). The
  content width is fixed at the mock's measured width (from the box extraction, with the scrollbar the mock shows),
  so wrapping does not jump when the page starts or stops scrolling. Scroll resets to the top on a new quest.
- Blocks stacked with CSS margin collapsing (positive margins: the larger; a negative one is added), done by a pure
  `Logic.Stack` so it can be tested:
  - Title (Morpheus 19, #140b03, wraps) + Read aloud button 14.4 (margin-top 3, gap 8), shown only when Spoken is
    loaded and has audio for the quest (CQT `Tracker\TrackerSpoken.lua` 68 pattern: `pcall(ui.BindPlayButton, ui,
    button, questID, title, origin)` with `ui = VoiceOver.QuestOverlayUI`, Spoken's own round "play" button as Kerzo
    draws it). Tooltip "Read aloud / Plays the quest text".
  - Chips (13, #3b2810, gaps 3 / 14, wrap): Ready to turn in (ready icon 12 x 13.9), Elite (elite icon 16 x 14.5),
    the tag (with its type icon when icons are on); or a 7-unit spacer when there are none.
  - Objective paragraph (14, #1e1206, line box 17.5); goals "n/m name" 13.5 (finished dimmed #6e5d43); "Turn in"
    label (#6e5434) + "NPC · zone x, y" (13, #2e1d0a; the first NPC, else the first object: user, 9 Dec 2026); chain link "Quest chain · step N of M ›" (13, #7c1d04,
    underline on hover; opens the drawer); "Description" heading + paragraphs; "Rewards" heading, "You will be able
    to choose one of these rewards:" + a 2-column grid (148.3 x 38.9, gaps 5 / 6) of reward buttons in Blizzard's
    `LargeItemButtonTemplate` style (icon + `UI-QuestItemNameFrame`, Kerzo `visorDetalle.xml` 128-160), item
    tooltips on hover; then "You will (also) receive:" and the XP plate (`Interface\Icons\XP_Icon` 39.4 x 38.9 +
    name-frame plate, min width 100, number 13 white). Fixed item rewards and money (not in the mock) use the same
    grid and plate.

### 4.7 XP bar (`.xpl`, `.xpb`, renderXP 617, xpTip 646)
- Labels (14, 502.5) 808 x 12, 11 #cfc6b0: left "Level 56  7,802 / 187,900" (level in gold); right "Ready to turn
  in  +N XP" (ice) plus " · level 57" when turning in levels up; middle "+N" (#eaf8fc) centred over the outline,
  clamped to [left label + 10 + w/2, 808 - right label - 10 - w/2], hidden when that range is empty.
- Bar (14, 516) 808 x 10, a pill: one mask texture (`XPBarMask`, the 808 x 10 pill drawn into 1024 x 16) clips
  the fills and ticks; background gradient #060504 -> #16110c; frame ring TGA (1 unit #6f5634 + 1 unit black .75,
  inset top shadow). Fills: purple 0..c, blue c..r, gradient TGAs (the mock's three stops). Edges clamped 5 from the
  ends unless 0 or full (Logic, as `cl()`); ticks every 80.8 (1 unit, black .45).
- Outline: 1-unit dashed #e8f6fb box 2.5 above and below the bar, x = s0 - 1, width max(4, s1 - s0 + 2); ready:
  s0..s1 is the quest's share at the end of the blue; not ready: past the blue with fill rgba(63,199,235,.24).
  Hidden when the selected quest has no XP.
- Tooltip (GameTooltip, `AddDoubleLine`, gold keys, white values, grey `.d` lines, colour swatches as `|T|t`
  escapes): exactly xpTip's lines and percentages (one decimal).
- Max level or `UnitXPMax` 0: no fills or outline, left label "Level 60", right label empty (no division by zero).

### 4.8 Drawer (`.drawer`, renderDrawer 667, setDrawer/syncDrawer 682)
- Child of the window in the drawer levels of 4.3 (all under the face), box (574, 70) 262 wide, slides +250 in
  0.25 s (ease out, OnUpdate tween). Its body (everything but the tab) is a frame of its own: when a closing slide
  ends, the body is hidden, so a closed drawer draws nothing and takes no clicks anywhere; only the tab, a sibling
  of the body, stays shown at the window's right edge. Opening shows the body under the face first, then slides it
  out.
- Box: rock texture tiled (warm/shade as the window), top and bottom strips and the right edge taken from the
  window's own NineSlice layout (`NineSliceUtil.GetLayout(frame.NineSlice.layoutType)`: BottomEdge +
  BottomRightCorner, flipped for the top; RightEdge), inner panel (padding 8 / 9 / 9 / 10, gradient #15120f ->
  #0c0a08, black inner line and soft inner shade), max height 404, scrolls beyond.
- Content: "Quest Chain" (13 gold) + "Step N of M" (11.5 #d6cfbf); "X XP across M steps" (11 #8d8779); a gold rule
  fading right; rows 18 high (12): "range. [level] Title" ellipsised, done #4cbc4c + green check, current white on
  `UI-QuestLogTitleHighlight` + arrow, next #efe9dc + "!", future #857f74 (+ ring with the path idea). Icons:
  `Interface\RaidFrame\ReadyCheck-Ready`, `Interface\ChatFrame\ChatFrameExpandArrow`,
  `Interface\GossipFrame\AvailableQuestIcon` (Kerzo's own uses), verified in game.
- One row expanded at a time (default next, else current; click toggles): "Zone · Level N", Starts / Ends NPC +
  "zone x, y" (Ends only when a different NPC; an object when a step has no NPC, `Logic.FirstPlace`: the user's
  choice on 9 Dec 2026, though the mock read NPCs only), "Reward N XP", objective clamped to 2 lines, "Show on map" (mini red
  button, 16 high, font 10.5).
- Show on map (**changed by the user, 9 Dec 2026, M3 in-game check**): opens the game's world map at the NPC's zone
  (`OpenWorldMap(uiMapID)`), with no waypoint, no TomTom and no route; "No map position for NPC" when it can't. Questie
  zone -> uiMapID through Questie's ZoneDB (Kerzo `puenteQuestie.lua` 1192-1216). *Deferred to a later milestone the
  user picks, not to be built unasked:* TomTom `AddWaypoint(uiMapID, x/100, y/100, {title})` when TomTom is loaded,
  else `C_Map.SetUserWaypoint` (+ `C_SuperTrack.SetSuperTrackedUserWaypoint(true)`) after
  `C_Map.CanSetUserWaypointOnMap`, and the mock's toast "Waypoint set: NPC, Zone x, y".
- Tab: 26 x 124 at the drawer's right edge (-2), 12 down; a vertical 3-slice from the sort-tab art rotated with
  SetTexCoord (the mock's `tab_v` is that tab turned); chevron 6 x 9 (flips when open); vertical text "Quest Chain
  3/6" (11.5 gold, count #e6e0d2) via `FontString:SetRotation` when the client has it, else a held Rotation
  animation; checked in M1. No chain: tab at 50% alpha, tooltip "Quest Chain / This quest is not part of a chain",
  drawer shut but `want` kept (Logic).

### 4.9 Buttons, popup, toast
- Red 3-slice (`UI\Art.lua`): atlases `128-RedButton-Left`, `_128-RedButton-Center`, `128-RedButton-Right`, with
  `-Pressed` and `-Disabled`, highlight `128-RedButton-Highlight` (ADD); cap width = height x atlas aspect (6.35 at
  19.4); text 12 gold, white on hover, grey #808080 disabled, 1 down when pressed. Fallback when an atlas is missing:
  `UIPanelButtonTemplate`, reported by `/cql check`.
- y 533.2, h 19.4: Abandon x 6.1 w 127.3; Track/Untrack x 138.4 w 127.3 (label follows the watch); Share x 270.7
  w 127.3; Close x 695 w 133.2. Abandon/Track/Share disabled with no quest selected. Abandon is also disabled in
  combat and while the game's own abandon confirmation is open (below).
- Abandon popup: `DialogBorderDarkTemplate` (Kerzo's confirm dialog), 320 wide, padding 16 / 16 / 14,
  'Abandon "Title"?' 13.5 white, Accept / Cancel red buttons 110 wide, gap 10. **Placed at the top centre of the
  screen**, where the game's own dialogs appear (UIParent, TOP, `L.pop.top` = 135 down, as StaticPopup1), at DIALOG
  strata and the window's scale; the user's choice after M5 (§2.5; the mock draws it at (258, 118) inside the
  window). Closed by Esc (before the drawer and the window) and when the log hides.
  - Opening it captures the questID and title; it never reads the selection again.
  - **Not in combat.** Kerzo, written for this client, refuses to abandon in combat (`interfaz\marco.lua`
    1967-1972 and 2031-2036, `nucleo\configuracion.lua` 295), so we do too: the Abandon button and the popup's
    Accept are greyed while `InCombatLockdown()` is true and come back on PLAYER_REGEN_ENABLED. No abandon call is
    ever made in combat.
  - **One abandon confirmation at a time.** `SetAbandonQuest()` replaces the game's pending abandon target, which a
    stock confirmation on screen would then act on. So **immediately before every `SetAbandonQuest()` call** (when
    our popup opens and on Accept), in the same handler with nothing in between, we test whether a stock abandon
    popup is shown: `StaticPopup_Visible("ABANDON_QUEST")` or `StaticPopup_Visible("ABANDON_QUEST_WITH_ITEMS")`
    (where `StaticPopup_Visible` is missing, the same test over `StaticPopup1..STATICPOPUP_NUMDIALOGS`: shown and
    `.which` one of those two). If one is, we make no call at all and close our popup, so the stock dialog keeps
    acting on its own quest. This synchronous test is the guard; greying our Abandon button while a stock popup is
    shown, and closing ours on the 0.1 s ticker when one appears, only keep the look honest. We only read
    Blizzard's popups, never show or hide them.
  - **Item-loss warning, as the stock dialog gives it.** Opening also does what `QuestMapQuestOptions_AbandonQuest`
    does before its popup, under select-read-restore: `C_QuestLog.SetSelectedQuest(id)`,
    `C_QuestLog.SetAbandonQuest()`, then reads the items. `C_QuestLog.GetAbandonQuestItems()` returns item IDs,
    turned into names with `C_Item.GetItemInfo` (else the global `GetAbandonQuestItems()`, which may return names
    or IDs), as Kerzo does (`marco.lua` 1986-2018). If there are items, the text is
    `format(ABANDON_QUEST_CONFIRM_WITH_ITEMS, title, names joined by ", ")`, as Kerzo builds it (`marco.lua`
    2028); the popup grows downward to fit (width stays 320). A name not yet cached fills in when the item loads
    (`Item:CreateFromItemID(id):ContinueOnItemLoad`), and **Accept stays greyed until the warning names every
    item**; an item that never gets a name keeps it greyed (Cancel still works, and the game's own log can still
    abandon). Without items the text is the mock's 'Abandon "Title"?' (`format(ABANDON_QUEST_CONFIRM, title)`,
    which reads the same). Each opening of the popup gets a new token; item-name callbacks carry it and do nothing
    once it no longer matches (the popup was closed, or reopened for another quest).
  - Accept rechecks that the quest is still in the log (`C_QuestLog.IsOnQuest`) and can be abandoned
    (`C_QuestLog.CanAbandonQuest` when the client has it); if not, the popup just closes. Then it remembers the
    visible quest order and calls the same sequence as Blizzard's own abandon flow
    (`QuestMapQuestOptions_AbandonQuest` + the ABANDON_QUEST popup's accept): `C_QuestLog.SetSelectedQuest(id)`,
    `C_QuestLog.SetAbandonQuest()`; then, as Kerzo does (`configuracion.lua` 313-318), only if
    `C_QuestLog.GetAbandonQuest()` now returns that questID, it reads the items again and, only if they are the
    same set the popup shows (compared by item ID, else by name), calls `C_QuestLog.AbandonQuest()`; then it
    restores the previous selection. A different staged ID closes the popup with no call. A changed item set means
    no call either: the warning is refreshed, Accept greys until every item is named, and the player has to press
    Accept again. We don't call `QuestMapQuestOptions_AbandonQuest` itself because it opens Blizzard's second
    confirmation.
  - Success is shown only when removal is confirmed: QUEST_REMOVED carrying that questID, or
    `C_QuestLog.IsOnQuest(questID)` returning false on a later QUEST_LOG_UPDATE (a membership check that doesn't
    depend on Blizzard's headers; M1 confirms it stays true for a quest under a collapsed header). A snapshot
    without the quest never counts as proof. Then the toast "Title abandoned." and the selection rule from Logic
    (next visible, else previous, else first visible, else first quest; computed from the order remembered at
    Accept). No confirmation within 5 s: no toast, selection unchanged (the game shows its own error if there is
    one).
  - If the popup's quest leaves the log while the popup is open (turned in, abandoned elsewhere: the same two
    signals), the popup closes.
- Toast: centred over the window, 27 above its top, Friz 15 gold, fades in 0.35 s, holds 2.6 s, fades out.

### 4.10 The 20 ideas: settings, live switching, cog menu
Every idea is a boolean in `CleanQuestLogDB.ideas`, default on. Switching one re-applies only what it touches; every
off state looks like the mock with that chip off. Recipes are the mock's two "How each idea works in game" tables.

| Idea | In game (on) | Off |
|---|---|---|
| spark | `Interface\CastingBar\UI-CastingBar-Spark` ADD, tinted #f6dcff, 12 x 24 centred on c, 7 above the bar; hidden at c = 0 | hidden |
| caps | `XPCap` TGA 19 x 18 at (-7, -4); right one mirrored by SetTexCoord | hidden |
| shimmer | One looping AnimationGroup (5.4 s): `XPStreak` (48 wide, ADD) translates through the blue fill inside a clipping frame over 0-40 % (in-out); `XPGlow` around the outline flashes 38 % -> 47 % -> 66 %. Restarted on every XP render; stopped while hidden. The only repeating motion. | none |
| light | Selected title white; hover band in the quest's colour (19 % -> 6 % -> 0) and brighter title; zone hover white; drawer row hover gold band; page fades in (alpha 0 -> 1, 4 units up, 0.24 s) on a new quest | hover = white 7 %, title keeps its colour, no fade |
| icons | Type icons in rows (dungeon, PvP, elite, chain), in chips, before the chain link; words hidden when iconed. Atlases from `QUEST_TAG_ATLAS` (dungeon, PvP, group for elite) where `C_Texture.GetAtlasInfo` finds them, else shipped TGAs; chain link is our TGA | words |
| rules | Under the title a 1-unit #6b4a22 line each side of a 22 x 7 knot TGA (title gets 9 below); after each heading a line to an end diamond (6 x 6) | none |
| dropcap | First paragraph's first letter: own Morpheus string in #7c1d04 spanning two lines; the two lines beside it are measured word by word with a hidden string of the body font and drawn as two single-line strings; the rest wraps full width | plain paragraph |
| burn | `PageBurn` vignette TGA, MOD blend, over the parchment under the text | none |
| path | Path pieces per drawer row: 2-unit stubs above/below each icon and down each expanded detail, green #3f9c3f where done, dotted #7d766a ahead (`PathDot`, tiled), `PathRing` for future rows; first/last stubs hidden as the CSS does | none |
| seal | `Seal` TGA 26 x 32 below the tab; desaturated x 0.8 with no chain; stamps in (scale 1.45 -> 1, alpha 0 -> 1, 0.22 s) when a chained quest is picked | hidden |
| trim | Three 1-unit rings outside each pane (black, #9a7a44, black .65); `CornerGuard` TGA at the page's four corners (one texture, flipped) | none |
| tidy | Pill moves beside the cog (4.4) | Kerzo's pill position |
| search | Search box shown | hidden and filter cleared |
| badge | Ready count on the portrait ring (38, 37.2) 17 x 17: circles from WHITE8X8 cut round with `TempPortraitAlphaMask` (dark centre with a vertical gradient, #b08a42 ring, #160e05 rim, soft shadow), `NumberFontNormalSmall`-style string 10.5 ice; pill drops its ready part | hidden |
| warm | Rock `SetVertexColor` #ffd4a0 (window and drawer) | white |
| shade | Rock `SetGradient("VERTICAL")`: top x 1.0, bottom x 0.55 (combined with warm); drawer rock x 0.8 | flat |
| edges | `StoneEdges` vignette TGA, MOD, over the stone area (1, 16) to (-1, -3) | none |
| gild | The window's NineSlice drawn again (same layout, own frame above it): every piece ADD, vertex colour #ffc56e at alpha .42 | hidden |
| knots | `TitleKnot` 44 x 8 at (338, 11.2) and (454, 11.2), the right one flipped | hidden |
| shadow | `Shadow` nine-slice under the window: box -3 / -4 / +3 / +9 from it, baked from the CSS shadows | hidden |

Cog menu: `MenuUtil.CreateContextMenu` (CQT uses it): title, "Inside the window" + 11 checkboxes, divider, "Frame and
toolbar" + 9 checkboxes, "Turn all on". Labels are the mock's chip names.

### 4.11 Data (spec §5)
- **Snapshot**: loop `C_QuestLog.GetNumQuestLogEntries()` / `GetInfo(i)`; headers are zones; skip hidden and task
  entries. Per quest: id, title, level, zone, ready (`C_QuestLog.IsComplete`, falling back to `ReadyForTurnIn`), xp
  (`GetQuestLogRewardXP(questID)`, else Questie's QuestXP module, as Kerzo `obtenerXpMision`), tag and elite
  (`C_QuestLog.GetQuestTagInfo`), goals (`C_QuestLog.GetQuestObjectives`: name = text minus its "n/m", have, need,
  finished), tracked (`C_QuestLog.GetQuestWatchType(id) ~= nil`). Max quests:
  `C_QuestLog.GetMaxNumQuestsCanAccept()` or `MAX_QUESTS`.
- **Keeping it current** (CQT quirk: `QUEST_WATCH_UPDATE` arrives before the log holds the new count): rebuild on
  QUEST_LOG_UPDATE, QUEST_WATCH_UPDATE, QUEST_WATCH_LIST_CHANGED, QUEST_ACCEPTED, QUEST_REMOVED, QUEST_TURNED_IN,
  UNIT_QUEST_LOG_CHANGED (player), coalesced to once per frame; QUEST_WATCH_UPDATE, QUEST_LOG_UPDATE and
  UNIT_QUEST_LOG_CHANGED also ask for a second rebuild 0.5 s later; and while the window is shown, a once-a-second
  signature check (quest IDs, completion, every objective's count) rebuilds when anything changed. Hidden: only marked
  dirty; rebuilt on show. A rebuild re-renders the list, page (keeping its scroll unless the quest changed), XP bar,
  drawer, pill and badge, so progress and the move to ready show while the page stays open.
- **Two in-game unknowns, settled in M1 before the list is built** (`/cql check` plus a manual test; M1 has no list
  yet, so the check reports on the snapshot itself):
  - Collapsed Blizzard headers: does `GetInfo` still list their quests? `/cql check <questID>` prints the snapshot's
    quest count next to the game's own (`select(2, C_QuestLog.GetNumQuestLogEntries())`), the ready XP total, and for
    that quest: found by the snapshot or not, `C_QuestLog.IsOnQuest`, `GetLogIndexForQuestID`, ready, and both XP
    readings. The user runs it on an unwatched ready quest, collapses that quest's zone header in the game's own log,
    and runs it again. Blizzard's header state is never changed by Clean Quest Log. If the quest goes missing, stop
    and ask the user (options: a brief expand-and-restore while reading, or a notice), since no other API lists
    unwatched quests. The quest's row, the zone and pill counts and `OpenQuest` with the header collapsed are
    checked in game in M2, once they exist.
  - Does `GetQuestLogRewardXP(questID)` read that quest, or the selected one? `/cql check` compares it, for two
    quests with different rewards, with the value read under select-read-restore. If it reads the selected quest,
    the snapshot uses select-read-restore for every quest.
- **Details for the selected quest only**, cached by questID: objective and description text
  (`GetQuestLogQuestText(logIndex)`), choices / fixed items / money (`GetNumQuestLogChoices`,
  `GetQuestLogChoiceInfo`, `GetNumQuestLogRewards`, `GetQuestLogRewardInfo`, `GetQuestLogRewardMoney`). Calls that
  need a selected quest are wrapped: remember `C_QuestLog.GetSelectedQuest()`, select ours, read, restore.
  - **No selection changes in combat.** Kerzo, written for this client, never changes Blizzard's selected quest in
    combat (`nucleo\configuracion.lua` 224 and 282), and neither do we: every `C_QuestLog.SetSelectedQuest` call
    (select-read-restore, abandon, Share's fallback) is skipped while `InCombatLockdown()` is true. In combat the
    page shows cached details plus everything that needs no selection (title, chips, goals, turn-in, chain); text
    and rewards not yet cached stay provisional and are read on PLAYER_REGEN_ENABLED. If M1 shows that
    `GetQuestLogRewardXP` reads the selected quest, XP in combat keeps the last value read out of combat, else
    Questie's QuestXP.
  - **Cache rules.** A read is either *final* (cached) or *provisional* (shown as far as it goes, never cached). It is
    final only when the reward data is **confirmed** loaded, every reward and choice item has a name and icon, and
    the read was made with the quest selected (so nothing skipped in combat is cached). Confirmed means
    `HaveQuestRewardData(questID)` is true or, where the client lacks that function, a successful
    QUEST_DATA_LOAD_RESULT for that quest after our `C_QuestLog.RequestLoadQuestByID(questID)`. Nothing else
    confirms it: no timeout, and a failed load result doesn't either. So an unconfirmed read, empty or not, stays
    provisional however long it takes: a reward arriving late fills in whenever it comes, and a genuinely
    rewardless quest becomes an empty final read once confirmed (where the client can't confirm at all, it stays
    provisional and is simply read again each time its page opens). A provisional read requests the data when its
    page opens (at most once per opening; item loads through `Item:ContinueOnItemLoad`) and is re-read, out of
    combat only, when its page opens again (a new selection or the window shown) and on QUEST_DATA_LOAD_RESULT,
    GET_ITEM_INFO_RECEIVED, a finished item load or PLAYER_REGEN_ENABLED; the page re-renders in place if it still
    shows that quest. Log rebuilds never trigger a re-read, so a read can't feed back into another. An entry is
    dropped on QUEST_REMOVED or QUEST_TURNED_IN for its quest and when the quest leaves the log; every entry is
    dropped on PLAYER_LEVEL_UP (rewards scale with level).
- **Questie** (`Data\Questie.lua`, everything in pcall; Questie missing or not ready = no turn-in line, no chain,
  tab off). **Changed 9 Dec 2026 at the user's request:** QuestieDB's public, versioned API first
  (`LibQuestieDB.RequireContract(5)`, then `LibQuestieDB.Quest / .Npc / .Object` `.Get(id, field)`; Questie itself
  reads through these), else Questie's internal `QuestieLoader:ImportModule("QuestieDB")` (`QueryQuestSingle`,
  `GetNPC`, `GetObject`). Fields: name, questLevel, requiredLevel, requiredRaces, startedBy, finishedBy,
  preQuestSingle, preQuestGroup, parentQuest, nextQuestInChain, childQuests, objectives; NPC / object name, zoneID
  and spawns for zone and first coordinates (Kerzo `obtenerInfoNpc` 141, `obtenerInfoObjeto` 203, `ObtenerInfoMision`
  444). Still internal (no public API): Questie's ZoneDB (zone -> uiMapID) and QuestXP. Re-render once when Questie
  reports ready.
- **Chain** (Kerzo `ObtenerCadenaCompletaMision` 753 as mirrored by the mock's `questdb.py` `chain()` 186-231, then
  `gen_data.py` `chain_rows()` 36-85): breadth-first walk (150-node cap) over pre/parent edges and next/child edges,
  with no completed-predecessor fallback (`questdb.py` 187 leaves Kerzo's out; see section 7); longest-path step
  numbers; drop steps the player's faction can't take: `requiredRaces` empty, or sharing a bit with the faction mask
  (Alliance 77, Horde 178, from `UnitFactionGroup("player")`; no filter for any other answer), as `gen_data.py`
  `alliance()` 17-23 does for Alliance; renumber steps densely; merge consecutive same-title steps into one row
  with a range "3-4" (level min-max, XP summed, start from the first, end from the last); current = the row holding
  the quest; done = rows ending before the current step; every other row is future, and the first future row in row
  order becomes next (`gen_data.py` 58-84; when two quests share a step, that row can come before the current one);
  total = highest step.
  Cached per quest until the log changes; a quest whose chain has one step after filtering has no chain.
- **Player**: `UnitLevel`, `UnitXP`, `UnitXPMax` on PLAYER_XP_UPDATE / PLAYER_LEVEL_UP; ready XP = sum over ready
  quests.

### 4.12 Input, integration, combat rules
- **L key**: a plain hidden button `CleanQuestLogToggleButton` (AnyDown + AnyUp) that toggles only on the half
  `ActionButtonUseKeyDown` picks; `SetOverrideBindingClick(owner, true, key, ...)` for each key of
  `GetBindingKey("TOGGLEQUESTLOG")` (Kerzo `atajos.lua` 86-109). Applied at PLAYER_LOGIN and on UPDATE_BINDINGS
  only when the keys changed (no loop), never in combat (deferred to PLAYER_REGEN_ENABLED). Its owner is a plain
  frame of its own, so L keeps working in combat and is never touched by the arrow keys' combat clearing.
- **Esc, without capturing the keyboard** (works in and out of combat): a hidden, empty frame
  `CleanQuestLogEscCatcher` is listed in `UISpecialFrames` and shown while the window is shown (the window itself is
  not listed). Esc runs the game's `CloseAllWindows`, which hides the catcher; its OnHide does one step (close the
  popup, else close the drawer, else hide the window) and, if the window is still open, shows the catcher again on
  the next frame so the next Esc does the next step. Hiding and showing our own unprotected frames is allowed in
  combat; Esc still stops a spell cast first, as the game does.
- **Arrow keys, only while the cursor is over the list and only out of combat, without capturing the keyboard**
  (the mock's arrows work once the list has focus, index.html 714-721; hovering is the game's nearest equivalent).
  No `EnableKeyboard` or `SetPropagateKeyboardInput` anywhere, so no key other than Up and Down ever reaches our
  code and movement keys can't be swallowed.
  - While the window is shown, a 0.1 s check of `list:IsMouseOver()` gives UP and DOWN override bindings when the
    cursor is over the list and `InCombatLockdown()` is false: `SetOverrideBindingClick(arrowOwner, true, "UP",
    "CleanQuestLogUpButton")` and the same for DOWN. Leaving the list, hiding the window, or PLAYER_REGEN_DISABLED
    while not yet locked down clears them (`ClearOverrideBindings(arrowOwner)`). The two buttons are plain hidden
    buttons that move the selection one visible row, with the same once-per-press rule as the L key.
  - **Combat clearing that doesn't depend on event order**: `arrowOwner` is a `SecureHandlerStateTemplate` frame
    with `RegisterStateDriver(arrowOwner, "combat", "[combat]combat;peace")` and an `_onstate-combat` snippet that
    runs `self:ClearBindings()` when the state becomes "combat". That runs in the restricted environment, which may
    change bindings after lockdown has started, so whichever comes first (PLAYER_REGEN_DISABLED or lockdown), the
    arrows go back to the game within one state-driver update (at most 0.2 s). The same owner, driver and snippet
    clear a hover-only binding in ForeverFishing, installed in this client (`Journal.lua` 34-51,
    `FishingControls.lua` 1019-1026).
  - After combat (PLAYER_REGEN_ENABLED) the next check rebinds if the cursor is still over the list.
- **Search** (727): filter by title or zone, case-insensitive; every zone with a match opens; shutting one during a
  search lasts for that search (`qShut`); the player's own open zones return when cleared. × clears and keeps focus;
  Esc clears, a second Esc leaves the box (OnEscapePressed). An edit box with focus swallows keys, so typing "l"
  never toggles the window. The list scrolls to the top on every search change and reveals the selection when
  cleared.
- **Public API**: `CleanQuestLog.OpenQuest(questID) -> boolean` (true only when the quest is in the log and is now
  selected and shown: opens the window, clears a search that hides it, opens its zone, selects, reveals) and
  `CleanQuestLog.Toggle()`. Slash `/cql` toggles; `/cql check` prints the in-game self-check (atlases, APIs, fonts,
  Questie/Spoken/TomTom, rotation support, measured boxes vs Layout, the absolute-size numbers of 4.2, and every API
  and global string 4.9 and 4.11 name); `/cql check <questID>` adds the membership report of 4.11.
- **Track / Share**: `C_QuestLog.AddQuestWatch` / `RemoveQuestWatch`; Share via `QuestUtil.ShareQuest` or
  `SetSelectedQuest` + `QuestLogPushQuest`, enabled when `IsInGroup()` and `C_QuestLog.IsPushableQuest(id)`
  (GROUP_ROSTER_UPDATE refreshes it), and greyed in combat (either path may change the selection, 4.11).
- **Kerzo loaded** (`C_AddOns.IsAddOnLoaded("Kerzo Classic Quest Log")`): one chat line per session.
- **Taint**: no hooks or replaced methods on Blizzard frames (QuestLogFrame, WorldMapFrame, the micro button,
  QuestMapFrame_OpenToQuestDetails), no UIPanel registration, no protected calls in combat. Our frame is not
  protected, so opening, browsing, tracking and the Esc steps work in combat; nothing changes Blizzard's selected
  quest in combat, so abandoning and sharing wait until combat ends and uncached text and rewards fill in then
  (4.9, 4.11). The one secure frame is `arrowOwner`, a bare binding owner that draws nothing and is only changed
  out of combat (its snippet runs in combat by design).

### 4.13 Saved variables
- `CleanQuestLogDB` (account): `schema = 1`, `ideas = { 20 booleans }`, `point` (frame position). Unknown or missing
  keys fall back to defaults; a new idea defaults on.
- `CleanQuestLogCharDB` (character): `closed = { [zoneName] = true }` (so new zones start open, as the mock opens
  every zone holding a real quest, and in game every quest is real), `selected` (last quest), `drawerWant`. Blizzard's
  header state is never touched.

### 4.14 Shipped art (`Media\`, generated by `tools\make_art.py`, all 32-bit TGA, bottom-up, descriptor 8)
Drawn from the mock's own definitions: the `--a-*` SVGs (`--a-cap`, `--a-knot`, `--a-end`, `--a-seal`,
`--a-corner`, `--a-gknot`, `--a-link`, `--a-ring`, the tracked check, the tab chevron) are rasterised at 4x in the
local Browser pane (canvas) and converted; gradients, vignettes, mask and shadow are computed from the CSS formulas
with numpy (MOD textures bake `1 - a + a x colour` so multiply matches CSS). Files: XPCap, XPStreak, XPGlow, XPPurple,
XPBlue, XPBarMask, XPBarFrame, Dash, RuleKnot, RuleEnd, PageBurn, StoneEdges, PathDot, PathRing, Seal, CornerGuard,
TitleKnot, Shadow, ChainLink, TrackedCheck, Chevron, SwatchDash, Cog (CQT's Settings.tga), plus DungeonIcon /
PvPIcon / EliteIcon fallbacks only if the atlases are missing. Colour art stays coloured; single-colour art is white
for tinting (CQT quirks).

## 5. Milestones
- **M0 Scaffold**: `git init`; TOC, Core, Layout, Logic stubs; copy CQT's `tools/luacheck.py` and `tools/img.py`
  (the user's own tools) into `tools/` (the mock's generator, `gen_data.py` and `questdb.py`, is already in
  `tools/reference/`); write the test harness (`tests/wow.lua` stand-in API modelled on CQT's, `tests/run.lua`
  loading files in TOC order, `tools/runtests.py` via lupa); box extraction -> `tools/mock-boxes.json`; chain
  fixtures (6.2); art generator -> every TGA.
- **M1 Window shell and the in-game unknowns**: frame art, panes, toolbar, XP bar, buttons, drawer box and tab, all
  at Layout boxes with live counts; the snapshot (4.11) behind the counts; `/cql check` and `/cql check <questID>`
  (atlases, APIs, fonts, rotation, the two unknowns of 4.11, the scale measurements of 4.2). **Ask before the first
  copy** to `D:\World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\`; the user restarts the game, runs
  `/cql check`, runs `/cql check <questID>` on an unwatched ready quest before and after collapsing its header, and
  takes a screenshot with the game's own screenshot key (saved at full size in `Screenshots`). Calibrate k; run the
  absolute-size check (4.2); settle the two unknowns (asking the user if headers hide quests) before M2.
- **M2 Behaviour**: list, page, XP, selection, search, All, Track, Share, Abandon, toast, tooltips, L/Esc/arrows,
  OpenQuest. In-game step for this milestone: with that header still collapsed, the quest's row, the zone and pill
  counts, and `OpenQuest` on it.
- **M3 Questie and Spoken**: turn-in line, chain drawer with rows, details, path, seal, Show on map; Read aloud.
- **M4 Ideas**: all 20 switches with their off states and the cog menu.
- **M5 Proof**: section 6 checks; Codex inspects the code (at most 2 rounds); copy changed files; the user walks the
  in-game checklist.

## 6. Proof checks (exact)
1. `python tools\check_lua.py` on every Lua file: CQT's `luacheck.py` structure check (balanced blocks and
   brackets), plus a **scope-aware** global check. CQT's free-name list treats a local anywhere in a file as
   declared everywhere in it, so instead each file is compiled with lupa's Lua 5.1 and its bytecode
   (`string.dump`, every nested function) is read for GETGLOBAL and SETGLOBAL instructions: the compiler's own
   scoping decides what is global. Any global read not in `tools\globals.txt` (the WoW API names and our own
   globals) and any global write other than our declared ones (`CleanQuestLog`, `CleanQuestLogDB`,
   `CleanQuestLogCharDB`, `SLASH_CLEANQUESTLOG1`) fails the check (exit 1). The check is itself tested on a file
   whose stray global shares its name with a local elsewhere in the same file.
2. `python tools\runtests.py` (lupa's Lua 5.1): all suites pass. Each suite is shown to fail once by breaking its
   rule on purpose (logged).
   - snapshot: grouping, ready, counts, ready XP, tag/elite, goal-text parsing; the `/cql check <questID>`
     membership report (found or not, `IsOnQuest`, counts) with the stub's header collapsed and expanded.
   - live: QUEST_WATCH_UPDATE before the count changes, then the 0.5 s follow-up shows the new count; the watchdog
     catches a change with no event; a quest turning ready updates its row icon, right column, page chips, XP blue
     and badge while the page stays open.
   - list: search, qShut, All in both modes, counts, empty and no-match rows, closed zones per character.
   - select: Up/Down, reveal offsets in whole rows, OpenQuest true/false, a search cleared when it hides the quest.
   - abandon: the popup keeps its own quest; Accept rechecks; no toast or move until QUEST_REMOVED for that ID or
     `IsOnQuest` false; a snapshot without the quest while `IsOnQuest` is still true (a hidden header) gives no
     toast and no move; next / previous / first visible / first quest; the 5 s no-confirmation case; the popup
     closes when its quest leaves the log; with `C_QuestLog.GetAbandonQuestItems` returning item IDs (and the
     global form returning names) the text is `ABANDON_QUEST_CONFIRM_WITH_ITEMS` with title then names, an uncached
     name fills in on load, Accept is greyed until every item has a name (and stays greyed for one that never
     does), and the selection is restored after reading; Abandon and Accept greyed in combat and no abandon call
     made there; a staged ID other than ours (`GetAbandonQuest`) means no `AbandonQuest` call. One confirmation at
     a time, with the stub recording every `SetAbandonQuest` and the staged ID: (a) stock popup open for A, our
     Abandon pressed for B: no call, A stays staged; (b) ours open for B, then the stock popup opens for A
     (re-staging A) and our Accept is pressed in the same frame, before any ticker run: no `SetAbandonQuest`, no
     `AbandonQuest`, A stays staged, ours closes; (c) the same with `StaticPopup_Visible` removed (frame-scan
     fallback); (d) the stock popup opened and cancelled before our Accept: ours stages B and abandons B. Stale
     warnings: (e) the item set changes between opening and Accept: no `AbandonQuest`, the warning is refreshed,
     and a second Accept abandons; (f) popup opened for A and cancelled, popup opened for B, then A's pending
     item-name callback fires: B's text and Accept state are untouched. Placement: on UIParent, TOP 0 -135 (times
     k), DIALOG strata, the window's scale; closed when the log hides.
   - details: with `HaveQuestRewardData` present and with it removed: a delayed reward (first read empty, then
     QUEST_DATA_LOAD_RESULT brings it) stays provisional, isn't cached, and fills in while the page stays open; a
     failed load result keeps the read provisional, and a later reopen re-reads and shows the reward; a reward that
     arrives long after the first read (well past any timeout) still fills in; a genuinely rewardless quest becomes an
     empty final read only on confirmation, with no further requests; with neither API, an empty read stays
     provisional and is re-read once per page opening, never in a loop from rebuilds; an item without a name keeps the
     read provisional until GET_ITEM_INFO_RECEIVED; entries dropped on QUEST_REMOVED, QUEST_TURNED_IN and leaving the
     log, all of them on PLAYER_LEVEL_UP; select-read-restore leaves the selection as it was. Combat: the stub errors
     on `SetSelectedQuest` while locked down; a quest first opened in combat shows title, chips, goals, turn-in and
     chain, caches nothing, and gets its text and rewards on PLAYER_REGEN_ENABLED; a cached quest shows everything in
     combat; Share and Abandon are greyed.
   - xp: clamps, outline for ready and not, min width 4, middle label clamp and hide, level-up suffix, tooltip
     numbers, max level.
   - chain: exact rows, `current` and `total` for every chained quest in the approved `data.js` (range, title,
     level and levelHi, summed XP, state, count), built by our Lua from `tests\fixtures\chains.lua`; that fixture is
     the QuestieDB graph for those quests (pre/next/child/parent links, races, names, levels, XP), dumped by
     `tools\make_chain_fixtures.py` with the mock's own `questdb.py` from the installed QuestieDB (read only). Also
     the default open step and the total XP. Run as an Alliance player, as the mock was generated; one separate test
     checks that the Horde mask drops an Alliance-only step and that an unknown faction filters nothing. A
     synthetic same-step branch fixture (a sibling on the current quest's step, ordered before it) checks that the
     sibling is marked next, exactly as `gen_data.py` 82-84 would.
   - drawer: want/sync, tab text. Draw order and input (the stub keeps frame levels, shown state, mouse enabling
     and anchors): after `ApplyLevels` every frame in the drawer subtree is below the face, the face is shown,
     mouse-enabled and anchored to the window's full rectangle, and every region the window frame drew at creation
     now belongs to the face; after a closing slide the body is hidden and only the tab is shown, sitting at the
     window's right edge (x 834 in window units, 24 of its 26 units outside); after a simulated raise (L changes)
     the next ticker run restores all of this.
   - stack: CSS margin collapsing.
   - keys: toggle on the right half; L bindings deferred in combat and kept through it; the Esc catcher's order
     (popup, drawer, window) in and out of combat; arrows bound only while over the list, out of combat and shown;
     `EnableKeyboard` and `SetPropagateKeyboardInput` never called. The stub errors on any binding call while locked
     down and models the secure state driver (it runs `_onstate-combat` with the restricted handle's
     `ClearBindings`). "Arrow pressed, then combat" runs in **both orders**: PLAYER_REGEN_DISABLED before lockdown
     (our handler clears) and lockdown before the event (our handler skips, the snippet clears); in both, UP and
     DOWN are unbound within one driver update and the L key still toggles.
   - layout: Layout vs `mock-boxes.json` to 0.5 units, with the zone state saved in that file; any k leaves the window
     836 x 558 UIParent units and relative positions unchanged.
3. TOC check: every Lua file listed and present, Interface 16001, saved-variable names, OptionalDeps.
4. `python tools\make_art.py --check`: every TGA present, 32-bit, descriptor 8, expected size, regenerates
   byte-identical.
5. Codex code inspection (read-only), at most 2 rounds, approved.
6. In game (the user): `/cql check` all pass; the side-by-side screenshot (A1, procedure in 4.2); the checklist of
   spec §4 behaviours and A4 edge cases, including: the collapsed-header report (M1) and the row, counts and
   `OpenQuest` with that header collapsed (M2); an objective ticking up and a quest turning ready while its page is
   open; Esc with the popup and the drawer open, in and out of combat; Down over the list (selection moves, the
   character doesn't), then W at once (the character moves), then pulling a mob with the cursor still over the list
   and moving with Up and Down; abandoning while filtered, abandoning a quest that can't be abandoned, Abandon greyed
   in combat, the game's own abandon confirmation open for quest A while ours stays greyed for every quest (then
   Cancel there; nothing is abandoned in this test); if the user has one, abandoning a quest that carries a quest item
   (our warning vs the stock dialog's); a quest's rewards appearing on its open page after a fresh login; a quest
   never opened before, opened in combat: text and rewards appear when combat ends; with the drawer closed, clicks in
   the gutter between the panes and in the strip right of the page do nothing and no drawer art shows there, and the
   tab outside the right edge opens it; the absolute-size check (4.2) from the original screenshot; `scriptErrors 1`
   and `taintLog 1` clean after opening the map, combat and abandoning.

## 7. Non-goals (v1)
- No hooks on Blizzard's quest log, world map, micro button or quest links: L, `/cql` and `OpenQuest` open the
  window; everything else opens the game's map as today.
- No resizing; no Kerzo features outside the mock (world quests, party progress, campaigns, nameplates, alts).
- No completed-predecessor fallback in the chain walk (Kerzo adds completed quests whose `nextQuestInChain` points
  at a quest with no pre-links; the approved mock was generated without it). If chains look short in game, adding
  it is a later change with its own tests, kept apart from the mock-parity suite.
- No settings window (cog menu only); English text only; no gamepad.
- No Kerzo art or code; no commits, pushes or GitHub repo unless the user asks.

## 8. Risks and mitigations
- R1 Frame art vs mock box offset or scale: Layout is the only source of positions; k (4.2) and one offset are
  calibrated from `/cql check` and the M1 screenshot; the absolute-size check pins the window at 836 x 558 units.
- R17 Changing Blizzard's selected quest in combat could taint the game's quest UI: never done in combat (4.11);
  the stub errors on it, and `taintLog 1` is checked after combat.
- R16 The drawer showing through or catching clicks inside the window: it sits under an opaque, mouse-enabled face
  at every level, and a closed drawer's body is hidden (4.3, 4.8).
- R2 Font metrics differ from the browser (wraps, line heights): fixed widths from the mock, spacing tuned once on the
  screenshot; single lines ellipsise.
- R3 Vertical tab text needs rotation: SetRotation if present, else a held Rotation animation; `/cql check` reports.
- R4 Keyboard and combat: nothing captures the keyboard. Esc uses the catcher in `UISpecialFrames`; arrows are
  override bindings that exist only over the list and out of combat, and a secure state driver clears them in the
  restricted environment however combat begins (4.12); test suite "keys" (both event orders) and the in-game
  combat step.
- R5 Reading text and rewards changes Blizzard's selected quest: always restored.
- R6 Questie missing, slow to load, or a different version: every call pcall'd, features degrade, re-render on ready.
- R7 An atlas or API missing in this client: fallbacks (Blizzard texture or shipped TGA), `/cql check` lists them.
- R8 QUEST_LOG_UPDATE bursts: coalesced, rebuilt only when shown; chain cached per quest; walk capped at 150 nodes.
- R9 Kerzo loaded too: one notice; both still work; L follows the last override.
- R10 Collapsed Blizzard headers might hide quests from `GetInfo`: settled in M1 by the membership report; if they
  do, the user chooses the fix before M2. Headers are never changed without that decision. Abandon never relies on
  the snapshot, so a hidden quest can't be reported abandoned.
- R12 Progress arriving before the log updates: second rebuild after 0.5 s plus the one-second signature check.
- R13 Abandon fails or the server is slow: success only on confirmed removal (QUEST_REMOVED for the ID or
  `IsOnQuest` false); 5 s timeout leaves everything as is. Item loss is warned as the stock dialog and Kerzo warn.
  Abandon is off in combat and while a stock abandon confirmation is open, and Accept checks the staged ID, so
  neither dialog can act on the other's quest.
- R15 Reward data not loaded on first open: incomplete details are never cached and fill in on the load events.
- R14 This client has secret values (ForeverFishing guards reads with `issecretvalue`). None of our reads is known
  to be secret, but every number from the game passes one `Public(v)` guard before arithmetic; a secret value skips
  that update (the previous value stays) instead of raising an error.
- R11 The shimmer is a repeating motion and the user dislikes looping glints: it is the approved exception, runs only
  while the window is shown, and can be switched off from the cog.

## 9. Assumptions ledger
| # | Assumption | Source | Checked by |
|---|---|---|---|
| 1 | Retail-style APIs exist: C_QuestLog.*, MenuUtil, NineSliceUtil, SearchBoxTemplate, ButtonFrameTemplate, InsetFrameTemplate3, DialogBorderDarkTemplate, LargeItemButtonTemplate parts | CQT `Tracker.lua` 786-830, 455-480; Kerzo `inicio.xml` 3, `marco.lua` 992-1006, `marco.xml` 33, `ventanaModal.xml` 3, `visorDetalle.xml` 128-160 | `/cql check` |
| 2 | The mock's frame art is ButtonFrameTemplate at 836 x 558 | spec §2, §6; Kerzo `marco.lua` 1296-1323 | M1 screenshot |
| 3 | Red button atlases `128-RedButton-*` exist | spec §6; hand-over (Questie builds them) | `/cql check` |
| 4 | `QUEST_TAG_ATLAS` and `questlog-questtypeicon-*` atlases exist; the mock's ready "?" is QUEST_TAG_ATLAS.COMPLETED and its elite icon the group icon | Kerzo `emblemas.lua`; mock note "elite is the real group icon" | `/cql check` |
| 5 | List art: QuestLogBackground, UI-QuestLogTitleHighlight, UI-PlusButton/MinusButton, UI-QuestLogSortTab-* | Kerzo `marco.lua` 1413, `registroMisiones.xml` 18-216, `misionInteraccion.lua` 633 | screenshot |
| 6 | Page art: QuestDetailsBackgrounds, UI-QuestItemNameFrame, XP_Icon | Kerzo `marco.lua` 1420, `visorDetalle.xml` 140 | screenshot |
| 7 | Watch, share, abandon calls as above | CQT `Tracker.lua` 131-138, 455-480, `TrackerWatch.lua` | in game |
| 8 | QuestieDB fields and module names as Kerzo uses them | Kerzo `puenteQuestie.lua` 16-41, 141-203, 331-365, 687-929 | in game, chain on 6184 / 3509 |
| 9 | Chain rows follow `gen_data.py`: faction mask, not race; no completed-predecessor fallback | `gen_data.py` 17-23, 36-85; `questdb.py` 187 | offline tests |
| 10 | L override on TOGGLEQUESTLOG keys works with a plain button | Kerzo `atajos.lua` 86-109 (secure button there) | in game |
| 11 | Spoken binding through VoiceOver.QuestOverlayUI | CQT `TrackerSpoken.lua`; Kerzo `puenteSpoken.lua` | in game |
| 12 | TomTom / user waypoint calls (deferred: Show on map only opens the world map, see 4.8) | Kerzo `puenteTomTom.lua` 173-219 | in game |
| 13 | 1 unit = 1 mock px; the user sees 1 unit ~ 1.2 px | spec §2 | screenshot |
| 14 | Fonts\FRIZQT__.TTF and Fonts\MORPHEUS.TTF exist | spec §2 | `/cql check` |
| 15 | Text and reward getters need the quest selected | spec §5 | in game |
| 16 | Override bindings can't be changed by add-on code in combat, but a `SecureHandlerStateTemplate` owner's `_onstate-combat` snippet can run `self:ClearBindings()` then; no assumption about PLAYER_REGEN_DISABLED vs lockdown order | ForeverFishing (installed here) `Journal.lua` 34-51, `FishingControls.lua` 1019-1026 | keys suite (both orders); in-game combat step |
| 17 | `CloseAllWindows` hides frames listed in `UISpecialFrames` when Esc is pressed, also in combat | Blizzard Esc handling; CQT and Kerzo (`controlador.lua` 937-942) list frames there | keys suite; in-game Esc step |
| 18 | The mock's chain rows are `gen_data.py`'s `chain_rows()` output; its `questdb.py` reads the installed QuestieDB_Forever | `tools/reference/gen_data.py` 36-85 and `questdb.py` 186-231 (copied from the mock session's scratchpad before round 2) | chain suite vs `data.js` |
| 19 | Kerzo's window in the screenshot may not be at scale 1 | Kerzo sort tab 64 x 32 (`registroMisiones.xml` 164) vs the mock's 57.8 x 28.9 | `/cql check` + screenshot (4.2) |
| 20 | `C_QuestLog.IsOnQuest` and the game's quest count (`GetNumQuestLogEntries`, second value) don't depend on header collapse | Blizzard API (retail) | `/cql check <questID>` in M1 |
| 21 | After `SetAbandonQuest()`, `C_QuestLog.GetAbandonQuestItems()` gives item IDs (the global form names or IDs) and `GetAbandonQuest()` the staged ID; the warning is `ABANDON_QUEST_CONFIRM_WITH_ITEMS` with (title, names) | Kerzo `interfaz\marco.lua` 1986-2028, `nucleo\configuracion.lua` 307-326; Blizzard `QuestMapQuestOptions_AbandonQuest` | `/cql check` (names exist); abandon suite; in-game item step |
| 22 | The mock opens zones holding a non-sample quest at start and the drawer 700 ms after load | index.html 545, 925; `data.js` line 1 ("sample: true marks fill") | extraction script |
| 23 | Abandoning from add-on code in combat is unsafe in this client | Kerzo refuses it (`marco.lua` 1967-1972, 2031-2036; `configuracion.lua` 295) | we never try; in-game greyed step |
| 24 | `StaticPopup_Visible(which)` reports the stock abandon popups (else the scan over `StaticPopup1..STATICPOPUP_NUMDIALOGS`: shown and `.which`); reading either doesn't taint | Blizzard StaticPopup API | `/cql check` (which one is used); abandon suite cases (a)-(d); in-game step |
| 25 | `HaveQuestRewardData`, `C_QuestLog.RequestLoadQuestByID` and QUEST_DATA_LOAD_RESULT exist, but the cache rules hold with any of them missing | Blizzard API (retail); Kerzo uses the last two (`paneles\weeklyTracker.lua`) | `/cql check`; details suite (present and removed); in-game rewards step |
| 26 | Pixels per UIParent unit = physical screen height (`GetPhysicalScreenSize`) / `UIParent:GetHeight()` | Blizzard UI coordinate rule; CQT reads `GetPhysicalScreenSize` (`Tracker\Tracker.lua`) | absolute-size check (4.2) |
| 27 | Our own frames can be given explicit levels (a child below a sibling's level) and a template's regions can be re-parented to another of our frames; how a toplevel raise re-levels such children isn't relied on | WoW frame API; `ApplyLevels` re-runs when L changes | drawer suite; in-game gutter and tab step |
| 28 | Changing Blizzard's selected quest in combat is to be avoided in this client | Kerzo skips it in combat (`nucleo\configuracion.lua` 224, 282) | details suite (stub errors in lockdown); in-game combat step |

## 10. Codex review history
### Round 1 (9 Dec 2026): "Verdict: Go with changes"
1. **Abandon**: verify the lower-level calls; capture the quest ID when the popup opens; recheck on Accept; show
   success and move the selection only after removal is confirmed; test a quest disappearing while the popup is open.
   **Accepted** (4.9): ID captured at open; Accept rechecks presence and `CanAbandonQuest`; the call sequence is
   Blizzard's own flow (and `/cql check` confirms the three functions exist); toast and selection wait for
   QUEST_REMOVED or a snapshot without the quest, 5 s timeout; the popup closes if its quest leaves; "abandon" suite.
   (The snapshot signal was replaced by `IsOnQuest` in round 2, item 3.)
2. **Combat input**: resetting `SetPropagateKeyboardInput` on PLAYER_REGEN_DISABLED conflicts with "never in combat",
   and the one-frame reset can cross into combat; test combat right after a consumed arrow; test Esc order.
   **Accepted, redesigned** (4.12): Esc no longer captures the keyboard (catcher frame in `UISpecialFrames`, works in
   combat). Arrows are captured only over the list and out of combat; the one-frame reset is gone; the
   PLAYER_REGEN_DISABLED reset stays because that event runs before lockdown (the established pattern; DialogKey in
   this client does exactly this) and it also disables keyboard input, so nothing can be swallowed in combat. The stub
   models the event-then-lockdown order; in-game step added. (Arrow part superseded in round 2, item 1.)
3. **Snapshot completeness**: indices plus watches can't recover unwatched quests under collapsed headers; move the
   check to M1; test a collapsed header with an unwatched ready quest (row, count, XP, OpenQuest); check that the XP
   getter reads the given quest. **Accepted** (4.11, M1): the weak fallback is removed; the test runs in M1; if
   headers hide quests the user decides the fix before M2; `/cql check` compares `GetQuestLogRewardXP(questID)` with
   select-read-restore for two quests and switches method if they differ.
4. **Live updates**: QUEST_WATCH_UPDATE arrives before counts settle; add a delayed refresh; test progress and the
   move to ready with the page open. **Accepted** (4.11): QUEST_WATCH_UPDATE added, a 0.5 s second rebuild, a
   one-second signature check while shown (as CQT's watchdog), re-render keeps the page; "live" suite and in-game step.
5. **Proof checks**: `gen_data.py` isn't in the workspace, so use `data.js` chain rows as exact expected outputs; the
   copied `luacheck.py` only lists free names and never fails on them. **Accepted** (6.1, 6.2): the chain suite
   compares our rows with every chained quest in `data.js` exactly, from a QuestieDB fixture dumped with the mock's
   own `questdb.py` (both scripts copied into `tools/reference/` so the workspace has them); a new `check_lua.py`
   fails on any free name not in `tools/globals.txt`.

Also changed by Claude in round 2 (not from the review): the scale calibration in 4.2 (k and c), after finding that
Kerzo's own XML sizes suggest its window wasn't at scale 1 in the screenshot the mock was cut from.

### Round 2 (9 Dec 2026): "Verdict: Go with changes"
1. **The combat test assumes its result**: the stub runs PLAYER_REGEN_DISABLED before lockdown by construction;
   test both orders, check on Forever that movement keys work right after the list consumes an arrow, and redesign
   before M2 if cleanup needs a protected call after lockdown. **Accepted, redesigned** (4.12): no keyboard capture
   at all. Arrows are override bindings that exist only over the list and out of combat; a
   `SecureHandlerStateTemplate` owner with a combat state driver clears them in the restricted environment, so
   nothing depends on which comes first (pattern already used in this client by ForeverFishing). Other keys never
   reach our code. Keys suite runs both orders; in-game step: Down over the list, then W, then combat with Up/Down.
2. **M1 depends on M2 features**: the collapsed-header test asked for a row and `OpenQuest` before they exist.
   **Accepted** (4.11, M1, M2): M1's `/cql check <questID>` reports the snapshot's count against the game's,
   the ready XP, and whether that quest is found, with `IsOnQuest` and its log index, before and after collapsing
   its header; the row, counts and `OpenQuest` with the header collapsed move to M2's in-game step.
3. **Snapshot absence isn't proof of abandonment; keep the stock item-loss warning.** **Accepted** (4.9): removal
   is confirmed only by QUEST_REMOVED for the ID or `IsOnQuest` false (Accept's recheck uses `IsOnQuest` too); the
   popup reads `GetAbandonQuestItems()` the way the stock flow does and shows the stock warning text when items
   would be destroyed; abandon suite covers both.
4. **The chain differs from its reference**: `gen_data.py` filters by the Alliance faction mask, not the player's
   race; `questdb.py` omits the completed-predecessor fallback. **Accepted** (4.11, section 7): faction mask from
   `UnitFactionGroup` (77 / 178); no fallback in v1 (a non-goal, to be added later with its own tests if wanted);
   the parity suite runs as Alliance, a separate test covers Horde and an unknown faction.
5. **Screenshot baseline**: the mock opens only zones with non-sample quests and the drawer after 700 ms; match the
   zone state, wait for fonts and the drawer, normalise zoom. **Accepted** (4.2 "Comparison procedure", A1): states
   are set explicitly after `document.fonts.ready` and the drawer's `transitionend`; the zone state is saved with the
   boxes and reused by the layout test; units come from `.win`'s width, so zoom and pixel ratio drop out; in game
   only the static boxes plus the first row and row pitch are compared, measured by the window's width.

Also changed by Claude in round 3 (not from the review): R14 (secret values are guarded before arithmetic), after
seeing ForeverFishing guard its reads with `issecretvalue` in this client.

### Round 3 (9 Dec 2026): "Verdict: Go with changes"
1. **Opening our popup changes Blizzard's pending abandon target**: with the stock confirmation open for A, opening
   and cancelling ours for B leaves the stock dialog acting on B. Simplest fix: one confirmation at a time.
   **Accepted** (4.9): our Abandon is greyed while `StaticPopup_Visible` reports either stock abandon popup, and
   ours closes if one appears while it is open; we only read Blizzard's popups. Abandon suite has Codex's case;
   in-game step added.
2. **The mock extractor can hang**: 92069 and 2741 have no chain, so `setDrawer(true)` leaves the drawer closed and
   no `transitionend` comes; measure the popup by opening it. **Accepted** (4.2): the script polls for the expected
   open or closed drawer geometry and finished finite animations, with a 3 s limit that fails loudly; the popup is
   opened, measured and cancelled explicitly.
3. **The screenshot can't validate overall scale**: dividing by the window's own width passes a wrongly scaled
   window. **Accepted** (4.2, A1): a separate absolute check from `/cql check`'s effective scale and physical
   screen size against the original screenshot file; the width-normalised comparison stays for relative layout.
4. **The details cache needs invalidation**: a first read without reward data could cache an empty grid.
   **Accepted** (4.11): only complete entries are cached; incomplete ones request data and re-render on
   QUEST_DATA_LOAD_RESULT, GET_ITEM_INFO_RECEIVED or the item load; entries dropped on removal and turn-in, all on
   level-up; new "details" suite and in-game step.

Also changed by Claude in round 4 (not from the review; found in Kerzo, which targets this client, while round 3
ran): abandoning is off in combat (Kerzo refuses it there); Accept calls `AbandonQuest()` only when
`C_QuestLog.GetAbandonQuest()` returns our quest; the item warning turns `C_QuestLog.GetAbandonQuestItems()`'s item
IDs into names and formats `ABANDON_QUEST_CONFIRM_WITH_ITEMS` with (title, names), as Kerzo does. Ledger rows 21
and 23-26.

### Round 4 (9 Dec 2026): "Verdict: Go with changes"
1. **Abandon still had a race**: the stock popup could open for A and our Accept be pressed before the 0.1 s
   check, re-staging B; check both stock popups synchronously before every `SetAbandonQuest()`; keep Accept
   disabled until the warning names every item. **Accepted** (4.9): the synchronous test runs at the start of each
   handler that would stage (popup open, Accept), with a frame-scan fallback when `StaticPopup_Visible` is missing;
   greying and the ticker only keep the look honest; Accept stays greyed until every item is named. Abandon suite
   cases (a)-(d), including Codex's exact ordering with A asserted still staged.
2. **The closed drawer could cover the window**: at L+1 it sat above the window's own rock background, so it could
   show or take clicks in gutters. **Accepted** (4.3, 4.8): an opaque, mouse-enabled face takes all of the window
   frame's own regions and sits above the whole drawer subtree; levels come from one function re-run when L
   changes; a closed drawer's body is hidden, leaving only the tab. Drawer suite checks levels, face, hidden body
   and the exposed tab; in-game gutter and tab step.
3. **Simplify the absolute-size check**: pixels per unit = physical height / `UIParent:GetHeight()`; compare
   against identifiable anchors, not the trim, which overhangs by more than the tolerance. **Accepted** (4.2): that
   formula; anchors are pane, button-row and close-button edges at their mock positions; `/cql check` prints the
   rectangle in pixels and the screenshot is taken without moving the window.
4. **Missing reward-data API**: without `HaveQuestRewardData`, an empty early read passed vacuously. **Accepted**
   (4.11): final only when the data is known loaded (that function, else QUEST_DATA_LOAD_RESULT after our request,
   else 3 s), so a delayed reward fills in and a rewardless quest settles empty; details suite covers both, with the
   API present and removed.

Also changed by Claude in round 5 (not from the review):
- **No selection changes in combat** (4.11, 4.12, R17, ledger 28): Kerzo, written for this client, never changes
  Blizzard's selected quest in combat, so neither do we. In combat the page shows cached details and everything
  that needs no selection; uncached text and rewards fill in after combat; Share is greyed in combat like Abandon.
- **The overall-size factor c is removed** (4.2): 1:1 means exactly 836 x 558 units, which the absolute check
  verifies, so only k remains.
- Spoken's call form is spelled out as CQT makes it (`pcall(ui.BindPlayButton, ui, ...)`, a method), and the
  drawer's level range is sized for its real depth.

### Round 5, the last allowed (9 Dec 2026): "Verdict: Go with changes"
1. **The reward cache could still lock in an empty result**: 3 s counted as proof of loading, so a reward at 4 s
   stayed invisible. **Accepted** (4.11): no timeout and no failed load result confirms anything; unconfirmed reads
   stay provisional and are re-read on page reopen and data events; details suite adds the failed-load and
   late-reward cases.
2. **The abandon warning could go stale**: the items shown came from when the popup opened. **Accepted** (4.9):
   Accept re-reads the items after staging and abandons only if the set is unchanged, else refreshes the warning
   and needs another Accept; item-name callbacks carry a per-opening token. Abandon suite cases (e) and (f).
3. **Chain "next" differed from the generator on branches**: the generator marks the first future row in row
   order, which can precede current when two quests share a step. **Accepted** (4.11): follow the generator;
   chain suite adds a same-step branch fixture.
4. **The global-name check promised more than it proved**: CQT's checker treats a local anywhere in a file as
   declared everywhere. **Accepted** (6.1): globals are read from the compiled bytecode (GETGLOBAL/SETGLOBAL), so
   the compiler's scoping decides; the check is tested on a stray global that shares a local's name.

Round 5 was the last round the hand-over allows, and its verdict is not "Go". The four changes above are applied,
but per the rules nothing is built until the user decides how to proceed.

### After M5: the abandon popup at the top centre of the screen (9 Dec 2026)
The user first chose Blizzard's own dialog over the mock's in-window popup; it was built (4 plan rounds and 2 code
rounds with Codex) and then dropped the same day at the user's request: back to the M5 popup, restored verbatim,
with one change, its place: the top centre of the screen at DIALOG strata (4.9, §2.5). No Codex round on the
restore (the user's call: keep it cheap). The Blizzard-dialog version is kept outside the repo in the session
scratchpad (`blizzard-dialog-version\`).
