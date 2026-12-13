# Areas: where each part of the window lives

Start here for a change: find the area, look its files up in `docs/REPOMAP.md` (every section and function with its
line), then read only that slice. The restructure (`docs/history/RESTRUCTURE-PLAN.md`, R1-R9) is finished: each area has its own
folder (§3), and this page describes those files. A change that moves or adds a function updates its row here.

`L123` below is a line in the file as it stands. Sizes are `Layout` keys in `Core/Layout.lua` and colours `ns.C` keys in
`Core/Colors.lua`, each file with one banner section per area (`Layout §Header` L30 = the section's banner line).
Shared widgets (fonts, atlases, `ns.Media`, the red button, `ns.Tip`, levels helpers, trim rings, inner line, the
ready icon) are in `Core/Widgets.lua`; the shared number and text helpers (`Logic.Fmt`, `Pct`, `Band`, `GoalName`,
`DifficultyRGB`) in `Core/Rules.lua`.

| Area | Files | Tokens | Tests | In game |
|---|---|---|---|---|
| Header | `UI/Header/TitleBar.lua` (title, book, close box: `ns.BuildTitleBar` L18; the book's ring over the list's header `ns.BuildRing` L65, `ns.PlaceRing` L94; the cog `ns.BuildCog` L107, since build C); `UI/Header/Toolbar.lua` (the pane headers: `header()` L41, tabs L127 (`hoverFill`: the Map tab B1's hover fill, build C); list header All / Ready / search / fold, page header zone / level / Map, Classic's top line: `ns.BuildToolbar` L320, `ns.RenderPageHead` L332, `ns.RenderToolbar` L357); `ns.RedSquare` in `Core/Widgets.lua`; the Ready filter `ns.SetFilter` in `UI/List/Selection.lua`; the cog's menu is in `Settings/Ideas.lua` L101 | Layout §Header L30 (`close`, `cog`, `book`, `ring`, `title`, `titleDrag`, `head`, `listHead`, `pageHead`, `search`); C §Header L31 (`titleText`, `headTop`, `headBottom`, `headLabel`, `headHover`, `headOnHover`, `headSec`, `headOff`, `headDivider`), `gold`, `code` | layout, list (search, All, Ready), ideas (search), select (tabs, fold), drawer (Map), theme (ring), golden | `/cql check` "list header", "page header", "cog"; the ring and the list's left edge zoomed in Classic |
| Left pane (list) | `UI/List/ListPane.lua` (creates `ns.ListKit`; pane art and the thumb's grip in `ns.BuildList` L24, `ns.DrawRows` L123, `ns.RenderList` L158, the wheel `K.Wheel` L197 (0.2 s eased, as CQT), the thumb's drag `K.StartDrag` L229, `ns.ApplyListIdeas` L249); `UI/List/ListRows.lua` (`ns.QuestRGB` L21, the title colour as CQT's `ns.QuestTitleRGB` L36, rows: `makeRow` L127, `fillQuest` L206, `fillZone` L266); `UI/List/Selection.lua` (`ns.SelectQuest` L12, `ns.EnsureSelection` L39, `ns.RestoreSelection` L56, `ns.RevealZone` L61, `ns.MoveSelection` L70, `ns.SetSearch` L79); `UI/List/ListRules.lua` (Rows, ToggleAll, ToggleZone, TypeLetter, RowTitle, RightText, RowIcons, Order, Move, MaxOffset, Reveal, AfterAbandon) | Layout §List L68 (`list`, `ls`, `row`, `thumb`, `zone`, `quest`); C §List L42 (`zone`, `count`, `right`, `thumb`, `done`, `listFill`, `lightBright`); the list XP setting `db.listXP` (`ns.ListXP`, `ns.SetListXP` in Settings/Settings.lua, the cog's "Quest list") | list, select, layout, ideas (light, icons), golden | Up / Down over the list; fold a zone; a look |
| Right pane (page) | `UI/Page/PagePane.lua` (creates `ns.PageKit`; pools `K.Next` L59, `ns.BuildPage` L79, scrolling L213, `ns.ApplyPageIdeas` L231); `UI/Page/PageRender.lua` (`ns.RenderPage` L22: the context, the `K.Add*` in order, stacking, fade); `UI/Page/PageBlocks.lua` (title L108, chips L130, objective and goals L177, turn-in L217, chain link L249, headings L275, description L289); `UI/Page/PageRewards.lua` (cells and plates L18, `ns.MoneyText` L94, rewards blocks L122); `UI/Page/PageInk.lua` (ink rules L14, drop cap L67); `UI/Page/ReadAloud.lua` (`playButton` L27); `UI/Page/PageRules.lua` (`Logic.Collapse` / `Stack` L11, `DropCapSplit` L41); `Data/Spoken.lua` (`ns.SpokenUI`, `ns.SpokenShows` L21); the page's text and rewards come from `Data/Details.lua` (`ns.Snapshot.Details`) | Layout §Page L79 (`page`, `ps`, `strip`, `corner`, `reward`, `link`, `play`, `meta`, `rules`, `dropcap`); C §Page L52 (`parchment`, `pageThumb`, `ink`, `title`, `chip`, `goalDone`, `meta`, `metaKey`, `link`, `rule`), `trim` | pagefx, stack, turnin, spoken, details, layout, golden | a quest with goals and rewards; a look |
| Footer | `UI/Footer/XPBar.lua` (`ns.BuildXP`, `ns.RenderXP`; the bar sits on `F.footer`); `UI/Footer/XPFinal.lua` (a painted theme's bar, the XP bar FINAL: `ns.BuildXPF`, `ns.RenderXPF`, `F.xpf`); `UI/Footer/XPDash.lua` (the painted bar's flowing dashes along a path, the bar's and the crest diamond's: `ns.XPStroke`, `ns.XPDashPath`, `ns.XPDashMarch`); `UI/Footer/XPTips.lua` (`ns.XPTooltip`, classic's ready segment's `ns.ReadyTooltip`, the painted bar's T1 `ns.XPTooltip5`, the one owner `ns.XPHover` over parts `ns.XPSpan`); `UI/Footer/XPRules.lua` (`Logic.XP`, `Logic.MidX`, `Logic.XPTip`, `Logic.ReadyTip`, FINAL's `Logic.XPBar`, `Logic.XPTip5` (T1), `Logic.XPCentre`, the X3 motion `Logic.XPMotion`); `UI/Footer/Buttons.lua` (Abandon / Track / Share on the page's strip `F.pageStrip`: `ns.BuildButtons`, `ns.RenderButtons`; Close dropped) | Layout §Footer (`foot`, `xpl`, `xpb`, `spark`, `cap`, `outline`, `streak`, `readyTip`, `buttons`, `redCap`, `xpf`); C §Footer (`xpLabel`, `xpMid`, `dash`, `spark`, `xpBottom`, `xpTop`, `xpGhost`, `tipNote`, `tipDim`, `tipGreen`, `tipRule`, `xpf*`), `ice` | xp, theme (the painted bar), abandon (greying), ideas (spark, caps, shimmer), golden | hover the bar and its blue; the shimmer moves (classic); Default (build D): the ice part's glint, the dashes marching, the text only on hover, T1 lit by the part under the pointer; the crest lights and the green sweeps when ready XP levels you |
| Chain pane (build 2) | `UI/Drawer/DrawerFrame.lua` (creates `ns.DrawerKit`; the pane, its header, map slot, sub-header, scroll area: `ns.BuildDrawer` L161, `ns.SetMapSlot` L188); `UI/Drawer/DrawerSlide.lua` (open / shut = `ns.SetWide`: `ns.SlideDrawer` L36, `ns.PaneCan` L63, `ns.SetDrawer` L67, `ns.ResetStep` L74, `ns.SyncDrawer` L83; Show on map L93); `UI/Drawer/ChainRows.lua` (`makeRow`, `fillRow`, the party count `fillParty`, the pick `rowClick`); `UI/Drawer/ChainRender.lua` (`setThread`, `layoutChain`: every row, `ns.CheckChainParty`, `ns.JumpChain`: the jump to the current quest, scrolling, `ns.RenderDrawer`); `Data/Party.lua` (`ns.Party.OnStep`: the party on a step, as CQT reads it); `UI/Drawer/DrawerRules.lua` (`Logic.StepTitle`, `Logic.ShortObjective`, `Logic.StepLine`, `Logic.Tray`: a picked step's From | To); `UI/Drawer/Tray.lua` (the selection panel P3: `ns.BuildTray`, `ns.RenderTray`, a step's `renderCols` / `renderGoal`; rules `Logic.Tray`, `TrayLayout`, `TrayGoals`); `UI/Drawer/TrayMotion.lua` (`ns.PlaceTray`, `ns.TrayMotion`: the glide and fade on a pick); `UI/Drawer/TrayItems.lua` (`K.TrayChips`, `K.TrayItems`; widgets `K.MakeBar`, `K.MakeRule`, `K.MakeItemButton`, `K.MakePanelChip` in DrawerFrame); `Data/ChainRules.lua` (`Logic.Chain`, `Logic.ChainRewards`); `Data/Questie.lua` (`Q.Chain`, `Q.Place`, `Q.Turnin`, `Q.QuestieReady`); `Data/QuestieRewards.lua` (`Q.Rewards`, the item index `Q.ItemsFor`, the panel's `Q.PanelItems`, `Q.RepOf`, `Q.QuestRewards`); the wider window in `UI/Frame/Window.lua` (`ns.SetWide`, `ns.PlaceWide`) and `UI/Frame/Sections.lua` (`ns.PlaceSeams`) | Layout §Drawer L164 (`wide`, `wing`, `chainRow`, `tray`); C §Drawer L96 (`pane*`, `rowTitle*`, `thread*`, `tray*`) | chain, chainrows, drawer, tray, check, layout, theme, golden | `docs/testing.md` "Build 2: chain and tray" |
| Zone map, no-chain objectives (build 3; build A) | `UI/Drawer/MapView.lua` (`K.PIN`, `ns.MapContext`, pins / beads / chips / the top layer, `ns.BuildMap`); `UI/Drawer/MapArt.lua` (`K.DrawArt`: the art layer's tiles and explored overlays; `K.Continent`, `ns.PlaceMe` the arrow); `UI/Drawer/MapDraw.lua` (areas, pins, edge pointers, chips, the dungeon label, `ns.RenderMap`); `UI/Drawer/Places.lua` (since build A the no-chain objectives above the panel: `ns.BuildPlaces`, `ns.RenderPlaces`, `ns.HidePlaces`); `UI/Drawer/MapRules.lua` (pure: `Logic.MapPlaces`, `MapZones`, `MapZone`, `MapClusters`, `MapView`, `MapEdge`, `MapGroups`, `MapFocus`); `UI/Drawer/PlaceRules.lua` (pure: `Logic.PlaceRows`, `PlaceZones`, `MapStripLine`, `ObjTray`); `Data/QuestiePlaces.lua` (`Q.Objectives`, `Q.IsDungeon`, `Q.Dungeon`); the picks in `UI/Drawer/DrawerSlide.lua` (`ns.PickPlace`, `ns.ChooseMapZone`, `ns.FoldMap`, `ns.PickTurnin`); the page's icon in `UI/Page/PageBlocks.lua` `meta` | Layout `map`, `tray.goals`, `meta`; C `map*`, `chipText`, `bead*`, `placeDim`, `pageLinkHot` | map, maprules, tray, turnin, chainrows, drawer, golden | `docs/testing.md` "Build 3: map" |
| Popups, toasts | `UI/Popups/Abandon.lua` (the game's own abandon confirmation L12, abandon items L31, the popup `ns.Abandon` L97: `A.Open` L172, `A.Accept` L203; its events; `ns.BuildPopup` L291); `UI/Popups/Toast.lua` (`ns.BuildToast` L12, `ns.Toast` L41) | Layout §Popups L156 (`pop` with `top`, `toast`); C §Popups L99 (`popupText`) | abandon, golden (popup state) | open the abandon popup, Cancel; Esc order |
| Frame art | `UI/Frame/Window.lua` (window, face and drag in `ns.BuildFrame` L74, which calls the other builders in today's order; levels `ns.ApplyLevels` L15, `ns.LevelNew` L47); `UI/Frame/FrameArt.lua` (stone and edges `ns.BuildFrameStone` L16, gild and knots `ns.BuildFrameGild` L42, `ns.ApplyFrameIdeas` L109); `UI/Frame/Sections.lua` (the panes build's gold seams `F.seams` at level +20, the footer's frame plate `F.footer`, the page's button strip `F.pageStrip`: `ns.BuildSections`, after the page); `Core/Widgets.lua` (`ns.SetGradient` L80, `ns.RedButton` L144, `ns.Tip` L221, `ns.SetTreeLevel` L252, `ns.SlimScroll` L264 (the page's and the drawer's scroll), `ns.TrimRings` L292); `Media/` (made by `tools/make_art.py`) | Layout §Frame L10 (`k`, `topDrop`, `win`, `fbg`, `edges`, `top`, `bot`, `knots`); Layout §Sections L55 (`sec`, `plate`) and `strip` (§Page); C `stripTop`, `stripBottom` (§Frame); C §Frame L22 (`warm`, `gild`, `trim`) | drawer (levels, face), ideas (the frame ones and the Frame group), theme, layout, golden | a look at the whole window (Classic, the only frame since 13 Dec 2026) |
| Data | `Data/Snapshot.lua` (the model `ns.M`: `S.Build` L113, `S.Signature` L159 (one reused parts table); keeping it current L192, `S.Shown` L219, `S.Watchdog` L264; `S.Report` L273); `Data/Details.lua` (the details cache: `D.Open` L88, `D.Reread` L116, its data events); `Data/Questie.lua`; `Core/Core.lua` §Secret values L13 (`ns.Public`) | none | snapshot, live, details, chain, check, spoken | `/cql check <questID>`; the `lastError` probe |
| Input, keys | `App/Lifecycle.lua` (creates `ns.Input`; `ns.RenderAll` L20; show / hide / toggle and the ticker L45, `ns.OpenQuest` L137); `App/Keys.lua` (the L key L8, Esc L47, arrow keys L66, their frames L90); `App/Boot.lua` (building at PLAYER_LOGIN, `I.Build` L9, and the handlers); `App/Check.lua` (`/cql check`, `ns.CheckLines` L81); `App/Redirect.lua` (quest requests to the game's log open the window: `ns.Redirect.Install` at login, `R.Take`); `Core/Core.lua` (events L27, public API L87, slash L103) | none | keys, select, check, dispatch, redirect | L, Esc order, arrows, tracker clicks (combat items stay on the user's checklist) |
| Settings, ideas | `Settings/Settings.lua` (`ns.LoadSettings` L10, the setters L46: `ns.SavePoint`, `ns.SaveSelected`, `ns.SaveDrawerWant`, `ns.SaveChecks`); `Settings/Ideas.lua` (`ns.IDEAS` L9, `ns.Idea` L31, `ns.IDEA_APPLY` L39, `ns.SetIdea` L73, `ns.SetAllIdeas` L85, the cog's menu L101); `Core/State.lua` (creates `ns.S`, `ns.F`; its header lists each field's owner) | none | ideas, list (closed zones), select (saved quest), drawer (want) | the cog menu: switch one idea off and on |

## To change X, edit Y
- Pill place or size: Layout `pill` (+ test_layout).
- Row height: Layout `row.h`.
- The list's right-column text: `Logic.RightText` (UI/List/ListRules.lua) + test_list.
- Rewards: UI/Page/PageRewards.lua (`grid`, `plate`, `K.AddRewards`, `makeReward` / `makePlate`, Layout `reward`,
  `ns.MoneyText`).
- Spacing between page blocks: the `K.Add(ctx, mt, mb, ...)` margins in UI/Page/PageBlocks.lua and PageRewards.lua
  + `Logic.Stack` (UI/Page/PageRules.lua) + test_stack.
- Drop cap: UI/Page/PageInk.lua §Drop cap + Layout `dropcap` + test_pagefx.
- A new page block: a place function and a `K.Add*` in UI/Page/PageBlocks.lua, called from `ns.RenderPage` in
  page order (UI/Page/PageRender.lua); a pooled string or texture gets a `K.MAKE` maker.
- XP labels: `Logic.XP` / `Logic.XPTip` (UI/Footer/XPRules.lua) + test_xp.
- Button greying: `ns.RenderButtons` (UI/Footer/Buttons.lua) + test_abandon.
- Chain rules: Data/ChainRules.lua + test_chain (fixtures from `tools/make_chain_fixtures.py`).
- Chain rows: UI/Drawer/ChainRows.lua `makeRow`, `fillRow`, `rowH` and UI/Drawer/ChainRender.lua `layoutChain` +
  Layout `chainRow` + test_chainrows; the step line: `Logic.StepLine` / `ShortObjective` / `StepWhere`
  (UI/Drawer/DrawerRules.lua), `ns.ChainLine` (Settings/Settings.lua). The tray's words: `Logic.Tray` (UI/Drawer/DrawerRules.lua) + test_tray.
- The map's rules: UI/Drawer/MapRules.lua / PlaceRules.lua + test_maprules; its drawing: MapDraw.lua, MapView.lua +
  test_map (the stub's `WOW.mapArt`, `opts.zones`); sizes in Layout `map` / `places`.
- Scrolling (page or drawer): `ns.SlimScroll` (Core/Widgets.lua), called by each area's `drawScroll`.
- Popup place: Layout `pop.top`. Popup rules: `A.Accept` (UI/Popups/Abandon.lua) + test_abandon.
- Frame levels: `ns.ApplyLevels` (UI/Frame/Window.lua); sibling frames tie (`docs/agents/quirks.md`).
- A new quest field: `S.Build` (Data/Snapshot.lua) + test_snapshot.
- Esc order: `escStep` (App/Keys.lua) + test_keys.
- A new idea: a row in `ns.IDEAS` and its appliers in `ns.IDEA_APPLY` (both Settings/Ideas.lua), the area's render,
  + test_ideas.
- A size or a colour: its area's section in Core/Layout.lua or Core/Colors.lua (UI code writes no literal one).
- A saved field another area writes: a setter in Settings/Settings.lua (listed in tools/names-added.txt).

## Kits: the helpers an area's files share
Three areas split one screen part over several files; their shared local helpers sit on a kit table. The file
named below creates it and loads before every user; the others take it as `local K = ns.<Kit>`. A kit is for its
own folder only (the kits lint); other areas call the area's `ns.*` functions.

| Kit | Created in | Entries (where defined) |
|---|---|---|
| `ns.ListKit` | UI/List/ListPane.lua | `MakeRow`, `ShowParts`, `FillQuest`, `FillZone` (ListRows) |
| `ns.PageKit` | UI/Page/PagePane.lua | `Next`, `EndPools`, `MAKE` (the pools' makers: chips, goals, heads, paras in PageBlocks; labels, cells, plates in PageRewards; headRules in PageInk), `Para`, `PlacePara`, `DrawScroll` (PagePane); `Add` (PageRender); `FirstPara`, `AddTitle`, `AddChips`, `AddGoals`, `AddTurnin`, `AddChain`, `AddHeading`, `AddDescription` (PageBlocks); `MakeReward`, `MakePlate`, `AddRewards` (PageRewards); `PlaceTitleRules`, `PlaceHeadingRule`, `PlaceDropCap` (PageInk); `PlayButton` (ReadAloud) |
| `ns.DrawerKit` | UI/Drawer/DrawerFrame.lua | `Gradient`, `Width`, `Fit`, `QuestPlace` (DrawerFrame); `MakeRow`, `FillRow` (ChainRows); `Shown` (ChainRender) |

## Area notes from the build
- **Header:** the cog is CQT's gear as a gold glyph on a red square (Kerzo's can't ship); the search box border is
  Blizzard's art and overhangs its frame (`artL`, `artR`); the book sits above the panes, cut to the ring's hole
  (`docs/decisions.md` "Build 1").
- **Left pane:** with the row-light idea off the selected band is the flat orange (1, .5, .25) (`SEL_BAND`); on,
  the quest colour, and a hovered title brightens to min(1, c x 1.25). `F.listArea` sits under `F.listHolder` so the
  art doesn't cover the rows.
- **Right pane:** blocks stack with CSS margin collapsing; the turn-in line (key #6e5434, value #2e1d0a) wraps as one
  string when it doesn't fit; the chain link is an inline-block in its own line box. Read aloud shows only when
  Spoken has audio for the quest. The drop cap uses the in-game font metrics (`docs/agents/quirks.md`).
- **Footer:** the XP numbers all come from `Logic.XP` / `Logic.XPTip`; at max level the End caps are set before the
  early return.
- **Chain pane (build 2):** open = the window 258 wider (`ns.SetWide`, left edge kept, the shut anchor restored on
  close unless dragged wide). A row click picks a step (`S.pick`), again lets it go; a new quest resets the pick and
  the scroll (`S.drawerOff`). Draw order: the pane and the tray are plain children (L+12, under the seams L+20 and
  theme art L+21); header and body +1, sub-header / area +2, content +3, rows +4.
- **Popups:** our abandon popup is a plain frame (level L+30) with `DialogBorderDarkTemplate` as its art child and
  the text on its own child (L+31); it sits at the top centre of the screen, child of UIParent (`docs/decisions.md`).
- **Data:** Questie data goes through the public QuestieDB API when it can (`docs/agents/quirks.md`). Details are
  final only when confirmed, named and read with the quest selected.

## Shared state: who owns it
`python tools/prereview.py` fails on an assignment outside its owner (the owners lint, an error since R9). It reads
assignments only (`ns.db.checks = x`): a write through a local alias (`local t = ns.db.checks; t[1] = x`) passes it,
so a reviewer still checks those.

| Field | Written in | Owner |
|---|---|---|
| `ns.S`, `ns.F` (created) | Core/State.lua (since R3) | the same |
| `ns.db`, `ns.cdb`, `CleanQuestLogDB`, `CleanQuestLogCharDB` | Settings/Settings.lua (`ns.LoadSettings`, since R3) | the same |
| `db.ideas` | Settings/Ideas.lua (`SetIdea`, `SetAllIdeas`, since R3) | the same |
| `db.theme`, `db.themeDetail` | Settings/Settings.lua (`ns.SetTheme`, `ns.SetThemeDetail`, since T1; the cog menu's Frame group) | the same |
| `db.point`, `db.checks`, `cdb.selected`, `cdb.drawerWant` | Settings/ setters since R3 (`ns.SavePoint`, `ns.SaveChecks`, `ns.SaveSelected`, `ns.SaveDrawerWant`), called by UI/Frame/Window.lua, App/Check.lua, UI/List/Selection.lua, UI/Drawer/DrawerSlide.lua | the same |
| `cdb.closed` | UI/List/Selection.lua (`ns.RevealZone`, called by OpenQuest, since R4), ListRules' ToggleZone / ToggleAll through Selection | the same |
| `S.sel` | UI/List/Selection.lua (with `ns.EnsureSelection` and `ns.RestoreSelection` since R4) | the same |
| `S.q`, `S.qRaw`, `S.qShut`, `S.offset` | UI/List/ (OpenQuest's reveal through `ns.RevealZone` since R4) | the same |
| `S.pick` | UI/Drawer/ (`SelectQuest` resets it through `ns.ResetStep`; `ns.RenderDrawer` on a new quest; build 2 replaced `S.step`) | the same |
| `S.obj`, `S.mapZ`, `S.mapShut` | UI/Drawer/ (build 3: the picked place, the zone chosen, the map folded; `ns.ResetStep` clears the first two on a new quest) | the same |
| `S.want` | UI/Drawer/DrawerSlide.lua (the restore at login is `ns.RestoreDrawerWant` since R4) | the same |
| `S.pageOff` / `S.drawerOff` | UI/Page/ (PagePane, PageRender) / UI/Drawer/ChainRender.lua (each keeps what `ns.SlimScroll` returns) | the same |
| `ns.M` | Data/Snapshot.lua | the same |
| each `F` key | the file that builds it (`docs/REPOMAP.md`, Frame registry) | the same |
