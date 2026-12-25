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
  are back since round 68: "Colours of your own", below.**
- Kept with it: "Panel surface: smooth". The user, earlier in the round: things "more smooth", "very high quality, but
  like not realistic". The list, the chain pane and the rewards plate drop the rock art for one soft surface (a rock
  texture can't take a colour cleanly). This replaces the plate's art in `page-rewards.md` (15 Dec); the plate's place,
  edge and words stay. The rock art itself is deleted (the user's OK, 22 Dec 2026).
- Then the go-ahead: "Yes, I want you to start building this now."

## The quests' colours: one choice, for every theme (round 82, 25 Dec 2026; how it looks: `settings.md`)
The user: "whenever we change themes, themes should not by default change the color scheme of quests"; "whenever we change the color scheme of quests,
that will update for everywhere there are quest names"; Full colour "should be the default". For the quest list alone since later that day (next section).
- **Six kinds** (`Core/QuestKinds.lua`), each with a colour for its number and one for its name: very hard (5 or more levels above you), hard (3 or 4),
  at your level (within 2), easy (3 or more below), very easy (far below), ready to hand in. The game's own difficulty rule says which.
- **Five sets**: Full colour (first), Soft colour, White names, Gold names (these two colour the number alone) and Colour-blind, new. A set picked
  takes the place of colours picked by hand; Undo brings them back.
- An older save keeps the quest colours of the theme it wears, once, for all themes (`ns.GatherLook`).

## A chain's steps have colours of their own (25 Dec 2026, after round 82)
The user: "I've accidentally made a change there that I shouldn't have ... it's meant to be like green for ... your completed quests, and it's then the
yellow ... for your current quest, and then the future quests which haven't done are the kind of like an off-white."
- So as before round 82: finished `4aa04e`, yours `ffd128` (the gold of its piece of the line), to come `b0a795`, the level quieter (`C.rowTitle`,
  `C.rowLevel`); each theme has its shade of them. How hard a quest is doesn't show in a chain.
- Settings > Quest names is for the list, says so, and shows the list alone. No setting for the three colours.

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

## Colours of your own, kept at once (round 82, 25 Dec 2026)
- Settings > Theme colours: eight parts of the worn theme, each with swatches, the game's colour wheel ("More") and its own Reset. Each theme keeps what
  was changed in it, and its tile on Theme shows it. No Save colours and no question before another theme: Undo and Reset are the way back.
- A colour that couldn't be read is made lighter or darker by itself (`low`, `high` in `Core/OwnColors.lua`): no black names on the dark list, no
  white ink on the page. The buttons' face has the theme's eight colours only: Blizzard's red art is kept while it is red.
- As it was (Edit mode's boxes, Save colours): the archive.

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
