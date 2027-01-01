# Areas: where each part of the window lives

`python tools/repomap.py NAME` prints an area: its card below, the sections of its decisions, its files with their functions.
A card names its folders, what it is, the state it alone writes, its suites, what to look at in the game and its decisions
files (`docs/decisions/`). It changes only when one of these does: files and functions are never listed here.

## The areas

**Frame** (`UI/Frame/`): Map mode: the window, stone and gild, seams, the lock, the layers, Swap; sizes in
`Core/Layout*`, places in its `Arrange.lua`. Suites layout, theme, window, mapmode, mapchain, swap*, listhide. In game: Swap.
Decisions: `frame.md`, `swap-motion.md`.

**Map** (`UI/Map/`): Blizzard's map, docked (`MapDock*`); its band, highlight (`MapLight*`), marks, dimming, a place clicked
(`MapPick`), breadcrumbs (`MapPath`), other add-ons' frames and buttons on it (`MapGuests`, `MapTray`), the map-icons question; Questie's places (`MapPlace`, `*Rules`,
`Data/QuestiePlaces.lua`). Suites combatclose, redirect, path, marks, light, rings, maprules, places. In game: the map.
Decisions: `map.md`, `map-view.md`, `map-light.md`, `map-dim.md`, `path.md`.

**Header** (`UI/Header/`): title, book and ring, close box, cog, lock; the list header: search, All / Ready, fold. Suites
layout, list, select, theme, ideas. In game: `/cql check` "list header", "cog". Decisions: `header.md`, `path.md`.

**List** (`UI/List/`): rows, zone headings (a town's map: `Data/Towns.lua`), search, sorting, the row menu, your zone. Kit `ns.ListKit`. Owns `S.sel`, `S.q`,
`S.qShut`, `S.listPos`, `S.flt`, `cdb.closed`. Suites list, sort, select, here, heremap, openzone, headplace, simple, looks,
focus, ideas, live, party. In game: Up / Down; fold; sort; row menu; focus; party pill (`Party.fake`).
Decisions: `list.md`, `list-left.md`, `list-sort.md`, `list-hover.md`, `open-zone.md`, `zone-first.md`, `zone-headings.md`,
`simple-headings.md`, `carved-lines.md`, `party.md`.
A zone heading, by file: `HeadPlace` what its picture is of, `HeadMap` drawing it, `HeadMark` its kind's mark, `HeadRules` its pure
rules, `Carved` and `Simple` the looks with no picture, `HereArt` / `HereMap` / `ListHere` your zone's card, `OpenZone` what lies behind
an opened zone's quests. Around the rows: `ListFoot` the list's end, `ListTwin` and `ListSame` one list going over into the next, `ListPiece` /
`ListSample` the settings' pictures of it and their example lists, `ListParts` where its parts are, for the settings' dark.

**Page** (`UI/Page/`): the chain's header, title, level line, goals, turn-in, text, rewards, ink rules, drop cap, Read aloud
(`Data/Spoken.lua`); a chain step. Kit `ns.PageKit`. Owns `S.pageOff`, `S.goalsOpen`. Suites questpage, pagefx, pagemap,
chainpage, stack, turnin, spoken, details, looks, chatlink. In game: goals and rewards; a long page.
Decisions: `page.md`, `page-head.md`, `page-links.md`, `page-rewards.md`, `medallions.md`, `quest-gold.md`, `chat-links.md`.

**Footer** (`UI/Footer/`): the XP bar in the window's foot, its tooltip; Abandon / Track / Share on the page's strip
(`Data/QuestActions.lua`). Suites xp, theme, abandon. In game: hover the bar and its ready part; ready XP that levels you:
lime. Decisions: `xp-bar.md`.

**Chain** (`UI/Drawer/Pane/`, `UI/Drawer/Chain/`): the drawer over the map: title, Steps | Rewards, by place; its band and the
page's chain header: `UI/Frame/ChainBand.lua`; `Data/QuestieChains.lua`, `ChainRules.lua`, `ChainRoad.lua`, `ChainLinks.lua`,
`ChainSides.lua`, `QuestNeeds.lua`, `Party.lua`. Kit `ns.DrawerKit`.
Owns `S.want` (`ns.WantChain`), `S.panel` (its pick and place: `ns.SetPick`): `ChainState.lua`. Suites chain*, mapchain. In game: a
chain; a place, a step, Esc. Decisions: `chain.md`, `chain-panel.md`, `chain-tabs.md`.

**Chain rewards** (`UI/Drawer/Panel/`): the drawer's Rewards view and its foot; `Data/QuestieRewards.lua`, `QuestieIndex.lua`; what a quest
gives, here and on its page: `Data/QuestGives.lua` and its list, `QuestChoices.lua` (made by `tools/quest_choices.py`);
when the game's data of a quest are in: `Data/QuestData.lua`.
Suites chainpanel, gives. In game: a chain's Rewards; `/cql check <id>`. Decisions: `chain-overview.md`, `quest-gold.md`, `quest-rewards.md`.

**Popup** (`UI/Popups/`): the abandon popup. Suite abandon. In game: Cancel; Esc order; abandon a quest, read chat.
Decisions: `app.md`.

**App** (`App/`): rendering, show / hide, the ticker, getting ready ahead (`Ahead.lua`), OpenQuest, keys, tracker redirects, boot, the map-icons question,
`/cql check`. Suites keys, select, boot, errors, check, dispatch, redirect, mapchoice, live, gate. In game: L, Esc order,
arrows, a tracker click. Decisions: `app.md`.

**Data** (`Data/`): the model `ns.M` and what keeps it current, quest details, Questie, track / share / link. Suites snapshot,
live, details, gate, chain, check. In game: `/cql check <id>`; `lastError` nil. Decisions: `process.md`.

**Settings** (`Settings/`): every setting's row (`Rows.lua`); the saved variables; how a pick is tried and kept (`ns.Setting`,
`ns.KeepSettings`). Suites rows, boot, cover, options*. Decisions: `settings.md`.

