# Areas: where each part of the window lives

`tools/repomap.py` copies each card below to the top of its folder's map (`docs/map/`): read it there, edit it
here. A moved or new entry point updates its card; a card sits atop its own map. Sizes: `Layout` (`Core/Layout.lua`, `Layout/*.lua`);
colours: `ns.C` (`Core/Colors*.lua`); fonts: `ns.Type` (`Core/Type.lua`); widgets: `Core/Widgets.lua`
(`ns.Gradient`, `ButtonArt`), `Scroll.lua`; quest colours: `Core/QuestColors.lua`; helpers (`Logic.Fmt`, `GoalName`,
`Lower`): `Core/Rules.lua`.

## The areas
**Frame (Map mode, the one layout)**: the window, stone and gild, seams, the lock, the docked map and its band,
Swap, the chain over the map. `UI/Frame/Window.lua`, `FrameArt.lua`, `Sections.lua`, `Relayout.lua`, `Lock.lua`,
`Mode.lua`, `Swap*.lua`, `MapDock*.lua` (Blizzard's map), `MapChain.lua`, `MapPlace.lua` (the quest's place), `MapMarks.lua`, `MapPing[Parts].lua`;
`Core/Widths.lua`, `Core/Layout/MapMode.lua`, `MapLooks.lua`. `ns.BuildFrame`, `ns.ApplyLevels`, `ns.Relayout`, `ns.ApplyMode`,
`ns.ShowChain`, `ns.MapContext`, `ns.MapMarks`, `ns.PickQuest`. Also map `core.md`. Suites layout, theme, mapmode,
mapchain, places, marks, swap*. In game: the docked map, marks, Swap.
Decisions: `docs/decisions/frame.md`, `docs/decisions/map.md`, `docs/decisions/swap-motion.md`.

**Header**: title, book and ring, close box, cog, lock; the list header (search, All / Ready, fold).
`UI/Header/TitleBar.lua`, `Search.lua`, `Toolbar.lua`. `ns.BuildToolbar`, `ns.RenderToolbar`, `ns.PlaceRing`,
`ns.OpenSearch`. Suites layout, list, select, theme. In game: `/cql check` "list header", "cog".
Decisions: `docs/decisions/header.md`.

**List**: rows, selection, search, the Ready filter, the row menu. `UI/List/ListRules.lua` (pure), `ListPane.lua`,
`ListRows.lua`, `RowInput.lua` (hover), `RowFocus.lua` (focus), `RowParty.lua` (party pill),
`Selection.lua`, `RowMenu.lua`. `ns.RenderList`, `ns.SelectQuest`, `ns.MoveSelection`, `ns.SetSearch`,
`ns.SetFilter`, `ns.OpenRowMenu`; kit `ns.ListKit`. Owns `S.sel`, `S.q`, `S.qShut`, `S.offset`, `S.frac`, `S.flt`,
`cdb.closed`. Suites list, select, looks, focus, live. In game: Up / Down; fold; row menu; focus;
party pill (`Party.fake`). Decisions: `docs/decisions/list.md`, `docs/decisions/party.md`.

**Page**: the chain's header, title, level line, goals, turn-in, text, rewards, ink rules, drop cap, Read aloud; a chain step.
`UI/Page/PageRules.lua` (pure), `PagePane.lua`, `PageRender.lua`, `PageBlocks.lua`, `PageGoals.lua`, `PageRewards[Pin].lua`,
`PageSlots.lua`, `PageInk.lua`,
`ReadAloud.lua`, `PageLinks.lua` (turn-in), `PageChain.lua` (the header), `PageStep.lua` (a step), `PagePlate.lua`;
`Data/Spoken.lua`. `ns.RenderPage`, `ns.ScrollPage`, `ns.MoneyText`; kit `ns.PageKit`. Owns
`S.pageOff`, `S.goalsOpen`. Suites questpage, pagefx, chainpage, stack, turnin, spoken, details, looks. In game: goals and rewards; a long page.
Decisions: `docs/decisions/page.md`, `docs/decisions/page-rewards.md`, `docs/decisions/page-links.md`.

