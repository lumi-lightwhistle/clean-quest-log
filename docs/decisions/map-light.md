# Decisions: the map highlight

What lights on the docked map when a place on the page is pointed at or clicked, or a quest opened (`UI/Map/MapLight.lua`,
`MapGo.lua`, `MapLamp.lua`, `MapRings.lua`; its rules `UI/Map/LightRules.lua`, `RingRules.lua`). Rounds 44 (part 5) and 52.
Prototypes: https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR (Iteration 8); the click,
https://claude.ai/artifact/TQfkLwhkdwqrvu2mSFFZzQ; every ping in one style, https://claude.ai/artifact/4YFvizJzdqrtiSsd8T84Kf.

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
  around it?" So a tracker click's ping (`map.md`, 17 Dec), no circles round a goal's areas. (Until 23 Dec: next.)

## One look for every ping (23 Dec 2026, round 52)
- The user: "I really like yours that whenever we hover over, you know, like the turn in person, I really like the aesthetic ...
  maybe like consolidate things into maybe a bit more of like that style." On the page's set, starred Recommended: "Build it",
  "You're recommended, by the way, the recommended selection."
- **The look**: the rest of the map dark, a ring closing in once, the name. A goal: a ring round each of its places; more than four
  places, or a wide one: **one line round the crowd**. ("we click on uncracked chillwind horn. And nothing happens there")