**Settings window** (`UI/Options/`): the cog or `/cql options`; the log lent to it (`ns.Lend`); how its controls feel
(`Core/Motion.lua`); the log's blend (`UI/Frame/Blend.lua`). Kit `ns.Opt`. Suites options, optionsview, optionsdark, pagetheme,
pagelist, kinds, examplechain, motion, hand, blend. Decisions: `settings.md`, `settings-feel.md`.

**Controller** (`UI/Pad/`, `UI/List/ListPad.lua`, `UI/Options/OptionsPad.lua`): the log by controller: handed over and back (`PadHand`), what can be gone
to (`PadStops`), the pointer (`PadPoint`, `PadSteps`, `PadRules`), the buttons (`PadKeys`), its menu and prompts. Table `ns.Pad`. Suites pad, redirect.
In game: with the controller interface on: list, page, chain, map and back, a fight. Decisions: `gamepad.md`.

**Colours** (`Core/Look*.lua`, `Core/Colors*.lua`, `Core/TextureRules.lua`, `Core/Paint.lua`, `Settings/Looks.lua`,
`Settings/Textures.lua`, `UI/Frame/Surface*.lua`, `UI/Frame/BarArt.lua`): the looks, the textures, a part's own colours (`Core/OwnColors.lua`), a quest's (`Core/QuestKinds.lua`).
Suites colours, textures, headplace, simple. Decisions: `colours.md`, `panel-texture.md`.

