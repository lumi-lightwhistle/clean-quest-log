# Decisions: the chain's tabs and the drawer's look

The chain panel's four tabs (Overview, Route, Rewards, XP & Rep) and the chain drawer's rounds over the map, word for
word.

## The chain panel's tabs (13 Dec 2026; the user's picks in the chain overview round, `..\CQL-session-prompts\24-chain-overview\BUILD-PLAN.md`)
- Picked: with a chain shown and no step or map place picked, the selection panel shows no chain name and is four
  tabs: **Overview O8** (the lead reward big with its line, a "Before it" row always shown, "None" when empty, and
  the number strip pinned at the foot: XP and Rep with their icons, 9 caps labels, 10.5 white numbers, 12 gutters),
  **Route R2** (legs on a rail, a new leg where the place changes, built from where each step really sends you:
  objectives' spawn zones and trigger areas, then the giver's and ender's zones; the filed zone only as a fallback),
  **Rewards W1** (a row per step with items) and **XP & rep G1** (your XP bar with the chain's XP to come, your
  standing rows). The picked tab is saved (`db.chainTab`, `ns.ChainTab` / `ns.SetChainTab`).
  **Superseded in part (14 Dec 2026; "The chain panel, rounds 1 to 2e", below):** the "Before it" row is hidden when
  empty (no "None") and is captioned "Along the way"; the tab counts ("Numbers" and deviation 2 below) are gone too.
- The rep icon is `Interface\Icons\Achievement_Reputation_01`. The game's "Dungeon" atlas (green "Raid" for raids)
  replaces `Media/DungeonIcon.tga` wherever a dungeon is marked (panel chips, the page's tag, the Route's beads);
  its art fills 75% of the tile, so it is drawn 1.4x its box, centred (Layout `swirl`). The TGA stays in the repo.
- Numbers: Layout `tray.tabs` (strip at y 6, 10.5 labels, gold line 1.11 under the label and its count, rule at
  21, body 27 down and 100 high, 25 per wheel notch); its `over`, `route`, `rewards` and `gain` blocks.
- Open deviations (built as the mock's code, not its plan text, or where the game differs):
  1. Route opens with the leg before yours at the top (the mock's code); the plan text says yours first in view.
  2. The gold tab line spans the label and its count (the mock).
  3. No -0.5 letter spacing on the caps labels: the game has none.
  4. The XP box's tooltip uses the mock's lines, not `ns.XPTooltip`.
  5. A step that gives more than one item counts as a choice (the mock's rule; the database can't tell choose
     from get).
  6. Route beads reuse the chain rows' Bead textures (no new TGAs).
  7. XP & rep shows "Nothing more to gain from this chain." when there is neither; a faction the client doesn't
     know yet shows as Neutral.
  8. Levels shows one number when the chain's steps are all one level.
  9. Raids are a fixed list of area IDs (`Logic.RAIDS`).
  10. The page's Raid tag still has no icon (unchanged; only Dungeon had one).
- Later the same day, from the user's in-game screenshots (the Drakefire Amulet chain, 16 steps), checked in game:
  - Before it: "show each ... quest reward as one item ... up to 4, and then just do a plus and then how many other
    rewards there are, because we have a rewards tab". An icon per item, side by side, nothing overlapping (Layout
    over.before, 16 square, 4 apart, `max` 4), then "+N" in the label colour; its hover lists the rest by step. A
    choice no longer fans anywhere: the lead shows its first item, its hover lists the choice.
  - "The reputation isn't being shown": Forever has no `GetFactionInfoByID` (it errored, so every standing read
    Neutral) and the tab showed only reputation still to come (none on the last step). Standings now come from
    `C_Reputation.GetFactionDataByID`; the tab lists every faction the chain gives reputation, its whole-chain amount
    on the right (as the Overview's strip; dim when all of it is earned), the part still to come as the bar's ghost;
    the hover gives the whole chain, earned so far, you now, and still to come / after the chain when any is left.
    Header factions with no standing of their own (the database gives "Alliance" a share of every capital's) are
    left out of the strip and the tab.
  - The box before the percentage was the arrow, which the game's fonts lack: "55% to 59%", "+110 to Honored".
  - The tabs: "we have the divider, but whenever we click on one of the tabs, it highlights that particular section
    of the divider". One rule; the picked tab's part of it gold, as thick as the rule.
  - Found in the review: Route showed the descenders of the leg above under the strip (legs now 26 apart, the line
    12 down, opening 2 above the leg before yours); Rewards' "Pick 1 of 3" was cut off ("Pick one"); XP & rep ran 0.5
    over its body and showed a thumb (4 after the XP bar, was 5); item names that load after the draw stayed "?" in
    the hovers (the tabs draw again when such an item loads, and hovers read the name the client has then).
  - "Show each step's own items when clicked" (the user, after asking whether Abandoned Hope's three pieces belong
    to the chain: they do, step 9's choice, Wowhead agrees): a picked step's panel lists that step's items (it
    listed only the last step's). One rule for a choice everywhere (`Q.PanelItems`): a quest in your log, the
    game's choices; otherwise more than one item from the database is a choice. Still wrong for a quest with a
    choice and a fixed item (Jail Break!: one of two blades, plus Ward of the Elements): the database can't tell.
  - No "or" between a reward's items (the user, same day: "not even aligned correctly ... take away the or"); the
    words say it, the user's labels: "... gives" (all given, or one), "... gives one of" (a choice), "... gives one
    of 2, plus 1" (a choice and more besides: the choices, then a faint line centred in a wider gap, then the rest;
    take B, "make sure it's even on each side") and "... gives one or more of" (several from the database, which
    can't tell). The tabs say the same: Rewards "One of" / "One of 2, plus 1" / "One or more" right of the icons
    (the label column cut "One or more"; it keeps "The end" / "Yours"), the Overview's lead
    "One of N" ..., the hovers "Choose one:" ("And:" before the rest) or "One or more of:". A logged quest's panel
    now shows what it gives besides its choices (it showed the choices only).
  - The picked tab's gold part of the rule runs 4 past its label each side (the user: "a wee bit extra ..."); the
    tabs start 4 in, so the first tab's gold starts with the rule.
  - The Overview's lead (the user, same day: the group's list in its hover "makes it look like it's a broken
    tooltip"): the first item's icon with its own game tooltip and its name, then "+N more" in the label colour
    (the Rewards tab has them all, and keeps "One of" / "One or more"). Before it was already an icon per item.
  - A type and size review of the four tabs against the chain work (chain rows 12 / 10.5, the panel 9 caps / 10.5 /
    11.5 / 13.5, item buttons 30): Rewards icons 26 (the Overview's lead), 4 apart, rows 32, "Yours" / "The end"
    10.5 (were 18, 1.2, 22 and 9: "looks very small ... the icons are small"); Route's steps line and "Done" /
    "You're here" 10.5 (were 9, the only plain 9 text in the chain work), legs 28.5 apart; Before it icons 20
    (were 16). XP & rep and the Overview's strip already matched the panel (10.5 values, 9 caps keys, 11.5 XP).
  - Later still (the user, after the in-game look): the tab reads "XP & Rep" (a capital R). The chain list's band
    shows only on the step you picked, not on your step by default ("difficult ... to discern that we've actually
    selected that quest"); your step keeps its bead and title colour. A picked step or place has a close X at the
    badge line's right (the window's red exit art, 15 square, centred on the line, 6 after "Level N"): "another
    avenue ... to indicate to the user that this is a view that they can kind of back out from"; a click on the
    row still lets it go too. The beads and rail went to their own round (https://claude.ai/artifact/7jWy5m4FSfR4WtwyndU4g1).

## The chain panel, rounds 1 to 2e (14 Dec 2026; memory `cql-chain-panel-round`, notes `chain-panel-picks.md`)
Built and checked in game the same day, without Codex (the user's choice). Playground "Chain panel round 2"
(https://claude.ai/artifact/4peNnfijUd2htMyZVkwQ4o, source `..\CQL-session-prompts\31-chain-panel\`; round 1 on its
superseded page).
- The ask (from notes): fix the map's chain button (square, gold lines top and bottom only, a soft fused-link glyph),
  make the chain panel over the map less flat, drop the tab counts (done first: Overview · Route · Rewards ·
  XP & Rep), and rethink "BEFORE IT · None" and the panel's text.
- Round 1, picked (from notes): the button a full thin rim (b2: bronze `#8a6d3b`, gold when open or hovered, 0.8
  thick, on a dark gradient); the glyph an interlocking gold pair at 15 (`chain_pair` in `tools/make_art.py` makes
  `Media/ChainLink.tga`, which the list's and the page's chain icons share); depth d4, `SoftShadow.tga` (12, alpha
  0.6) on the map side and below and a 0.8 bronze line on the drawer's open sides (`F.mmEdge`); "Before it" hidden
  when empty, else "Along the way" with its icons from x 92; the step line drops "<Giver> wants / needs / would like
  / wishes you to" (capitalised, no pronoun) and cuts "in the ..."; the reward line "Reward for step N"; "+N", its
  hover listing them all ("One or more of these"); the strip and the tabs otherwise unchanged.
- Round 2, asked (relayed by the parent session, from notes): split the tabs or the step view from the steps (the
  user suggested the window's gold border); the top always flush under the header (no double line), the foot flush on
  the footer when the panel reaches it, the foot line kept when a short chain stops above it; a strict type review
  ("Quest chain / Step 2 of 3" and the step titles felt big).
- Round 2, picked: "B, B and A", then the shelf "half as harsh" (the notes read "A" as h1 + r1): a gold seam between
  the steps and the tabs (`GoldSeam`) over a darker shelf, "Fade down + lighter steps" (k7: steps 22-32 %, shelf
  32-58 %); flush, tucked under (e2: no top line, tuck shades under the header and on the footer, the foot line only
  on a short chain); the header "Small, one size" (h1: 16 high, 10.5); "All small" titles (r1: rows 27 / 17).
- Round 2c (20:03; the user, from notes: the header's text one size, at or above the rows' 10.5): the tabs spread
  evenly along a square-ended rule, the first and last 4 in from its ends; the header 22 high, shade 0.5, "Quest
  chain" and "Step N of M" both body (12).
- Round 2d (20:16) is in "Swap's right-click Back and the page's type" (the chain panel, same day): the header's
  hairline, "Step N of M" small, the step titles body (12) again (rows 31 / 19, from notes), replacing round 2's
  titles.
- Round 2e (20:32; from notes, which don't say who asked): the chain tabs fit the Overview when there is no "Along
  the way" (`Logic.TabsH`; with it, still 133), and the number strip is centred between its rule and the foot you see
  (a short drawer's foot line, else the footer's seam).

## Swap's right-click Back and the page's type (14 Dec 2026)
- The chain panel (same day): the sub-header gets a grey hairline under it, "stronger in the middle and then kind of fades
  out as it kind of goes towards the edges"; "Step N of M" a size down (small) under "Quest chain" (body); the step titles
  "a slither bigger" with the second line kept: on the scale that is body (12), the user's pick over an off-scale 11.25.

## The Overview's middle (17 Dec 2026): `chain-overview.md` (round 42, Showcase; supersedes O8's lead and "Along the way")

## The whole tab clickable, Rep as one total, the maximum level's XP bar (21 Dec 2026): `chain-overview.md`
