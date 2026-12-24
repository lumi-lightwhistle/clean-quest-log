# Decisions: the colours (round 44, "Quest log polish", part 1; built 22 Dec 2026)

Playground: https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR (Iteration 8, the approved one). The other four parts of the
round (quest chain, quest page, list and header, map highlight) are later sessions'.

## What the user picked
- The user, on the colour round (22 Dec 2026): "Offer all of these as user selections that they can do inside of the
  settings. But then also allow them to, whenever they select that they can still choose for each of the individual
  parts that you've given me. To swap out different colors if they wanted to. But they can choose the presets that
  you've given for me. my favorite one currently is the game classic. It looks the best to me."
- So Settings > Colours had every look and every part: ten looks (Game classic first, the default for everyone), "My
  mix", seven parts with their swatches and a colour of your own, three sliders (Strength, Panel light, Frame light). **Since
  round 66 (23 Dec 2026, `settings.md`): Settings > Theme**, the ten looks; of the worn one Quest names, Completed and
  Buttons can be changed, kept with that look. My mix, own colours and the sliders are gone. **Own colours
  are back since round 68, in Edit mode only: `edit-mode.md`.**
- Kept with it: "Panel surface: smooth". The user, earlier in the round: things "more smooth", "very high quality, but
  like not realistic". The list, the chain pane and the rewards plate drop the rock art for one soft surface (a rock
  texture can't take a colour cleanly). This replaces the plate's art in `page-rewards.md` (15 Dec); the plate's place,
  edge and words stay. The rock art itself is deleted (the user's OK, 22 Dec 2026).
- Then the go-ahead: "Yes, I want you to start building this now."

## Six kinds of quest, three kinds of step (round 80, 24 Dec 2026)
The user: "Why is level only color different from by difficulty?"; "we need more customizability around the quest colors in themselves, all the while
helping ensure the user knows exactly what he's changing"; of picking them one kind at a time: "I very much like the direction". How it looks: `settings.md`.
- **Six kinds** (`Core/QuestKinds.lua`): Very hard (5 or more levels above you), Hard (3 or 4), At your level (within 2), Easy (3 or more below), Very easy
  (far below), Ready to hand in. **Each has two colours, its number's and its name's.** Three steps: Finished, Yours, Later, a colour each: the name, its
  number a little darker, its piece of the bar.
- **Four looks** set all six at once: Full colour, Soft colour (number and name), White names, Gold names (only the number coloured). Another look
  picked drops the player's own kinds, not their other colours; Undo brings them back.
- Kept with the theme like any own colour (`db.lookTweaks[theme].own`: `hardNo`, `hardName`, `stepNow` ...). `ns.QuestInk(q)`, `ns.KindRGB`.
- A number of its name's colour is a little fainter beside it, as it was; of another colour it is at full strength.
- An older save (`Settings/Looks.lua`): Edit mode's one "Quest names" colour is every unfinished kind's name and your step's; "Completed", a ready quest's
  and a finished step's. The Theme page's "Completed" choice is gone; what was picked of it is kept as those two colours.
- **My call:** your step has its own colour now, whatever look the list's names have; before, it followed them.

## A finished step is green in every look (round 69, 23 Dec 2026)
- The user: "I was accidentally wondering why all of my step segments looked the same, and the past ones weren't green or any
  kind of shade of green. I think something like that there should be made cohesive and coherent and consistent across the themes."
- Why: "Ready and done" (now "Completed") paints finished steps too. Done in gold (theirs, then Game classic's default for a day; Pine's) sat beside
  the gold of your step; Quiet done (Quiet gold, Midnight, Wine) is a grey green.
- Picked: "1, theme's green" of four sets drawn in all ten looks (the others: one green for all, the grey green, a dark gold), then
  "Build it". https://claude.ai/artifact/3q6PMtJKCnT6J7DVPRSZF5. Game classic Two greens; Quiet gold, Pine, Wine Soft green;
  Midnight Jade; Ember's Lime done 83a862 -> 6d9c43; Slate, Dusk, Iron, Copper as they were.
- So a ready quest in the list takes the look's own bright green in those too. An easy quest's green name is nearer it than to
  the game's 1aff1a: the "?" and "(Complete)" tell them apart.
- On the bar the finished green is at least 0.23 darker (Oklab) than your gold; 0.2 with Two greens, as before.
- As it was: your step gold until it is handed in, black for steps to come, "Complete" and the ticks on the page in one ink green
  (the paper is the same in every look, and a jade "Complete" reads as a link).
- Quiet done and Done in gold can still be picked in Settings > Theme, and a pick of them is kept.

## Save colours (24 Dec 2026, the user's ask: `edit-mode.md`)
- A change is worn at once and waits (`db.lookDraft`): it outlives a close and a /reload, but isn't the theme's yet. **Save colours**
  keeps it with the theme (`db.lookTweaks`); lit while there is something to save. **Back to defaults** is the theme as it comes; it
  asks first ("Click again to reset"), and is saved so at once. It takes the place of "Reset this theme" and "Reset all colours".
- Another theme picked while something waits asks: Save and switch, Switch without saving, Cancel. With nothing waiting it just
  switches. What is saved is back whenever its theme is picked again.
- The question's box (`UI/Options/ThemeKeep.lua`) shows the new theme on the log behind it. As it closes nothing is tried until the
  pointer moves (`K.Still`): Cancel had put on the log the theme that lay under the button.

## Built
- The rules, pure: `Core/LookRules.lua` (parts, looks, sliders, what a pick may be), `Core/LookColors.lua` (what the
  picks make of every colour in `ns.C`, of the game's own art and of the difficulty colours), `Core/Oklab.lua`.
- Wearing them: `Core/Paint.lua`. A look writes into `ns.C`'s own tables, then the painters run (`ns.Paint(fn)`): a new
  region that keeps a colour from its building must be painted through it, or a live change leaves it behind.
- The surface: `UI/Frame/Surface.lua`. The buttons: `Core/ButtonArt.lua` (the game's red art, or ours in another
  colour). Saved account-wide: `db.look`, `db.lookTweaks` (`Settings/Looks.lua`); Game classic saves nothing.
- The settings window keeps its own colours in every look.
- Copper is the window as it was before the round, on the smooth panels.

## My calls
- An error in a colour can't stop the login: the window opens in Game classic, the picks still saved.

## Found in the game (22 Dec 2026), fixed
- The maximise button is the game's own while the map is docked, so it stayed red: ours is drawn over it, the clicks
  stay the game's (`ns.TitleCover`, in every look since round 68).
- Bright golds turned green: a tint cut off at 1 in its red alone. The hue is kept now (`upTo`, `Core/LookColors.lua`).
- The settings pages hardly scrolled with the wheel (older than this work): the game gives an offset back a hair off,
  and the glide took that for someone else's move (`moved`, `Core/Scroll.lua`).
