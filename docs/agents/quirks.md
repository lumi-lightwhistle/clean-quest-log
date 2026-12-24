# Quirks: what this client, Questie and the test stub do that you wouldn't guess

Learned in game or in tests while building Clean Quest Log (the oldest: `docs/history/BUILD-NOTES.md`). Add facts here.

## Frame levels and draw order
`tests\wow.lua` does not render: look in game. `ns.ApplyLevels` gives every child
frame its parent's level + 1 (`ns.SetTreeLevel`), so **sibling frames tie** and an opaque texture on one can cover the
other; a clipping frame draws whole at its own level. Put content frames *under* the frame that holds the art (as `F.listArea` sits under `F.listHolder`). The select
suite has a draw-order test, `chainrows` the drawer rows'; add one for a new pane.

## This client (Interface 16001; BUILD-NOTES §5)
- A child frame never draws (or takes the mouse) above its window's strata, whatever its own strata says: what must go
  over Blizzard's map (HIGH) is parented to UIParent and laid over the window (`F.mmOver`, `UI/Frame/MapChain.lua`).
- A frame 0 high has no rect, and nor has anything anchored to it: nothing under it draws. Use a sliver (0.01).
- k = 1 (the mock's art fits the game's at scale 1.00); `topDrop = 3.9` (NineSlice top corners moved down).
- `FontString:SetRotation` turns text about its **top-left corner**; rotation animations on font strings don't draw.
- Close button: `RedButton-Exit`, `-exit-pressed`, `-Highlight`, `-Exit-Disabled` atlases exist; the
  `UI-Panel-MinimizeButton-*` don't.
- `C_QuestLog.GetAbandonQuestItems` is absent; collapsed headers do **not** hide quests from `C_QuestLog.GetInfo`;
  `GetQuestLogRewardXP(id)` works without selecting the quest;
  `GetQuestLogRewardMoney(id)` too, 0 until its data is in.
- **No global `GetCoinTextureString`.** Use `C_CurrencyInfo.GetCoinTextureString` (present), or `GetMoneyString`.
  `ns.MoneyText` in UI/Page/PageRewards.lua does this.