**Core** (`Core/`, `Core/Layout/`): what every area shares: sizes (`ns.Layout`), colours (`ns.C`), fonts (`ns.Type`),
widgets (`ns.Gradient`, `ButtonArt`), scrolling (`ns.SlimScroll`, `ns.Glide`; the bars: `ScrollBar.lua`, `ScrollThread.lua`, `ScrollStitch.lua`), quest colours, helpers (`Logic.Fmt`,
`GoalName`, `Lower`), events, the public API, `/cql`, who writes what (`Core/State.lua`), the window's parts and when they
are drawn (`Core/Draw.lua`). Suites layout, errors, dispatch, draw, items, scrollbar.
Decisions: `process.md`, `readme.md`, `scroll-bar.md`.

## To change X, edit Y
- What shows a change: `ns.Redraw({ list = true })` names the parts (`Core/Draw.lua` has them); several in one action:
  `ns.AsOne`. No other file draws a part.
- What the game tells late (an item's name, a standing, XP): `ns.DataChanged(what, id)`; who shows it: `CHANGED`
  (`App/Lifecycle.lua`). An item's name, tooltip, click: `Core/Items.lua`.
- Page spacing: Layout `block` (each block's `mt` / `mb`); `ns.RenderPage` stacks them with `Logic.Stack`
  (`PageRules.lua`), which test_stack guards.
- The list thumb's drag: `ns.ThumbDrag` (`Core/Scroll.lua`); the wheel: `K.Wheel` (`ListPane.lua`), `ns.Glide`.
- A new page block: a place function and a `K.Add*` in `PageBlocks.lua`, called from `ns.RenderPage` in page order;
  a pooled part gets a `K.MAKE` maker. Rewards: `PageRewards.lua`, `PageSlots.lua`, `Core/Layout/Rewards.lua`. Drop cap: `PageInk.lua`, Layout
  `dropcap`, pagefx.
- A goal's row and fold: `PageGoals.lua`; a turn-in's note: `Logic.TurninNote`.
- Map marks (`ns.MapAreas`: as the map's icons were picked): `MapMarks.lua`, `Q.GlowsQuest`, marks.
- Swap, the one way a quest opens (`S.swapOpen`, `db.swapMotion`): `Swap*.lua`, Layout `mm.swap*`, swap*.
- Row height: Layout `row.h`. The list's right column: `Logic.RightText`, list.
- The XP bar's numbers and tooltip: `Logic.XPBar` / `XPTip5`, xp; its boxes: Layout `xpf`.
- Button greying: `ns.RenderButtons`, abandon. Popup place: Layout `pop.top`; its rules: `A.Accept`, abandon.
- Chain rules: `Data/ChainRules.lua` (which quests: `ChainRoad.lua`; side quests: `ChainSides.lua`), chain,
  chainsides. Rows: `ChainRows.lua` (`fillRow`, `rowH`), `ChainRender.lua`
  (`layoutChain`), Layout `chainRow`, chainrows; bars, fold: `ChainBar`/`Fold.lua`; text: `ChainSteps.lua`.
- A place's name and order: `Logic.ChainParts`, chainrows. The Rewards view: `OverviewRules.lua`, `GainRules.lua`, chainpanel.
- The place on the map: `MapRules.lua`, maprules.
- Frame by frame: `ns.EachFrame` (`Core/Clock.lua`); a moment later: `ns.Wait`. Where a part lies: `L.Arrange`.
- Frame levels: `ns.ApplyLevels`; map draw order: `ns.Stack` (`Window.lua`).
- A new quest field: `S.Build`, snapshot; an unchanged quest keeps its table; who draws: `ns.OnModel`. Esc: `App/Keys.lua`.
- A new setting: its row (`Rows.lua`), on its page (`UI/Options/Page*.lua`) and in that page's `fields` (`PageWindow.lua`), rows.
- A button, for the controller: found by itself (`PadStops.lua`); what a key does: `PadKeys.lua`; pad.
- Else saved by another area: a setter in `Settings.lua`.
- Owners: `ns.S` fields in `Core/State.lua`'s header; an `F` key in the file that builds it (the map's `F:`). Kits stay in
  their folder.
