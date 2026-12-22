# Decisions: the colours (round 44, "Quest log polish", part 1; built 22 Dec 2026)

Playground: https://claude.ai/artifact/BX3iZGp8kZVGyBGarE5iSR (Iteration 8, the approved one). The other four parts of the
round (quest chain, quest page, list and header, map highlight) are later sessions'.

## What the user picked
- The user, on the colour round (22 Dec 2026): "Offer all of these as user selections that they can do inside of the
  settings. But then also allow them to, whenever they select that they can still choose for each of the individual
  parts that you've given me. To swap out different colors if they wanted to. But they can choose the presets that
  you've given for me. my favorite one currently is the game classic. It looks the best to me."
- So Settings > Colours has every look and every part: ten looks (Game classic first, the default for everyone), "My
  mix", seven parts with their swatches and a colour of your own, three sliders (Strength, Panel light, Frame light).
- Kept with it: "Panel surface: smooth". The user, earlier in the round: things "more smooth", "very high quality, but
  like not realistic". The list, the chain pane and the rewards plate drop the rock art for one soft surface (a rock
  texture can't take a colour cleanly). This replaces the plate's art in `page-rewards.md` (15 Dec); the plate's place,
  edge and words stay. The rock art itself is deleted (the user's OK, 22 Dec 2026).
- Then the go-ahead: "Yes, I want you to start building this now."

## Built
- The rules, pure: `Core/LookRules.lua` (parts, looks, sliders, what a pick may be), `Core/LookColors.lua` (what the
  picks make of every colour in `ns.C`, of the game's own art and of the difficulty colours), `Core/Oklab.lua`.
- Wearing them: `Core/Paint.lua`. A look writes into `ns.C`'s own tables, then the painters run (`ns.Paint(fn)`): a new
  region that keeps a colour from its building must be painted through it, or a live change leaves it behind.
- The surface: `UI/Frame/Surface.lua`. The buttons: `Core/ButtonArt.lua` (the game's red art, or ours in another
  colour). Saved account-wide: `db.look`, `db.lookMix` (`Settings/Looks.lua`); Game classic saves nothing.
- The settings window keeps Clean Quest Tracker's own colours in every look.
- Copper is the window as it was before the round, on the smooth panels.

## My calls
- An own colour is eased to where words stay readable on it (a dark gold lighter, a bright panel darker); the row says
  so. It is saved as picked.
- A change to a look makes My mix, which remembers the look it began as; it goes once its picks are that look's again.
  Another change made while a different look is worn starts a new mix, as in the playground.
- In the game's colour picker Cancel and Esc put the old colour back, a click elsewhere keeps the new one (the game
  calls that a Cancel; the playground kept it).
- An error in a colour can't stop the login: the window opens in Game classic, the picks still saved.

## Found in the game (22 Dec 2026), fixed
- The maximise button is the game's own while the map is docked, so it stayed red: ours is drawn over it, the clicks
  stay the game's (`ns.CoverArrow`, `UI/Frame/Mode.lua`).
- Bright golds turned green: a tint cut off at 1 in its red alone. The hue is kept now (`upTo`, `Core/LookColors.lua`).
- Nine pages ran into the "Show sections" switch: a tighter side column (`L.opt.nav`).
- A tile's picture drew its blocks in any order: one draw level each (`UI/Options/OptionsLooks.lua`).
- The settings pages hardly scrolled with the wheel (older than this work): the game gives an offset back a hair off,
  and the glide took that for someone else's move (`moved`, `Core/Scroll.lua`).
