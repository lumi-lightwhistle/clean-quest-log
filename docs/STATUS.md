# Status

The handoff between sessions, 40 lines at most (it replaces BUILD-NOTES §2). Updated 10 Dec 2026, after the themes plan.

| Milestone | State |
|---|---|
| M0-M5, the build (and the abandon popup's move) | Done; checked in game. The user's checklist remains (`docs/testing.md`) |
| Restructure R1-R9 (`RESTRUCTURE-PLAN.md`) | Approved and done 9 Dec 2026 offline (`R1`-`R9-report.md` in the shared notes) |
| The in-game pass (copy, full restart, pixel and behaviour check) | **Done 10 Dec 2026**: no pixel or behaviour change found |
| The drop shadow's removal (the user's call, `docs/decisions.md`) | **Done 10 Dec 2026**: copied and checked in game |
| Git (`main`) | First commit 10 Dec 2026; pushed to private `lumi-lightwhistle/clean-quest-log` (HTTPS), the user's request |
| Themes (`THEMES-PLAN.md`, T0-T5) | Plan and the user's 3 decisions in; **next: T0, the Default art round** |

## The drop shadow's removal (10 Dec 2026; plan and reviews in `..\CQL-session-prompts\1-drop-shadow\work\`)
- Gone: `ns.BuildShadow`, `F.shadow` / `F.shadowTex`, `Layout.shadow`, the `shadow` idea (19 switches left),
  `Media/Shadow.tga` (repo and game folder) and its maker in `make_art.py`; L+9 is free. `ns.BuildShadow` is in the
  new `tools/names-removed.txt`, which the names lint and test_golden skip. Players' saved `ideas.shadow` stays unread.
- Offline: each golden tree is exactly 9 objects fewer (the frame and its 8 textures), every other row identical
  after renumbering; `dispatch.trace` byte-identical; prereview --full OK. Codex: plan 5 rounds, code review "Go".
- In game (4 Lua files copied, `/reload`; Alther's Mill for the drawer; grey backdrop): the old build with the
  shadow hidden against the new build, 0 px changed, drawer open and closed (noise floors 0); with the shadow on,
  about 120,000 px, all in the shadow's band. Cog: 19 switches, no Drop shadow. `/cql check` "check: all pass" on
  both builds; `lastError` nil. Left as found: window open, Solomon's Law, drawer wish off, every idea on.
- Not checked in game: the shimmer burst and the popup region (code untouched), the smoke list.
- Met on the way: a Return the game swallowed put later keys out of step, so two `l` presses went into chat and the
  character said "ll" in /say. Open the chat input by clicking it ((230, 688) in the 1456 x 819 frame) before each
  line, and toggle the log with `/run CleanQuestLog.Toggle()`, never a bare letter key.

## Themes (10 Dec 2026; the user's brief: `..\CQL-session-prompts\6-handoff\START_HERE.md` and `docs/`)
- Four painted themes (default, alliance, horde, elune), each Full and Trimmed, plus `classic` (today, the default).
  Plan, audit and milestones: `THEMES-PLAN.md`; decisions: `docs/decisions.md`, "Themes".
- T0 is art only, no Lua: Codex repaints each piece with the reference crop attached (`codex exec -i`), test in
  `..\CQL-session-prompts\7-sprite-test\` (clean alpha, but drifts slimmer and plainer: ask for full thickness).
- T1's code waits for the plan's Codex review loop to reach "Verdict: Go".

## Open
- Saved on the user's yes (10 Dec 2026): `CLAUDE.local.md` (the R1 draft, brought up to date: monitors, focus
  errors and the Discord overlay, click spots, the test character) and `AGENTS.md`'s "Shape of the add-on" (R9's text).
- Offered, not planned: plan §8 item 1 (ApplyIdeas once at build and on show) needs its own dispatch baseline;
  `ns.ApplyDrawerStone`'s `{ 1, 1, 1 }` per call could take item 3's treatment.
