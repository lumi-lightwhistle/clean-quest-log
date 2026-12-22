# Decisions: the chain's rewards, their words and clicks

What still holds of the Overview and XP & Rep tabs' rounds (13-21 Dec 2026). The tabs went with round 44
(`chain-panel.md`); their rounds word for word: `docs/history/decisions-archive.md`, "The quest chain before round 44".

## Still so
- "Final reward" (the user: "final reward and earlier rewards are better"), now the panel's foot.
- **"Just the choice"**: "Choose 1 of 3", "Choose 1 of 2, plus 1", "One or more of 3" (the database can't tell), "All 2"; no
  item's name, as naming the first felt presumptuous. One item: its name (`Logic.ChoiceWords`).
- One rule for a choice everywhere (`Q.PanelItems`): a quest in your log, the game's choices; else more than one item from
  the database is a choice.
- The icons behave as items do in the game: its tooltip, Shift links in an open chat box, Ctrl tries it on (`ns.ItemClick`,
  Core/Widgets.lua). The user, 17 Dec ("Add them"): the quest page's reward items too.
- Standings come from `C_Reputation.GetFactionDataByID` (Forever has no `GetFactionInfoByID`); a faction the client doesn't
  know yet is Neutral. Header factions with no standing of their own ("Alliance") are left out.
- Every faction the chain gives reputation with, its whole-chain amount at the right, the part to come as the bar's ghost;
  all earned: dim. The words are "to", not an arrow (the game's fonts lack it): "55% to 59%", "+110 to Honored".
- **The maximum level** (the user, 21 Dec: "make it like it's completely filled up, or grayed out ... to kind of help
  indicate that you're not going to get anything for that"): the bar full in the window's grey stone, "Maximum level", no
  percentage, nothing to come. One test: `ns.M.player.atMax`; one stone: `ns.XPStone`.
- Not taken: "Best for you", Progress, Up next, Who & what or Travel blocks.
