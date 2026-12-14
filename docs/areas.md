# Areas: where each part of the window lives

Find the area, open its map (`docs/map/<file>`: every section and function with its line), then read only that
slice. Moving or adding an entry point updates its area here. Sizes: `Layout` (`Core/Layout.lua`, `Layout/Drawer.lua`);
colours: `ns.C` (`Core/Colors.lua`); fonts: `ns.Type` (`Core/Type.lua`); shared widgets: `Core/Widgets.lua`, `Scroll.lua`;
quest colours: `Core/QuestColors.lua`; shared helpers (`Logic.Fmt`, `Pct`, `GoalName`): `Core/Rules.lua`.

## The areas
**Frame**: the window, stone and gild, seams and sections, pane widths, height, the lock, the corner.
`UI/Frame/Window.lua`, `FrameArt.lua`, `Sections.lua`, `Relayout.lua`, `Resize.lua`, `Corner.lua`, `Mode.lua` (Map mode),
`MapGrip.lua`, `MapDock*.lua` (Blizzard's map), `MapChain.lua`; `Core/Widths.lua`, `Core/Layout/MapMode.lua`.
`ns.BuildFrame`, `ns.ApplyLevels`, `ns.SetWide`, `ns.PlaceSeams`, `ns.Relayout`, `ns.SetUnlocked`, `ns.ApplyMode`. Map
`ui-frame.md`, `core.md`. Suites layout, widths, height, drawer, theme, mapmode. In game: a zoom; unlock, drag a seam and the
corner.

**Header**: title, book and ring, close box, cog, lock; the list header (search, All / Ready, fold) and the page
header (zone, level, Map). `UI/Header/TitleBar.lua`, `Search.lua`, `Toolbar.lua`. `ns.BuildToolbar`,
`ns.RenderToolbar`, `ns.RenderPageHead`, `ns.PlaceRing`, `ns.OpenSearch`. Map `ui-header.md`. Suites layout, list,
select, theme. In game: `/cql check` "list header", "page header", "cog"; the ring zoomed; the search well.

**List**: rows, selection, search, the Ready filter, the row menu. `UI/List/ListRules.lua` (pure), `ListPane.lua`,
`ListRows.lua`, `Selection.lua`, `RowMenu.lua`. `ns.RenderList`, `ns.SelectQuest`, `ns.MoveSelection`, `ns.SetSearch`,
`ns.SetFilter`, `ns.OpenRowMenu`; kit `ns.ListKit`. Owns `S.sel`, `S.q`, `S.qShut`, `S.offset`, `S.frac`, `S.flt`,
`cdb.closed`. Map `ui-list.md`. Suites list, select, height. In game: Up / Down; fold a zone; right-click a row.

**Page**: title, chips, goals, turn-in, chain link, text, rewards, ink rules, drop cap, Read aloud.
`UI/Page/PageRules.lua` (pure), `PagePane.lua`, `PageRender.lua`, `PageBlocks.lua`, `PageRewards.lua`, `PageInk.lua`,
`ReadAloud.lua`; `Data/Spoken.lua`. `ns.RenderPage`, `ns.ScrollPage`, `ns.MoneyText`; kit `ns.PageKit`. Owns
`S.pageOff`. Map `ui-page.md`. Suites pagefx, stack, turnin, spoken, details. In game: goals and rewards; a long page.

**Footer / XP bar**: the XP bar in the window's foot, its tooltip; Abandon / Track / Share on the page's strip.
`UI/Footer/XPRules.lua` (pure), `XPBar.lua`, `XPDash.lua`, `XPTips.lua`, `Buttons.lua`. `ns.RenderXP`,
`ns.XPHover`, `ns.RenderButtons`; `Logic.XPBar`, `XPTip5`, `XPMotion`; `F.xpf`. Map `ui-footer.md`. Suites xp, theme,
abandon. In game: hover the bar and its blue part; the marks; ready XP that levels you lights the crest.

**Chain pane**: the pane the window widens for: header, sub-header, the chain's rows, beads and rail.
`UI/Drawer/Pane/` (`DrawerFrame.lua`, `DrawerSlide.lua`, `DrawerRules.lua` pure), `UI/Drawer/Chain/`
(`ChainBeads.lua`, `ChainRows.lua`, `ChainRender.lua`); `Data/ChainRules.lua`, `Party.lua`. `ns.SetDrawer`, `ns.PaneCan`, `ns.ResetStep`,
`ns.RenderDrawer`, `ns.ShowOnMap`; kit `ns.DrawerKit`. Owns `S.pick`, `S.want`, `S.drawerOff`. Maps
`ui-drawer-pane.md`, `ui-drawer-chain.md`. Suites chain, chainrows, drawer. In game: Map on a chained quest; rows, a pick, Esc.

**Zone map, no-chain objectives**: zone art, Questie's pins and areas, chips, the strip, your arrow; the objectives
that lead the panel with no chain. `UI/Drawer/Map/MapRules.lua`, `PlaceRules.lua` (pure), `MapView.lua`, `MapArt.lua`,
`MapDraw.lua`, `Panel/Places.lua`; `Data/QuestiePlaces.lua`. `ns.RenderMap`, `ns.MapContext`, `ns.RenderPlaces`;
`ns.PickPlace`, `ns.FoldMap`, `ns.PickTurnin` (DrawerSlide). Owns `S.obj`, `S.mapZ`, `S.mapShut`. Map
`ui-drawer-map.md`. Suites map, maprules. In game: a quest with places, a dungeon quest, one with none; the fold.

**Selection panel, tabs**: the card at the pane's foot (a step's From | To, a place, the turn-in) and the chain's
tabs (Overview, Route, Rewards, XP & rep). `UI/Drawer/Panel/Tray.lua`, `TrayItems.lua`, `TrayMotion.lua`, `TabKit.lua`,
`TrayTabs.lua`, `TrayLists.lua`, `OverviewRules.lua`, `GainRules.lua`; `Data/QuestieRewards.lua`. `ns.RenderTray`,
`ns.TrayMotion`, `K.RenderTabs`. Owns `S.tabOff`. Map `ui-drawer-panel.md`. Suites tray, overview.
In game: a chain with nothing picked: four tabs; a pick and its X.

