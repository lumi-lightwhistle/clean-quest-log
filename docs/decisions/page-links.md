# Decisions: the quest page's links

The page's turn-in link, word for word: in the objective's words, how it looks, what a hover and a click do (moved from
`page.md` at its size cap, 21 Dec 2026). The chain line that stood under it is the header at the page's top since round 44
(`chain-panel.md`); its rounds: `docs/history/decisions-archive.md`, "The quest chain before round 44".

## The page's turn-in line and chain line clicks (14 Dec 2026)
The user: "Turn in to Calor, Duskwood" (Worgen in the Woods) and "Sven Yorgen" (Sven's Camp, complete) gave "no
highlight and no ping" when clicked; the "Quest chain" line should close the chain on a second click, a toggle that
shows open and shut as the map's chain button does.
- A click on the turn-in line turns the docked map to the NPC's zone (`D.Focus`: `C_Map.OpenWorldMap`, also after the
  user browsed away; a map the game shut opens again) and marks the NPC. Since 22 Dec pointing shows them too, and
  the click's light and ping are `map-light.md`'s; the ping, its glow and disc: `docs/history/decisions-archive.md`, "The turn-in's ping".
- Hover (never underlined since 17 Dec; the line in the words, below, is): C.turninHot, the icon lit (its copy added at 0.6), a tooltip:
  "Turn in to NPC", the zone and coordinates, "Click to show NPC on the map" (since 22 Dec only where no map can show
  them; else the map's own label says it).
- The two lines moved to `UI/Page/PageLinks.lua` (PageBlocks.lua was over 400 lines).
- Then the user: "whenever they click that one, that it just makes it close the quest chain box" (the drawer hid the
  ping): a turn-in click shuts the chain's drawer (`want` off and saved); the tab place has no drawer to shut.

## The turn-in in the words, the chain line raised (round 42, 21 Dec 2026)
Playground: https://claude.ai/artifact/6ZgMxYYXoKyZoTjXvJseVU (v7; "Rounds 1-3" has the turn-in, "Round 7" the line).
The user: the two lines "just look like lines of text. It's not so easy to click on them, or intuitive". Of the
turn-in ideas they picked "In the words", where the turn-in "is kind of making itself as a part of the current text";
of the chain line, "what we have today, sort of, but do rounded borders, make it a bit thicker", then "Go with raised,
then pressed, but just don't make it quite as shiny ... especially whenever it's hovered ... bring that down a wee
notch". Replaces the turn-in line ("Turn in to NPC, zone", 14 Dec) and the chain line's flat look while shut.
- The turn-in: where the objective names it (the whole name, as words, any case: `Logic.TurninWords`) the name is the
  link, in C.turnin, the map icon after it; else "Turn in to <name>." follows the objective (on its own line since round
  65, below), or is it when the quest has none. Questie's data (6,130 quests): 67% name it exactly, 0.4% in another case; the rest get the sentence; 2%
  have no turn-in known (no link). The paragraph is laid line by line (`K.LinkWords`, PageInk) so the link's place is
  known; the name never breaks across lines. The drop cap stays (not when the name comes first).
- Its look and clicks as the line's (14 and 17 Dec): hover C.turninHot and the icon lit, the tooltip, a click shows the
  NPC on the map and shuts the chain's drawer. A faint underline (0.45, full under the pointer) marks the name in the
  sentence, as the playground showed: in the text the blue alone read as a word, not a link (`L.meta`).

## A turn-in that isn't ready says why (round 44 part 3, 22 Dec 2026)
The approved page's pick: an unfinished quest's mark is grey, with a note saying why; it must never look ready to hand in.
- The map's mark (`map-light.md`): the "?" and its ring grey, no gold light, and `Logic.TurninNote`'s words ("Not
  finished: 7/12") in its label. Ready: gold, "Ready to turn in".
- What counts as ready is the quest log's word only, never Questie's pin: where Questie shows its own "?" early, ours
  is grey over it. The note counts only the goals the page lists.

## The turn-in never alone on a line (round 65, 23 Dec 2026)
The user, of "Kill the Blackthorne Courier and confiscate her message. Turn in to / Rhylin Stonethorn.": "look at how to
stop this going on to a new line ... so it doesn't look like CSS breakage". Of five fixes as pictures (even lines; those
with a third line beside the big letter; its own line; a name that can split; no big letter on three lines) they picked
3, "Turn in on its own line".
- Our sentence, "Turn in to <name>.", always has a line of its own, from the page's left edge, as far under the objective
  as the story's paragraphs are apart (`L.block.para.mb`): `B.turnin`, `K.PlaceTurninPara`.
- Where the objective names them, its lines are evened (`Logic.EvenLines`): never more lines than filling each gives, the
  name whole and never alone, the word before it coming along. It was alone in 704 of Questie's 6,032 quests with a
  turn-in; now in none. A paragraph without a link is still wrapped by the game.
- So a name still never goes over two lines (round 42), and the big letter stays on short texts.
- In game: the user, 24 Dec 2026, "Looks good".
