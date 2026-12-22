# Decisions: the quest page's rewards

The rewards on the quest page, word for word: the medallions, the ink rows and the hollow, the pinned block and its
step-down, its plate, and the reputation medallion.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
Superseded parts: `docs/history/decisions-archive.md`, The test-and-fix pass (item 5, the reward plates: replaced by The rewards block).

## The rewards block (14 Dec 2026)
Our rewards block (db.mapRewards "cql"), from a playground of three rounds (`CQL-session-prompts/33-rewards`, the
artifact "CQL rewards"). The user's picks: "Go for row under heading. For the reputation, go for figure plus count.
And then for fixed items, just go for ink rows", on round 3b's "soft hollow, deeper ... flush with ... the rewards title
and also the reward below ... a wee bit of padding for the inside".
- XP, money and reputation are medallions (Codex's bronze ring, `Media/MedalRing`, round a circled icon; the figure
  beside it) in a row under the heading's rule, wrapping when the row is full. Reputation is ONE medallion however many
  factions ("can be 5 or even 6 ... long names"): the biggest gain (or the smallest loss) as its figure, the count on a
  badge (`Media/CountBadge`) when more than one, every faction in its tooltip (gains green, losses red).
- Choices: two columns of ink rows (a 28 icon with its quality ring, red when unusable; the name in quality ink, two
  lines at most) under "CHOOSE ONE · 1 of N" in small caps, in the soft hollow (`Media/RewardHollow`, nine-sliced, the
  playground's "hollow2" made in `tools/make_art.py`): its edge on the page's edges, 9.6 / 10.6 of room inside.
- Fixed items: ink rows under the hollow ("ALSO" when there are choices); a lone one takes the full width.
- No chosen-reward glow or picking: the log is read-only ("we're never going to be accepting in here").
- The old plates and cells (`K.MakeReward`, `K.MakePlate`, pools labels / cells / plates) are gone; Blizzard's block
  (`PageRewardsBz.lua`) kept its own slots until it went (One style, always pinned, 17 Dec 2026).

## The rewards pinned, bigger medallions (14 Dec 2026)
From the playground `CQL-session-prompts/35-rewards-pin` (artifact "CQL rewards pinned"). The user: "go with recommended,
but for the medallion size, start with 24. The figure beside it, go with 12. For the reputation icon, go with the
handshake. ... For the count badge, go with the big dark disk, but ensure that ... the number fits with inside of it
comfortably."
- Pinned is the default (db.mapRwPin "pin"; "Pin rewards to the bottom" in the cog, now for ours and Blizzard's block
  alike; "flow" puts them back at the text's end). Superseded: always pinned (One style, always pinned, 17 Dec 2026). `UI/Page/PageRewardsPin.lua`: its own
  frame over the page's foot under a hairline; the scroll area (and its fade, its bar) ends above it.
- The step-down ("Recommended"): the whole block if it fits in half the page (and the text keeps 66 above it); else the
  compact strip (medallions beside "Rewards", "CHOOSE ONE · 1 of N · ALSO k", 24 icons in rows); else the medallions
  alone pinned, the items at the text's end; else all of it in the flow (`Logic.RwPinMax` / `RwPinPick`).
- Medallions 24 across (icon inset 4.08), the figure Friz 12. Reputation's icon is the chain panel's handshake
  (`Achievement_Reputation_01`, the game's own 64 px icon). The count badge is Codex's dark disc
  (`tools/art-src/count_disc.png` into `Media/CountBadge` by `tools/make_art.py`, its rim widened to read at 16): 16
  across, centred 1 in and 2 up from the ring's corner; the number white, outlined, Friz 10.5.
- The badge's number dead centre (15 Dec 2026). The user: "is it possible for the number to be in the dead center, both
  vertically and horizontally of that badge all the time, no matter what number it is, going between 1 and 9?" Friz's
  digits sit off their box (up to 1.6 px high and left at 4K), so each is nudged by its measured offset (Layout
  `rw.medal.nx[n]`, `ny`). Vertically the game snaps text to whole pixels: every nudge from -0.15 to -0.45 lands on
  the centre, so -0.3 (the middle). Checked in game: all nine within half a pixel both ways.

Superseded parts: `docs/history/decisions-archive.md`, The rewards pinned, bigger medallions (the engraved divider, its in-game check and its lip: replaced by the plate).

- The pinned block moves with the page (15 Dec 2026). The user: "whenever we do the right click to close the quest
  description page, like the whole page and everything on it should do the shrink and move as a part of that ... the
  current divider actually stays put". Swap's slide moved only the page's text frame; the pin is placed on the window,
  so it now slides the same x (`ns.ShiftPin`, called from SwapMotion.lua's shift; a draw mid-motion keeps the shift).
- The reputation medallion setting (15 Dec 2026, relayed). The user: "add in an option to the settings regarding if
  they want to be able to see the reputation medallion in the quest rewards area." `db.repMedal` (unset = shown, false
  = hidden; `ns.RepMedal`): the settings window's Quest page, Rewards, "Reputation medallion" ("The reputation a quest
  gives, each faction in its tooltip"), greyed without Questie (its only source) or with Blizzard's rewards block. Off,
  the medallion goes from the page's flow and the pinned block alike. Off by default since 17 Dec 2026 (the user,
  relayed: "Make the reputation medallion off by default."): `db.repMedal` true = shown, unset = hidden. Old saves held
  only false or nothing (on was never kept), so every one reads off; an "on" set in the last session stays on.
- The pinned rewards on a plate (15 Dec 2026, relayed from the dividers side chat; the mock
  `CQL-session-prompts/38-dividers`, Background "Plate"). The user: "Okay, I think plate looks very good. Can we go with
  that? Making sure, though, by the way, that it fills up the left and right ... there's also a gap at the bottom as
  well. I kind of want that to fill out the page a bit there. Although I do want it to sit under ... our corner glyphs
  that we already have ... So I want it to kind of be on top of the parchment ... If possible as well, I want this to
  not break the current animations that we have right now as well, especially whenever we do the right-click
  animations and to go back to the quest list." Built in `UI/Page/PagePlate.lua`: Media/SectionPlate at its own scale
  (unshaded, as in the mock; since 22 Dec the smooth surface, `colours.md`) across the page's whole width from the block's top to its foot, drawn on F.page itself
  (BORDER: over the parchment and its burn, under the inner line and the corner guards), so it keeps still while the
  block slides, sinks or fades; a gold edge (1.2 high, 0.5 over the top; e8c070, f6d890 at the middle, clear at the
  ends) and the shadow it casts up (3.6) in a strip over the text's fade, faded with the page under Swap's list as the
  press's wash is; a soft shadow under the edge (7). On it: Rewards and the figures f4e4be with the game's shadow,
  item names in the game's bright quality colours (the mock's QG), the small caps e6bf6c with their "1 of N" b9a27c,
  the choices in a gold-edged well (fill 7 %, a 0.6 edge at 45 %, a shade under its top and sides; square corners where
  the mock rounds them 3), the strip's divider the caps' gold at 0.5. The Rewards rule is old gold (a8782a at 0.7), as
  in the mock; the user hasn't decided on it (the side chat suggested dropping it). The engraved groove is gone (the
  plate's edge replaces it; C.rwGroove / C.rwLip with it). That mock's title and heading line presets are not built.
- The pinned block slides inside a still clip (15 Dec 2026). The user found Back "kind of broken" after the slide: the
  block slid 30 units past the page's right edge, over the window's border, where the text stays inside its scroll
  area's clip. Now F.rwPin sits in its own clip frame (child of F.page, SetClipsChildren, placed where the block rests),
  so it is cut at the page's edge like the text. Checked in game at 10x slow: both cut at the edge; tooltips still open.
- Codex's reviews (the rewards round's six, this build's two): with the medallions alone pinned, "Rewards" stays with
  the items in the flow (one heading); header-only factions left out of the rep medallion; an empty item tooltip falls
  back to the item, then its name; a pooled part's open tooltip follows a re-render or shuts when it hides; the rep
  medallion's hit area takes in its figure and badge; "CHOOSE ONE" drawn on the hollow, above its shading.
- Checked in game 15 Dec (Worgen in the Woods, faked items): Swap pins the full block (2 choices + 1) or the compact
  strip (10 + 2); the split's least page pins the medallions alone, its most the strip; the badge reads 4 (Alliance
  out); the figure's hover opens the rep tooltip. Found there: after SetItemByID on an item the client lacks, the
  tooltip ignores SetText until SetOwner again, so each fallback starts afresh.

