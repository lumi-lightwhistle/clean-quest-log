# Quirks: Blizzard's world map, docked; taint and fights

What this client does that you wouldn't guess, seen in game or read in its code. Add facts here, each with its day; the other
topics are beside this file.

## Taint: each of these breaks the map or Esc
- Forever's log is the map's side panel `QuestMapFrame`. Only the game's secure code may shut it (no C API does;
  `C_Map.OpenWorldMap` only shows the map); our `HideUIPanel` doesn't taint (13-15 Dec; `MapDockPanel.lua`).
- In combat the game refuses add-on code `HideUIPanel` and `C_Map.OpenWorldMap` (21-22 Dec), but not a real press of
  its `UIPanelCloseButton`, its script untouched, on a button we made (`D.BuildShut`; in the user's
  fight, 22 Dec). `WorldMapFrame:Hide()` from us would run its OnHide tainted.
- Zooming, minimising or maximising the map from add-on code taints its canvas all session (so does a `SetCVar`
  it hears while shown); pins shown in combat call `SetPassThroughButtons` tainted (14, 17 Dec).
- `PingQuestID` and a data provider's `PingPin` acquire pins from the calling code (14 Dec; `MapGo.lua`). The game
  pings from `QuestMapFrame_ShowQuestDetails` (its log's and tracker's click): plain Lua, no C API or event for any quest (26 Dec).
- `RegisterGameMenuEscHandler` runs its `table.sort` in our code, so the game's Esc handlers run tainted
  (`SpellStopCasting` refused); Esc is a catcher in `UISpecialFrames` (14 Dec; `App/Keys.lua`).
- `taintLog 1` logs blocked actions only.

## When and where the game puts it (its own code, 24 Dec: `Blizzard_WorldMap`)
- `C_Map.OpenWorldMap(id)` shows the map inside our call: `WORLD_MAP_OPEN` is a synchronous event and runs the game's
  global `OpenWorldMap(id)`, so a hook on that hears our own opens too (`App/Redirect.lua`).
- **Every show of it** puts the player's map there. From our window's OnShow that comes after the open's own map was set
  (`drawing.md`, "Showing and hiding"), so the quest's map is set again once the map's OnShow is over (`MapDockWatch.lua`).
- **Every show of it** also reads the settings `miniWorldMap` and `questLogOpen`: if the first agrees with how the map stands, it is
  put that way again (its quest panel shown if the second says so, or it had one; the zoom levels made anew); if not, it stays as it
  was last shown. The first show after a login goes by both alone. So what we hold them at (1 and 0) stays until that OnShow is over.
- The game places its map at every show and at every change of size, in units of the scale it has at that moment: a place given at
  another Scale is converted before it is given back (`MapDockParts.lua`). `Minimize()` puts the path bar at TOPLEFT 64, -25 with the
  portrait on, `Maximize()` at 8, -25 with the portrait off and the dark backdrop shown.
- M and the minimap's button are both `ToggleWorldMap`; the binding `TOGGLEWORLDMAPSIZE` does nothing here. The game hides its
  own maximise arrow only by a game rule (`MaximizeWorldMapDisabled`) or for the gamepad.

## What is on it
- `DrawBlob` draws an area only for quests with a shape (classic ones such as 128 have none), and an empty draw can't
  be told; canvas levels: fog 2006, blob 2007, pins 2023 up (14 Dec; `MapMarks.lua`).
- **A zone's art is hidden till all its files are read** (alpha 0), read only once the map turns to it: 1 to 7 dark frames the
  first time after a /reload. A shown frame of alpha 0 does get its files read, a hidden one doesn't; a picture drawn anew has
  tiles missing in its first frame, though the game showed the same files a frame before (25 Dec; `MapHold.lua`).
- `WorldMapNavBarTemplate` draws a 3-unit inset border outside its frame; `WorldMapTrackingOptionsButton` is anchored
  LEFT to the nav bar's RIGHT, +10, -2 (14 Dec; `MapDockParts.lua`).
- A HelpTip parented to our Back button draws under the docked map (ours is made in `SwapBar.lua`); the atlas
  `newplayertutorial-icon-mouse-rightbutton` exists (14 Dec; `Swap.lua`).
- No instance maps: `C_Map.GetMapInfo` is nil for each; raw tiles load from
  `Interface\WorldMap\<Name>\<Name><floor>_<1..12>`; `ns.MapContext` shows the entrance zone's (12 Dec probes).
- Who made a frame: `issecurevariable(frame, key)` gives false and the add-on's folder name for a field an add-on set; a frame with no fields can't be
  told (in game, 29 Dec 2026: Leatrix_Maps, Questie, NeedRoll; `MapGuests.lua`).
- A frame given another parent and then its own back is drawn over its neighbours from then on: `GetRaisedFrameLevel` is the map's (32), theirs 0
  (29 Dec: Leatrix Maps' title bar over its own close button). To hide another's frame, move and clear it, never take it from its parent.
- `OnSizeChanged` isn't run within `SetSize`: later in the same frame, or as soon as anyone asks for the place (`GetLeft`). An add-on that sizes the map in
  there wins over ours, each frame anew (MapUtils, 29 Dec: 800 changes in a few seconds): set it again in there, then ask `GetLeft` (`MapDockPut.lua`).
- `hooksecurefunc(frame, "SetPoint", ...)` hangs on that one frame: `getmetatable(frame).__index.SetPoint(frame, ...)` moves it with no hook run.
- A frame's `GetSourceLocation()` names the file it was made in, so its add-on, where no field does.
- With Leatrix Maps' "Unlock map frame", the large map may open at the game's place (TOPLEFT 16, 0), not where the player put it, after our maximise
  button: the game places its docked map meanwhile and `D.NotePlace` keeps that one (29 Dec, seen; not looked into, nor whether 1.5.0 does it).