- `GetQuestDifficultyColor` isn't a quest's colour: at 60, 57 is yellow, a quest of 57 green (QuestColors.lua).
- Some quests have one "log" objective that repeats the objective sentence; the page leaves such a goal out.
- `SearchBoxTemplate` art overhangs its frame (3.2 left, ends 2.1 short right); the template title was re-centred.
- **Font metrics** (fractions of the font size; measured 9 Dec 2026 at p = 1.8): Friz ink top 0.125, cap height
  0.68; Morpheus ink top 0.065, cap height 0.747 (a flat "B" at size 40.15: 54 px high, its top 4.7 px below the
  string's top).
- `MenuUtil.CreateContextMenu(owner, generator)` exists and opens at the cursor; `root:CreateTitle`,
  `CreateCheckbox(text, isSelected, setSelected)`, `CreateDivider`, `CreateButton` work; returning
  `MenuResponse.Refresh` from a handler keeps the menu open and redraws the ticks.
- Dismissing the menu by clicking the list selects a quest: click the page instead (the spot on this screen is in
  `CLAUDE.local.md`).
- `DialogBorderDarkTemplate` uses its parent's level: `IsUsingParentLevel()` is true and `SetFrameLevel` does
  nothing on it. Use it only as the art child of a frame that takes the level.
- `QuestMapQuestOptions_AbandonQuest` exists at startup (`Blizzard_WorldMap` isn't load-on-demand); the globals
  `AbandonQuest` / `SetAbandonQuest` are nil (only `C_QuestLog.*`). StaticPopup runs a dialog's OnAccept while the
  dialog is still shown. Spoken_Quests also post-hooks
  `C_QuestLog.AbandonQuest`.
- The micro menu's "!" button opens the world map with the game's quest list; right-click a quest -> Abandon Quest
  shows the game's own confirmation (StaticPopup, Yes / No); closing the map closes it too. Don't press Enter while
  a game popup is up (click the chat box first).
- `StaticPopup1:GetPoint()` is TOP, UIParent, TOP, 0, -135 at scale 1: `L.pop.top` = 135.
- `taintLog 1` logs blocked actions only.
- `GetPoint` offsets come back as floats near the value set: `SetPoint(..., -4000, 0)` reads back -4000.0002, so
  compare with a tolerance (`MapDockPanel.lua`'s `isParked`).
- GameTooltip: after `SetItemByID` on an item the client doesn't have, the tooltip stays empty and ignores a following
  `SetText` (`ClearLines` doesn't help) until `SetOwner` is called again (15 Dec).
- A Scale animation shrinks only the animated frame's own textures, never its child frames, clipped or not (Swap's
  page squeeze at 0.9, 15 Dec: the text, the pinned medallions and Blizzard's pinned rewards block all kept size and
  place). On a frame that clips, it hides the icons inside while it plays. Text scaled any other way steps and wobbles
  (it is redrawn at whole pixel sizes), so presses keep the text still: squeeze art, darken, sink 1 unit.
- No `TextureCoordTranslation` animation; `C_AddOnProfiler` exists (14 Dec).
- `MAX_WATCHABLE_QUESTS` is nil: use `Constants.QuestWatchConsts.MAX_QUEST_WATCHES` (12 Dec).
- No letter spacing in FontStrings, no italic Friz, no "→" in the fonts (a box) (12-13 Dec).
- Short slanted `CreateLine` lines draw as specks or not at all: use Textures (`Logic.Stripe`, in git history).
- No `GetFactionInfoByID`: use `C_Reputation.GetFactionDataByID` (13 Dec; `TrayLists.lua`).
- Item names come late, even after `Item:ContinueOnItemLoad`: redraw on `GET_ITEM_INFO_RECEIVED`, read the name at hover
  time (22 Dec; `TrayLists.lua`, `PageStep.lua`).
- `FontString:SetTextColor` undoes `SetAlpha`; a texture's `SetAlpha` replaces `SetVertexColor`'s alpha (22 Dec)
  and does nothing on a gradient (24 Dec).
- `SetAtlas` keeps an earlier `SetTexCoord`: reset it first (23 Dec).
- A clear `SetCursor` texture shows as a black box; `UI_RESIZE_CURSOR` has no left-right twin; Edit Mode never
  changes the cursor (13 Dec).
- Text snaps to whole screen pixels, textures don't: move text and its icons by whole pixels (`ns.XPPixel`) (15 Dec).
- `Frame:SetAlphaGradient`: none inside another (not drawn at first); a clip inside it isn't faded
  (24 Dec). Never `SetIsFrameBuffer`: it left false colours all over.
- A Translation animation on a frame that clips does nothing; a frame shown while its parent's Scale plays draws as a
  small square: show it first (15 Dec; `SwapPress.lua`).
- Blizzard's frame art is in CASC, not loose files: use its atlases (probe first); ship none (14 Dec).
- No reduce-motion CVar; Blizzard's log swaps list and quest at once and plays sound 856 on a row and on Back
  (15 Dec).
- Non-power-of-two TGAs draw (the 48 x 48 beads, 13 Dec); REPEAT-wrapped ones stay power of two.
- **A quest's choose-one items can be missing after a /reload** (22 Dec; `Data/Details.lua`), in Blizzard's log too.
  The client lists them as the interface loads, without the items it holds no data for:
  `GetNumQuestLogChoices` says 0, or 2 of 4, with `HaveQuestRewardData` true (every item listed is loaded). It drops
  unused item data in about 8 s, so each /reload differs. Accepting a quest brings them all back at once,
  not a hand-in, waiting, selecting, a zone, `RequestLoadQuestByID` or loading the items. Fixed rewards are always
  listed. The page reads afresh at each opening, adding what QuestieDB has.
- A quest's level can read differently now and then (95924: one 58 among 60s; rare). The game's log prints
  `GetInfo(i).difficultyLevel`; the model holds it till the player's level changes (17 Dec; `Snapshot.lua`).

## Blizzard's world map, docked (12-15 Dec 2026)
The first five are taint traps: each breaks the map or Esc.
- Forever's log is the map's side panel `QuestMapFrame`. Only the game's secure code may shut it (no C API does;
  `C_Map.OpenWorldMap` only shows the map); our `HideUIPanel` doesn't taint (13-15 Dec; `MapDockPanel.lua`).
- In combat the game refuses add-on code `HideUIPanel` and `C_Map.OpenWorldMap` (21-22 Dec), but not a real press of
  its `UIPanelCloseButton`, its script untouched, on a button we made (`D.BuildShut`; in the user's
  fight, 22 Dec). `WorldMapFrame:Hide()` from us would run its OnHide tainted.
- Zooming, minimising or maximising the map from add-on code taints its canvas all session (so does a `SetCVar`
  it hears while shown); pins shown in combat call `SetPassThroughButtons` tainted (14, 17 Dec).
- `PingQuestID` and a data provider's `PingPin` acquire pins from the calling code (14 Dec; `MapGo.lua`).
- `RegisterGameMenuEscHandler` runs its `table.sort` in our code, so the game's Esc handlers run tainted
  (`SpellStopCasting` refused); Esc is a catcher in `UISpecialFrames` (14 Dec; `App/Keys.lua`).
- Toplevel frames of one strata draw in raise order (`GetRaisedFrameLevel`), not by frame level (14 Dec; `ns.Stack`
  in `Window.lua`).
- `DrawBlob` draws an area only for quests with a shape (classic ones such as 128 have none), and an empty draw can't
  be told; canvas levels: fog 2006, blob 2007, pins 2023 up (14 Dec; `MapMarks.lua`).
- `WorldMapNavBarTemplate` draws a 3-unit inset border outside its frame; `WorldMapTrackingOptionsButton` is anchored
  LEFT to the nav bar's RIGHT, +10, -2 (14 Dec; `MapDock.lua`).
- A HelpTip parented to our Back button draws under the docked map; the atlas
  `newplayertutorial-icon-mouse-rightbutton` exists (14 Dec; `Swap.lua`).
- No instance maps: `C_Map.GetMapInfo` is nil for each; raw tiles load from
  `Interface\WorldMap\<Name>\<Name><floor>_<1..12>`; `ns.MapContext` shows the entrance zone's (12 Dec probes).

## Questie and QuestieDB (BUILD-NOTES, M3 and "After M3")
- Questie gives some quests object finishers / givers only (79008: 2 objects, first 415106; its step 2 "Stepping
  Stones"): `Logic.FirstPlace(by, place)` takes the first NPC, else the first object; items have no place.
- The bridge (`Data/Questie.lua`) uses QuestieDB's public API (`LibQuestieDB.Quest / .Npc / .Object`, each with
  `.Get(id, field)`) once `LibQuestieDB.RequireContract(Q.CONTRACT)` (5) says yes, else Questie's internal module.
  `Q.Source()` says which ("public" / "internal" / nil); `/cql check` prints it with the contract. Questie's own
  `QueryQuestSingle` *is* `LibQuestieDB.Quest.Get`, so the data is identical.
- Still internal (no public equivalent): Questie's `ZoneDB:GetUiMapIdByAreaId` (Show on map, zone names fallback)
  and `QuestXP:GetQuestLogRewardXP` (chain XP). If they break: no Show on map / no XP sums, nothing else.
- An object's zone is Questie's, which can differ from the zone the log files the quest under (79008's turn-in
  object is in The Barrens; the log files the quest under Westfall).
- `Questie.Turnin` returns nil until Questie is ready (nothing half-loaded is cached); `Questie.BecameReady()` (true
  once; drops every cache) runs at the start of `ns.RenderAll` and in the 0.1 s ticker, which re-renders.
- "A Dark Threat Looms": all 7 steps share the title, so they merge into one "1-7." row (PLAN 4.11 line 400).
- Questie knows a dungeon quest's floor (ZoneDB), never its spot: in BRD 0 of 104 NPC spawns have x, y (all -1, -1)
  (12 Dec).
- QuestieDB gives the header faction 469 "Alliance" a share of every capital's reputation: leave out header factions
  with no standing (13 Dec; `TrayLists.lua`).
- A quest's `zoneOrSort` is its log header, not where you go: use the objectives' spawns and trigger areas, then the
  NPCs' zones (13 Dec; `Q.StepPlaces`).
- 225 of 5,338 QuestieDB objectives open with "<Giver> wants you to" (or needs / would like / wishes); the step line
  drops it (14 Dec; `DrawerRules.lua`).

## The test stub
More stub facts (`GetNumLines`, text width, the `·` escapes in `boxes.lua`) are in `docs/agents/workflow.md`,
"Mock and tool facts"; what the stub models is in `docs/testing.md`.

## Checking in game, and tools (12-15 Dec 2026)
- `/reload` loads a file newly named in the `.toc` (12 and 15 Dec). New, changed TGAs load on /reload (14-24 Dec);
  AGENTS.md step 4 still says restart.
- `Screenshot()` in a `C_Timer` callback saves nothing; in `/run`, `format('%s', bool)` fails silently: print 1 or 0
  (15 Dec).
- Zooms blur thin lines and can be stale: measure rows at native size in the saved JPG (15 Dec).
- Python's text mode writes CRLF on Windows; files here keep exact bytes (`* -text`): write bytes (14 Dec).
