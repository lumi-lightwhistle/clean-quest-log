# Decisions: the quest chain's header, its panel and a step on the page

**24 Dec 2026, zone maps always:** "I would have thought quest chain style was locked in as the zone type". Zone headings is the list's alone.

## Round 59: each place's map behind its steps; yours in the line's gold (built 23 Dec 2026)
The user: "it's kind of hard to see the current quest highlight"; the name's "background blackness kind of just abruptly ends".
- **Picked: 2, "Full colour"**, for every chain: the map (a dungeon's painting) from the name down behind all its steps, gone by the next
  place; no black behind a name; a thin line over each place but the first, which is flush under the strip.
- **Then, seen in the game, "1A, bigger names"**: no light behind your step ("get rid of the highlight of the current quest"); its
  name, its place's and its piece of the line in one gold ("so they're in sync"); places' names a size up, as much air over as
  under them ("15 pixels over 15 pixels under"); the line starts at the first place's name (it "looks a little bit lonesome up
  there"), dark while nothing is done; places 30% brighter, as the list's. Passed over: `docs/history/decisions-archive.md`.
- **A map lies there twice** where you explored: `A.Map`'s `all` keeps it as strong as where it lies once.
- **"1 and A"**: the list's named place (`L.headSpots`) on each zone's map ("not the instances"), at the list's size, half way down
  its steps, "like the middle right"; the line to come black (was "too samey with the backgrounds").
- **"8 and D"**: a shade behind the words, never darker than the panel's stone, ending 62 px past a zone's longest line; the map after it
  brighter. Places to come off-white ("the bright white is too eye-catching"); Rewards keeps its white.

## Round 49: the header and the whole open chain (built 23 Dec 2026)
Asked for: the header "made much nicer", then "a clean slate" for its steps and arrow, then the open chain "in line with everything
else we've done". Drawn over the game's own render, some seventy ideas; every size is a pixel of those pictures (1.8 a unit).
What the user likes, in their words: "I like subtlety … I like things that belong … simple more than all"; not "flat … like from 1990".

**The picks**
- **The header** (`UI/Page/PageChain.lua`): 32 "just shade" over the map or dungeon painting of the step you are on; 36, one groove
  with a fine bronze edge, the steps in it, those to come lighter; "Step 3 of 6" left, "Next" and the next quest's name over the bar
  right, both within 262 px: the name cut short, the bar as wide as its steps need "up to a maximum". No link icon, no arrow
  ("We don't even really need the arrow").
- **The strip** over the open chain (`DrawerHead.lua`): 58, two even halves, "Quest chain | Rewards", on D, the list's dark. No level:
  "I think we can just have like an equal split".
- **Places** (`ChainHeads.lua`): the quest list's headings; a dungeon's, raid's or battleground's as the list's, "blue outline and the
  blue gradient there coming from the right". No card round your place ("what is that card denoting to me?").
- **A bar for each zone** (`ChainBar.lua`; round 64, 23 Dec, pick 1 of five; before: 48, one line): the page header's
  "segmented" bar, "unindent the zone names". Beside its steps only, a piece a step; names 20 in, as on Rewards. The header's steps
  to come as black (`L.chainLine.ahead`). Released, not seen in game yet.
- **One place only** ("handle the design better for whenever it's a chain of only 2 steps"): its steps a little apart.
- **Finished steps folded** when the chain is higher than the map (`ChainFold.lua`): 64 "From above": "9 steps done", "in 4 places"; the
  places before yours. The whole line is the button; they slide out in a quarter second; it stays put while the steps scroll. It starts
  shut each time the chain opens.
- **The foot** (`Tray.lua`), 60 px: the last step's item; with none, the chain's experience and its biggest reputation.
- **Rewards** (`TrayLists.lua`): the same headings, bars in the header's groove.
- **The party**: 65, the quest list's pill, and 68, tighter: `party.md`.

**Seen in the game (the user, 23 Dec 2026: "overall, loving it"), then**
- **Places are headings only**: "I don't think we need that interaction". No light, no click, no tooltip.
- **All steps one size**: "I don't know if I actually like the fact that the one that you're currently on has bigger text. It's a bit
  off-putting". Yours stands out by its gold name (white before) and the gold on the line.
- **Rewards has no piece of the line beside each step**: "why does it look weird and broken looking?" Too short for its slot;
  the step's colour and "Done" / "This step" say the same ("Yours" before: "what does the word yours mean?").
- **Rewards goes from edge to edge**: "uneven spacing on the left compared to the right". Headings, steps and bars 20 px in on both
  sides, the items where they were, 45, "as like an indentation".
- **"9 steps done"** stands half way between its two lines ("nicely vertically centered"): as much air over its capitals as under
  them in the game (text goes on whole pixels: `mid` a whole one); its arrow level with the small letters.
- **Reward icons' edges in the item's colour**, in Rewards and at the foot, as the quest page's (`ns.RingColor`).
- **Two text sizes** where there were five: 12 for the header's "Step 3 of 6" and the strip, 10.5 for all else.
  Then, on the user's "a size up", 12 for steps, places, "9 steps done" and Rewards' headings and steps ("A").
- **What to do starts under the level** (24 Dec: "Under the level"; not the name: archive). Not your
  count ("we already can see our progress based on the quest page"). 8 px over the name and under the last line.
  One line, however long (round 59: "only 1 line long, and the rest of it gets the ellipsis"); the quest page has it whole.
- **The header 52 px high, not 46** (`L.chainBand`): the bar had 3 px under it and 10 over the words. As high as the Back row over it;
  the strip on the left goes with it. Its words start and end where the page's do.
  Then ("correctly spaced top and bottom?") the words 1 px and the bar 1 px down: 8 over, 9 between, 8 under.
- **Smooth steps** (`Groove.lua`): "a wee bit pixelated". The art was five times too big and the steps ended between screen pixels.
  Now two dots a pixel, all in whole pixels of the screen.

**My calls**
- As bright as the list's zone maps by its own table (round 55, `zone-headings.md`), `bright` and `paint` in `L.chainPlace` times that.
- A dungeon Questie files in parts ("Blackrock Depths Shadowforge City") is one place by the dungeon's name.
- The finished green goes deeper where a look's gold is near it (`colours.md`, round 69).
- At the maximum level the foot says the reputation alone: none of the experience is yours.

# Before it: round 44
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
  Ticks tried first: "I'd rather they be a green of sorts"; ticks crowd a 16-step bar. So: finished steps the
  list's own green (in every look), yours gold until it is handed in, dividers two screen pixels wide.
- **Rewards**: "a fade at the bottom to let the user know that there's scrollable stuff". There was one, 30 px high, and
  Drakefire's view was cut between two factions, over nothing. Now on both views it always reaches a line of text.
  None over the empty end.
- **Only your step stands out.** "The completed quests … are, I feel, a bit big, but I'd like to see maybe some ideas":
  every piece reviewed on real shots (https://claude.ai/artifact/13bUGEBy6awiXXg735sVxe). It kept the next step as big as
  yours: "Why is egg collection then having its objective and same font size even though we're currently on egg
  freezing?" So the simpler rule (picked: "yes, build the simpler rule"): yours with its objective; finished steps 30 px apart, a
  softer green (the tinted looks keep their own); every step still to come grey, name only; a click shows its objective.
- Name only is Settings > Quest chain > "Steps with details: Current", the default; the user's was "Unfinished" and was set to it
  for them. "Unfinished" still gives the objectives back.

## Built
- **The header**: the page's first 46 px, over its scroll area. The whole bar shows and hides the chain; a right-click goes
  Back. No chain: no header, the page starts where it did.
- **One band** (`UI/Frame/ChainBand.lua`): the header and the panel's strip are the same bar; the one under the pointer lights, edge
  to edge. The bronze foot line of the bands above stays over it.
- **The panel** (`UI/Drawer/`): the steps under the place they are done in (`Logic.ChainParts`); the one on the page lit between two
  lines.
- **Side quests** under their step, set in, with a bar of their own; many shut in behind "4 more" (`UI/Drawer/Chain/ChainMore.lua`): `chain.md`.
- **A step on the page** (`UI/Page/PageStep.lua`): its title, level, kind and place, "Done" or "Not yet", what to do and
  who takes it, "Given by", its rewards; the paper a little paler; one button, "Back to your step". No story text: the
  game gives none for a quest you don't have.
- **Rewards** (`UI/Drawer/Panel/TrayLists.lua`): the items a step at a time, the XP on your own bar, every faction with
  your standing. Hovers give the whole chain, what you have had, what is to come.
- Every colour goes through `ns.Paint` (`colours.md`), so a look changed in Settings changes the open window.

## My calls
- A step clicked turns the docked map to its place. Your own step, the same step again, the Rewards view, Back, a
  right-click or shutting the chain lets it go.
- The view isn't saved: another quest starts on Steps. The Rewards view never makes the panel shorter.
- The chain in a tab on the page went 24 Dec 2026 (`settings.md`).
- Kept as they were: the settings (Step detail, Step text on, XP on each step), a
  row for every quest in the chain, yours scrolled into view.
- Spoken's read-aloud button shows on a step's page too, when it has that quest's audio.
- A chain Questie knows nothing of has no foot; the Rewards view then says "Nothing from this chain".

Found in the game and fixed (22 Dec 2026): `docs/history/decisions-archive.md`.
