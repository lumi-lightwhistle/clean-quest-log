# Decisions: the chain panel's Overview

The Overview tab's middle, between the tabs and the number strip (the rest of the tabs: `chain-tabs.md`), word for
word.

## The Overview's middle: Showcase (round 42, 17 Dec 2026)
Playground "Overview middle" (https://claude.ai/artifact/HPZmn8TRhDeSpwKTh8Q6z7, v3), built and checked in game the
same day. Supersedes O8's lead (the first item, "+N", "Reward for step N") and the name "Along the way".
- The ask: rethink the Overview between the tabs and the strip (which stays) from what the data really gives: the
  inventory found choose-one known only for a quest in your log (Questie can't tell, and has no money or story).
- Picked: **Showcase** (the user: "I like Showcase"): the reward shown whole. Caps "Final reward" (the user: "final
  reward and earlier rewards are better"; a lead before the end reads "Step N reward"), every item's icon under it
  (26, 4 apart; at most 6, then "+N"; a choice and what comes besides split by the faint line), beside them
  **"Just the choice"**: "Choose 1 of 3", "Choose 1 of 2, plus 1", "One or more of 3" (label colour; its hover says
  why), "All 2"; no item's name, as naming the first felt presumptuous. One item: its name and type ("Leather
  legs", `Logic.ItemKind`). Then **"Earlier rewards"**, 7 under, as Along the way was. No items: "N steps · you're on
  X" as before. Layout `tray.tabs.over`; `UI/Drawer/Panel/TrayOverview.lua`.
- The panel fits its content always (`Logic.TabsH`): with Earlier rewards about 149 high, not 133; the steps list
  above gives the room (the playground showed it).
- The reward icons behave as items do in the game: the game's tooltip; `HandleModifiedItemClick` on click (Shift
  links in an open chat box, Ctrl tries it on); an item not loaded yet is asked for and the click finished when it
  arrives, a modifier still held (`K.ItemClick`).
- Defaults for the playground's other controls (the user didn't speak to them): choose-one stays "In your log only"
  (a built-in list from the open classic database needs its licence and Forever's quests checked: its own round);
  no "Best for you" ring; no Progress, Up next, Who & what or Travel blocks.
- 17 Dec, the user ("Add them"): the quest page's reward items (rows and pinned icons) and the Rewards tab's icons take
  the same clicks (`ns.ItemClick`, Core/Widgets.lua); a plain click does nothing, right-click still goes Back; money,
  XP and reputation medallions have no item and no click.
