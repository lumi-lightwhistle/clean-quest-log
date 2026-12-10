# Clean Quest Log: build notes (handoff between sessions)

Read this first when resuming the build. It records what is done, what is next, and the facts and working
habits learned so far, so a new session does not have to rediscover them. Update it at the end of each milestone.

Last updated: 9 Dec 2026, after M5 and the abandon popup's move to the top centre of the screen (see "After M5: the
abandon popup at the top centre" in §2). All milestones are built. What is left is the user's part of the in-game checklist
("After M5: the user's checklist" in §2).

## 1. The job and its rules

- **Brief:** [BUILD-BRIEF.md](BUILD-BRIEF.md) (the user's own words: read it once, it is short). The plan
  [PLAN.md](PLAN.md) is approved as it stands after Codex round 5. **Do not run more plan rounds.**
- **Sources of truth, in order:** the mock (wins), then PLAN.md, then the spec.
  - Mock: `..\Clean Quest Log - Mockup\index.html` + `data.js` + `assets\`, viewed at `#heroic-gilded`.
  - Spec: `..\Clean Quest Log - Mockup\BUILD-SPEC.md` (§2 boxes, §4 behaviour, §5 data, §6 art, §8 rules).
- **Don't (from the brief):** touch Kerzo, Questie, CleanQuestTracker (or its worktrees), saved variables or other
  add-ons (read-only references; ship none of Kerzo's art or code). Don't start WoW: the user tests in the instance
  they have open. Don't commit, push or create a GitHub repo (`git init` is done; there are no commits; keep it so).
  Don't delete anything without asking.
- **Integration contract:** CleanQuestTracker calls `_G.CleanQuestLog.OpenQuest(questID)` through `pcall` and
  expects `true` only when the quest was opened (PLAN.md A6). Done in M2 and checked in game.
- **Save tokens:** read slices (line numbers below), not whole files; use a cheaper subagent for wide searches.
- **One milestone per session** (the user's choice, for cost): finish a milestone, update this file, then hand
  the next milestone to a new session.

## 2. Status

| Milestone | State |
|---|---|
| M0 Scaffold | Done |
| M1 Window shell and unknowns | Done; calibrated in game |
| M2 Behaviour | Done; checked in game (see §5) |
| M3 Questie and Spoken | Done; checked in game (see below). Show on map changed at the user's request |
| M4 Ideas (20 switches + cog menu) | Done; checked in game (see below) |
| M5 Proof (§6 checks, Codex ≤ 2 rounds, in-game checklist) | Done; the user's combat / login / restart checks remain |
| After M5: abandon popup at the top centre of the screen (the user's decision) | Built, tested offline, copied, checked in game |
| Restructure review, Phase 1 (9 Dec 2026) | Done, no code changed: `RESTRUCTURE-PLAN.md` (target structure, milestones R1-R9, review history) and the shared review page. Codex reviewed it 5 times, each "Go with changes", every finding taken. Go-ahead given 9 Dec 2026: R1-R9 run unattended, one session each, in-game checks in one pass after R9 (plan section 6 "Unattended run"; decisions in plan section 10) |

PLAN.md §5 (line 476) lists each milestone's scope; §6 (line 497) the proof checks.

### M3: what was built (PLAN.md §5, §4.8, §4.11, §4.12; mock renderPage 593, detailHTML 657, renderDrawer 667)
- **Drawer content** (`UI/Drawer.lua`): a scroll area (`F.drawerArea`, child of the inner panel, clips) holding
  `F.drawerContent`; heading "Quest Chain" + right-aligned "Step N of M" (baseline-aligned: 1.33 lower), sum
  "X XP across M steps", gold rule fading right; pooled rows `F.chainRows` (Buttons made on demand, `ns.LevelNew`)
  with icon, ellipsised text, the current row's band (`UI-QuestLogTitleHighlight` ADD tinted (1, .5, .25): the mock's
  selband.png is that highlight in the orange difficulty colour), hover (light: gold 16 % -> 5 % at 70 % -> 0; else
  white 7 %; none on the current row); one detail frame `F.chainDetail` (place line, Starts / Ends + places, Reward,
  objective clamped to 2 lines with `SetMaxLines`, "Show on map" mini red button 16 high in a 16.26 line box), CSS
  margins collapsed with `Logic.Collapse`. Row click toggles `S.step` (nil -> `Logic.DefaultStep`, -1 = none). The
  box height follows the content (`F.drawer:SetHeight`), max inner 404, then scrolls (thumb 8.67 at the panel's right
  edge, rows 8.67 narrower; wheel 54 = 3 rows); a new quest resets the scroll (`S.drawerOff`).
- **Path** (path idea, on): stubs `row.up` / `row.down` and `F.chainDetail.path`: green #3f9c3f where walked (both
  stubs of a done row, above the current row, a done row's details), dotted `PathDot` tinted #7d766a ahead; hidden
  above the first row, below the last, and down the last row's open details. Future rows get `PathRing`.
- **Show on map** (changed in the in-game check, **the user's decision, 9 Dec 2026**): `ns.ShowOnMap(place)` only
  opens the game's world map at the NPC's zone: `OpenWorldMap(Questie.UiMap(zoneID))` (pcall), no toast; "No map
  position for name" when there is no map or it can't open. **No waypoint, no TomTom, no route**: the user doesn't
  want that yet. The first build set TomTom / `C_Map.SetUserWaypoint` + super-track (PLAN 4.8 line 239, now marked
  deferred); in game that made the user's Journey add-on plan a walking route, which they don't want. Waypoints are
  deferred to a later milestone the user picks; don't bring them back unasked. The button still shows only when the
  giver has coordinates (the mock's rule).
- **Seal**: unchanged from M1/M2 (stamp on select, desaturated and x 0.8 with no chain, inside the half-alpha tab).
- **Page** (`UI/Page.lua`): the turn-in line after goals (`ns.Questie.Turnin`, `ns.PlaceText`): key "Turn in"
  #6e5434, 5 units, value #2e1d0a; when it doesn't fit, one wrapping string with the key in colour codes. The chain
  link is now an inline-block in its own line box: block (0, 0) of height 1 + 16.25 + 2, link 1 unit down (the M2
  code collapsed its margins; now gaps match the mock: 5 above after the turn-in, 14 below to a heading).
- **Read aloud**: Spoken's own round Play button (`Spoken:CreateRoundButton(content, "play")`, 14.4, 3 down, 8 right
  of the title, which narrows to 358.13) only when `VoiceOver.QuestOverlayUI:ShowsTrackerButton(id)`; bound each
  render with `BindPlayButton(b, id, title, "Clean Quest Log's page")` (soundData dropped on a new quest), then our
  OnClick wrapper toasts "Reading the quest text aloud" when a line starts (`StateOf(id) == "stop"`), and our
  tooltip "Read aloud / Plays the quest text" replaces Spoken's (Spoken's `AddStopReplay` sets OnEnter on every bind).
- **Questie ready**: `Questie.Turnin` returns nil until ready (nothing half-loaded cached); `Questie.BecameReady()`
  (true once; drops every cache) runs at the start of `ns.RenderAll` and in the 0.1 s ticker, which re-renders.
- `/cql check` also lists `OpenWorldMap`. `ns.RedCap(h)` (Art.lua) gives a red button's cap.
- **Tests**: new suites `chainrows` (8: rows, icons, heading, details and Show on map against the default and
  longchain boxes to 0.5; path; toggling; Show on map opens the world map, no waypoint, TomTom left alone, or
  toasts; scroll; no chain; draw order incl. after a raise), `turnin` (5: text, x, gaps; wrap; no Questie; ready
  re-render), `spoken` (6: box, title width, bind, click/toast/tooltip,
  rebind, failures). Breaks: objective clamp, meta margin, title width. 16 suites, 119 tests; break log 16/16.
- **Copied** to the game: Core/Input.lua, Core/Layout.lua, Data/Questie.lua, UI/Art.lua, UI/Drawer.lua, UI/Page.lua
  (Drawer.lua and Input.lua again after the Show on map change). No new files or TGAs, so `/reload` is enough. Every
  .lua/.toc in the game folder matches the repo (cmp).

### M3 in-game check (done 9 Dec 2026, after `/reload`; no Lua errors)
- **Alther's Mill** (Redridge, chain 3 of 3): heading, "Step 3 of 3", "4,075 XP across 3 steps", gold rule (fades
  right), two done rows (green checks, green text), the current row on the orange band with the arrow, its details
  (place line, Starts + place, Reward, objective clamped to 2 lines with "...", Show on map). The green path between
  done rows is one solid 6-unit line (pixel check: the two stubs meet at the same y, no gap); it looks like a short
  dash only because ReadyCheck-Ready's tick doesn't fill its 11-unit box. A row click opened step 1's details and
  closed step 3's; the green path runs down a done row's details; row hover shows the gold light.
- **Show on map**: first build set the waypoint (toast "Waypoint set: Foreman Oslow, Redridge Mountains 27.1, 48.6";
  Journey picked it up). After the user's change: it opens the world map at Redridge, no toast, and
  `C_Map.HasUserWaypoint()` / `C_SuperTrack.IsSuperTrackingUserWaypoint()` stay false. (The test waypoint was cleared
  and super-tracking set back to false; Journey's route went away with the reload.)
- **79008 "... and that note you found"** (Westfall, 1 of 6): next step 2 opens by default with "!", steps 3-6 have
  rings and a dotted path. **Stockade Riots** (3 of 12): Ends shown for a different NPC; the box stops at 404 with the
  thumb, the wheel scrolls (heading scrolls off, step 12 comes into view).
- **"A Dark Threat Looms"** (Loch Modan): all 7 steps share the title, so they merge into one "1-7." row (PLAN 4.11
  line 400), sum 7,690 XP. As specified.
- **Page**: the turn-in line under the goals ("Turn in Foreman Oslow · Redridge Mountains 27.1, 48.6"), the chain link
  under it; Read aloud absent (Spoken isn't loaded): no button, title full width.
- **Found:** Questie gives some quests object finishers / givers only. 79008 is finished by 2 objects (first 415106),
  so its page had **no turn-in line**; a chain step whose giver isn't an NPC had no Starts and no Show on map (79008's
  step 2 "Stepping Stones"). **Fixed after M3 at the user's request** (below).

### After M3 (user's request, 9 Dec 2026): Questie bridge on QuestieDB's public API; object givers and turn-ins
- **Why:** the user asked where the data comes from and whether Questie updates could break us. We read Questie's
  internals (`QuestieLoader:ImportModule("QuestieDB")`), which Questie's own docs don't promise to keep (only
  `Questie.API` is "stable"). QuestieDB 1.1.11 (installed; Questie 12.18.0 keeps its data there since 12.0) has a
  public, versioned API that Kerzo, ShortestPathForever and SkillUpForever already use.
- **Data/Questie.lua:** `public()` takes `LibQuestieDB.Quest / .Npc / .Object` (each with `.Get(id, field)`) once
  `LibQuestieDB.RequireContract(Q.CONTRACT)` (5, what Questie 12.18's TOC asks for; the range check passes across
  additive releases) says yes; else `internal()` (the old module path, now also `GetObject`). `Q.Source()` says which
  ("public" / "internal" / nil); `/cql check` prints it with the contract (the TomTom field is gone from that line).
  Questie's own `QueryQuestSingle` *is* `LibQuestieDB.Quest.Get`, so the data is identical. `Q.Place(id, kind)` takes
  "npc" (default) or "object" (fields name, zoneID, spawns in both metas); separate caches.
- **Objects:** `Logic.FirstPlace(by, place)`: the first NPC, else the first object (Questie's `Link.lua` 376 and
  Kerzo's `puenteQuestie.lua` 497-507 / 1249-1262 order); items have no place. Used by `Q.Turnin` and the chain rows'
  start / end, so the turn-in line, Starts / Ends and Show on map all work for objects. Deviation from the mock
  (NPCs only): rows "Heroes of Old" (ends at Spectral Lockbox) and "Release Them" (ends at Altar of Suntara) now show
  an Ends place where the mock shows none; `test_chain` pins exactly those.
- **Still internal (no public equivalent):** Questie's `ZoneDB:GetUiMapIdByAreaId` (Show on map, zone names
  fallback) and `QuestXP:GetQuestLogRewardXP` (chain XP). QuestieDB ships that data but loads it into Questie's
  modules (`Support.Get(...).private`), so it isn't a promised interface. If they break: no Show on map / no XP sums,
  nothing else.
- **Fixture:** `tools/make_chain_fixtures.py` now also writes `objects` (first object of steps with no NPC);
  regenerated from the installed QuestieDB: only 3 objects were added, nothing else changed.
- **Tests:** `T.FakeQuestie` offers both paths like the real install (`opts.api` = "both" / "public" / "internal",
  `opts.contract` / `opts.minContract`; `T.reads` counts reads per path). `chain` +2 (internal path incl. contract 4
  and min 6; public only, then nothing), `turnin` +2 (object turn-in through all three paths; NPC first, unknown NPC
  falls back, items none). 16 suites, 123 tests. Shown failing by hand: no object fallback (5 fail), object before
  NPC (1), contract check skipped (1), public API never used (3); files restored after.
- **Copied** Data/Questie.lua, Core/Logic.lua, Core/Input.lua (`/reload` is enough). **Checked in game** (9 Dec 2026,
  after `/reload`, no Lua errors): `Q.Source()` = "public", ready; 79008's turn-in = object "Burned-Out Remains",
  The Barrens 46.4, 73.9 (the object's own zone per Questie, though the log files the quest under Westfall), and
  the page shows "Turn in Burned-Out Remains · The Barrens 46.4, 73.9". Its drawer step 2 "Stepping Stones" now
  shows "Starts Nailed Plank, The Barrens 46.4, 73.8", "Ends Pocket Litter, Stonetalon Mountains 40.8, 52.6" and
  Show on map, which opened the world map at The Barrens. Alther's Mill (NPC chain) unchanged. `/cql check` ends
  "check: all pass" (its Questie line had scrolled off; the probe above showed the same values).

### M4: what was built (PLAN §4.10 line 307 table, cog menu line 334; mock chips 393-457, CSS 240-290)
- **Ink rules** (`rules`, UI/Page.lua; geometry `L.rules` in Core/Layout.lua from the mock's `.fx-rules .ph` and
  `h3::after`): under the title a 7-unit band (2 down) with the `RuleKnot` (22 x 7) centred and 1-unit #6b4a22 lines
  each side, 3 down the band, ending 9.5 short of the centre; the title block gets 9 more units below (so the page's
  blocks now sit where the mock's do). Each heading (Description, Rewards) gets a line 8 after its text, 2.5 down a
  6-unit band centred on the 17.6 line box, ending 8 short of the right edge, with the `RuleEnd` diamond (6 x 6) at
  the edge (pooled `B.headRules`). Off: none of it, and the page is 9 higher.
- **Drop cap** (`dropcap`): the first paragraph drawn (the objective, else the description) starts with a Morpheus
  capital in #7c1d04 two lines tall: its cap height = 1 line + Friz's cap height (17.5 + 0.68 x 14 = 27.0 units;
  the mock's is 27.3), its ink top on the first line's ink top; `L.dropcap` holds the in-game font metrics (§5).
  Two lines (`B.capLines`) start at letter width + 4; the rest wraps at full width below (`B.capRest`).
  `ns.SplitFirstLetter` (CSS `::first-letter`): leading spaces trimmed, punctuation and quotes (" ' “ ” ‘ ’ „ « »)
  ride with the letter; colour codes, spaces or nothing give no drop cap. Off: the plain paragraph.
- **Row light off** (UI/List.lua): the selected band is the flat orange (1, .5, .25) (`SEL_BAND`), as the mock;
  on: the quest colour, and a hovered title brightens to min(1, c x 1.25). Leaving restores `ns.QuestRGB(level)`.
- **Search off**: the box clears focus and text (the filter goes with it).
- **Cog menu** (UI/Toolbar.lua): `ns.BuildIdeaMenu(root)` / `ns.OpenIdeaMenu(owner)` through
  `MenuUtil.CreateContextMenu` (false when the game has no MenuUtil): title "Clean Quest Log", "Inside the window"
  (11 checkboxes), divider, "Frame and toolbar" (9), divider, "Turn all on". Ticks and the button return
  `MenuResponse.Refresh`, so the menu stays open. **Deviation:** PLAN lists no divider before "Turn all on".
- **Live switching** (Core/Input.lua): `ns.SetIdea(key, on)` saves `CleanQuestLogDB.ideas[key]` and runs only
  that idea's appliers from `ns.IDEA_APPLY` (e.g. spark -> RenderXP; icons -> RenderList + RenderPage; burn ->
  ApplyPageIdeas; path/seal -> RenderDrawer; badge -> RenderBadge + RenderToolbar; frame ideas -> ApplyFrameIdeas);
  `RenderPage(false)` keeps the page's scroll and doesn't fade. Unknown or unchanged keys do nothing; with the window
  hidden nothing runs (show renders all). `ns.SetAllIdeas(on)` re-applies the union of what changed.
- **Tests:** new suites `ideas` (11: defaults/labels/groups and bad saved values; the menu's shape, Refresh, Turn
  all on, no MenuUtil; each switch runs only its appliers, scroll kept, no fade, hidden window waits; every off
  state: XP bar, row light, type icons, edge burn, panel trim, chain path, wax seal, tidy, search, badge, stone;
  all off then Turn all on) and `pagefx` (7: title rule against the mock's ph box for default, progress and
  longchain; heading rules; rules off; drop cap geometry; drop cap off; fallback and odd first letters; draw
  order and scrolling). `details` now checks the drop-capped objective, then its plain form. Breaks: spark
  re-applies the list, not the XP bar; no room under the title. 18 suites, 141 tests; break log 18/18.
- **Copied** to the game: Core/Input.lua, Core/Layout.lua, UI/List.lua, UI/Page.lua, UI/Toolbar.lua. No new files
  or TGAs (RuleKnot and RuleEnd shipped in M1), so **`/reload` is enough**. Every .lua/.toc/.tga in the game folder
  matches the repo.

### M4 in-game check (done 9 Dec 2026, after `/reload`; no Lua errors)
- **Rules and drop cap** on Alther's Mill: the knot and lines under the title, diamonds on Description and Rewards;
  the "G" of the objective two lines tall, aligned to the first line's ink top within 1 px (after recalibrating
  Morpheus, below). Off: plain page, 9 units higher.
- **Cog menu**: opens at the cursor with both groups and Turn all on; ticking keeps it open and the window changes
  at once. All 11 inside ideas off, then all 9 frame ideas off: the window matches the mock's "Today" (flat bar, no
  caps or spark, orange band, no icons, no burn or trim, plain page; tidy/search/badge off; stone, light, edges,
  frame, knots, shadow plain). Turn all on brings everything back.
- **Drawer** (Stockade Riots, drawer open): Chain path off removes the stubs and rings; Wax seal off removes the
  stamp; both back on.
- **Row light** on: hover gives the quest-colour band and a brighter title; off: white 7 % hover.
- `/cql check` ends "check: all pass". Left in game: all ideas on, Alther's Mill selected, drawer closed.
- **Not checked in game:** the shimmer's movement (only seen on and off), whether the drop shadow is visible
  against the world, Spoken's Read aloud with the rules (Spoken isn't loaded), and switching in combat.
- **Open:** the long-chain title knot sits 4.3 units left of the mock's: the mock's longchain page has no scrollbar
  (389.2 wide), ours keeps the fixed content width 380.53 (PLAN 4.6 deviation); default and progress match.

### M5: proof (9 Dec 2026)
- **§6 checks, all pass:** `check_lua.py` (37 files structure, 14 add-on files globals; `--self-test` flags the
  stray global), `runtests.py` (18 suites, 151 tests: 141 at the start + 10 below), `check_toc.py` (14 files),
  `make_art.py --check` (26/26), `break_check.py` 18/18 (no new suite; every new test was run failing against the
  old code first).
- **Codex, round 1** (code inspection, read-only; brief in the scratchpad, review saved in
  `..\.claude\codex-reviews\2026-12-09 184917 manual.md`), "Go with changes", six findings, all confirmed and fixed,
  each with a test that failed first:
  1. `ns.OpenQuest` showed the window before checking the snapshot: a quest the list leaves out (hidden, task)
     returned false but opened the window on another quest. Now membership first, window untouched (select).
  2. PLAYER_LEVEL_UP wiped the open page's details: the page lost its text and rewards. Now the open page keeps its
     entry (provisional) and is re-read (details).
  3. `D.Reread` ran with the window shut (every GET_ITEM_INFO_RECEIVED did select-read-restore). Now only while
     shown; the next opening reads (details).
  4. Read aloud: Spoken's own click wasn't guarded; now `pcall` (spoken).
  5. `Data\Questie.lua` `entity`: `kind == "object" and db.GetObject or db.GetNPC` fell through to GetNPC with an
     object's ID when GetObject was missing. Now an explicit if (turnin).
  6. XP bar at max level: End caps' visibility was set after the max-level return, so switching it did nothing
     there. Now before (ideas).
- **Codex, round 2** (the last; `2026-12-09 185406 manual.md`), "Go with changes", five findings:
  1. Fixed: a level up now also forgets load confirmations (`D.loaded`, `D.requested`) and asks again, so a reward
     read empty just after it stays provisional (details).
  2. Fixed: `D.Open` in combat reuses an earlier read (`D.last`) instead of an empty combat read, so a page reopened
     in combat keeps its text and rewards; PLAYER_REGEN_ENABLED re-reads (details).
  3. Fixed: when the page empties (the last quest left), `D.Open(nil)` clears the current page, so later item events
     don't select-read-restore the removed quest (details).
  4. **Not changed (reported):** accepting a second abandon before the first removal arrives overwrites
     `A.pending`; both quests are abandoned, but the first one's toast and selection move are lost. Needs two
     Accepts inside the server's round trip; the abandon path is the most guarded code, so left as is.
  5. **Not changed (reported):** `OpenQuest` on a closed window for the already-selected, still-provisional quest
     reads it twice (OnShow, then the forced select): one extra request and select-read-restore, harmless.
- **Found in game, fixed:** the abandon popup's body was never drawn (only Accept / Cancel showed, floating over the
  list and page). `DialogBorderDarkTemplate` uses its parent's level (`IsUsingParentLevel()` true, `SetFrameLevel`
  ignored), so the popup frame stayed at the window's level, under the face. Now the popup is a plain frame (level
  L+30 via ApplyLevels) with the template as its art child (`p.art`) and the text on its own child (`p.front`, L+31).
  The stub now models that template (`_useParentLevel`), which made the drawer suite's "other children at L+12"
  fail too until the fix; new abandon test: the popup's art, text and buttons above the face, also after a raise.
  It had never been looked at in game before M5.
