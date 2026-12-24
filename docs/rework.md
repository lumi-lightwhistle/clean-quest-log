# The rework: its plan, and the causes still to fix

Asked for on 24 Dec 2026: much faster, much smaller, much easier to change. When goals clash, this order wins: the
approved look unchanged; solid in the real game (fights, patches, Questie); speed you can feel; the simplest code.
One stage per session. Each ends with a working add-on, every check run, and the game looked at. Every stage follows
`docs/agents/workflow.md`, "Fix it at the source".

## Stages
1. **Measure in the real game.** Done, 24 Dec 2026, on e270e62: the numbers and what is slow, below; the "before"
   pictures of 24 fixed scenes, `docs/probes.md`. No speed claim without the game's own numbers, before and after.
2. **Make changes cheap to check.** Name the parts in the golden records; merge tests that never catch anything on
   their own; cut the upkeep a change drags along (of 60 commits, 48 edited `docs/decisions/`, 46 `break_check.py`).
3. **Fix the shared causes** below, the docked map last. Then a fight test by the user.
4. **Speed.** What stage 1 shows is slow. Preloading (`ns.Prewarm`) is open: the user, 24 Dec, "just a choice at the
   time, not a hard rule". Investigate fully, compare it with building less up front, and keep whichever ends up best.
5. **Slim it down.** Dead code and repeats; the textures as DXT BLP, looked at in game (needs a converter: Pillow
   can't write it); the released copy without comments (`tools/release.py`). Aim: about a quarter of today's size.
6. **Make it last.** A check that names files that keep needing fixes, limits that only go down, a short guide.

## Causes still to fix
Take a row out in the change that fixes it; add one when you find a cause you can't fix there and then.

| Cause | Where | Patched so far | The fix | Stage |
|---|---|---|---|---|
| Golden records number parts by creation order, so one new part renumbers the rest | `tests/test_golden.lua`, `tools/golden.py` | Rewritten with most changes | Key a part by its `F` name or its parent's path (tried on a copy: 24,598 changed lines became 180) | 2 |
| Six versions of "lit and pressed"; red buttons stay pressed when the window closes under them (on the stub only: in game Abandon and Untrack came back up, 24 Dec) | `ns.RedButton`, `HeadBox.lua` (two), `ChainBand.lua`, `RowInput.lua`, `OptionsHand.lua` | 1e8f203, 5ea9d96 | One held button, remembered once, let go when it leaves the screen (tried on a copy; an `OnHide` alone doesn't do it on the stub) | 3 |
| 20 files check for combat and 23 run an `OnUpdate`, each its own way | Across `UI/` and `App/` | | One gate for combat; `Core/Motion.lua`'s clock | 3 |
| `/cql check` keeps its list of game functions by hand: 24 of the 46 `C_` ones used | `App/Check.lua` | | A list made from the code | 3 |
| The docked map's state is 12 loose flags for about five real states | `UI/Frame/MapDock*.lua` | 1adf075 | One state and a table of allowed moves; what belongs to a state goes when it ends | 3, last |

**What is slow in the game, the worst first** (24 Dec; ms of our own work, a frame is 8.6):

| | Cause | Where | Patched so far | The fix | Stage |
|---|---|---|---|---|---|
| 1 | Every login walks all of Questie's items for the few rewards the game leaves out: 138 of the 180 ms a login costs (29 once Questie's data is warm). The preloading asks for it, by drawing the hidden page | `Data/QuestieRewards.lua` (`indexStep`) | 2 ms a frame | Ask when a page first needs it, or keep the answer for each Questie version | 4 |
| 2 | A quest with many places on the map: the rings lie on a grid of small squares (17 ms), then close in square by square, up to 5,000 (65 ms). 140 to 177 ms a pick, the game's first frame then 77 to 130 long | `UI/Frame/MapRings.lua` (`cross`), `Logic.RingGrid` | Larger squares for a crowd | Far fewer pieces for the same line; the grid kept while the map stands still | 4 |
| 3 | Any pick is drawn whole in one frame, seen or not, 18 to 40 ms: the map's turn 6 to 11, every heading of the chain 4 (14 for 29 steps), the page 3.5, the list again 1.7 as it slides away | `ns.PickQuest`, `ns.SelectQuest`, `K.DrawSteps` | | Draw only what shows; the rest a frame later | 4 |
| 4 | Each Settings page has its own view of the log beside it, drawn whole on the way there: page, chain and map. 20 to 28 ms, again 10 to 20 | `UI/Options/OptionsShow.lua` | | Draw only what differs from the view before | 4 |
| 5 | The preloading (one frame of about 30 ms) does the work but not the pictures: the game loads none for a hidden window. The first open still fills in over 2 to 3 frames, 0.1 s, just as without it | `ns.Prewarm` (`App/Lifecycle.lua`) | 13 Dec, "Preload it anyway" | Compare: none (the first frame then under 50 ms, now about 30), or the pictures alone ahead | 4 |
| 6 | An open page costs 13 to 20 ms a second at rest (the list 9.6): the dimming reads all 300 or so map icons every 6 frames, which is 19 times a second here, not the 10 meant | `UI/Frame/MapDim.lua` (`WALK`), `MapMarks.lua`, `MapDock*.lua` | | By time, not frames; only after Questie or the map drew | 3 (the clock), 4 |
| 7 | The page's paper, a big picture of the game's own, is let go with the page and read again at each pick: there about 50 ms late | `UI/Page/PagePane.lua` (`buildPaper`) | | Keep it in use while the log is open | 4 |

Not ours to fix: about 10 of the 14 ms of any open is the game's own map.

## Numbers
The first two columns are offline, on the stub. In game: ms of our own work, the middle of five readings or more, the
worst in brackets; 24 Dec, e270e62, 38 quests, 116 frames a second. **The stub can't say what is slow**: it has the
login at 50 ms (9 in game), an open at 1.2 (14.6) and a pick at 2.4 (18 to 177). Its budget only guards against more Lua.

| | 16 Dec (5d790f3) | 24 Dec (542e329) | In game |
|---|---|---|---|
| Login | 25 ms | 48 ms | 8.9 (9.1); 16 (20) with the quests read |
| A login with all that follows it | | | 180 (182): that, the preloading (about 30, one frame), Questie's items (138 over 66 frames) |
| The first open | | | 14.6 (19.5) |
| Opening again | | | 13.9 (18.0) |
| Closing | | | 2.2 (3.4) |
| Pick a quest | 1.3 ms | 1.9 ms | 28.9 (177) |
| Back to the list | | | 9.3 (15.0) |
| Pick a step of the chain | | | 11.9 (19.4) |
| Search, a letter | 0.5 ms | 1.6 ms | 2.2 (5.8) |
| Open Settings | | | 6.9 (7.4); again 1.0 (1.3) |
| A Settings page | | | 22.5 (28.1); again 13.2 (29.9) |
| At rest, the log shut | | | 0.4 ms a second |
| At rest, the log open | | | 9.6 ms a second on the list, 13.5 to 20 on a page |
| Memory | | | 5.6 MB after a login, 12 MB with everything used once (one reading) |
| Add-on Lua | 21,206 lines | 37,306 lines | 38,717 lines |
| Textures | | 10.6 MB (82 files) | the same |

Not measured: a fight; the memory the pictures take; the preloading by itself (worked out from the rest); the first
open without it to the ms.

## Measuring again
- `C_AddOnProfiler.GetAddOnMetric("CleanQuestLog", 3)` is our work in the last frame, true to 0.0001 ms: add it up over an
  action's frames. `C_AddOnProfiler.MeasureCall(fn)` times one call. The other metrics count from the game's start and no
  `/reload` clears them: take differences. `GetAddOnMemoryUsage` after `collectgarbage()`.
- What other add-ons do inside our calls is booked to us. At the first open of a session ShortestPathForever builds its
  index as the map shows: 95 ms over 80 frames, not ours.
- The first open without the preloading: press L while the loading screen is up.
- The timing kit, how to use it and every reading: `..\CQL-rework-pictures\timing\` (outside git; it goes when the rework is done).
