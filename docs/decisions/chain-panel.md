# Decisions: the quest chain's header, its panel and a step on the page

Round 44, "Quest log polish", part 2 (built 22 Dec 2026). Playground: https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR
(Iteration 8, the approved one). What it replaced (the raised chain line, the selection panel's From | To card, the
tabs Overview, Route, Rewards, XP & Rep): `docs/history/decisions-archive.md`, "The quest chain before round 44".

## What the user picked
- **The header** at the page's top: a notched progress bar, "Step 3 of 10" and nothing else, 46 px high, its foot line 3
  (the playground's pixels, 1.8 a unit). The user, once it stood at the top of the page: "dead on, yes, but … not really
  vibing with the style of it"; the next iteration was for its style alone. Its words and height are from there.
- **One band when open**: the header and the panel's title read as one bar.
- **The line over it stays.** The user, on Iteration 7: "there's no separator anymore between the quest chain header bit
  in the quest page and the actual header above it, which contains like the button for back. Where has that gone?"
- **The hover lights the whole bar**, a soft light. The user, same message: "the highlight should be that whole section.
  Right now it doesn't hover, and it doesn't stretch to the far left and far right of that chain title bit."
- **The panel**, after the user asked "how you would improve the quest chain area whenever it comes out in its
  entirety": titled "Quest chain", steps grouped by place, a clicked step on the page, two views (Steps and Rewards), the
  final reward at the foot, the rail 2 px.
- Kept, the user's: the whole chain shown, the font sizes, the Back strip and "Auto-open chains", the parchment.
- Then the go-ahead: "Yes, I want you to start building this now."

## The review of it in the game (the user, 22 Dec 2026)
- **The bar**: "make the divider a little bit more discernible, just ever so slightly, and also mark a completed step".
  A tick was tried first: "do not want them to be ticked with a tick … I'd rather they be a green of sorts". Then either
  would do ("not too sure which one to go for"): plain green, as ticks crowd a 16-step bar. So: finished steps the
  list's own green (in every look), yours gold until it is handed in, dividers two screen pixels wide.
- **Yours**: "the green line intersects the yellow bead's outer circle": the rail ends at each bead's edge now. "An extra
  line … across the top below the border": a light inside the band's top, gone; the border is its one line.
- **Rewards**: "a fade at the bottom to let the user know that there's scrollable stuff". There was one, 30 px high, and
  Drakefire's view was cut between two factions, over nothing. Now on both views it always reaches a line of text.
  None over the empty end.
- **The header's icon**: "the same amount of spacing that's on the left-hand side … where it says level 52 to 60": the
  link icon and its words 12 px left; 23 px from the border on both sides now (it was 23 and 35).
- **Font sizes and spacing.** The first try was roomier: "I don't think it needs to be that comfortable and spacious".
  The second, "It's looking well, yes": the tabs, place names, Rewards headings, item names and "Step 3 of 10" at the
  scale's small (10.5); a place 36 px, your step's band 9 px less, the
  foot 68; a bead on its title's middle (it stood 3 px high). The foot's fade went with it: 66 px.
- **Only your step stands out.** "The completed quests … are, I feel, a bit big, but I'd like to see maybe some ideas":
  every piece reviewed on real shots (https://claude.ai/artifact/13bUGEBy6awiXXg735sVxe). It kept the next step as big as
  yours: "Why is egg collection then having its objective and same font size even though we're currently on egg
  freezing?" So the simpler rule (picked: "yes, build the simpler rule"): yours at 12 with its objective; finished steps
  10.5, 30 px apart, a softer green (`3f9a44`; the tinted looks keep their own, already soft: darker didn't read); every
  step still to come 10.5, grey, the next one too, name only; a click shows its objective. `L.chainRow.each` holds the sizes.
- Name only is Settings > Quest chain > "Show it on: Your step", the default; the user's was "Unfinished" and was set to it
  for them. "Unfinished" still gives the objectives back.
- Found on the way: a look at Rewards cut the steps' scroll short (its area is taller); each view keeps its own now.

## Built
- **The header** (`UI/Page/PageChain.lua`): the page's first 46 px, over its scroll area: the link icon, "Step 3 of 10",
  a bar with a notch at each step's end (green behind you, gold for yours), an arrow that turns over when the chain
  opens. The whole bar shows and hides the chain; a right-click goes Back. No chain: no header, the page starts where it
  did.
- **One band** (`UI/Frame/ChainBand.lua`): the header and the panel's title are the same bar with one light. Open, both
  warm together and one light runs over both, edge to edge. The bronze foot line of the bands above stays over it.
- **The panel** (`UI/Drawer/`): "Quest chain" and the steps' levels; Steps | Rewards; the steps under the place they are
  done in (`Logic.ChainParts`), a dungeon's or raid's with the game's swirl; your step on a warm band, the one on the page
  outlined. At the foot the last step's reward: icon, name, "Final reward".
- **A step on the page** (`UI/Page/PageStep.lua`): its title, level, kind and place, "Done" or "Not yet", what to do and
  who takes it, "Given by", its rewards; the paper a little paler; one button, "Back to your step". No story text: the
  game gives none for a quest you don't have.
- **Rewards** (`UI/Drawer/Panel/TrayLists.lua`): the items a step at a time, the XP on your own bar, every faction with
  your standing. Hovers give the whole chain, what you have had, what is to come.
- Every colour goes through `ns.Paint` (`colours.md`), so a look changed in Settings changes the open window.

## My calls
- A step clicked turns the docked map to its place. Your own step, the same step again, the Rewards view, Back, a
  right-click or shutting the chain lets it go. A place's name turns the map to it; the same click again turns it back.
- The view isn't saved: another quest starts on Steps. The Rewards view never makes the panel shorter.
- With "Where it opens" on Tab the Quest | Chain tabs stay and there is no header; a step clicked goes to the Quest tab.
- Kept as they were: the settings (Step detail, Step text on, Markers, XP on each step), the party's count on a row, a
  row for every quest in the chain, yours scrolled into view.
- A second line runs to two lines on your step and the picked one, one line on the others.
- Too many steps for notches (under 3 units each): the bar has none.
- Spoken's read-aloud button shows on a step's page too, when it has that quest's audio.
- A chain that gives no item has no foot; the Rewards view then says "No items from this chain".

## Found in the game (22 Dec 2026), fixed
- A step's rewards had icons but no names until it was clicked again: the page redraws when a name arrives.
- Its heading said "One or more · 1 of 3": now "One or more of 3", the words the panel uses.
- A look changed with the panel open showed the hidden text its lines are measured in: it takes no colour now.
- Seen as it is now: Game classic, Midnight, Quiet gold; Ember before the last sizes. Not seen: the panel as a tab, the log on the
  left, opening in combat, the party's count on a row.
