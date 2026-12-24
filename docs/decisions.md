# Decisions and open deviations

The user's decisions and the deviations reported to them, word for word from the build plan and the build notes
(both now in `docs/history/`). Don't undo a decision or "fix" a deviation unless the user asks.

Since 16 Dec 2026 the decisions live in `docs/decisions/`, one file per area, and the text a later decision replaced
in `docs/history/decisions-archive.md`; this file is their index. A new decision goes in its area's file, with its
date, and its section title goes in the list below.

## Index by area
Their sections keep their old titles.
- `frame.md`: the window: frame, seams, layering, drop shadow, the lock, the list / page grip (gone), Swap's
  right-click Back.
- `header.md`: the title bar and the header bands: search, All / Ready, the fold button, filter button; `path.md`: path, book.
- `map.md`: Map mode and Blizzard's docked map: the dock, looks, marks, quest areas, places, Show on map;
  `map-view.md`: no fade, its zone.
- `list.md`: the quest list: rows, tags, colours, focus, the Ready filter, the row menu; every scroll;
  `list-left.md`, `list-sort.md`, `list-hover.md`, `open-zone.md`.
- `zone-first.md`: your zone first (rounds 41, 47, 53): order, card, button, settings.
- `party.md`: the party pill on quest rows and the chain's steps.
- `page.md`: the quest page: title, type, goals, dividers, the button strip; `page-head.md`.
- `page-links.md`: the page's turn-in: in the words, or its own line.
- `page-rewards.md`: the page's rewards: medallions, slots, the pinned block; `medallions.md`.
- `xp-bar.md`: the XP bar, its tooltip.
- `readme.md`: the add-on's page (README, CurseForge): the wipes; its icon.
- `map-dim.md`: other quests' Questie icons dimmed while a quest is open; Questie's alpha, the one exception to
  read-only.
- `map-light.md`: the map highlight: a place pointed at or clicked.
- `chain.md`: the chain pane: rows, XP, the step line, the party, the chain over the map.
- `chain-panel.md`: the chain's header on the page, its panel (steps by place, the fold, Rewards) and a step on the page.
- `chain-tabs.md`: how the chain's panel sits over the map, its places.
- `chain-overview.md`: the chain's rewards: words, clicks, reputation, the maximum level; `quest-gold.md`.
- `chat-links.md`: a quest linked in chat.
- `settings.md`: the settings; `settings-feel.md`; `edit-mode.md`.
- `colours.md`: the looks, Settings > Theme, a region's colours; `panel-texture.md`: textures, `zone-headings.md`,
  `carved-lines.md`, `simple-headings.md`.
- `app.md`: keys, Esc, the abandon popup, the first open, tracker redirects.
- `swap-motion.md`: Swap's open and back: motion, presses, sounds.
- `process.md`: process and everywhere: build plan, Questie bridge, working rules, cleanup, type scale, non-goals,
  open rounds.
- `docs/history/decisions-archive.md`: what a later decision replaced, and build logs, under the same titles.

## Sections, in the old order
- The user's decisions in the build plan (9 Dec 2026): `process.md` (item 1); `app.md` (items 2, 5); `page.md` (item
  4); parts in the archive.
- Later decisions (BUILD-NOTES): `map.md` (Show on map); `process.md` (the Questie bridge, working rules, the
  restructure); `app.md` (the abandon popup); `frame.md` (no drop shadow).
- The cleanup (13 Dec 2026): `process.md`.
- Open deviations (BUILD-NOTES): `header.md` (From M1); `page.md` (From M4); `app.md` (M5); `settings.md` (the
  untested risk).
- Themes (10 Dec 2026): `process.md` (GitHub); parts in the archive.
- Releasing (17 Dec 2026): `process.md`.
- Panes: "P · C0 on frame plate" (11 Dec 2026): `frame.md`; parts in the archive.
- Build 1: headers (11 Dec 2026): `header.md`; `list.md` (item 6); parts in the archive.
- Build 2: chain and tray (12 Dec 2026): `chain.md`; parts in the archive.
- Build 3: map (12 Dec 2026): `map.md`; parts in the archive.
- The test-and-fix pass (12 Dec 2026): `list.md` (items 2-4); `map.md` (item 1); `xp-bar.md` (item 6); `header.md`
  (item 7); parts in the archive.
- Design round build A: the selection panel P3 (12 Dec 2026): the archive.
- Design round build B: XP in the chain rows and the quest list (12 Dec 2026): `chain.md`; `list.md` (item 2).
- Design round build C: the Map tab B1 and the pane's header (12 Dec 2026): the archive.
- Design round build D: the XP bar (12 Dec 2026): `xp-bar.md`; parts in the archive.
- The quest list matches Clean Quest Tracker (12 Dec 2026): `list.md`; parts in the archive.
- Footer round F6: the XP bar inlaid in the lip (12 Dec 2026): `xp-bar.md`; parts in the archive.
- The chain pane: the whole chain, the party, the step's objective, Esc (12 Dec 2026): `chain.md` (items 1, 2, 6, 7);
  `app.md` (item 5, Esc); parts in the archive (items 3, 4, 8, 10, 12: the panel).
