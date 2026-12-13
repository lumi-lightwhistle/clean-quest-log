# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 13 Dec 2026.

## Now: the cleanup (`docs/CLEANUP-PLAN.md`, branch `cleanup/c1-c9`)
- The user said yes to every B and D item of the plan and asked for C1-C9 in one go; a local commit per milestone.
- C1 done: tests run in parallel (`tools/runtests.py -j`, ~4 s), `tools/profile.py` with a per-action budget
  (`tests/perf-budget.json`, in prereview), `tools/golden.py --remap`, `tools/media_usage.py`, `tools/sync_game.py`;
  the two untracked TGAs deleted (D1).
- Not done in C1: the in-game probes and baseline (the game was closed); they move to C9, with the offline baseline
  (80,404 widget calls over the profile session) as the "before".

## Where things stand
- The add-on: every build round of 11-13 Dec is in `main` (f50ca2b) and was copied to the game; the installed Lua
  matched the repo on 13 Dec (`tools/sync_game.py`).
- Not yet checked in game (from earlier rounds): the level-up XP state, level 60, combat during a chain glide, the
  list search moved left, events while the chain pane is open.

## Next
- C2 delete unused files, C3 dead code, C4 docs, C5 files, C6 functions, C7-C8 speed, C9 sync, restart (the user),
  the in-game pass and the Codex check.
