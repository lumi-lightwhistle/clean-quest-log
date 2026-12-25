# Decisions: Edit mode

Round 68 (23-24 Dec 2026): a mode in which a click on any part of the log opens that part's settings. Pictures (private):
https://claude.ai/artifact/9D948UqsmbAsmJEn2KwW8k (the first set only; the later sets were stills in the chat).

## What was asked
- "like Ellesmere UI did recently, where like it allows them to enter a mode and click on anything, and that would open up the
  setting bit for that exact setting ... be able to tweak something that they wanted very easily ... and this would go across all."
- Built on "Yes, build it. But I want you to take inspiration ... a bit of copy review" (`settings.md`, "The words").

## What the user picked
1. **The way in:** the words "Edit mode" and a small switch in the title bar: "this is like a mode really you go into". Not a
   lit button like the sort's, not a click that Settings or the cog starts, not a menu row.
2. **The title bar's four buttons** (settings, lock, maximise, close) are squares, 30 px, 6 apart (dark boxes then, red
   since round 76: below); the switch stands left of them after a gap and a thin line. While the map is docked ours are drawn
   over Blizzard's own two, the clicks theirs (`ns.TitleCover`).
3. **The settings open beside the part**; a **thin line** goes round it, and its name shows as the pointer is on it; a **card over
   the map** says the mode is on: "Click any part", then Quest list | Quest page | Quest chain, then All colours.
4. **Ten colours, each for one kind of thing** ("granularity and detachment"; "it changes quest list titles. Like throughout ... it
   would affect the chain as well"): quest names, completed, zone names, titles and labels, the quest page, highlight and icons,
   the map path, buttons (and their words), frame and lines, backgrounds. Each is the theme's until it is changed, kept with its
   theme, and changes nothing else. **This brings back colours of your own**, which round 66 took out of the settings pages: they
   live in Edit mode only.
5. **All colours**: the ten in one list on the card, picked where they stand: "I think that's pretty neat".
6. **No box for what is a button already:** "I don't think we need to be able to click on pin and sort ... those are already
   buttons". So search, All / Ready, the plus, the title bar's four, Auto-open chains and the chain's two tabs work as usual.
7. **Every box has one shape:** its name; one grey line saying where it is seen; its colour; one or two settings; Undo and "More
   settings", which opens the settings window on that page. Nothing on "what else changes": the log shows it, outlined.
   Undo puts back all the box holds as it opened; in the settings window, a pick made in a box is the last change like any other.

## After the user tried it (24 Dec 2026; every control then clicked in the game)
- **All colours stays open** when the card's Quest list | Quest page | Quest chain is clicked: "kind of hard to fluidly be able to
  see what settings are changing what". A part's own box still goes with its part.
- **Save colours** and **Back to defaults** in the boxes and on the Theme page, and a question before another theme takes colours
  that aren't saved: "There should be a save button"; "I'm lost as to how to get back to my starting point"; "we kind of say, oh,
  this will override ... your custom changes". How it works: `colours.md`, "Save colours".
- Frame and lines, and Backgrounds, changed nothing: a theme has parts of those names too, and they went there. Fixed.
- Found besides: near-black swatches taken for the same colour (three of seven backgrounds shown); a swatch's tooltip over its
  row (the name is said in the row now); quests faded at the list's ends outlined and clicked (Background opens there now, which a
  long list showed nowhere); a background picked with the zones over it (they fold while the pointer is on its box, as in
  Settings); names cut at a window scale other than 100%; a hidden list back for good once the log was closed in Edit mode or
  Settings.

## A quest's own kind, in two clicks (round 80, 24 Dec 2026)
The user, of the way in through Settings: "It's quite a lot of clicks ... maybe like if there is any improvement to be done". Shown as a picture, then "build it".
- **A quest clicked opens the colours of its kind** (`colours.md`, "Six kinds of quest"): "Hard quest", "3 or 4 levels above you", Number and Name with ten
  swatches and the wheel each. Only quests of that kind are outlined with it, and the tag over a quest names its kind. A step the same: Finished steps, Your
  step, Later steps. So "Quest names" and "Completed" are no longer boxes; "List text size" left the box: it is under Quest list.
- More settings opens the part of the page that has it, at that kind or step.
- My call, not drawn: All colours has nine rows, the first "Quest colours", which opens Settings > Theme > Quest names: six kinds of two won't fit a row.
- Seen in game, 24 Dec: a quest's box, Undo, All colours. Not: a step's box, Save colours.

