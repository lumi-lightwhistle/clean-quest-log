# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: the cleanup (`docs/CLEANUP-PLAN.md`; branch `cleanup/c1-c9` merged into `main` 14 Dec, not pushed)
- The user said yes to every B and D item and asked for C1-C9 in one go. C1-C8 are committed; offline every check
  passes (`prereview --full`: tests 307/307, break 29/29, lints 13/13, perf budget).
- Done: tools (C1); 15.8 MB of unused media and the theme pipeline (C2); the hidden classic XP bar and other dead code
  (C3); comments 37.6% -> 23% of bytes, `docs/map/` per area, `docs/probes.md` (C4); drawer folders Pane/Chain/Map/
  Panel, `Core/Layout/Drawer.lua`, `Core/Scroll.lua`, `Core/QuestColors.lua`, `UI/List/RowMenu.lua`, `XPFinal.lua` ->
  `XPBar.lua`, a 16 KB file cap (C5); no function over 80 lines, shared kits and Questie reader, the event routes
  table, the page stacks with `Logic.Stack` (C6); the model rebuilt only on change, the XP-only path, B1 triggers (C7);
  list memo, ring pool and visible rows only, map art keyed by overlays (C8).
- Not done: B4 (the dash march as an animation) waits on the in-game `TextureCoordTranslation` probe; the header
  component stays in `Toolbar.lua`; the drawer's per-id memos and one-pass chain layout (C8.4); C8.5 (optional).
- Codex's final inspection hit the account's usage limit; an independent Claude review ran instead. Rerun Codex later.

## Where things stand
- C9 checked in game (14 Dec, after a full restart, level 57 character, Questie ready, 33 quests): `/cql check` all pass
  shut and open, `lastError` nil throughout; every pane drew; list scroll, search and clear, selecting a dungeon quest
  and a chain quest, the four tabs, a step pick and unpick, unlock, a seam drag and back (304/414/304 restored).
- Client profiler (C_AddOnProfiler): 0.039 ms a frame with the window open and idle; peak 15 ms (login / first open).
- Perf follow-up (14 Dec): item events re-read the page only for an item it waits on; `ns.Place`, `ns.Anchor`,
  `K.PlaceText` skip repeats (checked by `ns.Checks` in tests); row parts and XP bands trimmed. Session 37,329 ->
  29,987 widget calls; budget rewritten; checked in game after /reload (check, search, tabs, step, seam drag, reopen).
  Still over target: idle (the dash march), open, search, relayout.
- B4 can't be built: this client has no `TextureCoordTranslation` (it makes a plain Animation); the march stays as is.
  B5 not needed: `C_AddOnProfiler` exists.
- Not checked in game: an XP gain or level-up with the pane open, level 60, combat during a chain glide.
- The game folder matches the branch exactly (0 extra; the old copies removed on the user's yes, 14 Dec).

## Next
- Codex's final inspection (it hit the account's usage limit on 14 Dec; a Claude review said Go and its two nits are
  fixed). Pushing `main` (19 commits ahead of origin): only when the user asks.
