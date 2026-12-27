# Decisions: process, and what holds everywhere

How the work is done and what holds across the add-on, word for word: the build plan, the Questie bridge, working
rules, the restructure and the cleanup, GitHub, the type scale, non-goals and the design rounds rejected or still
open.

## The user's decisions in the build plan (PLAN.md §2, 9 Dec 2026)
1. Source `Clean Quest Log\` (the add-on root, like `Clean Quest Tracker\`), add-on `CleanQuestLog`, local git only.
   Codex reviews through `.claude/hooks/codex_plan_review.py` (claudex-loop isn't installed).

Superseded parts: `docs/history/decisions-archive.md`, The user's decisions in the build plan (item 3, the cog's drop-down and no settings window: see The settings window).

## Later decisions (BUILD-NOTES)
**Questie bridge on QuestieDB's public API** (after M3, the user's request, 9 Dec 2026):
- **Why:** the user asked where the data comes from and whether Questie updates could break us. We read Questie's
  internals (`QuestieLoader:ImportModule("QuestieDB")`), which Questie's own docs don't promise to keep (only
  `Questie.API` is "stable"). QuestieDB 1.1.11 (installed; Questie 12.18.0 keeps its data there since 12.0) has a
  public, versioned API that Kerzo, ShortestPathForever and SkillUpForever already use.
- **Objects:** `Logic.FirstPlace(by, place)`: the first NPC, else the first object (Questie's `Link.lua` 376 and
  Kerzo's `puenteQuestie.lua` 497-507 / 1249-1262 order); items have no place. Used by `Q.Turnin` and the chain rows'
  start / end, so the turn-in line, Starts / Ends and Show on map all work for objects. Deviation from the mock
  (NPCs only): rows "Heroes of Old" (ends at Spectral Lockbox) and "Release Them" (ends at Altar of Suntara) now show
  an Ends place where the mock shows none; `test_chain` pins exactly those.

**Working rules** (BUILD-NOTES §1): **One milestone per session** (the user's choice, for cost): finish a milestone,
update the handoff (now `docs/STATUS.md`), then hand the next milestone to a new session. Don't start WoW: the user
tests in the instance they have open.

**The restructure** (9 Dec 2026): `docs/history/RESTRUCTURE-PLAN.md` §10 holds D1 to D5 (rollback snapshots in
`..\CQL-snapshots\`, approved deletes, this archive, no read-deny rules, runtime items 3 and 5 only) and the user's
instruction to run R1 to R9 unattended with one in-game pass after R9.

## The cleanup (13 Dec 2026; `docs/history/CLEANUP-PLAN.md`, report https://claude.ai/artifact/Bf3b7NTm8HVctPemW5Cdoe)
The user said yes to every behaviour change (B1-B7) and every delete (D1-D9, D2b) of the plan: "can you just do all
of C, all of B and D? Just do everything in like one go". So, overriding the "kept until the user says" notes below:
the 8 old textures (Seal, Chevron, PathRing, DungeonIcon, BeadDone, BeadCurrent, BeadNext, PathDot), `ResizeArrow`
and `CursorBlank`, `Cog.tga`, the painted themes' unused TGAs, sources and scripts, the hidden classic XP bar and the
unused names (D5, D6, D8, D9) are deleted; the "End caps" and "Shimmer" switches go (B2); the dead `triggerEnd` branch
goes (B3); the XP dashes may march as an animation if it looks the same in game (B4); `/cql perf` if the client has
no add-on profiler (B5); rebuilds only on change with their own triggers (B1); map art keyed by the explored areas
(B7); a local commit per milestone (B6). The milestones run back to back on branch `cleanup/c1-c9`.
Outcome (14 Dec, in game): this client has no `TextureCoordTranslation` animation, so B4 stays undone (the march as
before); it has `C_AddOnProfiler`, so no `/cql perf` (B5).

## Themes (docs/history/THEMES-PLAN.md section 6, the user's answers, 10 Dec 2026)
Superseded parts: `docs/history/decisions-archive.md`, Themes (items 1-4 and T1's build choices: the painted themes, removed 13 Dec).

**GitHub** (10 Dec 2026, the user's request): the repo is pushed to `lumi-lightwhistle/clean-quest-log`
(HTTPS remote, like Clean Quest Tracker). It is public: picked on 17 Dec (below), and 24 Dec, the user: "Keep it public". This replaces "local git only" in decision 1 above.

## What keeps it lean (24 Dec 2026, with the rework, `docs/rework.md`)
Four ideas, taken by the user to be judged first ("have it evaluate whether they are solid"):
- **Drawing what nobody sees is counted** for each thing a player does, and the count may only go down. No yes or no: that day about
  one call in eight drew something hidden (a quest opened from a tracker: nearly half), and the rework's stage 4 brings it down.
- **What the game does that you wouldn't guess** has a page for each topic, so that no fact is cut short to make room for another.
- **Which lines no test would miss** is a tool for the lines a change touches, no rule: some of them are right as they are.
- **No warning at 350 lines.** On the changes of 16 to 24 Dec it would have spoken at 44 of 86, and nobody would have listened. But 23
  times a file had ended at 396 to 400 of its 400 lines: so the map says how much room a file has left, and the limit's own message
  says to split it by what it does, not to squeeze.

## Releasing (17 Dec 2026; the user's pick "Smoothest", https://claude.ai/artifact/E2gRpgkxArxkqsute3dbo5)
Asked for: CQL ready for CurseForge before its project exists; a pipeline "100 times better than any other add-on's",
the fewest clicks, the checks automatic, only the user (and Claude through their account) merging into main, free,
nothing without a clear job. Picked, from the explainer: the repo public (rules on main, auto-merge, free minutes,
the README's pictures on CurseForge), old commits left as they are; a Release button (no Release PR: release-please
and `package.yml` removed); changes merge themselves once green; CurseForge only; a checked test zip on every PR;
action updates in one PR a month. How it works: `docs/RELEASING.md`. Going public, the rules, the CurseForge project
and its token are the user's steps. 22 Dec 2026, the user: Dependabot's own merge workflow removed (GitHub's token may
not merge changes to workflow files); they merge that monthly PR.
25 Dec 2026, for the first release: its notes are written by hand in `CHANGELOG.md` (the titles before it were notes to ourselves),
and the CurseForge project is set up as Clean Quest Tracker's is ("look at the clean quest tracker as to how it does its release").

## The type scale "Six" (13 Dec 2026; the user's pick in the type-scale round, `..\CQL-session-prompts\27-type-scale\`, https://claude.ai/artifact/CQPa5nFT7RCwikaSSu6KjJ)
The user: "too many font sizes going on ... make some more consistent overall, like a proper design system would.
If we need to reduce some font sizes ... that's also good". The review found 14 sizes; the user picked the
recommended "Six" ("go off and build that using your recommended, which is 6"). Fonts are unchanged: Friz for text,
Morpheus for the quest's title and heads, both Blizzard's own (the game's QuestTitleFont is Morpheus 18, QuestFont
Friz 13, GameFontNormal Friz 12).
1. Six roles in `Core/Type.lua` (`ns.Type`, `L.type`), with line advances: title Morpheus 18 / 21, heading Morpheus
   14 / 17.5, reading 13 / 16.5, body 12 / 15.5, small 10.5 / 13.5, tag 9 / 11. Every font size in
   `Core/Layout.lua` and the page's text specs (`UI/Page/PagePane.lua` P) names a role.
2. What moved: list rows 12.5 -> 12; the right-hand number, step XP, the panel's XP and heads 11 / 11.5 -> 12;
   header and search counts and the XP text 11 -> 10.5; map beads 7.5 -> 9, dungeon note 10 -> 10.5; the popup 13.5
   -> 12; the toast 15 -> 13. The page: title 19 -> 18, heads 16 -> 14, text and goals 14 / 13.5 -> 13, chips, the
   turn-in line, the chain link and reward plates 13 -> 12; the wheel is still three text lines (52.5 -> 49.5). The
   panel's title 13.5 -> 14, and a long title stays 14 and is cut (it was 11.5).
3. Earlier picks this changes, on purpose: the panel polish's 11.5 / 13.5, the header round's 11 counts, the page's
   sizes from the first mock (the offline tests now read the scale, not the mock's boxes, for those).
4. Not in the scale: the chain beads' digits (sized to their art), the drop cap (spans two text lines), the window's
   title art, the cog menu and tooltips (the game's own fonts).

## Non-goals (v1) (PLAN.md §7)
Superseded parts: `docs/history/decisions-archive.md`, Non-goals (v1) (the Edit Mode blue borders: the width grips went 14 Dec; No hooks: lifted by All roads lead here).

- No resizing; no Kerzo features outside the mock (world quests, party progress, campaigns, nameplates, alts).
- No completed-predecessor fallback in the chain walk (Kerzo adds completed quests whose `nextQuestInChain` points
  at a quest with no pre-links; the approved mock was generated without it). If chains look short in game, adding
  it is a later change with its own tests, kept apart from the mock-parity suite.
- No settings window (cog menu only); English text only; no gamepad (built 27 Dec: `gamepad.md`).
- No Kerzo art or code; no commits, pushes or GitHub repo unless the user asks.

## Design rounds rejected or still open (12-15 Dec 2026; session notes)
- The page's ornament, rounds 1 and 2 (13 Dec; `..\CQL-session-prompts\20-page-ornament\`,
  https://claude.ai/artifact/9YfkqPqXa4hyHq93JXVEca): rejected. Round 1, vector rules and corners (nine sets): "still
  not really within the realm"; the user asked for painted assets instead ("at least do something with" a line that
  must be straight) and for simpler, rugged sets beside the ornate ones (memory `feedback-no-ornament`). Round 2,
  Codex-painted sets G-L and X4: the user said they were out of the quest log's art direction and "the exact same"
  page, and they dislike today's page too (memory `page-ornament-round`).
- The page's structure, round 3 (13 Dec; nine takes T0-T8 on the game's own container art;
  `..\CQL-session-prompts\21-page-layouts\`, https://claude.ai/artifact/HbheWveiQmLHcu531oVQrM): never picked,
  nothing built (memory `page-ornament-round`); not part of the user's answer of 15 Dec below.
- The turn-in and chain lines (13 Dec; takes L1-L7 beside T0 today; `..\CQL-session-prompts\22-page-turnin-lines\`,
  https://claude.ai/artifact/JwXgVNSw4PbyiaaB9Wuozq): the user asked for the page's "Turn in NPC · zone x, y" and
  "Quest chain · step N of M" lines to stop reading as body text ("polish, but also new ideas"; memory
  `cql-turnin-lines-round`). Never picked. Open: the user keeps it open (15 Dec, the answer to the docs audit's
  question 5, relayed, not word for word). Both lines have changed since (the page review's M1; "Swap's right-click
  Back and the page's type"; "The page's turn-in line and chain line clicks").
- Build E, the dungeon's own map (12 Dec; `..\CQL-session-prompts\18-test-and-polish\design-round\BUILD-PICKS.md`,
  "Build E"; memory `dungeon-map-probes`): the user asked for the dungeon's own map behind the dungeon treatment,
  with the quest's spot inside it, raids included. The probes: no instance maps in the map API, the raw tiles load,
  Questie never knows the spot (`docs/agents/quirks/questie.md`). It needs a mock round and the user's answers to its four
  questions first. Open: the user keeps it open (15 Dec, the same answer). The drawn map it was planned on was
  deleted on 14 Dec ("Map mode: the map is Blizzard's own").