- **Clicks** (a goal, the turn-in, a step's person): the same look, the ring in once more, then it fades. No ring goes out any more.
- **A quest opened**: its open goals on the map shown under its title; ready, whom to hand it in to; Blizzard's pin alone where it
  shows one. From the tracker with the dark; from the list or an icon on the map the ring and name only, **the map stays bright**.
- **A step of the chain picked**: its person, lit once (done: who took it; later: who gives it). The turn-in's own mark pointed at:
  the full look. A zone's name in the chain: nothing. The small map: rings too, no yellow light. The map-icons question: one ring.
- **No blinking** ("the whole page blinks because of the we're going from one to the other ... if they're accidentally moving their
  cursor like down the page"): the pointer rests 0.15 s before a line lights, 0.1 s before the next; it holds 0.22 s after slipping
  off; one clear spot closes as the next opens over 0.26 s, the map round both as dark, the label sliding over.
- It replaces the click's one ping (22 Dec) and the opened quest's three pulses and lifted glow (16 and 17 Dec, `map.md`).

## The list lights nothing (23 Dec 2026, round 52)
- The user: "whenever you're on the quest list and you hover over a quest that's in your zone, that it starts highlighting
  things on the map. I want that actually gone. That should only be occurring for whenever you are say inside of a quest page."
- So a row under the pointer lights only itself: no darkness, no label, no glow and no game's area on the map. Everything a
  quest's page lights stays, and the open quest's own marks. A click on a row still opens its page, its places ringed.
- Gone with it: the setting "Mark the quest you point at" (`db.mapHover`, cleared at load), `ns.MarkHover`, `ns.MapHover` /
  `ns.SetMapHover`, the hover's area and glow in `MapMarks.lua`.

## As built
- **The darkness** (`MapShade.lua`): `C.mapShade` over the art, the fog, the game's areas and our glows, under every pin, so
  the icons keep their full strength. Clear round the person or each of a goal's places, with a soft edge.
- **Beside "Dim other quests' icons"** (`map-dim.md`): the two are apart and both hold. The darkness never touches an icon;
  that setting alone fades other quests' Questie icons (35%), lit or not.
- **A person**: Questie's "?" (gold when the quest can be handed in, else grey), a chain step's giver a grey "!". Pointed at, a
  ring closes on them once in 0.5 s, then rests; clicked, once more.
- **The label**: the name, where, the note (`Logic.TurninNote`; a chain step's: "Step 2: done", "Step 7 of 10: later"). Under
  the mark, over it at the map's foot, clear of the chain panel.
- **The click** (`MapGo.lua`): the map to its zone, the light whole for 1 s from then on, then away over 1 s, slowly
  at both ends. The same line again starts it anew. Let go early (0.22 s) by a move, zoom or turn of the map, the list hidden,
  another quest or step, a tracker click. The clicked line on the page has a warm light behind it that fades with the map's
  (`PageLamp.lua`).
- **The rings** (`MapRings.lua`): the person's own ring art read straight across, on a grid of the distance to the places, so a
  line of any shape is as thin; moving in, only the pieces it crosses are touched. Working
  the grid is a crowd's one cost, once when it lights (in game, below). Points within 62 px are one place; a crowd's line runs 46 px out, one shape at any zoom.
- **Two lights** (`MapLamp.lua`): the place lit and the last one, so one turns to the other. A page that opens under a still pointer
  lights nothing of that line till the pointer has left it (`Li.Hushed`): else the opened quest's own places would never be seen.
- **The turn-in's mark** (`Li.stay`, `S.obj`): from the click until Back, another quest or the window shut. Kept
  when the same quest is asked for again from the tracker, and over a look at a chain's step (away while that is on the page:
  it could pass for the step's). Fainter (55%) while another place is lit. Pointed at, it lights as their name does.
- **"Back to <zone>"** (`MapBack.lua`, `S.home`): at the map's top once a click turned it to another zone; the first zone is kept over
  several clicks. Gone when used, when the user turns the map themselves (0.25 s, it stays theirs) and with the page.
- **The small map** (`MapSmall.lua`): beside the page, level with the line; that zone's own art, darkened, marked and lit the same
  way; "Click to go there". Also for a place the docked map can't show now: under the open chain panel, or outside a
  zoomed-in view ("Click to show it": the panel shuts, or the map shows whole again).
- **Colours**: the button back follows the looks (`Core/LookColors.lua`). The mark, the darkness, the label and the line's light
  don't: they lie on the map's art, the game's tooltip and the parchment, which no look changes.

## My calls (not in the picture, or against it)
- A turn-in click still shuts the chain's drawer always (the user, 14 Dec 2026); a goal's or a step's person's only when it covers
  them, and the step stays on the page.
- The rings go round a goal's known points, not Questie's icons: there with its icons off or a type hidden, and at once.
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

## The small map edge to edge (23 Dec 2026)
The user: "improve upon the spacing here ... whenever the objective is in another zone ... a bit more high quality looking". It had 8, 11, 15, 10
and 12 px between things and 7 at its sides, and its second line was as big as the name (`line` stood twice in `L.mm.small`: 23 for 21). Three shown;
picked 2: "edge to edge". The map meets the box's frame at both sides, no line of its own there; 14 px clear everywhere else; the smaller words
21. A name too long for it ends in "...". Released, not seen in game yet.

## Seen in game (23 Dec 2026, round 52)
The list lighting nothing; a quest opened from the list and from its map icon (bright, rings and name) and from the tracker
(dark); goals with one place, 68, 104 and 305, pointed at and clicked; one light turning to the next; the turn-in named and its
mark pointed at; a chain's later step; the line smooth zoomed in; the small map with a crowd and a person. No errors. The first
light of a crowd holds one frame, the second time none: 32 ms at 104 places and 76 ms at 305 (45 of them its line), then, the
grid's loops made quicker with the same numbers out, 23 ms and 50 ms (22 its line). Not seen: combat, the map-icons
question's cards, 2 to 4 rings at once, the list on the left or hidden.

## Seen in game (22 Dec 2026, Game classic and Wine)
Goals with one place and several, a dungeon's goal at its entrance; turn-ins ready and not; other zones, the button back, a
zoom meanwhile; chain steps' people; the chain panel open. Not seen: combat, the list on the left or hidden, the chain as a tab.

## What it replaced
The turn-in's ping, glow, disc and dark note pill (14 to 22 Dec 2026): `docs/history/decisions-archive.md`, "The turn-in's
ping". Pins (Iteration 8: a click pinned a person, a tag on the map with a cross, a lit name) were built on 22 Dec and dropped
the same day, before any commit.
