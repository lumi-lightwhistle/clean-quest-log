# Quirks: what this client, Questie and the test stub do that you wouldn't guess

Learned in game or in tests while building Clean Quest Log. The draw-order note and the client facts are
BUILD-NOTES' own words (now `docs/history/BUILD-NOTES.md`), except that a click spot moved to `CLAUDE.local.md` and
the last two client facts come from its M5 notes; the Questie notes are condensed from its M3 sections. Add new facts
here.

## Frame levels and draw order (BUILD-NOTES, "The stub can't see draw order")
`tests\wow.lua` does not render. Two of M2's three bugs only showed in game. Always look at the window in game
after a milestone. (The drawer rows' draw order is tested in `chainrows`: area = inner + 1, content + 2, rows and
details + 3, the map button + 4, all under the face.) The frame-level rule that bit us: `ns.ApplyLevels` gives every
child frame its parent's level + 1 (`ns.SetTreeLevel`), so **sibling frames tie** and an opaque texture on one can
cover the other. Put content frames *under* the frame that holds the art (as `F.listArea` now sits under
`F.listHolder`). The select suite has a draw-order test; add one for any new layered pane (the drawer rows, for
instance).

## This client (Interface 16001; BUILD-NOTES §5)
- A child frame never draws (or takes the mouse) above its window's strata, whatever its own strata says: what must go
  over Blizzard's map (HIGH) is parented to UIParent and laid over the window (`F.mmOver`, `UI/Frame/MapChain.lua`).
- A frame 0 high has no rect, and nor has anything anchored to it: nothing under it draws. Use a sliver (0.01).
- k = 1 (the mock's art fits the game's at scale 1.00); `topDrop = 3.9` (NineSlice top corners moved down).
- `FontString:SetRotation` turns text about its **top-left corner**; rotation animations on font strings don't draw.
- Close button: `RedButton-Exit`, `-exit-pressed`, `-Highlight`, `-Exit-Disabled` atlases exist; the
  `UI-Panel-MinimizeButton-*` atlases don't.
- `C_QuestLog.GetAbandonQuestItems` is absent; collapsed headers do **not** hide quests from `C_QuestLog.GetInfo`;
  `GetQuestLogRewardXP(id)` works without selecting the quest.
- **No global `GetCoinTextureString`.** Use `C_CurrencyInfo.GetCoinTextureString` (present), or `GetMoneyString`.
  `ns.MoneyText` in UI/Page/PageRewards.lua does this.
- `GetQuestDifficultyColor` is the game's colour (yellow spans more levels than the mock's stand-in).
- Some quests have one "log" objective that repeats the objective sentence; the page leaves such a goal out.
- `SearchBoxTemplate` art overhangs its frame (3.2 left, ends 2.1 short right); the template title was re-centred.
- **Font metrics** (fractions of the font size; measured 9 Dec 2026 at p = 1.8): Friz ink top 0.125, cap height
  0.68; Morpheus ink top 0.065, cap height 0.747 (a flat "B" at size 40.15: 54 px high, its top 4.7 px below the
  string's top). A first guess (Morpheus = Friz) made the drop cap ~15 % too big and ~3 units high.
- `MenuUtil.CreateContextMenu(owner, generator)` exists and opens at the cursor; `root:CreateTitle`,
  `CreateCheckbox(text, isSelected, setSelected)`, `CreateDivider`, `CreateButton` work; returning
  `MenuResponse.Refresh` from a handler keeps the menu open and redraws the ticks.
- Dismissing the menu by clicking the list selects a quest: click the page instead (the spot on this screen is in
  `CLAUDE.local.md`).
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
- `StaticPopup1:GetPoint()` is TOP, UIParent, TOP, 0, -135 at scale 1, the same as our abandon popup, so
  `L.pop.top` = 135 stands (BUILD-NOTES, "After M5: the abandon popup at the top centre").
- `taintLog 1` logs blocked actions only (BUILD-NOTES, M5 in-game check).
- `GetPoint` offsets come back as floats near the value set: `SetPoint(..., -4000, 0)` reads back -4000.0002, so
  compare offsets with a tolerance (seen 15 Dec, `MapDockPanel.lua`'s `isParked`).
- GameTooltip: after `SetItemByID` on an item the client doesn't have, the tooltip stays empty and ignores a following
  `SetText` (`ClearLines` doesn't help) until `SetOwner` is called again (seen 15 Dec, PageRewards.lua's itemTip).
- A Scale animation shrinks only the animated frame's own textures, never its child frames, clipped or not (Swap's
  page squeeze at 0.9, 15 Dec: the text, the pinned medallions and Blizzard's pinned rewards block all kept size and
  place). On a frame that clips, it hides the icons inside while it plays. Text scaled any other way steps and wobbles
  (it is redrawn at whole pixel sizes), so presses keep the text still: squeeze art, darken, sink 1 unit.

## Questie and QuestieDB (BUILD-NOTES, M3 and "After M3")
- Questie gives some quests object finishers / givers only. 79008 is finished by 2 objects (first 415106), so its
  page had **no turn-in line**; a chain step whose giver isn't an NPC had no Starts and no Show on map (79008's step
  2 "Stepping Stones"). Fixed after M3: `Logic.FirstPlace(by, place)` takes the first NPC, else the first object;
  items have no place.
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

## The test stub
More stub facts (`GetNumLines`, text width, the `·` escapes in `boxes.lua`) are in `docs/agents/workflow.md`,
"Mock and tool facts"; what the stub models is in `docs/testing.md`.