## One style, always pinned; the well's corners rounded (17 Dec 2026)
From the playground `CQL-session-prompts/41-rewards-one-style` (artifact "CQL rewards: one style",
https://claude.ai/artifact/7ohaXAXUVCq9akTXqMDy1X). The asks, relayed: remove Blizzard's reward style and the pin
option, and "also remove the "With chain" option for the reward style. Our clean style is the only one: no
reward-style setting of any kind should remain". The user's picks: "Choose-one box corners: rounded 4 / Rewards style
setting (Blizzard, With chain): remove, ours only / Keep in view: remove, always pinned".
- Gone: Quest page > Rewards > "Rewards style" (Clean / Blizzard / With chain, `db.mapRewards`) and "Keep in view"
  (`db.mapRwPin`), with `UI/Page/PageRewardsBz.lua`, `Logic.BzChainEnd` (With chain's "At the chain's end" line; the
  chain panel's Rewards tab still shows the chain's rewards), `L.bz.rw`, `L.reward`, `C.bz*` of the block and their
  tests. Old saves load clean: both keys dropped (`Settings/Settings.lua` migrate); a Blizzard or flow save shows ours,
  pinned. The step-down still puts a block that fits no pinned step into the text.
- The Reputation medallion switch is greyed only without Questie (its source) now.
- The choose-one well on the plate: its corners rounded 4 units (7.2 px at 4K; the mock rounded 3). Its fill, shades
  and gold edge are baked into `Media/RewardWell` (`tools/make_art.py` `reward_well`), drawn nine-sliced (12 px
  corners) in `PagePlate.lua`, as the soft hollow is; a stretched mask would bend the curve.
- The spacing (asked: "equal spacing top and bottom" in every case, then every vertical gap shown with options; picked
  from the playground's "Spacing", Balanced with the divider-to-loot gap 8.5). Seen: room above and below 9 (was 8.5
  and 19.6), the heading's line (or a count's badge) to the divider 5 (was 3), the divider to the loot 8.5 (was 6),
  "Rewards" to medallions under it 5 (was 6), the well's room above CHOOSE ONE and under its last row 9 (was 10.56),
  the strip's label to its icons 4 (was 3); label to items 4, between rows 4, the well to ALSO 8 unchanged. Layout
  `rw.pin` top 9.7, foot 9.4 (the gold edge's 0.7 and the bottom line's 0.4 over the seen 9), rule, loot, drop,
  `well.top`/`bottom`, capGap; the text's own hollow keeps `rw.hollow` and the headings' gaps. The 1g 5s 90c case
  (XP, coins, rep with a count) fits beside "Rewards"; a 1-of-6 block with coins and rep pins whole (185 of 226).

## Bigger item icons (round 39, 21 Dec 2026)
The user: "The icons are a bit small ... increase them somewhat?" From 28 / 32 / 35 / 42 shown on a choose-one and a
plain quest (https://claude.ai/artifact/3BRb6eugJ2MUNLURCgvvei), picked 32: `rw.icon` 32 (was 28), the compact
strip's `rw.pin.icon` 27.4 (was 24), both 15 % up.
