# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: the cleanup (`docs/CLEANUP-PLAN.md`, branch `cleanup/c1-c9`, local commits only)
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
- The game folder holds `main` (f50ca2b) until C9 copies the branch (`tools/sync_game.py --apply`); the `.toc` changed,
  so a full game restart (the user), then `/cql check` and a look at every pane.
- Check in game after C9: the chain, the map and the rewards (the Questie reader changed in C6d), the resize edges and
  corner (one grip kit, C6b), scrolling and searching the list (ring pool), an XP gain with the pane open, a level-up.
- Still unchecked from earlier rounds: level 60, combat during a chain glide, events while the chain pane is open.
- The old drawer Lua paths and `XPFinal.lua` stay in the game folder (not loaded) until the user says to remove them.
