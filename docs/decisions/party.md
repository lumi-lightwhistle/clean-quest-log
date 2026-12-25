# Decisions: the party on the list

How many others in your group are on each quest of the list, word for word. The chain pane's party: `chain.md`.

## The party pill on quest rows (17 Dec 2026; round 43-party-count, the user's picks)
Playground: https://claude.ai/artifact/R7mFAoQC3DouoAfvggozu3. Asked for: how many others in your group are on each
quest, Clean Quest Tracker's style and icon. The user picked the **Tracker pill**, placed **before the chain**, and:
"one consistent color", as Clean Quest Tracker 0.10.1 (an older version shaded a full party lighter; not here).
Built (`UI/List/RowParty.lua`, sizes `L.quest.party`, reads `Data/Party.lua`):
- The pill: CQT's `BadgePill` / `BadgePillEdge` (copied, `tools/art-src`), fill 0.18 and edge 0.6 in `C.party`
  (d9b86e), its person icon 12 in that colour, the number at 12 in `C.partyText` (f0e6cf); 16 high (rows are 18;
  since 23 Dec as high as the tick box, 13.9, icon 10.5, number 10.5, the user: "smaller ... to fit the row a bit tidier");
  every pill one width (the widest of 1-4), the number centred, as CQT.
- **72 "Chain by the name"** (round 49, 23 Dec 2026): always right beside the tick box; the chain icon follows the quest's name
  instead, PvP icons and tag words before the pill. (Was: left of the chain icon, whose empty slot left a gap.) Titles end before it.
- **68, tighter** (round 49): 44 px wide, was 57 (8, the person, 6, the number, 7), nothing smaller; every number's ink on one middle.
  The user: "tighten up the width … without reducing the scale of it". Made by `UI/Frame/PartyPill.lua` for both.
- Counts others in your party (your subgroup in a raid), 1-4; none, or solo: no pill and no gap. Read once
  a second, and as the log changes, while the window shows; nothing read out of a group. Questie's sync is the only source at
  a distance.
- Hover: "On this quest", each name in its class colour with its class, then "The whole party" or "N of M in your
  party" ("group" in a raid). Its clicks are the row's.
- My calls: the "not synced yet" line from the mock left out (the sources can't tell it from "not on it").
- The chain pane too, "One colour there too": since round 49 the same pill on each step (65), "On this step"; on the finished steps'
  line one for everyone on them, each once.