- The cog menu: step XP switch, idea groups gone (13 Dec 2026): the archive.
- Scrolling and the first open (13 Dec 2026): `list.md` (scrolling); `app.md` (the first open).
- The chain panel's tabs (13 Dec 2026): the archive; what still holds: `chain-tabs.md`, `chain-overview.md`.
- The chain panel, rounds 1 to 2e (14 Dec 2026): the archive; the drawer's depth: `chain-tabs.md`.
- The Overview's middle, Showcase (round 42, 17 Dec 2026): the archive; its words: `chain-overview.md`.
- The whole tab clickable, Rep as one total, the maximum level's XP (21 Dec 2026): the archive; `chain-overview.md`.
- The chain's beads and rail (13 Dec 2026): `chain.md`.
- Pane sizes and long titles (13 Dec 2026): `frame.md` (the ask, the pick, M3); `list.md` (M1); `header.md` (the
  search); parts in the archive.
- The painted theme removed, the XP bar rebuilt (13 Dec 2026): `frame.md` (item 1); `list.md` (item 5); parts in the
  archive.
- The XP bar's intervals and square ends (13 Dec 2026): `xp-bar.md`; parts in the archive.
- The type scale "Six" (13 Dec 2026): `process.md`.
- Quest requests from trackers open this window (13 Dec 2026): `app.md`; parts in the archive.
- All roads lead here: every way into the game's quest log (15 Dec 2026): `app.md`.
- Non-goals (v1) (PLAN.md §7): `process.md`; parts in the archive.
- Map mode MM1: the user's words (14 Dec 2026): `map.md`.
- Map mode: the map is Blizzard's own (14 Dec 2026): `map.md`; `chain.md` (MM2); `list.md` (MM3).
- Map clicks: a quest's icon opens its page (21 Dec 2026): `map-view.md` (`map.md` is at its size cap).
- Opened in combat: no map open till it ends, a dimmed placeholder map (21 Dec 2026): `map-view.md`.
- The page's footer as one button bar, bigger item icons (round 39, 21 Dec 2026): `page.md`; the archive.
- The XP bar in the game's look (14 Dec 2026): `xp-bar.md`; `frame.md` (the window's border on top); `map.md` (quest
  areas).
- The XP bar: earned + ready only (14 Dec 2026): `xp-bar.md`.
- The list / page grip's drag (14 Dec 2026): the archive (the grip went 17 Dec 2026).
- The list's rows, the breadcrumbs and the header's edges (14 Dec 2026): `header.md` (the breadcrumbs, the edges);
  the grip's handle in the archive (gone 17 Dec 2026); parts in the archive.
- The header bar, round 2 (14 Dec 2026): `header.md`.
- Level headers across the seam (15 Dec 2026): `header.md`.
- The quest page review (14 Dec 2026): `page.md`; `list.md` (the scroll bars).
- Swap's right-click Back and the page's type (14 Dec 2026): `frame.md` (right-click Back); `page.md` (the page's
  type, the turn-in line); the archive (the chain panel).
- The rewards block (14 Dec 2026): `page-rewards.md`.
- The page's turn-in line and chain line clicks (14 Dec 2026): `page-links.md`.
- The rewards pinned, bigger medallions (14 Dec 2026): `page-rewards.md`; `page.md` (softer dividers);
  `swap-motion.md` (the presses and the motion); parts in the archive.
- Map mode's window as one piece: Esc and layering (14 Dec 2026): `app.md` (Esc); `frame.md` (layering).
- Swap's open and back (15 Dec 2026): `swap-motion.md`; parts in the archive.
- Quest focus from the list (15 Dec 2026): `list.md`.
- The settings window (15 Dec 2026): the archive; `swap-motion.md` (a quick right-click).
- Under the list removed (17 Dec 2026): the archive; `frame.md` (the grip, gone).
- The settings review: 12 settings removed (17 Dec 2026): the archive.
- The scroll bars' gutters (17 Dec 2026): `list.md`.
- Swap's Back shuts the chain; right-click Back anywhere (17 Dec 2026): `frame.md`.
- The chain line reads pressed while the chain shows (17 Dec 2026): the archive.
- The turn-in in the words, the chain line raised (round 42, 21 Dec 2026): `page-links.md`; the line in the archive.
- The list's XP gone (17 Dec 2026): `list.md`.
- The party pill on quest rows (17 Dec 2026): `party.md`.
- Auto-open chains, the map's chain button gone, the Back bar's first-time tip (17 Dec 2026): `chain.md`.
- Map icons: the first-open question (17 Dec 2026): `app.md`.
- Other quests dimmed (17 Dec 2026): `map-dim.md`.
- No fade; the zone (17 Dec 2026): `map-view.md`.
- Design rounds rejected or still open (12-15 Dec 2026): `process.md`.
- Reopening the log goes back to the list (21 Dec 2026): `frame.md`; `map-view.md`.
- The tooltip's full-width bar and darker back (21 Dec 2026): `xp-bar.md`.
- Hiding the quest list (21 Dec 2026): `frame.md`; `xp-bar.md` (the bar then).
- Round 44, the polish (22 Dec 2026): 1, colours: `colours.md`, `page-rewards.md`; 2, the chain:
  `chain-panel.md`; 3, the page: `page.md`, `page-rewards.md`, `page-links.md`; 4, list and path: `list.md`, `path.md`;
  5, the map highlight: `map-light.md`, the archive.
- Round 71 (24 Dec 2026): `path.md`.
