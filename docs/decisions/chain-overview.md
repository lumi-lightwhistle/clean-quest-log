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

## The tabs' click areas, the strip's totals and the maximum level's XP (21 Dec 2026)
Built and checked in game the same day (Drakefire Amulet at level 60), no design round; the user's three asks. Not in
game: a chain with a Loss box, or one full enough to drop the icons (tests only).
- **The whole tab** (the user: "it's not just the text that I have to click on ... the clickable area is kind of like
  the entire box of that tab ... overview, but plus the spacing that it has to the left, which is part of its
  padding"): a tab's button and hover are its whole cell, from the panel's top to the rule's foot; neighbours meet in
  the middle of their gap, the first and last reach the panel's edges. Words, underline and spacing unmoved.
- **Rep is one total** (the user: "get rid of the +3 bit here on the rep and just do that rep as a complete total of how
  much you would get from everything in one go. And then whenever they hover over it, it gives the breakdown"): the sum
  of every faction's gain, no "+N"; the hover lists every faction with its amount, as it did. The red Loss box the
  same: the sum of the losses, never netted off the gains (ours, following the ask).
- **The strip fits**: too little room for the 12 gutters and they share what is left, each rule in the middle; under 7
  between boxes (`strip.least`) the row drops its small icons, as its labels say the same (ours). Sized against the
  widest chains in QuestieDB: 323,310 XP, +13,375, -33,750. With four boxes a loss still cuts Levels (as before).
- **The maximum level** (the user: "whenever you're level 60, it's showing like what your percentage to the next level
  would be ... make it like it's completely filled up, or grayed out ... to kind of help indicate that you're not going
  to get anything for that regardless of the XP"): the XP & Rep tab's bar is the window's bar's grey stone, full, with
  "Maximum level", no percentage and no part to come; the chain's XP total stays at the right, dim (ours). The
  XP hover (that tab's and the Overview's) gives the chain's total and "Maximum level", no "Still to come". One test for
  both bars: `ns.M.player.atMax`; one stone: `ns.XPStone`.
