# Decisions: how the settings feel

How the settings window and Edit mode's boxes answer the hand, and how the log goes over to what is tried. What they hold: `settings.md`.

## How the settings feel (round 75, 24 Dec 2026)
The user on the settings window: it should feel "amazing", "very tactile", "smooth as fuck", with no flicker. What was wrong: everything acted on
release with no pressed look, marks jumped, and a log tried on flashed back to the saved look between two choices. Page:
https://claude.ai/artifact/KFhLzT2AuqjqJD6cxdruE3. Their picks: **Crisp** (not Soft or Springy), **all six packages**, three extras; one build.
The look, the words and the order did not change. **Left out by the user, not to be offered again:** sounds on settings clicks, quest rows that glide.
- **One movement** (`Core/Motion.lua`): there in about a tenth of a second, no bounce; sent elsewhere at any moment it goes on from where it is.
  Nothing runs while nothing moves.
- **A control acts as the button goes down** and shows the press; slid off before letting go, it goes back. Done, Reset and a theme that asks
  first wait for the release. Marks, knobs and the picked picture's line glide. A row with one control is lit edge to edge and all of it works.
- **Sliders follow the hand**, the log with them, and settle on their step. Window scale shows an outline of the next size and changes when let go.
- **Extras:** a small mark under a slider at the value it comes with, which holds the hand a little; two quick clicks set it. The wheel and the arrow
  keys change what is under the pointer (the keys rest in a fight). Undo beside Done takes back the last change: all of a drag, or of a run of notches.
- **Pointing waits a moment** (0.11 s) before the log tries a choice, longer (0.45 s) before folded zones open again: a pointer passing by changes nothing.
- **The log goes over from one look to the next**, never through the saved one. Only what changes fades: a row that is the same on both sides holds
  still at full strength. A theme's colours and the strengths go from value to value; the list has two copies, one coming in over the other; the
  chain over the map, when it opens or changes sides, and the reputation medallion go, are drawn, and come. Trial in game: about 3 ms a frame, under the 4 ms agreed. What would take
  more than a frame is spread over a few: the whole window drawn once more when a theme has come, the Theme page's fourteen small pictures.
- **Pages** go before the next comes; the window's top edge comes down to the low strip. When the list changes sides the settings cover both, the list
  changes behind them, and they draw back. A quest's page turned to by the settings follows Quest page animation.
- **In game (24 Dec 2026):** every page, Edit mode's boxes, a drag, the wheel, a key, Undo, the double click, fast clicking; no errors. The game's frames
  stay at 9 ms while pointing and dragging; the longest single ones: a theme picked 17, a page turned 16, headings 14, the list's side 12. Not seen there:
  the keys in a fight, the question over unsaved colours, the map's quest icons (they set Questie's own switch).
- **The chain's second lines** (24 Dec 2026, later). The user, pointing at Objective or Zone: it "does like a refeed of the entire thing, and it's
  really obnoxious"; they want "only the thing that changes" seen to change. The steps went and came as one. Now names, zone pictures and bars
  never fade: a line that says something else melts into the new words where it stands; for Steps with details the lines open or close between
  the steps, which move along with the panel's foot, as its folded steps always slid. (The quest list's rows still don't glide, as above.)
- Built: `UI/Drawer/Chain/ChainBlend.lua` for those lines, suite chainblend.
- Built: `UI/Options/`: `OptionsHand` (press, Undo, wheel, keys), `OptionsRest` (the rests, tooltips), `OptionsSlider`, `OptionsTiles`, `OptionsTurn`;
  `UI/Frame/Blend.lua`, `UI/List/ListTwin.lua`, `ListSame.lua`; numbers `Core/Layout/SettingsFeel.lua`. Suites motion, hand, blend.
