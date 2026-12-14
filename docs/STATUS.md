# Status

The hand-over between sessions: 3 KB at most, lines of 160 characters at most. Updated 14 Dec 2026.

## Now: Map mode, MM1 built (branch `feat/map-mode-mm1` off `main` fcedfc6, uncommitted)
- The plan: `CQL-session-prompts/29-map-mode/BUILD-PLAN.md` (MM1-MM5); the mock: `29-map-mode/site/mm.js`, T3, pw 330.
- `db.mode` ("map" or nil = Lumi's mode), `db.mapSide` ("left" or nil), `db.mapSplit` (0.1-0.9, nil = 0.4).
- New: `Core/Layout/MapMode.lua` (boxes, `L.SetMode`, the split), `UI/Frame/Mode.lua` (mode button, maximise, crumbs,
  grip, `ns.ApplyMode`). One window re-laid out: map 701 x 467.33 in the list's slot, panel 330 = list over page.
- Lumi's mode gains only the mode button (left of the lock). Golden: a deliberate named rebaseline, every state
  "0 removed, 5 added, 0 changed" (the button's 5 objects).
- Maximise = Blizzard's (`WorldMapFrame:HandleUserActionMaximizeSelf`, read in the `forever` source): our window
  hides, the world map opens maximised on the zone shown. Crumbs are Blizzard's NavBar, labels only (not clickable).
- Cog: "Mode" radios, then "Map mode options" > "Quest log side" (named so, not "Map mode", to avoid two such lines).
- Map mode: no resize handles (the lock only moves the window), no knots; it shares Lumi's saved window point.
- Offline: `prereview --full` passes (tests 318/318, break 30/30, lints 13/13, perf budget); new suite `mapmode`.
- Checked in game (14 Dec, after /reload: new .toc files load): `/cql check` all pass shut, open in Lumi and in Map
  mode, `lastError` nil; switch both ways (top-left kept); a ready quest, a dungeon quest (entrance + crumbs to the
  hold), a turn-in-only quest; grip drag, tooltip, double-click reset; cog radios; side left (mirror) and back;
  maximise; reopen keeps Map mode. Left as found: Lumi's mode, side right, split default, window shut.
- Not checked in game: a quest with spawns on the big map (offline only), combat, the corner/seams after a switch.

## Next: the map route first, then MM2
- 14 Dec the user picked Option B: the real `WorldMapFrame` docked into Map mode's map slot (`docs/decisions.md`,
  last section). The parent session plans it; probes in game first. MM2's chain drawers sit over that map.
- MM2: chain drawers and the chain tab in Map mode: the page's "Quest chain · step N of M" line opens the chain panel
  (Overview/Route/Rewards/XP & rep) over or beside the map as in the mock's T3; the drawer stays shut in Map mode
  today, and the page's chain line only saves the wish (`DrawerSlide.lua`, `ChainRender.lua`). Lumi's mode unchanged.
- Notes for later: Questie pins look small on the big map (MM4 options); crumbs could be clickable (MM3/MM4).
- Committing and pushing MM1: only when the user asks. Codex's final cleanup inspection is still owed (usage limit).