- **Copied** to the game: Core/Input.lua, Data/Questie.lua, Data/Snapshot.lua, UI/Page.lua, UI/XPBar.lua,
  UI/Buttons.lua. No new files or TGAs: **`/reload` is enough** (done). All 41 .lua/.toc/.tga in the game folder
  match the repo (cmp).

### M5 in-game check (9 Dec 2026, after `/reload`; `scriptErrors 1` and `taintLog 1` on for the session, both set back
to 0 after, as found)
- `/cql check` all pass, before and after the fixes. No Lua error popup at any point.
- **Shimmer moves:** a 16-frame burst over the 5.4 s cycle caught the streak in two successive frames (x 29, then
  58 in the zoom: left to right) and nowhere else.
- **Drop shadow visible:** with it on, the world just right of the window is ~38 % darker (grey 24 vs 38.5) and
  10-20 px below it ~55 % darker (22 vs 49); on/on frames match. (Night, rain: a dark scene.)
- **Abandon popup** (after the fix): dark dialog 'Abandon "Alther's Mill"?' with Accept / Cancel; the page shows
  faintly through it (the mock's background is rgba(4,4,8,.9)); our Abandon greyed while it is open; Cancel closes.
- **Esc order** out of combat, drawer and popup open: popup, then drawer, then window.
- **Arrows:** Down over the list moved the selection (Alther's Mill -> Blackrock Blockade), the character didn't
  move (UnitPosition equal); W at once moved the character.
- **Game's own abandon confirmation** (world map quest list, right-click, Abandon Quest on Murloc Poachers): our
  Abandon greyed for all 18 quests and `Abandon.Open` refused; No pressed, nothing abandoned. Closing the map also
  closes that confirmation. Our item warnings ("Underbelly Scales", "A Dark Threat Looms", "Messenger to
  Westfall") read exactly as the game's: 'Abandon "Underbelly Scales", destroying Underbelly Whelp Scale?'.
- **Drawer closed:** clicks in the gutter between the panes and in the strip right of the page did nothing, no
  drawer art; the tab opened it. No chain (Blackrock Blockade): no chain link, tab dimmed with no count or seal.
- **Show on map** opened the world map at Redridge, no toast.
- **Search** "zzzz": 'No quests match "zzzz"', the page kept; cleared, the list came back; Esc in the box only
  left the box.
- **Taint:** after both map openings, our popup, the game's popup and the arrows, `taint.log` got no new line
  (taintLog 1 logs blocked actions only); it holds no CleanQuestLog line at all (its lines are CleanQuestTracker's
  gamepad ones from 17:22-17:23).
- **Not checkable here:** Read aloud next to the ink rules: Spoken is loaded now, but it has audio for none of the
  18 quests (SpokenQuestsAudioAlliance isn't loaded), so no Play button shows. Switching ideas in combat: no safe
  way to start combat from here; left to the user.
- Left in game: window open, Alther's Mill selected, drawer closed, all ideas on, 18 quests.

### After M5: the abandon popup at the top centre (the user's decision, 9 Dec 2026)
- The user asked why the abandon dialog sat inside the window. Blizzard's own dialog was built first (4 plan and 2
  code rounds with Codex), then dropped the same day at the user's request (relayed from a side chat): back to the
  M5 popup, **restored verbatim** (Buttons.lua and the abandon suite from this session's transcript, the other
  files by reverse edits), with **one change: its place**. It is now a child of UIParent at the top centre of the
  screen, where the game's own dialogs appear (TOP, 0, -`L.pop.top` = 135, as StaticPopup1), DIALOG strata, the
  window's scale; still closed by Esc first and when the log hides. Its size and inner layout still follow the
  mock. No Codex round on the restore (keep it cheap).
- The Blizzard-dialog version (code, tests, notes) is kept outside the repo:
  `%TEMP%\claude\s\406279558694\scratchpad\blizzard-dialog-version\` (may be cleared by the system).
- Tests: M5's 151 plus one placement test (on UIParent, TOP 0 -135, DIALOG strata, the window's scale, closed with
  the log; it failed against M5's in-window placement first). The stub's `SetFrameStrata` now remembers the strata.
  18 suites, 152 tests, all pass; `check_lua`, `check_toc`, `make_art --check` clean; `break_check` 18/18.
- Copied (cmp first): Core/Input.lua, Core/Layout.lua, UI/Art.lua, UI/Buttons.lua, UI/Frame.lua, UI/List.lua. No
  new files: **`/reload` is enough**. All 41 files in the game folder match.
- In game after `/reload`: no error (`lastError` nil). `StaticPopup1:GetPoint()` is TOP, UIParent, TOP, 0, -135 at
  scale 1, the same as ours, so `L.pop.top` = 135 stands. Abandon on Alther's Mill showed 'Abandon "Alther's Mill"?'
  at the top centre, Abandon greyed behind it; Esc closed it with the log still open; opened again, Close on the log
  hid both (`Abandon.id` nil); the popup reports DIALOG strata (StaticPopup1 reported MEDIUM while hidden). Nothing
  was abandoned.

### After M5: the user's checklist (PLAN 6.6 and A4, what couldn't be done from here)
1. Combat: Esc with the popup and the drawer open; Abandon and Accept greyed; Down over the list, then pull a mob
   with the cursor still over the list and move with Up / Down; switch a few ideas from the cog; open a quest never
   opened before (text and rewards appear when combat ends). Then `/console scriptErrors 1` and `taintLog 1`
   clean (Logs\taint.log has no CleanQuestLog line).
2. An objective ticking up and a quest turning ready while its page is open (Underbelly Scales is at 4/6).
3. A fresh login (not `/reload`): a quest's rewards appear on its open page.
4. A real abandon: while a search filters the list; a quest that can't be abandoned. And a look at the popup in its
   new place (top centre of the screen, where the game's own dialogs appear).
5. A long title ellipsises (none in this log is long enough).
6. With a restart each: Kerzo also loaded (one chat notice, L follows the last override); Questie disabled (no
   turn-in line, no chain, tab off); a quest Spoken can read (Read aloud beside the title rule).
7. Optional: the empty log and the level-up label (both tested offline only).

### Open deviations (reported, not "fixed")
- **From M1:** the cog uses CQT's gear (Kerzo's can't ship); pill width depends on the game's space width; the
  search box border is Blizzard's art; the elite tag mapping is unchecked in game (161 untagged); the Dash pattern
  is unchecked.
- **From M4:** the divider before "Turn all on" (PLAN lists none); the long-chain title knot sits 4.3 units left of
  the mock's (our fixed content width 380.53, the mock's longchain page has no scrollbar); the drop cap's height
  uses the game's Friz cap (27.0 against the mock's 27.3). Of the four M4 items unchecked in game, the shimmer and
  the shadow are now checked; Read aloud with the rules and switching in combat are not.
- **From M5:** Codex round 2 findings 4 and 5 (above). Codex never said a plain "Go": both rounds were "Go with
  changes" and the round limit (2) is reached.
- **After M5:** the abandon popup sits at the top centre of the screen, not at the mock's (258, 118) inside the
  window (the user's decision; no Codex round on this change).
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. Not tried here with the gamepad UI on.
- **Answered (9 Dec 2026):** the abandon popup moved from inside the window to the top centre of the screen (see
  "After M5: the abandon popup at the top centre").

## 3. Working method (what has worked)

1. Read the PLAN section and the mock's code for the piece (slices by line number), then write the Lua.
2. Offline tests: `python tools\runtests.py [suite ...]` (lupa Lua 5.1, the stand-in API is `tests\wow.lua`,
   helpers in `tests\harness.lua`). Every new suite needs a break entry in `tools\break_check.py` (one textual
   change that breaks the rule it guards) and must be shown failing once: `python tools\break_check.py <suite>`
   (output goes to `tests\break-log.txt`).
3. Static checks: `python tools\check_lua.py` (structure + scope-aware globals; a new game global must be added to
   `tools\globals.txt`, or read with `rawget(_G, name)` when it may be missing), `python tools\check_toc.py`,
   `python tools\make_art.py --check`.
4. Copy only changed files to `D:\World of Warcraft\_forever_\Interface\AddOns\CleanQuestLog\` (compare with
   `cmp` first). Tell the user which applies: **`/reload` is enough** for changed Lua; **a full game restart** is
   needed for new files (TOC change) or new/changed TGAs.
5. Check in game (see §4), fix, re-copy, `/reload`, recheck.

Current numbers: 18 suites, 151 tests, all passing; every suite shown failing once (tests\break-log.txt, 18/18).

### The stub can't see draw order
`tests\wow.lua` does not render. Two of M2's three bugs only showed in game. Always look at the window in game
after a milestone. (The drawer rows' draw order is tested in `chainrows`: area = inner + 1, content + 2, rows and
details + 3, the map button + 4, all under the face.) The frame-level rule that bit us: `ns.ApplyLevels` gives every child frame its parent's level
+ 1 (`ns.SetTreeLevel`), so **sibling frames tie** and an opaque texture on one can cover the other. Put content
frames *under* the frame that holds the art (as `F.listArea` now sits under `F.listHolder`). The select suite has
a draw-order test; add one for any new layered pane (the drawer rows, for instance).

## 4. Driving the game (computer use)

- **Never call `open_application` on WoW.** It is always open. Grants needed: "World of Warcraft" (full; that is
  the launcher), **then "wow.exe"** (full: the game window belongs to it; without it the game is hidden from
  screenshots), and "File Explorer" (click tier). If keys are blocked because another window is in front, click once
  on the game at a neutral spot, (700, 110) in the 1456 × 819 screenshot frame, or ask the user. If focus is lost,
  stop and ask.
- Probes can reach the add-on's namespace as `CleanQuestLog._internal` (e.g. `.F.chainRows`, `.Questie.Quest(id)`).
- Pixel checks: zooms come back at native resolution and are saved as JPGs under the session's tool-results folder;
  `py -3.13` has PIL (run it without `-I`, which hides the user site-packages).
- Reload: Enter, type `/reload`, Enter, wait ~20 s (the screen goes grey while loading). `L` opens the window.
- Useful zooms (1456 × 819 frame): window `[40, 10, 620, 400]`; chat `[0, 440, 440, 690]`.
- `/run` probes must stay under 255 characters (longer ones fail silently). `/cql check` prints the box checks and
  ends with "check: all pass"; `/cql check <questID>` prints the membership report.
- Screen 3840 × 2160, UIParent 2133.3 × 1200, p = 1.8 px per unit; the window is exactly 836 × 558 units at
  origin px (120.2, 55.6). Don't move the window.
- Current character: Nim Neverstill, level 21, outdoors in Redridge Mountains (9 Dec 2026); 18 quests, all
  headers open. Questie and Journey (route planner: it follows the game's user waypoint) are loaded; TomTom is not;
  Spoken is (since the M5 session) but has no audio for these quests (§5). Chained quests: Alther's Mill (Redridge, 3 of 3), "A Dark Threat Looms" (Loch Modan, one merged
  1-7 row), 79008 "... and that note you found" (Westfall, 1 of 6, ready, money reward, object finisher), The
  Stockade Riots (3 of 12, scrolls).

## 5. Facts learned in game (this client, Interface 16001)

- k = 1 (the mock's art fits the game's at scale 1.00); `topDrop = 3.9` (NineSlice top corners moved down).
- `FontString:SetRotation` turns text about its **top-left corner**; rotation animations on font strings don't draw.
- Close button: `RedButton-Exit`, `-exit-pressed`, `-Highlight`, `-Exit-Disabled` atlases exist; the
  `UI-Panel-MinimizeButton-*` atlases don't.
- `C_QuestLog.GetAbandonQuestItems` is absent; collapsed headers do **not** hide quests from `C_QuestLog.GetInfo`;
  `GetQuestLogRewardXP(id)` works without selecting the quest.
- **No global `GetCoinTextureString`.** Use `C_CurrencyInfo.GetCoinTextureString` (present), or `GetMoneyString`.
  `ns.MoneyText` in UI/Page.lua does this.
- `GetQuestDifficultyColor` is the game's colour (yellow spans more levels than the mock's stand-in).
- Some quests have one "log" objective that repeats the objective sentence; the page leaves such a goal out.
- `SearchBoxTemplate` art overhangs its frame (3.2 left, ends 2.1 short right); the template title was re-centred.
- **Font metrics** (fractions of the font size; measured 9 Dec 2026 at p = 1.8): Friz ink top 0.125, cap height
  0.68; Morpheus ink top 0.065, cap height 0.747 (a flat "B" at size 40.15: 54 px high, its top 4.7 px below the
  string's top). A first guess (Morpheus = Friz) made the drop cap ~15 % too big and ~3 units high.
- `MenuUtil.CreateContextMenu(owner, generator)` exists and opens at the cursor; `root:CreateTitle`,
  `CreateCheckbox(text, isSelected, setSelected)`, `CreateDivider`, `CreateButton` work; returning
  `MenuResponse.Refresh` from a handler keeps the menu open and redraws the ticks.
- Dismissing the menu by clicking the list selects a quest: click the page instead ((470, 330) in the 1456 x 819
  frame).
- `DialogBorderDarkTemplate` uses its parent's level: `IsUsingParentLevel()` is true and `SetFrameLevel` does
  nothing on it. Use it only as the art child of a frame that takes the level (the stub models this now).
- `QuestMapQuestOptions_AbandonQuest` exists at startup (`Blizzard_WorldMap` isn't load-on-demand); the globals
  `AbandonQuest` / `SetAbandonQuest` are nil (only `C_QuestLog.*`). StaticPopup runs a dialog's OnAccept while the
  dialog is still shown (checked with a throwaway `CQLT` dialog). Spoken_Quests also post-hooks
  `C_QuestLog.AbandonQuest`.
- The micro menu's "!" button opens the world map with the game's quest list; right-click a quest -> Abandon Quest
  shows the game's own confirmation (StaticPopup, Yes / No); closing the map closes it too. Don't press Enter while
  a game popup is up (focus the chat box with a click first, then Enter goes to the chat box).
- Spoken is loaded (9 Dec 2026, evening) but has audio for none of the current quests (SpokenQuestsAudioAlliance
  isn't loaded), so `SpokenShows` is false for all 18.

## 6. Mock and tool facts

- The mock's JS (index.html): `rowHTML` 557, `renderList` 567, `reveal` 584, `renderPage` 593, `renderXP` 617,
  `xpTip` 646, `detailHTML` 657, `renderDrawer` 667, `setDrawer` 682, `syncDrawer` 683, `renderAll` 689,
  `select` 693, `toast` 702, list handlers 708-725, `setSearch` 728, tooltips ~790-805. CSS: list 58-76, page
  77-128, drawer 129-160, ideas 240-290.
- Dev server: `.claude\launch.json` in `WoW Forever Add-ons` has `cql-tools` (port 8766, serves the mock and
  tools) and `clean-quest-log-mockup` (port 8765). Start with the browser pane's `preview_start` by name.
- Headless Chrome render of the mock (for side-by-sides): `C:\Program Files\Google\Chrome\Application\chrome.exe
  --headless=new --force-device-scale-factor=1.5 --window-size=2400,1500 --user-data-dir=<scratchpad>\chrome-prof`;
  it renders at the mock's "Fit" zoom 1.13, so rescale by 1.2 / 1.13. The mock's Game size is CSS zoom 1.2.
- `tools\m1-side-by-side.png`: mock left, game right, at 1.8 px per unit (from M1).
- numpy: `.ptp()` is gone in new numpy; use max - min.
- `tests/fixtures/boxes.lua` keeps JSON's `\u00b7` escapes, which Lua 5.1 reads as the letters `u00b7`: tests map them
  back (`txt()` in test_chainrows / test_turnin).
- The stub's `GetNumLines` is always 1 (tests override it on one font string where wrapping matters); its text width
  is 0.5 em per character, so compare x of a value against its key's measured width, not the mock's.

## 7. Code map

TOC order: Core\Core.lua, Core\Layout.lua (every box, `ns.Place`, `ns.PlaceBox`), Core\Logic.lua (pure logic:
rows, search, reveal, abandon pick, XP, chains, `Stack`/`Collapse`), Data\Snapshot.lua (model `ns.M`, live
rebuilds, details cache `Snapshot.Details`), Data\Questie.lua, UI\Art.lua (colours `ns.C`, `ns.Text`, `ns.Media`,
`ns.Tip`), UI\Frame.lua (window, face, toast, badge, `ns.ApplyLevels`), UI\Toolbar.lua (All tab, pill, search,
cog, idea menu `ns.BuildIdeaMenu` / `ns.OpenIdeaMenu`), UI\List.lua (rows, scrolling, `ns.SelectQuest`,
`ns.MoveSelection`, `ns.SetSearch`, `ns.ToggleAll`, `ns.AfterAbandon`), UI\Page.lua (page blocks, ink rules, drop
cap, `ns.RenderPage(reset, fade)`, `ns.MoneyText`, `ns.SplitFirstLetter`), UI\XPBar.lua, UI\Drawer.lua,
UI\Buttons.lua (buttons, abandon popup `ns.Abandon`), Core\Input.lua (render glue `ns.RenderAll`, show/hide,
ticker, `ns.OpenQuest`, L/Esc/arrow keys, `/cql check`, live switching `ns.SetIdea` / `ns.SetAllIdeas` /
`ns.IDEA_APPLY`).

Test suites (`tests\test_*.lua`): abandon, chain, chainrows, check, details, drawer, ideas, keys, layout, list, live,
pagefx, select, snapshot, spoken, stack, turnin, xp.
