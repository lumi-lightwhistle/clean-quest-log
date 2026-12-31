# Decisions: the party on the list

How many others in your group are on each quest of the list, word for word. The chain pane's party: `chain.md`.

## The party pill on quest rows (17 Dec 2026; round 43-party-count, the user's picks)
Playground: https://claude.ai/artifact/R7mFAoQC3DouoAfvggozu3. Asked for: how many others in your group are on each
quest, Clean Quest Tracker's style and icon. The user picked the **Tracker pill**, placed **before the chain**, and:
"one consistent color", as Clean Quest Tracker 0.10.1 (an older version shaded a full party lighter; not here).
Built (`UI/List/RowParty.lua`, sizes `L.quest.party`, reads `Data/Party.lua`):
- The pill (its finish: the next section, since 28 Dec): in `C.party` (d9b86e), its person icon 12 in that colour, the number at 12 in `C.partyText` (f0e6cf); 16 high (rows are 18;
  since 23 Dec as high as the tick box, 13.9, icon 10.5, number 10.5, the user: "smaller ... to fit the row a bit tidier");
  every pill one width (the widest of 1-4), the number centred, as CQT.
- **72 "Chain by the name"** (round 49, 23 Dec 2026): always right beside the tick box; the chain icon follows the quest's name
  instead, PvP icons and tag words before the pill. (Was: left of the chain icon, whose empty slot left a gap.) Titles end before it.
- **68, tighter** (round 49): 44 px wide, was 57 (8, the person, 6, the number, 7), nothing smaller; every number's ink on one middle.
  The user: "tighten up the width … without reducing the scale of it". Made by `UI/Frame/PartyPill.lua` for both.
- Counts others in your party (your subgroup in a raid), 1-4; none, or solo: no pill and no gap. Read once
  a second, and as the log changes, while the window shows (since 31 Dec 2026 with it shut
  too: "The number holds still"); nothing read out of a group. Questie's sync is the only source of news at a distance.
- Hover: "On this quest", each name in its class colour with its class (and since 28 Dec their goals: below), then "The whole party" or "N of M in your
  party" ("group" in a raid). Its clicks are the row's.
- My calls: the "not synced yet" line from the mock left out (the sources can't tell it from "not on it").
- The chain pane too, "One colour there too": since round 49 the same pill on each step (65), "On this step"; on the finished steps'
  line one for everyone on them, each once.

## The tracker's Teal rim, and how far they are (28 Dec 2026, the user's pick "Each goal")
Asked for: the tracker's new party pill, "the player icon version", in the list and the chain, and each member's progress on hover.
Shown as pictures; picked: **A, Teal pill** with **1, Each goal under the name** (turned down: 2, one line each, "9/15" beside the name).
- The pill (`UI/Frame/PartyPill.lua`, `L.party`, `C.party*`): Clean Quest Tracker 2.3.0's finish "Teal rim": nearly black, an outline of
  one whole pixel, gold at the top to teal at the foot, round ends (`PillDisc`, `PillHole`: its `PoiPill`, `PoiPillHole`). Size, place
  and one width as before; the number a pixel lower, on the person's middle. The same on the list, the steps and both folded lines.
- The hover: under each name their goals, "Skeletal Fragments: 9/15", white, green when done; all done: "Ready to turn in" alone. A quest
  with nothing to count: the name alone. Nothing known: "Progress shows when they're nearby". A folded line (more than one quest): names only.
- Where from (`P.Progress`, read only while the tooltip is open, again once a second, drawn again only when it changed): the game's
  party-progress data for those near you, in its words; else Questie's sync, at any distance, steps not in your log too: counts by the
  goals' order, named by the game's own goals, else Questie's. Never part of a list: a line the game hides sends us to Questie.
- `/run CleanQuestLog._internal.Party.fake = 2` shows two with your own progress; `= nil` ends it.
- Not known: whether the game answers for a quest that isn't in your log (nobody is counted there without Questie, which has it).
- Built, on top of the reward backup (87), seen in game by the user 28 Dec ("Looks good"); not with a real party, nor in a fight.

## The number holds still (31 Dec 2026)
Asked for: the party number goes up and down when you change zones though nobody takes or hands in a quest; "the best possible, most stable
version", in both add-ons (Clean Quest Tracker has the same, in its decisions on the party badge).
- Cause: the game most likely knows only the quests of members near you, and says no of the others just as it does of somebody who isn't on
  it. Every no was believed. Not proven on Forever: `/cqt party` with a member in another zone tells.
- What was last known of a member is kept, and only news changes it (`onQuest`, `Data/Party.lua`): the game's yes; its no once that has held for 3 seconds with
    them in sight (somebody coming or going can be in sight while the game hasn't got their quests); Questie hearing of a quest it hadn't, or
  losing one it had. Somebody far away isn't news, nor is your loading screen.
- In a group the party is looked at once a second, the log shut and in a fight too (`P.Watch`): what a member has is learnt while they are near.
  Out of a group nothing runs. Nothing is kept over a `/reload`.
- A step that isn't in your log has Questie's word alone, as before. The game's party-progress data no longer counts anybody (it knows the
  same members as the game's own answer); the hover still reads goals from it.
- Questie means to close its insides to other add-ons and answer through `Questie.API.GetPartyQuestProgress` (its pull request 8459, open on
  31 Dec 2026): that is asked first when it is there. The hover's goals go through the same question.
- Known limits: somebody far away without Questie who hands a quest in stays counted until you meet; and Questie forgets everybody when you
  leave any group, an instance's too, so far members can drop out of the count then until it hears of them again or you meet.
- Not seen in the game, nor with a real party.
