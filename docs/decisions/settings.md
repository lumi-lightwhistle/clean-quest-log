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

## The settings review: 12 settings removed (17 Dec 2026)
The user asked for every setting to be proved in game (on and off, zoomed) and judged: keep, remove (fixing the
default) or merge. The review, one card per setting with its in-game crops:
https://claude.ai/artifact/KZbnquCcfWhtYTyZL71b7j. The user's pick: "Use your calls", my 12 removals; the other 22 stay.
- **Changed nothing on screen** (not one pixel in game: the panes and the border cover the stone): Warm stone, Light
  from above (idea "Top light"), Dark edges. Gone with their code: the stone's tint and gradient, `Media/StoneEdges.tga`
  and its source in `tools/make_art.py`, `C.warm`.
- **Always on, the switch gone**: Gilded frame (the user: Gilded "should simply be the default and only frame"), Search,
  Light the picked quest (Row light), Quest type icons, Ink rules, Burnt edges, Path line (Chain path).
- **Pane edges** (Panel trim): only the page's four corner guards showed; they always show. Its gold rings round the
  list and the page, hidden under the seams and the border, are gone (`ns.TrimRings`, `C.trim`).
- **Page style** (`db.mapPage`): its "Blizzard" only turned the drop cap and the ink rules off. Gone; a save with
  "Blizzard" keeps its plain first letter (Drop cap off) at load (`Settings/Settings.lua` migrate). Drop cap is never
  greyed now.
- `ns.IDEAS` keeps only Drop cap; old saved switches of the others are dropped at load. `ns.ApplyIdeas` and the frame,
  list and page appliers went with them (`tools/names-removed.txt`).
- Seen in the review, not changed: Mark the quest you point at showed nothing for three quests with Questie's areas
  (Questie already marks them) and with Both; Both looked the same as Blizzard on the quest tried. That setting went on
  23 Dec 2026, with what it switched (`map-light.md`, "The list lights nothing").

## Rewards style and Keep in view removed (17 Dec 2026)
The user, relayed: remove Blizzard's reward style, "With chain" and the pin option; "no reward-style setting of any kind
should remain". Quest page > Rewards keeps only Reputation medallion. Details and the picks: `page-rewards.md`, "One
style, always pinned".

## Reputation medallion off by default (17 Dec 2026)
The user, relayed: "Make the reputation medallion off by default." `db.repMedal`: true = on, unset = off (was unset =
on, false = off). Saves made before load as off (they could hold only false or nothing); Quest page > Rewards >
Reputation medallion turns it back on. `page-rewards.md`, the reputation medallion setting.

## List style removed (21 Dec 2026)
The user, relayed: "Kindly remove from the quest list part of the settings in the look part where it says the list
style, it says clean or blizzard. Can you remove blizzards option here? I don't want blizzards at all. It should be just
ours as default." Replaces MM3's choice (`list.md`, "Map mode: the map is Blizzard's own"): the row and its "Look"
group are gone; `db.mapList` is cleared at load (`Settings/Settings.lua` migrate).

## Your zone first (21 Dec 2026, round 41)
Quest list page, a new Order group: "Show my current zone first" and "Stickied at top" (off, the panel scrolls away
with the list; greyed while the first is off); both on by default since 23 Dec (below). The list header's map pin flips the first. The
user's words and the rest: `zone-first.md`.

## The user's own settings are everyone's first (23 Dec 2026)
The user: "Can you make my current settings in the game the default for everyone? First time loading this add-on. Such as
the strength, my quest list. And all that such." Their save was read and each setting that differed became the default:

| Setting | Was | Now |
|---|---|---|
| Show my current zone first, Stickied at top | off | on |
| XP bar, Dividers | Bronze posts | Hairlines |
| Quest chain, XP on each step | on | off |
| Quest list's background | Collections, Darker 20 | Deep book, Darker 15 |
| Foot of the list | Old scroll, Strength 100 | Scrolls, Strength 40 |
| Reward choice box | 100% | 110% |

- Checked with that save against an empty one: 58 settings, none different. The rest already were as they have them.
- What a player set by hand stays: a switch and a choice are saved as picked. XP on each step was always written down, so an
  older save keeps it. A slider left on its old default was never saved, so it moves to the new one.
- Not carried over, being answers and not settings: the map icons' first question, help tips seen, the window's place.
- Reset to defaults gives these too.
