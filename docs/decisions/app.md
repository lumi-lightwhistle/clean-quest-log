# Decisions: the app

Keys, Esc, the abandon popup, the first open and every way into the game's quest log (tracker redirects), word for
word.

## The user's decisions in the build plan (PLAN.md §2, 9 Dec 2026)
2. The user disables Kerzo. If both are loaded anyway, Clean Quest Log prints one chat notice per session and the
   L key goes to whichever add-on set its override last.
5. (After M5, 9 Dec 2026.) The abandon popup stays ours (the mock's), but sits at the top centre of the screen where
   the game's own dialogs appear, not inside the window (4.9); this overrides the mock's position only.

## Later decisions (BUILD-NOTES)
**The abandon popup at the top centre** (after M5, the user's decision, 9 Dec 2026):
- The user asked why the abandon dialog sat inside the window. Blizzard's own dialog was built first (4 plan and 2
  code rounds with Codex), then dropped the same day at the user's request (relayed from a side chat): back to the
  M5 popup, **restored verbatim** (Buttons.lua and the abandon suite from this session's transcript, the other
  files by reverse edits), with **one change: its place**. It is now a child of UIParent at the top centre of the
  screen, where the game's own dialogs appear (TOP, 0, -`L.pop.top` = 135, as StaticPopup1), DIALOG strata, the
  window's scale; still closed by Esc first and when the log hides. Its size and inner layout still follow the
  mock. No Codex round on the restore (keep it cheap).
- The Blizzard-dialog version (code, tests, notes) is kept outside the repo:
  `%TEMP%\claude\s\406279558694\scratchpad\blizzard-dialog-version\` (may be cleared by the system).

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **From M5:** Codex round 2 findings 4 and 5 (above). Codex never said a plain "Go": both rounds were "Go with
  changes" and the round limit (2) is reached.
- **After M5:** the abandon popup sits at the top centre of the screen, not at the mock's (258, 118) inside the
  window (the user's decision; no Codex round on this change).

M5's Codex round 2 findings 4 and 5, which "(above)" refers to (BUILD-NOTES, "M5: proof"):
4. **Not changed (reported):** accepting a second abandon before the first removal arrives overwrites
   `A.pending`; both quests are abandoned, but the first one's chat line and selection move are lost. Needs two
   Accepts inside the server's round trip; the abandon path is the most guarded code, so left as is.
5. **Not changed (reported):** `OpenQuest` on a closed window for the already-selected, still-provisional quest
   reads it twice (OnShow, then the forced select): one extra request and select-read-restore, harmless.

## The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026)
5. Esc (the user: "it shouldn't close the map section ... everything should just close, and the map section should be
   a remembered value"): the Esc catcher's steps are the abandon popup, then the whole window; the Map pane is no
   longer a step. Esc shutting the pane went through `ns.SetDrawer(false)`, which saved "shut": that is what made it
   seem forgotten. The pane's state was already saved per character (`cdb.drawerWant`, written only by the Map tab,
   the page's chain link and turn-in line, and Show on map / Show quest chain) and restored at login and on every
   show, at once (the pane never slides); nothing else changed. The popup keeps its own Esc step (a confirmation).

## Scrolling and the first open (13 Dec 2026; the user, via the top session)
- The chain pane drew a beat after the window on the first open; not seen after a /reload (13 to 14 ms, the pane in
  the same frame). The user: "Preload it anyway" (24 Dec: open, `docs/rework.md`). `ns.Prewarm` (`App/Ahead.lua`) gets the closed window ready once after
  login, when Questie is ready (or after 60 s without it), a part a frame, then keeps its pictures and the zone's map art in use.
  Compared in the game 25 Dec, the best kept: none, the first open 31 ms and pictures late for 4 to 13 frames; without the pictures 15 ms and still
  late; with them 16 ms and all there in the first frame.
- The first hover on a reward stuttered (the user, 27 Dec 2026: "smooth, and imperceivable"): last of all it shows the game's tooltip, for no one
  to see, on what you wear and four starter weapons, so that other add-ons are ready before it (`docs/agents/quirks/quests.md`).

## Quest requests from trackers open this window (13 Dec 2026; the user, via the top session)
(Widened and partly replaced on 15 Dec 2026: "All roads lead here", next section.)
- The user: "whenever someone, from any add-on, I guess, or no matter what, if they click on like a quest from like
  their quest tracker, whether it's Blizzard's own or mine, ... if they have my quest log installed, that actually it
  opens up mine". This lifts the v1 non-goal "no hooks on Blizzard's quest log" for requests to show a quest.
- Built (`App/Redirect.lua`): Forever's log is the world map's quest panel (Mainline `QuestMapFrame`). Three post-hooks
  (hooksecurefunc; nothing of the game's replaced): `QuestMapFrame_OpenToQuestDetails` (Blizzard's tracker, Clean
  Quest Tracker's click, the quest timer), `QuestUtil.OpenQuestDetails` ("View in quest log" in both trackers' menus,
  the detail popup), and a quest selected with `C_QuestLog.SetSelectedQuest` while the map is shut followed within
  0.5 s by `OpenWorldMap` (Questie's tracker on Forever: select, then `C_Map.OpenWorldMap`). The window opens at the
  quest (`ns.OpenQuest`) and the game's window that opened for it this frame is shut with `HideUIPanel` (its work runs
  in the game's forbidden panel delegate, so the map isn't tainted by it).

Superseded parts: `docs/history/decisions-archive.md`, Quest requests from trackers open this window (the bullet Left to the game: changed by All roads lead here).

- Known side effect: the game's map still opens and shuts in that one frame, so its open and close sounds play.
- Clean Quest Tracker needs no change. Its own `QuestMapFrame_OpenToQuestDetails` call runs the map's code from an
  add-on, which Questie's notes say taints the map for the session; calling `CleanQuestLog.OpenQuest` first (the old
  `CQT-open-in-log` worktree) would avoid that. The user's call.

## All roads lead here: every way into the game's quest log (15 Dec 2026; the user, via the top session)
- The brief: "all roads lead to us": while CQL is installed, everything that opens a quest or the quest log in the
  game's UI opens this window (with the docked map, at the right quest); the game's log never shows; native and stable.
  The bug it started from: a tracker click opened the window with the map shut ("The map is shut" note).
- Why the map stayed shut: `QuestMapFrame_OpenToQuestDetails` -> `OpenQuestLog` -> `SetDisplayState(WITH_LOG)` leaves
  the map's quest panel (`QuestMapFrame`, Forever's log) open on `WorldMapFrame` after `HideUIPanel`; `C_Map.OpenWorldMap`
  only `ShowUIPanel`s it, so the panel came back and the dock gave up. Only the game's secure code may shut the panel
  (`QuestMapFrame_OnHide` writes the map's state), and no C API does it.
- Built (`App/Redirect.lua`): one router `R.Route(questID, how)`; post-hooks give the quest and the intent:
  `QuestMapFrame_OpenToQuestDetails` (trackers, CQT, "Show quest map", quest timer), `QuestUtil.OpenQuestDetails`
  ("View in quest log": the popup is shut), `ToggleQuestLog` (the "!" button: a toggle), `ToggleWorldMap` (M with the
  window open shuts both), select + `OpenWorldMap` (Questie). A choke point catches the rest: OnShow on the panel, the
  map and the popup, checked on the next OnUpdate against what really shows (M or the shrink / side-panel buttons with
  the game's "quest log open" setting, `OpenQuestLog` from anyone).
- The dock (`UI/Map/MapDockPanel.lua`) takes the map whatever the panel's state and parks the panel: the same size,
  anchored off the screen; put back where the game had it once the map is hidden or the game shuts it. The canvas
  still fills the slot (the map's right gap is measured). A new allowed call on a Blizzard frame: moving
  `QuestMapFrame` (no Show / Hide, no scripts). No more "away" note.
- Changed from 13 Dec: "Show quest map" from a menu, a map already open, the micro button and a quest the list leaves
  out now open this window (the last one as it was). Combat: a click opens the window and docks the map unless the map
  or panel is protected; the popup stays the game's (HideUIPanel is refused). Closed in combat: `map-view.md`,
  "Closed in combat". Left to the game: the gamepad UI (until 27 Dec: `gamepad.md`).
- My calls, for the user to overrule: M opens this window when the game would show its quest log beside the map
  (windowed with "quest log open"); otherwise M is the game's plain or full-screen map. A plain map opened after a
  request (Questie's "Show on map") also comes here while the game's panel is still left open (it keeps the map
  asked for). Untouched on purpose: chat quest links (a tooltip, not the log), map / minimap POI clicks (super-track
  only), accept / complete / turn-in (the NPC's quest frame, not the log), the Esc chain and UIPanel layout (as built).

## Map mode's window as one piece: Esc and layering (14 Dec 2026)
The brief: Esc closed the docked map and left the window open with a "map has been closed" note; another add-on's
window covered our frame while the map, its pins, the chain button, the breadcrumbs and the filter drew on top.
- Esc (the user: "escape should just exit the entire thing. Even if we are inside of a quest, escape shouldn't do the
  back"): one Esc closes the whole window, with the abandon popup, Swap's quest page, the Map pane and the docked map.
  This replaces the popup's and Swap's Esc steps (above). The game's Esc (`CloseAllWindows`) shuts its UI panels, our
  docked map with them, and `UISpecialFrames` in the same press, so a step could never keep the map. Reopening shows the
  window as it was (as after the X), the map docked again.
- Never `RegisterGameMenuEscHandler` (tried first): its `table.sort` runs in our code, and the game's own Esc handlers then
  run tainted; in game every Esc was refused (`SpellStopCasting`, `SpellStopTargeting`, "CleanQuestLog has been blocked").
- The game shutting the docked map in any way (M on a windowed map, Esc, another panel) closes our window too
  (`MapDockWatch.lua`); no note. M on a maximisable map still maximises it and our window steps aside (as before).

## Map icons: the first-open question (17 Dec 2026; the user, via the top session)
Prototype: https://claude.ai/artifact/WaxmMeLCue3u3ndtURenkn (the user found a silent first-load pick confusing and
asked for a question over the map). Built: `App/MapChoice.lua`, `Settings/MapChoice.lua`, `UI/Map/MapAsk*.lua`,
suite mapchoice.
- Asked at the first log open with Questie: "Questie only" (Recommended) or "Blizzard only", each card a baked shot
  (Un'Goro, Marshal's Refuge; 17 Dec: live crops showed fog, and no game pins with Objectives off) with the map's
  ring; "Not now" asks again next open. Later: Settings > Map, three buttons, with Both. No Questie: no question
  (asked once it's there).
- A pick is the account's: CQL's quest areas, Questie's map icons (one switch for every character; the cards say so)
  and this character's Quest Objectives (`questPOI`, saved per character). Questie only = Questie's on, Quest
  Objectives off; Blizzard only = the reverse; Both = both on.
- Every other character applies the newest pick to its own Quest Objectives once, at its next login. A character whose
  player changed Quest Objectives is never written again (Settings > Map says so); a pick made on it
  applies there. A character without Questie waits until it has it (below, "Without Questie").
- Players saved before the question (schema 1, the user too): never asked, nothing changes; Choose again is there.
- CQL writes `questPOI` (the user overrode the "point at the map's filter" recommendation): only out of combat, only
  with the world map shut (shown, its quest providers hear `CVAR_UPDATE` in our call: pins tainted, quirks/map.md), once
  per pick per character. Docked: shut, written, redocked at once (`D.Cycle`, 17 Dec); else 0.5 s checks.

## Without Questie (26 Dec 2026)
The user: "do a run with questy turned off to ensure that we can support that scenario in its entirety". Every part looked at in game, Questie,
QuestieDB and QuestieTrace off: no error. What was missing, built the same day:
- **The map's icons**: after "Questie only", Questie turned off left the map with none. The game's come back at the next login (`MC.ApplyChar`), and
  the pick is applied again once Questie is there; the player's own change is never touched.
- **The map turns to an opened quest's zone**, by its heading (`ns.PlaceReady`, `ns.MapContext`), and "Show on map" works. A dungeon's quest: it stays.
- **No "Auto-open chains"** on the page: there are no chains. No "+0 XP" in Ready's tooltip.
- **Blizzard's ping** (the user: "I'd rather just inactuate blizzards"): a click in its log or tracker turns the map to the quest's zone and pulses
  the quest's pin there twice, no pin: nothing. An add-on can't set it off safely (`docs/agents/quirks/map.md`). Our ring, "One look for every ping",
  already lands on that same pin without Questie, once; nothing new built.
- Only Questie knows: chains and their rewards, who a quest goes to, its places, a reputation reward. Settings say so.

## No Questie, no chains (28 Dec 2026)
Found in a test with only Questie ticked off: its data, a separate add-on (QuestieDB), stayed on. The list marked chains and the page said "Step 3 of
3", but a click only said "The quest chain needs Questie."; the turn-in's name was a link that said the same of the map.
The user: "Hide chains for them. But no, don't add the switch. We either handle Questie or we don't. And if they don't have Questie, then they
don't get quest chains. End of story. And it should be made apparent to them."
- **One question** for all that comes from Questie: `Q.Ready` (the add-on is there and can be read). Its data alone is no Questie: no chain mark,
  header, turn-in link or rewards from it. `Q.QuestieReady` and `ns.PaneCan`, the second question and the second gate, went; so did
  both chat lines, as nothing leads there any more.
- **The settings** show no example chain either (`ns.ExampleChain`), only the example quest and lists; Settings > Quest chain stays, faint, and says
  "Quest chains need Questie, a separate add-on. Install it or turn it on to see them." No switch for chains.
- **Said once in chat**, in the same words, at the first open without Questie; again only once Questie was back and gone (`cdb.noQuestie`).
- The wish for the chain is kept: with Questie back, it opens as it was left.

## No toast: chat (23 Dec 2026)
- The user: "I don't think we need to do our toast. We can just output it to the chat log". `ns.Print`
  says it once the game confirms; "needs Questie", the map in combat too. Read aloud: nothing.