**Footer / XP bar**: the XP bar in the window's foot, its tooltip; Abandon / Track / Share on the page's strip.
`UI/Footer/XPRules.lua` (pure), `XPBar.lua`, `XPTips.lua`, `Buttons.lua`; `Data/QuestActions.lua`. `ns.RenderXP`,
`ns.XPHover`, `ns.RenderButtons`, `ns.ToggleTrack`, `ns.ShareQuest`; `Logic.XPBar`, `XPJoin`, `XPTip5`; `F.xpf`. Suites xp, theme,
abandon. In game: hover the bar and its ready part; the feather join; ready XP that levels you turns lime; both dividers.
Decisions: `docs/decisions/xp-bar.md`.

**Chain pane**: the drawer over the map (or the page's Chain tab): title, Steps | Rewards, the steps by place.
`UI/Drawer/Pane/Drawer*.lua` (`DrawerRules.lua` pure), `UI/Drawer/Chain/Chain*.lua`; its band, the page's header's too:
`UI/Frame/ChainBand.lua`; `Data/ChainRules.lua`, `Party.lua`. `ns.SetDrawer`, `ns.PaneCan`, `ns.PickStep`,
`ns.RenderDrawer`; kit `ns.DrawerKit`. Owns `S.want`, `S.drawerOff`, `S.chainView`; `S.pick`, `S.obj`, `S.mapZ` by
`ns.SetPick` only. Suites chain, chainrows, chainpage, mapchain. In game: a chain; a place, a step, Esc.
Decisions: `docs/decisions/chain-panel.md`, `docs/decisions/chain.md`, `docs/decisions/chain-tabs.md`.

**Places**: Questie's places for the docked map: `UI/Drawer/Map/MapRules.lua`, `PlaceRules.lua`
(pure), `UI/Frame/MapPlace.lua`, `Data/QuestiePlaces.lua`. `ns.QuestPlaces`, `ns.MapContext`, `ns.PickTurnin` (its pick: `ns.SetPick`). Suites
maprules, places.
Decisions: `docs/decisions/map.md`.

**Chain rewards**: the pane's Rewards view and its foot. `UI/Drawer/Panel/Tray.lua` (foot), `TrayLists.lua` (view),
`TabKit.lua`, `OverviewRules.lua`, `GainRules.lua` (pure); `Data/QuestieRewards.lua`. `ns.RenderTray`. Owns `S.tabOff`. Suite
chainpanel. In game: a chain's Rewards. Decisions: `docs/decisions/chain-overview.md`.

**Popups**: the abandon popup, the toast. `UI/Popups/Abandon.lua`, `Toast.lua`. `ns.Abandon` (`A.Open`,
`A.Accept`), `ns.Toast`. Suite abandon. In game: open the popup, Cancel; Esc order.
Decisions: `docs/decisions/app.md`.

**App lifecycle, keys**: rendering, show / hide, the ticker, glide and thumb drags, OpenQuest, keys, tracker
redirects, boot, `/cql check`. `App/Lifecycle.lua`, `Keys.lua`, `Redirect.lua`, `Boot.lua`, `Check.lua`;
`Core/Core.lua` (events, public API, `/cql`), `Core/Scroll.lua` (glide, thumbs, slim scroll). `ns.RenderAll`, `ns.Toggle`, `ns.OpenQuest`, `ns.Glide`,
`ns.ThumbDrag`, `ns.Redirect`, `ns.CheckLines`, `ns.DataChanged` (data code's redraws). Suites keys,
select, check, dispatch, redirect, live, gate.
In game: L, Esc order, arrows, a tracker click.
Decisions: `docs/decisions/app.md`.

**Data**: the model `ns.M`, details, Questie. `Data/Snapshot.lua` (`ns.Snapshot`: `S.Build`, `S.Report`),
`SnapshotLive.lua` (keeping it current: `S.Rebuild`, `S.Refresh`, the gate, the routes, the watchdog), `Details.lua`
(`ns.Snapshot.Details`), `Questie.lua` (`ns.Questie`: `Q.Chain`, `Q.Turnin`, `Q.QuestieReady`),
`QuestieRewards.lua`, `QuestiePlaces.lua`, `QuestActions.lua` (track, share). Asks for redraws by `ns.DataChanged`.
Suites snapshot, live, details, chain, check.
In game: `/cql check <id>`; `lastError` nil.
Decisions: `docs/decisions/process.md`.

**Settings, ideas**: saved variables and setters, the ideas. `Settings/Settings.lua`, `Ideas.lua`;
`Core/State.lua` (`ns.S`, `ns.F`). `ns.LoadSettings`, `ns.Save*` / `ns.Set*`, `ns.IDEAS`, `ns.SetIdea`. Suites ideas, select, mapmode. In game: the settings window: one switch off and on.
Decisions: `docs/decisions/settings.md`.

**Colours**: looks, panels. `Core/Look*.lua` (pure), `Paint.lua`, `ButtonArt.lua`; `Settings/Looks.lua`;
`UI/Frame/Surface.lua`; `OptionsColours.lua`. `ns.Paint`, `ns.WearLook`. Suite colours. Decisions: `docs/decisions/colours.md`.

**Settings window**: the cog or `/cql options`: Clean Quest Tracker's window, docked beside the log; its pages, rows
and the light over the log. `UI/Options/OptionsWindow.lua`, `OptionsPages.lua` (every row), `OptionsKit.lua`,
`OptionsControls.lua`, `OptionsBars.lua`, `OptionsDock.lua`; sizes `Core/Layout/Settings.lua`. `ns.ToggleOptions`,
`ns.PlaceOptions`, `ns.RefreshOptions`, `ns.OptionsLight`; kit `ns.Opt`. Suite options. In
game: the cog; each page; a switch; Scale.
Decisions: `docs/decisions/settings.md`.
## To change X, edit Y
- Page spacing: Layout `block` (each block's `mt` / `mb`); `ns.RenderPage` stacks them with `Logic.Stack`
  (`PageRules.lua`), which test_stack guards.
- The list thumb's drag: `ns.ThumbDrag` (`Core/Scroll.lua`); the wheel: `K.Wheel` (`ListPane.lua`), `ns.Glide`.
- A new page block: a place function and a `K.Add*` in `PageBlocks.lua`, called from `ns.RenderPage` in page order;
  a pooled part gets a `K.MAKE` maker. Rewards: `PageRewards.lua`, `PageSlots.lua`, `Core/Layout/Rewards.lua`. Drop cap: `PageInk.lua`, Layout
  `dropcap`, pagefx.
- A goal's row and fold: `PageGoals.lua`; a turn-in's note: `Logic.TurninNote`.
- Map marks (`db.mapAreas`, `mapHover`): `MapMarks.lua`, `Q.GlowsQuest`, marks.
- Swap, the one way a quest opens (`S.swapOpen`, `db.swapMotion`): `Swap*.lua`, `L.SetSwap`, Layout `mm.swap*`, swap*.
- Row height: Layout `row.h`. The list's right column: `Logic.RightText`, list.
- The XP bar's numbers and tooltip: `Logic.XPBar` / `XPTip5`, xp; its boxes: Layout `xpf`.
- Button greying: `ns.RenderButtons`, abandon. Popup place: Layout `pop.top`; its rules: `A.Accept`, abandon.
- Chain rules: `Data/ChainRules.lua`, chain. Rows: `ChainRows.lua` (`fillRow`, `rowH`), `ChainRender.lua`
  (`layoutChain`), Layout `chainRow`, chainrows; beads: `ChainBeads.lua`; the step line: `Logic.StepLine`.
- A place's name and order: `Logic.ChainParts`, chainrows. The Rewards view: `OverviewRules.lua`, `GainRules.lua`, chainpanel.
- The map: Blizzard's, docked (`MapDock*.lua`); the quest's place: `MapRules.lua` / `PlaceRules.lua`, maprules.
- Scrolling: `ns.SlimScroll` (`Core/Scroll.lua`), from each `drawScroll`. Map mode's boxes: `L.SetMapLayout`.
- Frame levels: `ns.ApplyLevels`; map draw order: `ns.Stack` (`Window.lua`).
- A new quest field: `S.Build`, snapshot. Esc: `App/Keys.lua`, keys.
- A new idea: a row in `ns.IDEAS`, its appliers in `ns.IDEA_APPLY` (`Ideas.lua`), the area's render, its row in
  `OptionsPages.lua`, ideas.
- A saved field another area writes: a setter in `Settings.lua`.
- Owners: `ns.S` fields in `Core/State.lua`'s header; an `F` key in the file that builds it (the maps' `F:`). Kits stay
  in their own folder.