**Popups**: the abandon popup, the toast. `UI/Popups/Abandon.lua`, `Toast.lua`. `ns.Abandon` (`A.Open`,
`A.Accept`), `ns.Toast`. Map `ui-popups.md`. Suite abandon. In game: open the popup, Cancel; Esc order.

**App lifecycle, keys**: rendering, show / hide, the ticker, glide and thumb drags, OpenQuest, keys, tracker
redirects, boot, `/cql check`. `App/Lifecycle.lua`, `Keys.lua`, `Redirect.lua`, `Boot.lua`, `Check.lua`;
`Core/Core.lua` (events, public API, `/cql`), `Core/Scroll.lua` (glide, thumbs, slim scroll). `ns.RenderAll`, `ns.Toggle`, `ns.OpenQuest`, `ns.Glide`,
`ns.ThumbDrag`, `ns.Redirect`, `ns.CheckLines`. Map `app.md`. Suites keys, select, check, dispatch, redirect, live.
In game: L, Esc order, arrows, a tracker click.

**Data**: the model `ns.M`, details, Questie. `Data/Snapshot.lua` (`ns.Snapshot`: `S.Build`, `S.Report`),
`Details.lua` (`ns.Snapshot.Details`), `Questie.lua` (`ns.Questie`: `Q.Chain`, `Q.Turnin`, `Q.QuestieReady`),
`QuestieRewards.lua`, `QuestiePlaces.lua`. Map `data.md`. Suites snapshot, live, details, chain, check.
In game: `/cql check <id>`; `lastError` nil.

**Settings, ideas**: saved variables and setters, the 14 ideas, the cog menu. `Settings/Settings.lua`, `Ideas.lua`;
`Core/State.lua` (`ns.S`, `ns.F`). `ns.LoadSettings`, `ns.Save*` / `ns.Set*`, `ns.IDEAS`, `ns.SetIdea`. Map
`settings.md`. Suites ideas, select, drawer. In game: the cog menu: one idea off and on.

## To change X, edit Y
- Page spacing: Layout `block` (each block's `mt` / `mb`); `ns.RenderPage` stacks them with `Logic.Stack`
  (`PageRules.lua`), which test_stack guards.
- The list thumb's drag: `ns.ThumbDrag` (`Core/Scroll.lua`); the wheel: `K.Wheel` (`ListPane.lua`), `ns.Glide`.
- A new page block: a place function and a `K.Add*` in `PageBlocks.lua`, called from `ns.RenderPage` in page order;
  a pooled part gets a `K.MAKE` maker. Rewards: `PageRewards.lua`, Layout `reward`. Drop cap: `PageInk.lua`, Layout
  `dropcap`, pagefx.
- Row height: Layout `row.h` (height checks the pool). The list's right column: `Logic.RightText`, list.
- The XP bar's numbers and tooltip: `Logic.XPBar` / `XPTip5`, xp; its boxes: Layout `xpf`.
- Button greying: `ns.RenderButtons`, abandon. Popup place: Layout `pop.top`; its rules: `A.Accept`, abandon.
- Chain rules: `Data/ChainRules.lua`, chain. Rows: `ChainRows.lua` (`fillRow`, `rowH`), `ChainRender.lua`
  (`layoutChain`), Layout `chainRow`, chainrows; beads: `ChainBeads.lua`; the step line: `Logic.StepLine`.
- The panel's words: `Logic.Tray`, tray. The tabs: `OverviewRules.lua`, `GainRules.lua`, overview.
- The map: `MapRules.lua` / `PlaceRules.lua`, maprules; drawing `MapDraw.lua`, `MapView.lua`, map; Layout `map`.
- Scrolling: `ns.SlimScroll` (`Core/Scroll.lua`), from each `drawScroll`. Widths, height: `L.SetWidths` / `L.SetHeight`.
- Frame levels: `ns.ApplyLevels` (`Window.lua`); sibling frames tie (quirks).
- A new quest field: `S.Build`, snapshot. Esc order: `escStep` (`App/Keys.lua`), keys.
- A new idea: a row in `ns.IDEAS`, its appliers in `ns.IDEA_APPLY` (`Ideas.lua`), the area's render, ideas.
- A saved field another area writes: a setter in `Settings.lua` (and `names-added.txt`).
- Owners: `ns.S` fields in `Core/State.lua`'s header; an `F` key in the file that builds it (the maps' `F:`). Kits
  (`ns.ListKit`, `ns.PageKit`, `ns.DrawerKit`) stay in their own folder.
