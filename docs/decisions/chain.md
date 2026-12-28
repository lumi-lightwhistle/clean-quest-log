# Decisions: the chain pane

The quest chain pane, word for word: the whole chain, its rows, XP, beads and rail, the step line, the party count,
and the chain over the map. Since round 44 (22 Dec 2026, `chain-panel.md`) the rows are grouped by place, a clicked step
opens on the page, the rail is one unbroken line 2 px wide, and the "Quest chain" line is the page's header; the rest holds.

## Build 2: chain and tray (12 Dec 2026; mock P open, builds 1 to 3)
Superseded parts: `docs/history/decisions-archive.md`, Build 2: chain and tray (item 1, the wider window; item 6, the tray)
and "The quest chain before round 44" (item 5, the rows; build B's item 3).

2. **The user's answers:** Esc shuts the pane first, then the window; the page's red "Quest chain · step N of M"
   line opens the pane; only Default matters beyond Classic (Alliance, Horde, Elune and the leather band parked).
3. **It needs Questie itself** (`ns.HasChain`; since 28 Dec 2026 no trace of a chain without it: `app.md`,
   "No Questie, no chains"). The wish (`cdb.drawerWant`) is kept, so the pane comes back when Questie gets ready.
4. **The boxes sit 2.5 left of the brief's**, as P1's outer edges do (the pane x 831.6, w 254.6; the tray under it on
   the frame plate). The map slot (`F.mapSlot`) is 0 high until build 3; its gold foot rule shows only when it has
   height.
7. **The "Wax seal" idea is removed** with the tab (16 switches). Unused now and kept until the user says: `Seal`,
   `Chevron`, `PathRing` TGAs and the drawer skin's `chain_*` TGAs.

## Design round build B: XP in the chain rows and the quest list (12 Dec 2026; `BUILD-PICKS.md` build B)
The user's pick: **the game's XP icon and a white number** in both, as the panel shows it (playground switches
`cxp=icon`, `lxp=icon`; mock `dr.js` `xpAs()` / `xpMark()`, `dr.css` `.xpw`). Codex review owed after 16 Dec.
1. **Chain rows**: `Interface\Icons\XP_Icon` 12 square, 2.5 before the number (11, `C.xpWhite`, no "+"), the
   number still 6 from the row's right and 3.8 down; the icon is centred on the number. Done rows show neither.
4. Not touched: the XP bar's "+N" texts (build D), the Map button (build C), the map beads' "+N" (a count of places, not XP).

## The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
The user's asks, relayed by the design-round session: "see the full quest chain ... maybe a toggle on or off", "a
party icon with the number of people in your party who are on whatever stage of that chain, but concise enough that
it fits", the step's objective in the box below, and "remove the 'Leads to' section ... it's redundant. Leave 'This
step gives'".
1. The whole chain, always. First built as a cog switch ("Show the whole chain", off by default); in game the user
   found it "doesn't do anything": the chain merged same-titled steps into one row (the mock's rule; Crown of the
   Earth is 8 quests, steps 4-11, one row), so three done steps plus that row was all there was. Then the user:
   "That setting should be default and not changeable. Remove any logic not needed after ... always have the
   visibility for all quests in the chain ... always scrolled to the exact quest that we are on". So: no switch
   (an old `db.fullChain` is dropped at load), no trimming of done steps, no title merge (`Logic.Chain` makes a row
   per quest: `id`, `step`, `range` = the step as text; `lo`/`hi`/`levelHi`/`count`/`ids` went; test_chain merges
   the rows back the mock's way to keep checking against data.js). Whenever the chain comes into view (the window
   shown, the pane opened, another quest, its rows changed: `ns.JumpChain`) the current quest's row is at the top
   (held back at the content's end); an ordinary redraw keeps your scroll.
2. The party: `Data/Party.lua` ports Clean Quest Tracker's detection (`Tracker/Party.lua`):
   `C_QuestLog.IsUnitOnQuest`, the party-progress tooltip data when that answers
   "secret", then Questie's sync (`QuestieComms:GetQuest`), in that order; a member counts on a row when on its
   quest. Only Questie's sync can see a member on a step you aren't on yourself (done or
   later steps): without Questie, only the current step can show a count. CQL sends nothing and does not hook
   Questie (CQT post-hooks its comms; CQL's 1 s watchdog, `ns.CheckChainParty`, redraws the pane when the counts
   change instead). Shown as CQT's own icon (`Media/PartyIcon.tga`, copied byte for byte via `tools/art-src/`) and
   the count in CQT's badge colour at the sub line's right, the lighter shade when the whole party is on the step;
   no setting (it only shows in a group). This supersedes the non-goal "no party progress" for the chain rows only.
   The lighter shade went 17 Dec 2026 (the user: "One colour there too"): one colour for every count, `party.md`.
6. The step line (the user, from the playground https://claude.ai/artifact/Y8GGXQ4xS8XQiL6NSxFvS7: "Offer What to do
   and Where as options in game"; rows: "Only yours and the picked one"). "NPC · Zone" left the rows: with eight
   steps of Crown of the Earth called the same, five in a row said "Corithras Moonrage · Teldrassil", and the panel
   already shows the giver. Your step's row and the picked one have a second line, the step line: what to do
   (`Logic.ShortObjective`: the objective up to "and bring ..." / ", then ...", without an ending "in X" / "at X" /
   "atop X"; the default) or where (`Logic.StepWhere`: the zone, "A to B" when the hand-in is in another; an arrow
   is not in Friz Quadrata), picked in the cog menu's "Quest chain" (`chainLine`). The other rows
   are one line, 19 high (`chainRow.h1`), their party count left of the XP. The panel kept "NPC · Zone" until item 8.
7. Which rows have the step line (the user: "the option to always show the second line", "upcoming and future
   quests also"): the cog menu's "Quest chain" has a second radio group, "On your step and the picked one" (the
   default), "On steps not completed" (yours and every step after it) and "On every step" (`chainRows`). The user's word for a done step is "Completed", in the menu and the mocks.
   `Logic.ShortObjective` now also stops at the first sentence's end (". " before a capital).

Superseded parts: `docs/history/decisions-archive.md`, The chain pane: the whole chain, the party, the step's objective, Esc (items 9 and 11, the selected quest on the XP bar and its 15 segments).

## The chain's beads and rail (gone 23 Dec 2026, round 49: `chain-panel.md`) (13 Dec 2026; the user's picks in the beads round, https://claude.ai/artifact/7jWy5m4FSfR4WtwyndU4g1)
- The ask: "polish them up ... the sizes, the states ... whether we even need all of the certain states ... the dashed
  line". The user liked takes A and C: "I would like them to be user available options in the game", C the default.
- Two looks, the cog menu's "Step beads: numbered" / "Step beads: plain" (db.chainBeads, "num" by default):
  - Numbered (C): 12 discs with the step's number, yours gold with a halo, a 1.5 rail that meets the beads (gap 0);
    the user's changes to C: the rail ahead dashes 3 / 2 in whole dashes, the rail behind you dim green. The numbered
    done beads stay as they are (green with the number, no tick). Ahead stays C's dim grey (#4d463c).
  - Plain (A, the user's parts): the flat disc, 8; yours the gold halo; done green with a tick; ahead the grey ring;
    a 2 rail, 1.5 short of each bead; ahead dashes 3 / 2 in whole dashes; under yours like the rest ahead; behind you
    dim green; ahead grey as before; titles at 21; nothing new when ready to hand in.
  - Later the same day (the user, after the in-game check): plain is the default, and its rail is 1.5 wide (was 2;
    behind you and ahead alike, as the numbered one's).
  - Both: three states (done, yours, ahead): "next" draws as ahead (its gold ring and gold rail went). The row's
    title colours are unchanged (the next step's title keeps its brighter shade; the playground drew it grey).
  - A numbered bead shows the step's number, as "Step N of M" (quests on one step share it); the Route tab's beads
    match the list (the same art and rail; plain at 3 / 4 size; numbered with the leg's first step, so a number is
    always a step's: the in-game check, 13 Dec, found the leg's own count read as a step).
- Built: `UI/Drawer/Chain/ChainBeads.lua` (K.SetBead, K.SetRail, Logic.DashFit: each gap's texture coordinates fit a whole
  number of dashes, so no dash butts into a bead); Media BeadNumDone / BeadNumCurrent / BeadNumLater /
  BeadDoneTick / BeadCurrentHalo / PathDash (tools/make_art.py; PathDash went with the old settings, round 66). BeadDone, BeadCurrent, BeadNext and PathDot are no
  longer drawn (kept in Media).

## Map mode: the map is Blizzard's own (14 Dec 2026)
- MM2 built 14 Dec (`UI/Drawer/Pane/MapChain.lua`): the cog's Map mode options > Quest chain: "Drawer over the map, by the
  list" (default), "Drawer over the map, far edge", "Tab in the quest". The drawer is the chain pane and its panel,
  236 wide, as tall as its content (never past the map), over the map; the map's chain button (top corner by the list)
  shows and hides it, "No chain" on a single quest. The tab: Quest | Chain · step N of M ("Chain · none" greyed) over
  the page; the chain shows in the page's place. The page's "Quest chain" line and the row menu's "Show quest chain"
  open it in every place; "Show on map" in Map mode selects only (the map is in view). The drawer's wish is Lumi's
  (saved); the tab opens on Quest. The panel's tabs close their gaps on the narrower panel.

## The quests you did, yours, what comes next (25 Dec 2026, round 81)
- The ask: is a step "done" by its number, or only when you did it, and does a quest you skipped then look like a gap? Tested on every quest in
  Questie: by its number, 1 list in 12 called a quest done that you had skipped, and 486 lists held quests of another branch.
- The user's pick, "Stick with G", then "Yes, keep it simple". One rule: **the list shows the quests you did, the one you're on, and what comes
  next.** No new mark, line or word. Every other branch is left out, done or not, and so is a quest you can no longer do (`exclusiveTo`).
- Turned down: skipped ones below yours, in their place in grey, or under "Side quests"; a line for each other road ("it feels overdone and
  too complicated"). Parked for a round of its own, the user's idea: a tab that lays every road out over the whole map ("interesting, even
  though it's only very niche").
- Done is the game's word (`IsQuestFlaggedCompleted`); one in your log isn't. A quest needed for yours that the game doesn't call done isn't
  listed. A quest with parts (The Green Hills of Stranglethorn) comes after them; the finished ones stand before yours (II, IV, III, I).
- What comes next: the quest yours names; when it names none, the one quest that asks for it; when several do, none (Brotherhood of Thieves,
  whom three follow: Garrick is on the list once you have him). The steps are numbered in the list's order, so below yours is done.
- Built: `Data/ChainRoad.lua`; who asks for a quest is read from Questie once for each build of its database, as its items are
  (`Data/QuestieIndex.lua`, saved as `questLinks`). In game 25 Dec, a level 60's 30 chains: all 196 steps as the game has them (before, five
  quests not done were called done in two of them); a chain takes 0.3 ms.

## Auto-open chains; the map's chain button gone; the Back bar's tip (17 Dec 2026)
- The question: can a player browse a quest's chain without digging into its page? Research round and playground:
  https://claude.ai/artifact/NDoiefWAarUMiAymBAQGss (the user's picks below; every other idea there not taken).
- The user's picks, word for word: "Main idea: Today (no change)", "Card on: No card", "Step count by the link: Off",
  "Right-click > Show quest chain: Opens the page (today)", "After Back: Shuts the chain (today)", "Auto-open switch: A
  tick box on the page's Back bar, named "Auto-open chains"", "With it on, Back: Shuts it; the next quest opens it
  again", "Map chain button: Remove", "Back-bar hint: Back or [mouse]", "First-time help tip: On: "Right-click the
  quest page to close it."", and: "make the "Auto-open chains" checkbox and its label right-aligned on the Back bar".
- Why the switch (the user, earlier that day): not a new default, but an option a player turns on "so it'll be
  automatically open up quest chain ... for each quest page" and "it persists for whenever they change to any other
  quest". Its name: the user's own words, "auto-open chains".
- Only a quest the player opens or steps to opens its chain, not one selected on the way (the Ready tab, the next after an abandon): the user,
  25 Dec 2026. A chain already open stays open for it.
- Built: `Settings/Settings.lua` (db.autoChain, off; db.tipRightBack, account-wide), `UI/Drawer/Pane/MapChain.lua`
  (ns.AutoOpenChain: a click, Up / Down, the menu's Show, OpenQuest; the drawer's wish or the Chain tab;
  the chain line, the turn-in line and Back shut it for that quest only), `UI/Frame/SwapBar.lua` (the tick box, the
  list's soft one since round 60, its right edge on the fold button's; the tip: Blizzard's GlowBoxTemplate, its arrow turned up, the
  yellow x; its x or a right-click on the quest's side puts it away for good, Back alone doesn't), Options › Quest
  chain › Auto-open chains. The map's chain button and its "No chain" state went (the page's chain line and the row
  menu open and shut the chain); "the quest page" went from the hint.

## Forks, choices, what a quest needs (27 Dec 2026; five pictures, the user's pick: A, "Listed")
The user: "I would like to go with it ... whenever there's a level requirement, that we show that all the time for any upcoming quests as
you have it, along with ... the profession requirement". The whole rule was then run over all 5,130 quests, for each race and class.
1. **A fork.** When several quests ask for the last step and it names none as its next, they are listed under it: "Opens 3 quests", a
   place's heading, no bar beside them. They are no steps: not in "of N", nor in the experience, gold, reputation and items. Left out: one
   you did, one shut out, a quest's other version (one of the same name you can do again and again, handed in at another camp, is one), one
   that comes after another of them. One left: it is simply the next step. A quest that names its next still goes that way alone ("keep it
   simple", 25 Dec): no other road is drawn.
2. **A choice.** Quests that shut each other out are one step, "Choose 1 of 2", and the chain goes on where all of them lead. Sums count one
   of them; as the last step, the panel's foot shows an item of each, "Choose 1 of 2". The Rewards view: one line of gold for the step, "Or
   step 5" on the second one's items. "Depends on your choice": an earlier choice settles which (the warlock's orb: 4962 or 4963, then 4964
   or 4975).
3. **The page's header:** "Opens 3 quests" / "Choose 1 of 2" where the next one's name was, their names in its tooltip; "Opens next, After
   X" on an opened one; "Step 4" without "of 4" where it opens several.
4. **What you haven't got**, in red under the name, always, whatever "Show what to do" is; on the quest's page too: "Needs level 57 and
   Engineering 250", a standing, another quest ("Needs Blackrock Blockade", "Needs 2 other quests"). Questie's word (`IsDoableVerbose`); an
   older Questie: the level only. "Opens during this quest" for one that starts while yours is in the log. What you have already is green
   (the user, the same day: "instead of it being included in the red text, maybe like it should be green text"): "Needs Engineering 250"
   alone, or after what is missing; "Already learned" too. Not your level nor Neutral with a faction, which nearly every quest would say.
   What is missing is
   said whole: too long, on two lines in the panel, under the level's line on the page; what you have is cut to one line in the panel. Kept fresh while the window is open: 3 s after a
   skill or a standing is another (Questie looks 2 s after).
5. **Wrong chains put right:** "only one of these" is one-way in Questie (it stands on the quest that is shut out); your own race, not your
   side; quests not in this version of the game are left out unless you had them; a breadcrumb leads to its quest. "Find and speak with X"
   is no longer cut to "Find".
6. Left: Carved Centaur Totems (93224, 93225): after its choice each side goes on to its own Economic Warfare; it shows once you have chosen.

## Every quest counts, and splits that meet again (28 Dec 2026)
The user, on the night elves' Hyjal chain: "18 steps, right? But you say 14 of 14 ... I was not able to see the full quest chain and its
reward." Told the three causes: "Fix all three, yes" (counting every quest among them). This replaces "quests on one step share a number".
1. **Every quest has its own number**: Ve'han's Fall is "Step 17 of 18", was "13 of 14". Only quests of which you do one share theirs
   ("Choose 1 of 2").
2. **A fork whose roads meet again isn't the end.** The Staff of the Mountain needs three of the quests The Pact opens; the list ended at
   "Opens 3 quests" and said nothing of the last four. Now: the nearest quest that needs what no one road leads to alone (Questie's
   `preQuestGroup`), all it needs before it, and on from there. A quest that leads nowhere near it (Violent Venison) is no
   step: a side quest, below. Roads
   that never meet: "Opens N quests", as before; a quest that names its next: that way alone, as before.
3. Over Questie's 2,967 quests with a chain (a human warrior): 67 lists changed, none lost a quest its steps need, 32 that did are put
   right. No list of ours: all worked out from Questie's fields, so its corrections come through.
4. **Rewards Questie lacks: the game's own word** (`Q.GivesOf`). Questie has no items for some 400 of the new quests (Work Well Done's five
   among them), so the "Final reward" was missing. The game says what any quest gives once its data is asked for, as we do for the gold;
   where it lists more than Questie, its list shows ("Choose 1 of 5").
   - The user remembered an old fault, and it is there: the game leaves out the choices of a quest it stored in an earlier session. So the
     longest list it gave is kept in the settings (`db.questGives`), until the game's next version, and the
     quest's own page uses it too. Read again, and redrawn, when you accept a quest.
   - Seen in game after a full restart, 28 Dec: the game listed 0 of the Distiller chain's last two choices, the add-on showed both.
   - Left: a quest the game had stored before this add-on ever asked shows no choices (Saving the Best for Last, the Ectoplasmic
     Distiller's last). Four ways to make it list them failed (`docs/agents/quirks/quests.md`).

## Side quests, tucked in under their step ("E1", 28 Dec 2026)
The user, on quests a chain left out (Return to Jereman gives a ring, and nothing said so): "I don't really want any exceptions at all";
of the pictures shown, the side quests set in under their step with "the same kind of UI we do for our steps ... notches on the indents".
"Go off and build E1"; "you shouldn't patch things ... fix at the source".
1. **What one is**: a quest a listed one opens (Questie's "comes after", what names it, its parts), and what that opens in turn, that isn't
   itself a step. Under the first step after which nothing else on the list is still in its way: one that needs steps 2 and 5 is under 5, one
   that needs a side quest further down is after that; the same place before and after you do them. Each once. Two of which you do one are one step, so one group.
2. **Never listed**: what can never be done any more (Questie's `IsDoable`: shut out, its next one yours already, what it was part of
   handed in), whatever needs such a one, or another version of a quest you have (the one in your log before the
   one you did); nor what only a version not shown opens.
   One a quest names as its next is listed even when what it asks for can't be (Lightforge Ingots names Blessed Arm, which asks for the other
   Ingots): in game it comes. One of two that shut each other out is as good as the other for what comes after, unless Questie says "this
   very one" (a minus). Nothing beyond the quests a fork opens.
3. **The look**: 24 px further in, their own bar, a piece each: green done, gold in your log (your quest's second line too), black not done.
   The steps' bar runs on past them. No reward icons in the rows ("only at the bottom and in the rewards tab"), no "!", no wider pane.
4. **They are no steps**: no number, not in "of N", the experience, gold, reputation, items or "Next".
5. **More than four** under one step: three, then "4 more", a click opens and shuts it. Opens by itself when one in your log is among
   those shut in (one of the three shown needs no opening).
6. **The fold** of finished steps stops at the first place with a side quest not done: a skipped one is never folded away.
7. **On the page**: "Side quest", "After <the quest that opens it>"; under a choice whose every quest opens it, "After step 5". What it needs that isn't on the list is in red, as for a step.
8. **Repeatable ones are blue** (the user, 28 Dec 2026, on Beads for Brerufa: "like the repeatable color blue for that quest and for the fill
   in on the step"; pictures shown, "Build it"). By Questie's mark (`specialFlags`), never a list of names; a side quest's, or one a fork
   opens. Name blue; notch blue once you can take it, black before; gold in your log. Never "done" (unless it is over for good: green), so it never stops the fold. On the page
   and the map's label: "Repeatable". One that is a step of the road stays green, gold and black: it is done once to go on. The blue is
   near the game's own mark's, the same in every look (`C.rowTitle.again`, `C.chainAgain`).
9. **Questie's word as it stands** ("it'll just automatically fix on our account"): Challenger of the Gods is under Paying Back the Pact,
   though in game its board seems to need Ve'han's Fall. No list of ours.
10. **Checked with Codex** (gpt-6.3-astra), on the plan and on the finished code, until neither had a real fault left.
11. **In the code**: `chain.steps` is the road, all that is counted; `chain.rows` what is shown (steps, side quests, what a fork opens);
   `chain.opened` the last. Which and where: `Data/ChainSides.lua`; what leads to what: `Data/ChainLinks.lua`.
12. Checked over Questie's data (a night elf priest, 5,868 cases): every chain's steps as before. 76 of 551 chains have side quests, most 1
    to 6; the largest group is 14. Tirion Fordring's (Demon Dogs to In Dreams) has none: 11 steps, as before.
Dropped: E2 (the main bar broken at them), the yellow "!", icons in the rows, a wider pane. Later, only if asked: a story tab over the map.
