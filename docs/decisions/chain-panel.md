# Decisions: the selection panel

The selection panel at the chain pane's foot, word for word: its states, a picked step's From | To, items and chips,
the party on a step, and the panel's spacing and motion.

## Design round build A: the selection panel P3 (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\design-round\BUILD-PICKS.md`)
The user's picks: **P3 Card**, the XP as the game's XP icon with a white number, **no** level/difficulty chip, the
dungeon tag as a chip. Built 1:1 from `site/dr.js` `model()`, `P3()` and `panel()`; Codex review owed after 16 Dec.
1. It **replaces build 2's rewards tray and build 3's "Where to go"**, at the foot of the chain pane: 150 high on the
   footer's foot (sec.b0), a gold seam above it across the pane; the chain's scroll area ends at that seam
   (`F.trayLift`, 104). The footer's seam stops at C2 while the pane is open (the panel runs down beside it).
2. **Grows only when its lines need it**, as the mock's `Math.max(H0, r.H)`: a dungeon chain with items and "Leads
   to" is 152, a dungeon objective with items 164; everything else stays 150, so the chain doesn't jump.
3. **States**, in this order (Logic.Tray): a picked step, a picked objective (map pin), the turn-in ("end"), the quest
   with no chain, the chain's rewards. Picking a place stays on the map's pins; the "Where to go" rows are gone.
4. **No chain**: the panel runs up to the map's foot; "Objectives" (N of M done), each goal with its count and a
   4-high bar, then the card. A quest with no goals and no objective text gets the card alone.
5. **Items**: 30-unit buttons, the game's `WhiteIconFrame` tinted by quality, `ButtonHilight-Square` on hover, the
   stack count, the game's tooltip (`SetQuestLogItem` for a logged quest's items, else `SetItemByID`). "or" only
   between choose-one items (the mock put it between every item; it never had fixed items beside choices).
6. **Chips**: "Dungeon · <instance>" (also "Raid · <instance>") with `DungeonIcon`; "Group" with `EliteIcon` for an
   elite quest with no type tag (as the list's icons).
7. **Money and reputation**: money as the game writes it (`ns.MoneyText`, coin icons); reputation from Questie, on
   the chain and on the quest's own states (the mock showed it on the chain only; the brief asks for both).
8. **Not as the mock** (the client can't): the badge's letter spacing (no tracking in FontStrings) and the italic
   "or" (no italic Friz). Bars: `UI-StatusBar` tinted `C.barFill` (Blizzard art first) for the mock's gold texture.
9. **After the in-game check** (the user's "Yes, fix both", 12 Dec): with no chain, a goal's row picks its place as
   the old "Where to go" rows did (`ns.PickPlace`; again lets go; the picked row keeps the hover light), so a dungeon
   quest's objectives can be picked without a pin. Each reputation gets its own line (right of the items under the
   money, or after money and the first one), never cut off; past two lines right of the items the card grows 14.5 a line.

## The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
3. A picked step's objective: "Objective" (label colour) and Questie's words (`objectivesText[1]`, Logic.Chain's
   `r.obj`) under "who · where", wrapped to at most 3 lines (cut with "..." past that), the rule moving down.
4. "Leads to" went everywhere (the chain's rewards, a step, the turn-in, "Last step of the chain"); an objective's
   "Then turn in to ..." stays (it isn't in the rows), now `t.after`. Its 17 went back to the rows: the panel's
   floor is 133 (was 150); a step's objective of up to 3 lines still fits in it.
8. The panel for a picked step: From | To (the user, from the playground
   https://claude.ai/artifact/2cykt7AtxDkBREZqk8de1q, 12 Dec 2026). The badge "Step N of M" with no status word
   (the old "Done" / "In your log" / "Next" / "Later" went with it); the title without "[lvl]"; "Level N" at the
   badge line's right in the difficulty colour (nothing else: "just say level 54"; first its own line, then the
   user: "the level actually appears on the right hand side of ... step 2 of 7"); two columns, "From" and "Hand in to",
   each a caps label, the NPC and the zone (no coordinates; a hand-in to the giver is "The same person"); "Do" and
   the objective cut short (`Logic.ShortObjective`, the whole text when that cuts to nothing); on a step in your log
   your progress, the first goal not met and its count with its bar, or "Ready to turn in" in green; then "This
   step gives", XP and the last step's items. No party line: the user asked for compact options first (a mock). The
   panel is about 145 high for a step (was 133), so the chain's list is shorter while a step is picked.
   `Logic.StepWho` went; the chips and item buttons moved to `UI/Drawer/Panel/TrayItems.lua` (Tray.lua passed 400 lines).
10. The party on a picked step: the user's pick A, "Count on the badge line", from the mock
   https://claude.ai/artifact/QK1bykdPxdcArz3LFPZVwh (13 Dec 2026): the chain rows' party icon and count (CQT's badge
   colour, the lighter shade for the whole party) left of "Level N", nothing when no one else is on the step. Its
   hover box (`F.trayPartyHit`) shows "On this step", each member in their class colour with their class, then
   "N of M in your party" or "The whole party". `ns.Party.Who` (Data/Party.lua) gives the names; `OnStep` counts
   them. Drawn by `K.TrayParty` (UI/Drawer/Panel/TrayItems.lua). The lighter shade went 17 Dec 2026 (the user: "One
   colour there too"): one colour for every count, `party.md`.
12. The selection panel's polish and motion: the user's picks "All + glide-fade" (13 Dec 2026) from the review
   https://claude.ai/artifact/Jc84eBXRjEGDKCDWn6Enr5 (every state the panel has, today beside the proposal). Spacing:
   10 in from both sides (was 9 and 12), a 6 foot (was 9: the last line carries about 4 of its own), 6 between
   blocks (title, columns, objective, goal: was 3.5 to 7.5), the no-chain objectives 23 apart. Sizes: four, not
   eight: 9 capital labels, 10.5 everything read (the level, the party count, "... gives", the dungeon/group chip
   on a 14-high chip: the user's "yes" to 10.5 there), 11.5 numbers and heads (the XP, a count), 13.5 the title.
   Motion (UI/Drawer/Panel/TrayMotion.lua): on a chain, when what the panel shows changes (a pick, a place, another
   quest), its top eases to the new height over 0.2 s (1 - (1 - t)^3) with the chain's scroll area ending at its
   seam all the way; the old words fade out over 0.07 s, then the new ones are drawn (measured first on
   `F.trayMeasure`) and fade in over 0.25 s (3p^2 - 2p^3), in place, running on past the box (the user, later on
   13 Dec: "lengthen the fade in", "remove any of the layout shift off the text"; was a 0.13 s fade rising 2). A
   second click mid-way runs on from where the panel is. The pane opening, a first draw and a quest with no chain
   draw at once. Layout tray.motion. A new pick is kept in view (the user, 13 Dec: a step near the bottom went under
   the growing panel): its row glides up with the seam, 10 clear of it, over the same 0.2 s (ChainRender keepPick);
   other draws leave the scroll alone. Later the same day (the user, from in-game screenshots): no progress bar
   under a picked step's goal or an objective's count (the count says it; the panel 12 shorter there); a step
   Questie knows no NPC or object giver for shows From "An item" (dim, the quest's zone) when it starts from an
   item, and with no giver at all "Hand in to" takes the left column (an empty From read as a glitch).