## The cog and the padlock light up while in use (24 Dec 2026)
The user: "whenever we have like our icons there where we have it unlocked, or whenever options has been clicked and we are in
options, we should do the same kind of glow styling or the active styling as we do with the sort, the list icon, things like that".
- The cog is lit while the settings window is open, however it opened or shut; the padlock while the window is unlocked, so it is dim
  after a reload and each time the log opens. The sort button's own lit look then; a gold rim since round 76 (below).
- The Edit mode switch, the maximise button and the close box stay as they were: the switch shows its own state, and a click on
  either of the other two shuts the log, so neither is ever in use while it can be seen.
- `b.Light(on)` (`UI/Header/HeadBox.lua`), called from `Lock.lua` and `OptionsWindow.lua`. Not in game yet.

## The title bar's four in Blizzard's red again (round 76, 24 Dec 2026)
The user: "it's possible to do the same style of Blizzard buttons that we have today ... where they're the red version ... the
golden bit, the same as ... the back button and the abandoned text and untrack, but bring back the style that we had before. But
just make them fit as good as we do right now ... but also make sure that the cog and the lock do the golden light up". Picked from
four, each with two ways to light: "B, gold rim". Pictures: stills in the chat.
- **The button is Back's and Abandon's**, cut to a square from its own two ends, 30 px: one picture up, one pressed (`Media/RedUp`,
  `RedDown`: `tools/make_art.py`). All four from it, so all as big and as centred; before, the arrow and the X were Blizzard's whole
  picture, whose rim is smaller than its square, and the cog and the padlock had no pressed look. Our own icons on all four.
- Pointed at: Blizzard's own light. Pressed: pushed in, the icon 2 px right and down, dimmer.
- **In use** (the cog, the padlock): the rim turns gold, red inside, a soft glow round it. Today's glow alone got lost on red.
- A theme with its own button colour (Midnight, Pine ...) has them in that colour, as its Back and Abandon.
- 1 px lower, the Edit mode switch with them: they stood 1 px high between the bar's two gold lines.
- The row below keeps its dark wells: the window's own buttons red, the list's dark.
- Replaces the raised look of the same day (the bar's stone, a shade lighter; "go with B"), which was never committed.
- Not picked: as it was before round 68 (A); red with today's thin gold line (C); a darker red until pointed at (D); a dark ground
  under the lit icon (B2); Blizzard's own arrow and X.

## My calls
- Off with the switch, with the log (Esc shuts both at once, as before), as a fight starts and as Settings opens. The log is then
  as the player left it: the view, the quest, the chain.
- What lies on the parchment is outlined in dark: the light line is lost there.
- A colour that couldn't be read is made lighter or darker by itself (`low`, `high` in `Core/OwnColors.lua`): no black names on
  the dark list, no white ink on the page.
- "Highlight current zone" (`zoneHigh`, on) is new and only here: off, your zone's name is as the others' in the list and chain.
- The wheel goes through to the list, the page and the map; a box takes it, so nothing moves under it.
- The buttons' face has the theme's eight colours only: Blizzard's red art is kept while it is red.

## Where it is
- What can be clicked in an area, it says itself, beside what draws it: `UI/List/ListParts.lua`, `UI/Page/PageParts.lua`,
  `ns.ChainParts` (`ChainSteps.lua`), `ns.PathParts` (`MapPath.lua`). A row or a block built another way: its line there too.
- `UI/Edit/`: `EditMode.lua` (on and off, places, clicks), `EditParts.lua` (all of them, asked afresh each frame),
  `EditBoxes.lua` (what is in each box: a new part starts here), `EditBox.lua`, `EditColors.lua` (swatches, the game's colour
  wheel), `EditAll.lua`, `EditCard.lua`, `EditMarks.lua` (the lines), `EditSwitch.lua`. Sizes: `Core/Layout/Edit.lua`.
- The colours: `Core/OwnColors.lua` (which of `ns.C` is whose: a new colour of `ns.C` goes into one of them), saved in
  `db.lookTweaks[theme].own`, until then in `db.lookDraft` (`Settings/Looks.lua`).
- The controls and the pictures are the settings window's own (`ns.Opt`), so a new heading or background shows here too.
- Tests: `tests/test_edit.lua`; `colours` holds that no colour is two kinds' and that all of them repaint the whole log at once.
