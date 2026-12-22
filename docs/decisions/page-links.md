# Decisions: the quest page's links

The page's turn-in link, word for word: in the objective's words, how it looks, what a hover and a click do (moved from
`page.md` at its size cap, 21 Dec 2026). The chain line that stood under it is the header at the page's top since round 44
(`chain-panel.md`); its rounds: `docs/history/decisions-archive.md`, "The quest chain before round 44".

## The page's turn-in line and chain line clicks (14 Dec 2026)
The user: "Turn in to Calor, Duskwood" (Worgen in the Woods) and "Sven Yorgen" (Sven's Camp, complete) gave "no
highlight and no ping" when clicked; the "Quest chain" line should close the chain on a second click, a toggle that
shows open and shut as the map's chain button does.
- A click on the turn-in line turns the docked map to the NPC's zone (`D.Focus`: `C_Map.OpenWorldMap`, also after the
  user browsed away; a map the game shut opens again) and marks the NPC (`UI/Frame/MapPing.lua`): Blizzard's own map
  ping rebuilt in our frame on the canvas (its `MapPinPingTemplate`: `UI-Minimap-Ping-Expand` grown 0.5 to 1.2 over
  0.575 s while it blinks twice, two loops, at the ping pin's scale and level; what `PingQuestID` shows), and the game's
  POI glow (`UI-QuestPoi-OuterGlow`, added, warm) under it while the turn-in stays picked. The game's ping itself is
  not called (`PingQuestID` / `PingPin` acquire pins from our code: taint, as above). No sound.
- Where: Questie's finisher pins for the quest on that map (read only: `QuestieMap.questIdFrames`, a frame's data /
  x / y / UiMapID; one per spawn, at most 4), else the NPC's place from Questie's data with the game's turn-in POI
  drawn there (disc + "?", greyed while the quest isn't ready: Questie draws no finisher before then). The same with
  every "Show quest areas with" choice. Not built: calling Questie's own `MapIconFlash` (it hides every other Questie
  icon and sets its waypoints' solo mode). Look chosen without a mock: it is the game's own ping.
- Hover (never underlined since 17 Dec; the line in the words, below, is): C.turninHot, the icon lit (its copy added at 0.6), a tooltip:
  "Turn in to NPC", the zone and coordinates, "Click to show NPC on the map".
- The two lines moved to `UI/Page/PageLinks.lua` (PageBlocks.lua was over 400 lines).
- Then the user: "whenever they click that one, that it just makes it close the quest chain box" (the drawer hid the
  ping): a turn-in click shuts the chain's drawer (`want` off and saved); the tab place has no drawer to shut.
- The ring at Blizzard's size was too faint on the 4K screen: it is added (ADD), 64 grown 0.5 to 1.5, over two added
  warm glows (64, alpha 1). Then the user: "make it do the ping twice at max ... And then slow it down by about 1/5":
  one loop (two flashes) and `L.mm.ping.pace` 1.2 on the grow and the blinks (about 1.4 s in all). Game-checked.

## The turn-in in the words, the chain line raised (round 42, 21 Dec 2026)
Playground: https://claude.ai/artifact/6ZgMxYYXoKyZoTjXvJseVU (v7; "Rounds 1-3" has the turn-in, "Round 7" the line).
The user: the two lines "just look like lines of text. It's not so easy to click on them, or intuitive". Of the
turn-in ideas they picked "In the words", where the turn-in "is kind of making itself as a part of the current text";
of the chain line, "what we have today, sort of, but do rounded borders, make it a bit thicker", then "Go with raised,
then pressed, but just don't make it quite as shiny ... especially whenever it's hovered ... bring that down a wee
notch". Replaces the turn-in line ("Turn in to NPC, zone", 14 Dec) and the chain line's flat look while shut.
- The turn-in: where the objective names it (the whole name, as words, any case: `Logic.TurninWords`) the name is the
  link, in C.turnin, the map icon after it; else "Turn in to <name>." follows the objective, or is it when the quest
  has none. Questie's data (6,130 quests): 67% name it exactly, 0.4% in another case; the rest get the sentence; 2%
  have no turn-in known (no link). The paragraph is laid line by line (`K.LinkWords`, PageInk) so the link's place is
  known; the name never breaks across lines. The drop cap stays (not when the name comes first).
- Its look and clicks as the line's (14 and 17 Dec): hover C.turninHot and the icon lit, the tooltip, a click shows the
  NPC on the map and shuts the chain's drawer. A faint underline (0.45, full under the pointer) marks the name in the
  sentence, as the playground showed: in the text the blue alone read as a word, not a link (`L.meta`).

## A turn-in that isn't ready says why (round 44 part 3, 22 Dec 2026)
The approved page's pick: an unfinished quest's mark is grey, with a note saying why; it must never look ready to hand in.
- The map's mark (`MapPing.lua`, `MapPingParts.lua`): the "?" grey, its rings grey, no glow, and under it a dark pill with
  `Logic.TurninNote`'s words ("Not finished: 7/12"); the link's tooltip has the same line. Ready: as before, no note.
- What counts as ready is the quest log's word only, never Questie's pin: where Questie shows its own "?" early, the note
  stands under that. It moves in from the map's sides, and counts only the goals the page lists.
