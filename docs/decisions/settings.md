# Decisions: settings

The settings window and the cog menu, word for word: what the cog offers, the ideas, and the settings window's pages
and build limits.

## Open deviations (BUILD-NOTES: reported, not "fixed")
- **Untested risk:** another session's review found that `MenuUtil.CreateContextMenu` taints gamepad-mode state in
  CleanQuestTracker; our cog menu uses the same call. Not tried here with the gamepad UI on.

## The cog menu: step XP switch, idea groups gone (13 Dec 2026; the user, via the top session)
- "Make an option in the option dropdown for showing and hiding the quest XP against each item in the quest chain
  list." Built as "Show quest XP on each step" under Quest chain (`db.chainXP`, `ns.ChainXP` / `ns.SetChainXP`), on
  by default; off, a row draws no XP icon or number and its title takes their room, as a completed step's does.
- "Remove all of those options [Inside the window, Frame and headers]. The only ones I want to keep are quest list,
  quest chain, and frame." The two idea groups and "Turn all on" left the menu. The 16 ideas and `db.ideas` stay:
  each keeps its saved switch (all on by default and in the user's save of 13 Dec), still settable with
  `ns.SetIdea` / `ns.SetAllIdeas` from `/run`.

## The settings window (15 Dec 2026)
Supersedes "No settings window in v1" (decisions 3 and the v1 limits above): the cog opens a settings window.
Mock: `CQL-session-prompts/37-settings-window/` (artifact "Clean Quest Log settings"). The user, on four takes A-D:
"No, that's not what I was wanting", asking for CQT's settings style with "a window section where it's got general,
animation, and Sounds" and parts "map, quest list, quest page, XP bar, and then maybe a separate section entirely
for the quest chain", toggles "as we do in the clean quest tracker one", the XP bar "turn offable. And then it
disappears, and the rest of the quest log fills the space", and quest spacing "within reason and it starts off at
the default". On the one mock in CQT's style: "Build it".
Built (`UI/Options/`, sizes `Core/Layout/Settings.lua`, colours `C.opt` / `C.optA`): docked 6 right of the log (left
when there is no room), as tall as it, made on first use; side nav WINDOW (General, Animation, Sounds) and PARTS (Map,
Quest list, Quest page, XP bar, Quest chain), section links under the open page ("Show sections"); every cog setting
carried over in plain words; pointing at a row lights the part of the log it changes, with its name. New settings,
each defaulting to today's behaviour (nothing moves until picked): Scale 80-120 % (`db.scale`), Glides smooth / quick / off
(`db.glide`), the log's open/close sounds and the focus clicks (`db.soundWindow`, `db.soundFocus`), Show the XP bar
(`db.xpShow`; off: the footer band goes and the window is 13.4 shorter, the panes unchanged), Quest spacing 0-6
units over the row's 18 (`db.listGap`). Reset to defaults asks once ("Click again to reset"). One Esc still shuts
the log and the settings together (`ns.Stack`). The old cog menu (`ns.OpenIdeaMenu`) stays in the code and its tests.
My calls: the window's opacity 0.98 as CQT's (the tracker shows faintly through); the Quest chain page's rows greyed
with a notice when Questie isn't loaded; With chain greyed in Rewards style without Questie.
Then, the same day (relayed): "can you just remove that? Can you remove that option in its entirety? The only
animation we want to have in there is opening and going back for the quest. So the selections are none, fade, and
slide." Glides (`db.glide`) is gone, dropped at load; every glide is today's smooth one. The Animation page holds only
Opening and going back: None / Fade / Slide.
- The settings window's round (from notes): the user turned down the four takes ("I didn't ask for any other
  variants."): one design only, with Clean Quest Tracker's own settings window as the baseline ("100 times better",
  as the notes quote it); one Codex code review, at the very end of the build.
- The settings window's build limits, which later changes keep (from notes): the window is made on first use, so the
  goldens don't change; files under 16 KB, new sizes in `Core/Layout/Settings.lua`; Esc through `ns.Stack`;
  `ns.OpenIdeaMenu` and `ns.BuildIdeaMenu` stay (the tests use them); new saved keys validated in
  `Settings/Settings.lua`; the picks recorded here.

## Under the list removed (17 Dec 2026)
The user, via the top session: General > "Opening a quest" had two choices, "Under the list" (the list over the page,
a grip between; the default) and "In its place" (Swap: the page takes the list's place, Back returns). "Remove
everything to do with Under the list ... In its place becomes the only behaviour."
Built: the row is gone from the settings window; a quest always opens in the list's place (`UI/Frame/Swap.lua`), so
the list and the page share the whole panel. Gone with it: `db.mapSel` and the list's share `db.mapSplit` (both
dropped at load, `Settings/Settings.lua` migrate), `ns.MapSel` / `ns.SetMapSel`, `ns.MapSplit` / `ns.SaveMapSplit`,
the grip (`UI/Frame/MapGrip.lua`, `F.mmGrip`, `L.mm.grip`, `L.SplitHeight` / `SplitLimits` / `SplitRoom` /
`SetSplit` / `ValidSplit`, `Media/GripRod.tga` and its source art) and their tests. Opening and going back (Animation)
is never greyed now; Page turn (Sounds) is greyed only while that is None. The window opens on the list; the saved
quest stays picked and opens with a click.
