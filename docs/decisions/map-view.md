# Decisions: the docked map's view, no fade while moving and its zone on open

How Blizzard's docked map shows in the window (`UI/Frame/MapDockSolid.lua`, `UI/Frame/MapDockWatch.lua`'s
`D.Render`, `UI/Frame/MapDock.lua`'s `D.PlayerView`), word for word. The dock itself: `map.md`.

## No fade; the zone (17 Dec 2026)
- The user (relayed by the session that started the work), on the map fading whenever they move: "solid always"
  while this window has it docked, Blizzard's normal behaviour otherwise (the game's own map, M, fades by the player's
  mapFade setting, never written by us).
- Built: while docked the map's frame buffer is off and each of its frames ignores its alpha, all put back on every
  release; the game's fader runs on untouched. Not taken: removing the map from the fader (its `RemoveFrame` called
  from add-on code would write the fader's tables tainted, and the map's own OnHide reads them, so the rest of that
  OnHide would run tainted; read from the forever source, not tried) and a hook on the map's `SetAlpha` (no hooks on
  Blizzard's frames).
- Found in game (17 Dec): the map's OnShow joins `PlayerMovementFrameFader`, its OnHide leaves it; `WorldMapFrame` is a
  frame buffer, so children set to ignore its alpha still fade inside it; with `SetIsFrameBuffer(false)` too they
  don't, and the map looks the same. Checked: solid while walking docked (the map's own alpha 52%), the game's map
  (M) faded after the window shut, mapFade unchanged.
- The user (relayed): which zone the docked map shows when the window opens: the player's current zone, not the zone
  the map was last left on (the game's own pick where the player has no map). A quest opened straight into (a tracker
  click, a link): its map. A page turns it to its quest. Checked in game 17 Dec: list, Kalimdor browsed, closed,
  reopened on Felwood (the player's zone).
- 21 Dec 2026: a window closed on a quest's page now reopens on the list, so at the player's zone too (it reopened on
  the page, at its quest's map; `frame.md`, "Reopening the log goes back to the list").
- Then the user: "your zone should go back to where you are whenever you go back out of a quest too". Back (the
  button or a right-click) turns the map to the player's zone, set once; on the list it is the user's to browse after
  that (a redraw doesn't turn it back). In game 17 Dec: a Winterspring quest's page, Back, Felwood (the player's).

## Map clicks (21 Dec 2026; `UI/Frame/MapClick.lua`)
- The user: "whenever I'm on the map, if I click on a questy icon on the map, that it opens up the relevant quest that I
  have in my log." Asked, the user picked: the map **stays put** (not turned to the quest's zone), the click **pulses**
  as a list click does (on the map shown), and **icons only** (not a click inside the game's quest area).
- Counts: Questie's objective and turn-in icons and Blizzard's quest pins, for a quest in the log (`Logic.MapClickQuest`).
  Not: a quest not taken (Questie's "!"), its town icons, a click with a modifier or the chat box open (Questie's and
  the game's own: links, untrack, TomTom), a drag that ends on an icon. The icon's own click still runs (Blizzard's pin
  super-tracks; Questie's turns a parent map to the icon's zone). An open page of the quest: the pulse alone.
- How, with no taint: the game's `GLOBAL_MOUSE_DOWN` / `UP` events on our own frame and `GetMouseFoci`, the icon read
  only (Questie's `data.Id` / `Type`, the pin's `questID`); nothing hooked, Questie unchanged. In game 21 Dec: Questie's
  turn-in and objective icons open the quest, "!" and a drag don't, no taint-log lines, the canvas's scale secure.
  Blizzard's pins: tested in the stub only (this character's map draws none).

## Opened in combat (21 Dec 2026; `UI/Frame/MapDock.lua`, `MapDockWatch.lua`, `MapPlace.lua`)
- The user saw "Interface action failed because of an AddOn" opening the log in a fight. `taint.log` (21 Dec): the game
  refuses `C_Map.OpenWorldMap` from add-on code in combat (our open and each map set). Now none is made in combat: a
  shut map joins once combat ends (as a locked one does), a docked map's set waits (`D.owed`).
- The user, on the slot meanwhile: "some sort of like empty state ... a placeholder map with like the text on it ...
  with the map dimmed or disabled almost", so it never looks like a breakage or a blank screen. Built: the zone the map
  would show (the page's quest's, else the player's), greyed and dimmed, the note on a dark plate; the same for every
  note (shut, can't open). In game 21 Dec, the user's fight: no blocked action in taint.log, the map docked after;
  the user: "it looked great".
