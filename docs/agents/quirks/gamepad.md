# Quirks: the game's controller interface

What this client does that you wouldn't guess, read in its own code on 27 Dec 2026 (`Blizzard_GamepadSharedUtility`, `Blizzard_GamepadSmartNavigation`,
branch `forever`) unless a line says it was seen in game. Add facts here, each with its day; the other topics are beside this file.

## Who has the controller
- `InputUtil.IsGamepadUIEnabled()` goes by the setting `InputDeviceInterfaceStyle`; a change reloads the UI, so it is the same for as long as it runs.
- `GamepadMode.FrameControlsManager` holds the open windows (`shownFrames`) and whose turn it is (`focusedFrame`, `isUIFocused`). `HandlePopupShown(f)`
  and `FrameHidden(f)` are wrapped for add-ons (`SecureHelper.lua`): from us they run untainted, but not while the combat restriction is on.
- Gone, the controller goes back to the window that had it: so ours is taken after the docked map has it, and the map is shut before ours.
- A popup shown while it is already held does nothing: it is hidden first.
- A window that isn't a popup (a chat box, the bags) gives nothing back as it shuts: the game goes to the open window furthest left, which was the
  map under our list (seen in game 27 Dec): the log takes it again (`lent`, PadHand.lua).
- `SmartNavigation` looks a window's buttons over by itself when it has none given, and again when they change; on our frames that would run our
  code tainted. One given button (`SetTargetButtonForFrame`) stops it; `RemovePanelInfo` as the log shuts, or it is looked over again in a fight.
- B asks the window's `SmartNavigationCloseHandler` first, then looks for a close button to press: ours answers true.
- The map opened with its quest list has the pointer on that list, and Left goes from there to the map. So our Left gives the pad back and lets the
  same press through (not seen in game yet).

## Presses
- A frame with `EnableGamePadButton(true)` keeps every press unless it passes them on (`SetPropagateKeyboardInput`). Both are refused to add-ons in a
  fight. Off for the one kept, on again a frame later.
- A held D-pad gives one press down: going on is ours to do.
- The right stick scrolls only the scroll frame given (`SetScrollFrameForFrame`), by its own speed.

## Fights
- `ADDON_RESTRICTION_STATE_CHANGED` says Activating before the restriction holds: the last moment to give the pad back. `PLAYER_REGEN_DISABLED` comes
  before the lockdown too.

## What taints
- Opening a chat box from add-on code (`ChatFrameUtil.OpenChat`) breaks the controller's own typing after it: a link only goes into a box that is
  open already.
- `MenuUtil.CreateContextMenu` from add-on code taints the controller's state (Clean Quest Tracker, Dec 2026): with a controller the log draws its own
  menu (`PadMenu.lua`).
