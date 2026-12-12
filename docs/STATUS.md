# Status

The handoff between sessions, 40 lines at most (it replaces BUILD-NOTES §2). Updated 12 Dec 2026, after the test-and-fix pass.

| Milestone | State |
|---|---|
| M0-M5, the build (and the abandon popup's move) | Done; checked in game. The user's checklist remains (`docs/testing.md`) |
| Restructure R1-R9 (`RESTRUCTURE-PLAN.md`) | Approved and done 9 Dec 2026 offline (`R1`-`R9-report.md` in the shared notes) |
| The in-game pass (copy, full restart, pixel and behaviour check) | **Done 10 Dec 2026**: no pixel or behaviour change found |
| The drop shadow's removal (the user's call, `docs/decisions.md`) | **Done 10 Dec 2026**: copied and checked in game |
| Git (`main`) | First commit 10 Dec 2026; pushed to private `lumi-lightwhistle/clean-quest-log` (HTTPS), the user's request |
| Themes (`THEMES-PLAN.md`, T0-T5) | T0 approved 11 Dec; **T1 built 11 Dec** (Default Full / Trimmed + XP bar FINAL), copied, **checked in game 11 Dec** (all but the crest lighting); next T2 |
| Panes "P · C0 on frame plate" (`..\CQL-session-prompts\17-build-handoff\BUILD-BRIEF.md`) | **P1 built 11 Dec** (sections, seams, plate, strip, footer, ready tooltip), **checked in game 11 Dec** (`/cql check` all pass, lastError nil, seams/footer/strip zoomed, ready tooltip three ways); not checked: a long page's scroll end, level 60, combat; P2 (map drawer M1 + tray) needs chain option C |
| Builds 1-3 of mock P (the user's "Yes, build it", 11 Dec) | **All three built** (1: 11 Dec, 2 and 3: 12 Dec), copied, in game since the user's restart |
| Test-and-fix pass (`18-test-and-polish`) | **12 Dec**: the six bugs and 5 more fixed, copied, checked in game; committed and pushed (bc03b5b); findings `..\CQL-session-prompts\18-test-and-polish\test-findings.md` |

## Builds 1-3 (`docs/decisions.md` "Build 1/2/3"; hand-overs `build1-headers.md`, `build2-chain.md`, `build3-map.md`)
- 1: one header strip per pane, cog by the x, Ready filter. 2: Map opens the chain pane in the window, 258 wider
  (`ns.SetWide`); rows (`S.pick`), tray (`Logic.Tray`). 3: the zone map atop the pane, "Where to go", the page's icon.

## Test-and-fix pass (12 Dec; `docs/decisions.md` "The test-and-fix pass"; hand-over `ingame-test-and-fixes.md`)
- Dungeon maps (entrance zone), smooth wheel (`ns.Glide`, `S.frac`), row menu + shift / chat-link clicks, reward
  plates (3-slice), one XP tooltip owner (`ns.XPHover`), header line and insets (`L.head`), watch-limit message.
- Lua only (`/reload`); 12 goldens rebaselined on purpose 5 times (menu clicks, plates, ready box, headers, pin texcoords).
- Not checked in game: events, combat, level 60, the chain glide, plates in Full (`docs/testing.md`).

## Themes (`THEMES-PLAN.md`; decisions in `docs/decisions.md` Themes; T0's art notes in its section 8.1)
- T0 (art, approved 11 Dec): review page https://claude.ai/artifact/Y8AFCjYb5WdisyMogXsLEF; pipeline `tools/themes/`
  (README), inputs `tools/art-src/themes/default/`. Untracked so far: `Media/Themes/`, `tools/art-src/themes/`,
  `tools/themes/`.
- **T1 (11 Dec)**: `UI/Frame/ThemeArt.lua` (art +21, raised chrome +22), `Core/ThemeGeom.lua` (from
  `tools/themes/bake.py`), `UI/Footer/XPFinal.lua` + `XPTips.lua`, `db.theme` / `themeDetail`, the cog's "Frame"
  group; checked in game (`docs/testing.md` "Themes T1"; not seen: the crest lit).
- Unused TGAs, kept in the repo until the user says (the game folder's 12 deleted 12 Dec, the user's yes):
  `chain_*`, `edge_*`, `xp_cap`, `xp_tube`, `xp_goal_tick`; since build 2 `Seal`, `Chevron`, `PathRing`.
- Parked: the leather band, Alliance, Horde, Elune.

## Open
- Offered, not planned: plan §8 item 1 (ApplyIdeas once, own dispatch baseline).
