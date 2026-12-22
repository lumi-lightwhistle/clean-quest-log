# Decisions: the map highlight

What lights on the docked map when a place on the page is pointed at or clicked (`UI/Frame/MapLight.lua`, `MapGo.lua`; its
rules `UI/Drawer/Map/LightRules.lua`). Round 44 part 5. Prototypes: https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR
(Iteration 8); the click, https://claude.ai/artifact/TQfkLwhkdwqrvu2mSFFZzQ.

## The user's picks (22 Dec 2026)
From Iteration 8, still so:
- While something is lit, the rest of the map is darker, the icons at 100%; a hovered goal's light at 45%, the panels' warm
  light at 30% (part 1: `L.surf.light`). The label is the game's own tooltip box. A small map for a place in another zone.
- An unfinished quest's mark stays grey with its note: marks must never mislead (`page-links.md`).

Then, on trying the pins: "I don't think there's much point or even a use case really for a user to want to pin the
turn-in"; "whenever you click on it that it transfers you to that map. With the ping and fade ... to relinquish the map back
to the user"; the grey "?" "would stay there until I close ... the quest page". Their picks on the click's page:
- Timing: dark 1.0 s, gone over 1.0 s, the map 50% darker (was 40%), 1 ping (after trying it in game, the same evening; first
  2.0 s and 2 pings). Nothing pins; a goal can be clicked too.
- Pointing at a goal or the turn-in lights it if it is on the map shown. After going to another zone: a Back button. The map
  moved meanwhile: let go at once. The turn-in's "?" stays until the quest page closes.
- On a goal's click: "should it not just use the one that we already built rather than your new one ... where you're circling
  around it?" So a tracker click's ping (`map.md`, 17 Dec), no circles round a goal's areas.

## As built
- **The darkness** (`MapShade.lua`): `C.mapShade` over the art, the fog, the game's areas and our glows, under every pin, so
  the icons keep their full strength. Clear round the person or each of a goal's places, with a soft edge.
- **Beside "Dim other quests' icons"** (`map-dim.md`): the two are apart and both hold. The darkness never touches an icon;
  that setting alone fades other quests' Questie icons (35%), lit or not.
- **A person**: Questie's "?" (gold when the quest can be handed in, else grey), a chain step's giver a grey "!". Pointed at, a
  ring closes on them once in 0.5 s, then rests; clicked, the ping instead of it.
- **The label**: the name, where, the note (`Logic.TurninNote`; a chain step's: "Step 2: done", "Step 7 of 10: later"). Under
  the mark, over it at the map's foot, clear of the chain panel.
- **The click** (`MapGo.lua`): the map to its zone, the ping, the light whole for 1 s from the ping on, then away over 1 s, slowly
  at both ends. The same line again starts it anew. Let go early (0.22 s) by a move, zoom or turn of the map, the list hidden,
  another quest or step, a tracker click. The clicked line on the page has a warm light behind it that fades with the map's
  (`PageLamp.lua`).
- **The ping** (`P.Ring`, `MapPing.lua`): a goal's on Questie's icons for that goal alone, as a tracker click's (64 to 90, at 0.8);
  a person's on their mark, full, its rings grey while the quest can't be handed in.
- **The turn-in's mark** (`Li.stay`, `S.obj`): from the click until Back, another quest or the window shut. Kept
  when the same quest is asked for again from the tracker, and over a look at a chain's step (away while that is on the page:
  it could pass for the step's). Fainter (55%) while another place is lit. Pointed at, it says who.
- **"Back to <zone>"** (`MapBack.lua`, `S.home`): at the map's top once a click turned it to another zone; the first zone is kept over
  several clicks. Gone when used, when the user turns the map themselves (0.25 s, it stays theirs) and with the page.
- **The small map** (`MapSmall.lua`): beside the page, level with the line; that zone's own art, darkened, marked and lit the same
  way; "Click to go there". Also for a place the docked map can't show now: under the open chain panel, or outside a
  zoomed-in view ("Click to show it": the panel shuts, or the map shows whole again).
- **A list row** under the pointer lights its quest's first open goal on the shown map, else its turn-in there; with the hover
  setting off, nothing. No small map for a row.
- **Colours**: the button back follows the looks (`Core/LookColors.lua`). The mark, the darkness, the label and the line's light
  don't: they lie on the map's art, the game's tooltip and the parchment, which no look changes.

## My calls (not in the picture, or against it)
- A turn-in click still shuts the chain's drawer always (the user, 14 Dec 2026); a goal's or a step's person's only when it covers
  them, and the step stays on the page.
- One pulse for a click on the page; a tracker click's stay three (17 Dec). Where Questie draws no icon for a goal within 0.5 s (its icons
  off, a type hidden), its known points ring, those near each other once.
- After a click the pointer resting on the line lights nothing until it has left it: else the map would never be let go.
- In combat the game refuses to turn its map: a click that needs it does nothing, then or after, and the small map says so.
- Only a move of the map lets the light go, not a click elsewhere (the pick's words: "If you move the map meanwhile").
- While the page slides in or out nothing lights, and a click on it does nothing.
- With the list hidden there is no darkness (as the prototype); the mark and the label stay.
- A goal with no known point can't be clicked (its tooltip stays); a person's zone with no map does nothing but shut the drawer.
- The small map's box has a solid ground: the game's tooltip lets the chain panel's words through it (seen in game).
- The button back to the whole world says "World", as the path beside it, not the map's own "Azeroth".
- The small map's picture has square corners: the client rounds only with a mask on every tile.
- Not built: pointing at an icon on the map lighting its line on the page (in the prototype as a try-out, not in the build list).

## Seen in game (22 Dec 2026, Game classic and Wine)
Rows, goals with one place and several, a dungeon's goal at its entrance; turn-ins ready and not; other zones, the button back, a
zoom meanwhile; chain steps' people; the chain panel open. Not seen: combat, the list on the left or hidden, the chain as a tab.

## What it replaced
The turn-in's ping, glow, disc and dark note pill (14 to 22 Dec 2026): `docs/history/decisions-archive.md`, "The turn-in's
ping". Pins (Iteration 8: a click pinned a person, a tag on the map with a cross, a lit name) were built on 22 Dec and dropped
the same day, before any commit.
