# Status

The handoff between sessions, 40 lines at most (it replaces BUILD-NOTES §2). Updated 10 Dec 2026, after the drop shadow's removal.

| Milestone | State |
|---|---|
| M0-M5, the build (and the abandon popup's move) | Done; checked in game. The user's checklist remains (`docs/testing.md`) |
| Restructure plan (`RESTRUCTURE-PLAN.md`) | Approved 9 Dec 2026: R1-R9 unattended, one in-game pass after R9 |
| R1-R9 (docs, safety net, Foundations ... Drawer, runtime items, Finish) | Done 9 Dec 2026 offline (`R1`-`R9-report.md` in the shared notes) |
| The in-game pass (copy, full restart, pixel and behaviour check) | **Done 10 Dec 2026**: no pixel or behaviour change found |
| The drop shadow's removal (the user's call, `docs/decisions.md`) | **Done 10 Dec 2026**: copied and checked in game |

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

## The in-game pass after R9 (9-10 Dec 2026; `docs/testing.md`, "In game: the pixel check", steps 1-7)
- Old and new builds alike: every P2 / P6 rect, 0 px changed in open, closed and popup (noise floors 0; a control
  reports 207,512 px), the burst "the streak moves", `/cql check` "check: all pass". Copy: 42 files, the 10 retired
  ones to the Recycle Bin (the user's call); backup `..\CQL-snapshots\game-before-copy\`. Smoke list done.
- Not checked in game: combat (the user's checklist), Show on map, Untrack, Share, list and page scrolling, hover
  tooltips, the read-aloud, toasts, a turn-in or an abandon going through, play without Questie.
- Discord's in-game overlay can put a topmost window over WoW after a restart; only the user can turn it off.

## Open
- Saved on the user's yes (10 Dec 2026): `CLAUDE.local.md` (the R1 draft, brought up to date: monitors, focus
  errors and the Discord overlay, click spots, the test character) and `AGENTS.md`'s "Shape of the add-on" (R9's text).
- Offered, not planned: plan §8 item 1 (ApplyIdeas once at build and on show) needs its own dispatch baseline;
  `ns.ApplyDrawerStone`'s `{ 1, 1, 1 }` per call could take item 3's treatment.
