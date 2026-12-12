# Status

The handoff between sessions, 40 lines at most (it replaces BUILD-NOTES §2). Updated 12 Dec 2026, after build 3 (the map).

| Milestone | State |
|---|---|
| M0-M5, the build (and the abandon popup's move) | Done; checked in game. The user's checklist remains (`docs/testing.md`) |
| Restructure R1-R9 (`RESTRUCTURE-PLAN.md`) | Approved and done 9 Dec 2026 offline (`R1`-`R9-report.md` in the shared notes) |
| The in-game pass (copy, full restart, pixel and behaviour check) | **Done 10 Dec 2026**: no pixel or behaviour change found |
| The drop shadow's removal (the user's call, `docs/decisions.md`) | **Done 10 Dec 2026**: copied and checked in game |
| Git (`main`) | First commit 10 Dec 2026; pushed to private `lumi-lightwhistle/clean-quest-log` (HTTPS), the user's request |
| Themes (`THEMES-PLAN.md`, T0-T5) | T0 approved 11 Dec; **T1 built 11 Dec** (Default Full / Trimmed + XP bar FINAL), copied, **checked in game 11 Dec** (all but the crest lighting); next T2 |
| Panes "P · C0 on frame plate" (`..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md`) | **P1 built 11 Dec** (sections, seams, plate, strip, footer, ready tooltip), **checked in game 11 Dec** (`/cql check` all pass, lastError nil, seams/footer/strip zoomed, ready tooltip three ways); not checked: a long page's scroll end, level 60, combat; P2 (map drawer M1 + tray) needs chain option C |
| Builds 1-3 of mock P (the user's "Yes, build it", 11 Dec) | **All three built** (1: 11 Dec, 2 and 3: 12 Dec), offline, copied; **not checked in game**: the user's one full restart, then `docs/testing.md` "Builds 1-3: the one in-game pass" |

## Builds 1 and 2 (`docs/decisions.md` "Build 1", "Build 2"; hand-overs `build1-headers.md`, `build2-chain.md`)
- 1: one header strip per pane (`header()` in `UI/Header/Toolbar.lua`), toolbar gone, cog by the x, Ready filter.
- 2: Map opens the chain pane inside the window, 258 wider (`ns.SetWide`); rows (`S.pick`), tray (`Logic.Tray`).

## Build 3: map (12 Dec 2026; `docs/decisions.md` "Build 3"; in-game list in `docs/testing.md`)
- The zone map atop the pane (game art + explored overlays, Questie's pins by path, areas, "+N", edge pointers,
  dungeons and chips, fold to a 44 strip, the arrow), "Where to go", the tray's objective / turn-in, the page's icon.
- 7 new Lua files, 2 new TGAs (**full restart**); 12 goldens rebaselined on purpose (the map slot, no-chain quests
  open the pane), dispatch unchanged; 2 new suites (map, maprules); prereview --full OK (233 tests, break 24/24).
  Hand-over: `build3-map.md` in the shared notes.

P1 (`docs/decisions.md` "Panes"): `UI/Frame/Sections.lua`, `Logic.ReadyTip`. Later: "+N" into the bar's centre text.

## Themes (`THEMES-PLAN.md`; decisions in `docs/decisions.md` Themes; T0's art notes in its section 8.1)
- T0 (art, approved 11 Dec): review page https://claude.ai/artifact/Y8AFCjYb5WdisyMogXsLEF; pipeline `tools/themes/`
  (README), inputs `tools/art-src/themes/default/`. Untracked so far: `Media/Themes/`, `tools/art-src/themes/`,
  `tools/themes/`.
- **T1 (11 Dec)**: `UI/Frame/ThemeArt.lua` (art +21, raised chrome +22), `Core/ThemeGeom.lua` (from
  `tools/themes/bake.py`), `UI/Footer/XPFinal.lua` + `XPTips.lua`, `db.theme` / `themeDetail`, the cog's "Frame"
  group; checked in game (`docs/testing.md` "Themes T1"; not seen: the crest lit).
- Unused TGAs, kept until the user says: `chain_*`, `edge_*`, `xp_cap`, `xp_tube`, `xp_goal_tick`; since build 2
  `Seal`, `Chevron`, `PathRing`. Parked: the leather band, Alliance, Horde, Elune.

## Open
- Offered, not planned: plan §8 item 1 (ApplyIdeas once, own dispatch baseline).
