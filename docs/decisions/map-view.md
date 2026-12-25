# Decisions: the docked map's view, no fade while moving and its zone on open

How Blizzard's docked map shows in the window (`UI/Map/MapDockSolid.lua`, `UI/Map/MapDockWatch.lua`'s
`D.Render`, `UI/Map/MapDockWant.lua`'s `D.PlayerMap`), word for word. The dock itself: `map.md`.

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

## Map clicks (21 Dec 2026; `UI/Map/MapClick.lua`)
- The user: "whenever I'm on the map, if I click on a questy icon on the map, that it opens up the relevant quest that I
  have in my log." Asked, the user picked: the map **stays put** (not turned to the quest's zone), the click **pulses**
  as a list click does (on the map shown; since 23 Dec rings, the map bright: `map-light.md`), and **icons only** (not a click inside the game's quest area).
- Counts: Questie's objective and turn-in icons and Blizzard's quest pins, for a quest in the log (`Logic.MapClickQuest`).
  Not: a quest not taken (Questie's "!"), its town icons, a click with a modifier or the chat box open (Questie's and
  the game's own: links, untrack, TomTom), a drag that ends on an icon. The icon's own click still runs (Blizzard's pin
  super-tracks; Questie's turns a parent map to the icon's zone). An open page of the quest: the rings alone.
- How, with no taint: the game's `GLOBAL_MOUSE_DOWN` / `UP` events on our own frame and `GetMouseFoci`, the icon read
  only (Questie's `data.Id` / `Type`, the pin's `questID`); nothing hooked, Questie unchanged. In game 21 Dec: Questie's
  turn-in and objective icons open the quest, "!" and a drag don't, no taint-log lines, the canvas's scale secure.
  Blizzard's pins: tested in the stub only (this character's map draws none).

## Opened in combat (21 Dec 2026; `UI/Map/MapDockWant.lua`, `MapDockWatch.lua`, `MapPlace.lua`)
- The user saw "Interface action failed because of an AddOn" opening the log in a fight. `taint.log` (21 Dec): the game
  refuses `C_Map.OpenWorldMap` from add-on code in combat (our open and each map set). Now none is made in combat: a
  shut map joins once combat ends (as a locked one does), a docked map's set waits.
- The user, on the slot meanwhile: "some sort of like empty state ... a placeholder map with like the text on it ...
  with the map dimmed or disabled almost", so it never looks like a breakage or a blank screen. Built: the zone the map
  would show (the page's quest's, else the player's), greyed and dimmed, the note on a dark plate; the same for every
  note (shut, can't open). In game 21 Dec, the user's fight: no blocked action in taint.log, the map docked after;
  the user: "it looked great".
- 24 Dec 2026 (the rework): only the last map asked for waits. A quest of another zone opened in the fight, then Back: your
  own zone stays (before, that quest's map came once the fight ended). A map you ask the game for yourself in the fight (a map
  link, M) wins over what was asked before. Not seen in game yet.
- Read in the game's source, 24 Dec: `WORLD_MAP_OPEN` is a synchronous event, so `C_Map.OpenWorldMap` shows the map within our call, and
  it is docked before it is drawn (no flash of it in its own place as a fight ends).

## Closed in combat (22 Dec 2026; `UI/Map/MapDockPanel.lua`, `MapDockWatch.lua`, `App/Keys.lua`)
- The user, on closing the open log in a fight: "it kind of closes like what we own ... and that all turns blank. But
  the map doesn't close, so it kind of looks like it's kind of broken". Cause: the game refuses `HideUIPanel` from
  add-on code in combat, so our window went and Blizzard's map stayed at its own place, with an empty column where its
  quest list was parked, until the fight ended.
- Three ways shown (https://claude.ai/artifact/CEXgVXx5dfV87tfUfpPXPu); the user: "go with Closes fully". Not taken:
  hiding the map and shutting it later for every route, and keeping the window open with a note.
- Built: the close box and L shut the map through Blizzard's own close button (`D.BuildShut`; a real press runs the
  game's code, which may), so both go together. What only add-on code can do (`/cql`, "!", an add-on's `Toggle`, a
  refusal): the map goes off the screen at once and is shut when the fight ends.
- Reopened in the same fight: after a full close, the placeholder map till it ends (the user was told: before, the live
  map came back, as it had never shut); after `/cql`, the live map. Known costs of the off-screen map, till the fight
  ends: the next Esc or M is spent on shutting it unseen, and a game panel opened then stands a map's width further
  right (the game still counts its map as open). A map link, or an M that leaves it open, gives it back whole.
- In game 22 Dec: out of combat and with `ns.combat` set by hand, every route, reopened, its end. X and L in the user's
  own fight: "Yes, it works".

## No black blink on a zone not seen yet (25 Dec 2026)
- The user: "if I do a reload, I open up my quest log, and I click on a quest of which I have not yet even gotten to its map
  yet for, it seems to do like a bit of a black flicker. And then every time I repeat it, it seems to be absolutely fine."
- The cause: the game hides a zone's art until its files are read, and only starts reading at the click (`quirks/map.md`).
- Built (`UI/Map/MapHold.lua`): the zone shown before stays till the new one is in, for whoever turns the map. Not taken:
  every zone of the log read ahead (more memory, and a chain's step or a crumb still blinks).
- In game 25 Dec: 37 quests opened after a /reload, 9 zones not seen: each covered, no tile missing, at most 0.5 ms.
  The first open after a /reload still starts dark for some frames: there is no zone before it (`rework.md`, "Stage 4").
