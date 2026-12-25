# The rework: its plan, and the causes still to fix

Asked for on 24 Dec 2026: much faster, much smaller, much easier to change. When goals clash, this order wins: the
approved look unchanged; solid in the real game (fights, patches, Questie); speed you can feel; the simplest code.
One stage per session. Each ends with a working add-on, every check run, and the game looked at. Every stage follows
`docs/agents/workflow.md`, "Fix it at the source".

## Stages
1. **Measure in the real game.** Done, 24 Dec 2026, on e270e62: the numbers and what is slow, below; the "before"
   pictures of 24 fixed scenes, `docs/probes.md`. No speed claim without the game's own numbers, before and after.
2. **Make changes cheap to check.** Done, 24 Dec 2026, on 5c70a96: what a change costs now, at the end of "Numbers". The
   golden records go by the parts' names; a test's deliberate mistakes sit under it (`T.catches`) and run in every
   prereview; the map is printed when asked for (`tools/repomap.py`), never stored; a decision leaves out how it is built.

   **2b. The two biggest speed gains.** Done, 24 Dec 2026, measured in the game 25 Dec ("Numbers"): Questie's items are walked once
   for each build of its database, not at every login; the ring round a quest's places costs the pick's frame nothing and
   lies in about half the pieces.
3. **Read all of it, then fix the shared causes.** Made, 24 Dec 2026; seen in the game 25 Dec, all but "To see in the
   game" below (the user's fight test with it). Read first: every file, by six helpers, 138 finds. The finds in full, with file and line:
   `..\CQL-rework-pictures\full-read\` (outside git; it goes when the rework is done). "2-5" below is part 2's find 5; look a
   find up in the code before you act on it (those of stage 3 were, but not all of stages 4 and 5).
4. **Speed.** Done, 25 Dec 2026, timed and looked at in the game: "Stage 4" below. Left: the user's fight test.
5. **Slim it down.** Made, 25 Dec 2026, timed and looked at in the game: "Stage 5" below.
6. **Make it last.** A check that names files that keep needing fixes, limits that only go down, a short guide; the tests' three
   stand-in maps (`T.FakeMap`, `game()` in `test_redirect.lua`, `test_marks.lua`'s own) made one; the art names the game knows, read
   from the game once, so that a name it hasn't fails offline.

**The tests, for later** (three suggestions the user passed on, 24 Dec, "have it agree first"; weighed at the end of stage 3):
- Stage 6, agreed: new tests, and time spent, only for what a player could see or lose. A walk gone wrong is first asked: could it happen?
- Stage 6, with the one stand-in map, agreed: the walks at a player's pace, a frame between two steps, one walk in ten as fast as now (the
  game and other add-ons do act twice in a frame: a window that pushes the map out, a fight that ends).
- Stage 5, agreed in part: merge tests that check the same thing, once the overlap is counted. The mistakes under them stay: all of them
  run with the tests each time, and only they show that a test can fail.

**Effort for each** (a suggestion; the user sets it): the look in the game medium, high if something is broken; 4 extra high; 5 high,
medium for the pictures and the released copy; 6 medium. A fresh session each.

## Causes still to fix
Add one here (the cause, where, the fix) when you find it and can't fix it there and then; take it out in the change that fixes it.
- Where two headings meet (S20, Molten Core over Warsong Gulch) the line is a little lighter or darker from one /reload to the next (25 Dec, stages 3 to 5).
  Likely each row draws a line at the same place and the game picks which lies on top. Not looked into.
- The log opened while the game's menu is up (Esc, then L; in game 25 Dec, the released add-on's rule too): the game refuses to open its map
  then, and "The game's map can't open here" stays until the log is shut. `D.at` "broken" (`UI/Map/MapDock.lua`): tried again once the menu is gone.

**A design round of its own (81):** a chain's step was "done" by its number, not by what you did (6-6). The user's pick, 25 Dec, "keep it
simple": the quests you did, yours, what comes next (`docs/decisions/chain.md`). Built, checked in the game 25 Dec, committed.

**Not decided here:** a page first opened in a fight has no text or rewards (6-12): out of a fight the game gives a quest's money and items by ID
with another quest selected (25 Dec), so the rewards could be read without selecting; the text not tried. After a /reload in a fight, whether
the L key can be set up at once (6-21): only a fight shows it.

## Stage 5: the size
25 Dec, on f2c1d7a; in the game the same day. The 159 old files are still in its folder (the user's word).

| | Before | Now | |
|---|---|---|---|
| What players download (zip) | 3.4 MB | 1.4 MB | 43% |
| The add-on unpacked | 11.7 MB | 3.7 MB | 31% |
| of it pictures (82) | 10.3 MB | 2.8 MB | |
| of it Lua | 1.4 MB | 0.85 MB released, 1.38 MB in the repo and in your game | |
| The installed folder | 27.8 MB, 466 files | 4.2 MB, 309 files, once the old files go | 15% |
| The repo's working files | 33.5 MB | 26 MB: README pictures 5.0 and their sources 4.4, art sources 5.6, history 2.9, tests 2.2 | |

- **Pictures** (`tools/pictures.py`): 51 exact, to the pixel, as a BLP of 256 colours (2 bytes a pixel for 4); 2 within 1 of 255; 11 packed for
  the graphics card (½ or 1 byte a pixel), looked at beside the exact ones at the size they are drawn; 18 stay TGA (more than 256 colours and small, or
  smaller so). None is unused, none larger than it is drawn.
- **Released without comments** (`tools/strip.py`, `docs/RELEASING.md`): no line moves, so a player's error still names our line.
- **Why not a quarter:** what is left is 11 packed pictures, 1.8 MB, and the program itself. Less would show: pictures at half their size are soft.
- **The tests:** 977 compared line by line, two and two: 111 pairs have over half their lines alike. The closest were read: what they share is how
  the scene is set (a fight, a map), not what is checked. None merged.

**In the game**, 25 Dec, the last commit against this, one sitting, 115 frames a second; ms of our own work, first the call, then the frames after it:

| | Before (one run) | Now (one run) |
|---|---|---|
| The first open | 20.6 + 5.7 | 17.6 + 6.2 |
| "Fragments of the Past", from the list | 6.0 to 7.4 + 8.6 to 11.9 | 4.4 to 6.0 + 8.5 to 11.2 |
| "An Earnest Proposition", again | 3.8 to 4.1 + 42 to 50 | 4.1 to 4.3 + 36 to 38 |
| Opening again; closing | 6.4 to 7.6; 2.2 to 2.8 | 6.4 to 7.1; 2.2 to 2.8 |
| At rest, a second: the list; a page | 10.1; 12.1 | 10.4; 12.4 |
| Memory, all used once | 8.4 MB | 8.1 MB |

About the same: one run each can't show a small gain. Loading time and the pictures' memory weren't measured.
- **Found there, fixed:** a picture of 256 colours with nothing see-through (the list's stone, the page's edge, the XP bar) drew bright green: its header
  named the wrong format. `make_art.py --check` fails on it now. Then all 64 on one sheet: none green.
- **The look:** two passes of the 24 scenes. The panels are the same to the noise floor, but for two things that change at each /reload with the same code too:
  a quest's choose-one items (`quirks/quests.md`), and in S20 the thin line where two headings meet ("Causes still to fix").
- Alt+Z twice, on a page and with the settings open: shut, no map left, the list at the next L. `/cql check`: all pass, no error.

**Finds done:** 1-16, 1-17, 1-18, 1-19, 2-22, 2-23, 2-24, 3-12, 3-16, 3-21, 4-15, 4-16 (a test), 5-19, 5-20, 5-21, 5-22 and 6-25 (the comments), 6-22,
6-24; in part 3-11, 3-18 (the wrong note), 3-19 (Standard's sizes), 3-20 (`hex`). And what kept the log open through a hidden UI.
**Left, with why:**
- The user's word: names the tests froze (`ns.U`, with `L.k` always 1, 2-19; `Logic.SearchHit`, `Logic.DefaultStep`, `ns.SplitFirstLetter`,
  `ns.ScrollPage`); two that change what is seen: the colour swatches in Edit mode answer as the button goes down (4-12), its four small heading
  pictures as Settings has them (4-14).
- Moves code about and saves next to nothing; for the change that next needs it: 1-11, 2-18, 2-20 (15 lines, on what draws each heading), 4-21,
  4-22, 6-23, the four tables a zone stands in (3-18), the panel's names "tray" and "tab" (5-22, 6-25).
- 3-17 (a kind of quest read off the game's colour): more code, against a patch nobody has seen. 3-19's swatches: colours of their own, of the same name.
  3-20's mixes by hand: a call each, in what draws. Three drags that ask if the button is down: each lets go another way.

## Stage 4: what was fixed, timed in the game
25 Dec, stage 3 and stage 4 in one sitting: two runs each by a script, 115 frames a second, your zone's card on. ms of our own work in the slowest
frame of ours (at 115 a second a frame has 8.7). Every reading: `..\CQL-rework-pictures\timing\readings.md`.

| | Stage 3 | Stage 4 | The cause, and its fix |
|---|---|---|---|
| "Fragments of the Past", from the list | 19 to 30 | 10 to 14 | A pick was drawn whole in one frame. Now the page at once; map and steps in sight the frame after; the other steps one a frame; the hidden list not at all (`Core/Draw.lua`, `ChainSteps.lua`, `MapDockWant.lua`) |
| "An Earnest Proposition", 29 steps: first, again | 50 to 54, 33 | 34 to 35, 23 to 25 | The same; the click's own frame is 4 |
| "Blackout", no chain | 10 | 8 to 9 | The same; the click's own frame is 3 |
| From another page to "An Earnest Proposition" | not timed (33 to 35 within stage 4) | 22 | Steps out of sight drawn too, and the last quest's laid out again as the pane showed (`ChainRender.lua`) |
| Back; opening again | 8 to 11; 8 to 9.3 | 6.4 to 9.6; 6.5 to 8.2 | The dimming, and views drawn whole (`Lend.lua`, `Swap.lua`) |
| The first open | 17.6 to 21.3 | 16.4 to 17.0 | `App/Ahead.lua` (preloading, below) |
| Settings, a page again | 3.5 to 15 | 0.4 to 9.4, most under 4 | Each page drew its own view whole; now only what differs |
| At rest, a second: the list; a page | 13; 22.5 | 10; 13 | The dimming read all 300 or so icons 19 times a second; now after Questie or the map drew (`MapDim.lua`, `MapMarks.lua`) |
| At rest, the slowest frame | 2.5 to 3.1 | 0.3 to 0.5 | All the quests looked at in one frame each 5 s; now a few a frame (`SnapshotLive.lua`) |
| Closing; login; memory, all used once | 2.1 to 3.0; 43; 10.9 MB | 2.1 to 3.1; 45; 10.6 to 10.7 MB | |

**The preloading, three ways** (the user: keep whichever is best; `docs/decisions/app.md`): none, the first open 31 ms, our pictures late for 4 frames and
the map for about 13; the Lua alone, 15.4 ms, pictures still late, the page's paper too at each pick; **with the pictures, 16.4 ms, all of ours and the
map there in the first frame: kept.** The game takes a map tile smoothed another way for another file: we hold them as its map asks (`TRILINEAR`).

**The look:** all 24 scenes of `docs/probes.md`, stage 3 against 4 in one sitting: no difference but in S20 (a few faint rows in an example heading),
where stage 4 is as the approved picture and stage 3 wasn't. In the old/new play of 128 runs, 16 have the list at another place as it comes back: the
hidden list moves once, for the last quest, not at each pick; the open quest is in view in 15 of them (10 before).

**Done of the finds:** 1-2, 2-4, 6-2, 1-6, 1-14, 2-8, 2-9, 2-17, 3-13, 4-2, 4-4, 6-9, 6-13; in part 1-9, 6-14. **Dropped:** 1-7 (a fading light left still
while the map moves would come loose from it); 2-7 (a notch of the wheel: 0.5 to 3.2 ms in its slowest frame).
**Left as they are, not timed (the user, 25 Dec: "Leave them"):** 2-14, 4-5, 4-6, 4-13, 4-18, 4-19, 4-20, 5-14, the rest of 1-9: all while a setting is tried or in Edit mode.

Not ours to fix: about 10 of the 14 ms of any open is the game's own map.

## To see in the game
What only the game can show. Seen 25 Dec, one sitting on a level 60 with 37 quests, each scene as in the "before" pictures: the rest of this list.
Left is what a character standing still in a house can't show. Take a line out once seen. "New" is meant to look or act otherwise than before.

- **On the move:** scrolled down, over a zone's border: the list stays where it is (new). Your zone's card, with a quest of that zone, brightens with
  its heading (new). A kill counted with a reward's tooltip open: it stays; XP gained with the log shut: Rewards shows the new XP.
- **In a group:** the counts, who they are and their colours.
- **With other quests:** at 25 tracked the game's red line (new); a quest turned in or abandoned while Settings show an example: the next one's page
  (new); an item no one has loaded yet, Ctrl-clicked; capitals with accents found by the search (new).
- **Not pressed, the user's own settings:** Reset all settings (with the colour wheel open too), sounds off, saved colours, a change of the UI's scale.

**In a fight** (the user's own test)
- The log shut by L, its close box, Esc, /cql and M, opened again in it, and the fight ended after each. No "Interface action failed", no dead
  spot on the screen where the log's X was; `/cql check` says where the map stands ("map:").
- A quest of another zone, then Back: the map stays on your zone as the fight ends (new). A map link, or M, beside the open log and without
  it: that map stays (new). A quest's icon clicked on the map. The log opened in the fight: the map comes straight into its slot as it ends.
- The log opened in it, over a zone's border: the grey map follows at once (new). The L key bound to something else: it works once it ends.
- The title bar's arrow, and a change of the Scale, in it: nothing refused, and the map right once it ends.

**To read off:** after a /reload in a fight, does L work (6-21)? Does `QUEST_LOG_UPDATE` always follow `QUEST_WATCH_UPDATE`: then the second look
half a second later can go.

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
| Add-on Lua | 21,206 lines | 37,306 lines | 38,717 lines; 38,159 after stage 3 |
| Textures | | 10.6 MB (82 files) | the same |

**Before and after stages 2b and 3**, 25 Dec: the same steps by a script, one spot, two runs each; 115 frames a second; ms of our own work.

| | Before | Now |
|---|---|---|
| A login with all that follows it | 247 to 253 | 44 |
| "An Earnest Proposition", 305 places: first, again | 164 to 168, 140 to 145 | 90 to 99, 68 to 71 |
| A quest of many places ("Blackout") | 32 to 37 | 16 to 19 |
| Other pages, Back, opening again, Settings | | about the same |
| Memory, with everything used once | 11.1 MB | 10.8 MB |
| **Slower:** the first open | 18.5 to 19.4 | 22 to 23.5 |
| **Slower:** at rest, a second: the list, a page | 9.3, 18.0 | 10.7, 20.4 |

**What a change costs**, 24 Dec: three past commits made again on a copy, in the layout from before stage 2 and in the new one.

| | Before | Now |
|---|---|---|
| Every check, the deliberate mistakes too | 15.5 s, then 95 s | 10 s |
| The red title buttons (44a4417) | 33 files, 30,302 lines | 19 files, 507 lines |
| The gold a quest gives (542e329) | 36 files, 1,306 lines | 23 files, 853 lines |
| The search words' place (5c70a96) | 6 files, 86 lines | 3 files, 53 lines |
| Golden records | 2.7 MB | 0.5 MB |

Stage 4's gains, the two slower lines above with them: "Stage 4". (At rest it read higher that day, as your zone's card was on.)

Not measured: a fight; the memory the pictures take.

## Measuring again
- `C_AddOnProfiler.GetAddOnMetric("CleanQuestLog", 3)` is our work in the last frame, true to 0.0001 ms: add it up over an
  action's frames. `C_AddOnProfiler.MeasureCall(fn)` times one call. The other metrics count from the game's start and no
  `/reload` clears them: take differences. `GetAddOnMemoryUsage` after `collectgarbage()`.
- What other add-ons do inside our calls is booked to us. At the first open of a session ShortestPathForever builds its
  index as the map shows: 95 ms over 80 frames, not ours.
- The first open without the preloading: press L while the loading screen is up.
- The timing kit, how to use it and every reading: `..\CQL-rework-pictures\timing\` (outside git; it goes when the rework is done).
- The same random play on two copies, old and new, and all that is seen compared: `..\CQL-rework-pictures\player\` (its README; likewise).
  For a change that should change nothing the player sees.
