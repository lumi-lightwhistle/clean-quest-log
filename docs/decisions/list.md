# Decisions: the quest list

The quest list, word for word: its rows, level tags and colours, the left slot and focus, the Ready filter, the row
menu, Blizzard's list look, the zone rows' edges, and scrolling in every pane.

## Build 1: headers (11 Dec 2026; the user's "Yes, build it" for the panes mock P, builds 1 to 3)
6. **Ready filter:** the Ready tab shows only quests ready to turn in, keeps the player's closed zones, and selects
   the first ready quest (log order) when the selected one isn't ready. It is view state (`S.flt`), not saved.

## The test-and-fix pass (12 Dec 2026; `..\CQL-session-prompts\18-test-and-polish\ingame-test-and-fixes.md`)
The user's six bugs, fixed without restyling (the tray, the Map button's look and the XP bar's look belong to the
design round). Findings: `..\CQL-session-prompts\18-test-and-polish\test-findings.md`.
2. **Smooth wheel** in the list, page and chain: a pixel offset (`S.frac` in the list, whose rows stay pooled and
   are moved, not refilled, until a whole row passes) and an exponential ease of about 0.1 s (`ns.Glide` in
   `App/Lifecycle.lua`). Any other move (search, filter, reveal, the scroll buttons) ends the glide at once.
3. **Row menu** (right-click), the game's `MenuUtil` context menu. Quests: Track / Untrack, Share (greyed in combat
   or when the game can't share), Abandon (the existing popup), Link in chat, Show on map, Show quest chain (when
   Questie has one), Collapse this zone. Zones: Collapse / Expand, Collapse all, Expand all. Also the game's own
   clicks: shift-click tracks; the chat-link modifier with a chat box open links the quest.
4. **Track at the limit** shows the game's red "You may only watch 25 quests at a time." The limit is
   `Constants.QuestWatchConsts.MAX_QUEST_WATCHES` (`MAX_WATCHABLE_QUESTS` is nil in this client).

## The list's XP gone (17 Dec 2026; the user's decision)
- "XP on quests ready to hand in" (Quest list > Rows) is removed, with everything behind it: **the list never shows a
  quest's XP**. No XP icon or number on a row; a ready quest's right text is its tag word in ice blue, as before (most
  have none). `db.listXP`, `ns.ListXP` / `ns.SetListXP`, the row's `xpIcon` and `L.quest.right`'s icon sizes are gone;
  `Logic.RightText(q)` returns text, ready. A saved `listXP` (on or off) is dropped at load. The chain rows' XP
  (`db.chainXP`) and the XP bar's ready part stay. Replaced: build B's item 2 and item 6 of "The quest list matches
  Clean Quest Tracker" (both in `docs/history/decisions-archive.md`).

## The quest list matches Clean Quest Tracker (12 Dec 2026; the user's eight asks, via the panel/Map/XP session)
The list's rows now agree with CQT v0.10.1 (read from its code: `Tracker/Tracker.lua` `T.TypeLetter`, `T.Title`;
`Tracker/Progress.lua` `Q.CompleteColor`; `UI/Frame.lua` `F.Scroll`; `Core/Core.lua` `Motion`). No Codex review
(none until 16 Dec).
1. **Level tag with type letter**: `[59D]` dungeon, `[59R]` raid, `[59+]` group (`Logic.TypeLetter`, `Logic.RowTitle`),
   CQT's rules exactly: the game's quest tag ID (81 D; 62, 88, 89 R; 1 +), else `isElite` with no tag is +; other
   tags (PvP, class, escort...) none. The snapshot now keeps `q.tagID`. A complete quest's title ends in
   " (Complete)", the game's `COMPLETE` string, as CQT's `T.QuestName` (the user asked for "(Completed)"; CQT's
   wording kept so the two agree).
2. **Title colours**: a complete quest (`q.ready`) in CQT's finished green `#1aff1a` (`C.done`); else the game's
   difficulty for that quest ID (`C_PlayerInfo.GetContentDifficultyQuestForPlayer` + `GetDifficultyColor`), as CQT;
   `ns.QuestTitleRGB`. Row light's hover and selected band use the same colour.

Superseded parts: `docs/history/decisions-archive.md`, The quest list matches Clean Quest Tracker (item 3, the left slot: see Quest focus from the list).

4. **No objective count** ("0/10") in the right column.
5. **No instance icon** (and no "Dungeon" / "Raid" word with Type icons off): the letter replaces them. PvP's icon
   stays. Then, at the user's ask, **no group (elite) icon** either, nor the "Elite" word with Type icons off: the
   `+` says it. The page's "Group" chip is untouched.
7. **The thumbs drag** (the list's, then at the user's report the page's and the chain pane's too): each was a bare
   texture, which takes no mouse, so nothing handled a drag. `ns.ThumbDrag` (App/Lifecycle.lua) lays a
   mouse-enabled grip over a thumb (`F.listGrip`, `F.pageGrip`, `F.drawerGrip`; shown with it, `ns.ShowGrip`); a
   left drag moves the pane directly (no glide), the pointer's travel along the track mapped to the pane's, clamped;
   it ends any glide (`ns.StopGlide`). The grip is ApplyLevels' one exception: its parent's level + 4 (`raise`, kept
   by `ns.SetTreeLevel`), over its pane's rows and buttons and under the seams.
8. **Smooth wheel as CQT's**: a notch runs 0.2 s from where the list is to its target, easing out
   (1 - (1 - t)^3); notches during it add up into one new run (`ns.Glide`'s optional duration; the page and the
   chain keep their 0.1 s exponential glide). One OnUpdate, only while gliding; range and clamping unchanged.

Not as CQT, on purpose: CQT's fallback with no content-difficulty API (or its difficulty colours off) is a flat
gold; CQL falls back to the level's colour (`GetQuestDifficultyColor`, then `Logic.DifficultyRGB`), as before. The
level number stays the log's `info.level` (CQT prefers `info.difficultyLevel`; the same for non-scaling quests),
so the list and the page agree. CQT's colours are user settings; CQL uses their defaults. Complete means
`IsComplete` or `ReadyForTurnIn` (CQT: `IsComplete`).

## Scrolling and the first open (13 Dec 2026; the user, via the top session)
- "Smooth scrolling for all 3 panes": the page and the chain pane glide as the list does, 0.2 s eased out
  (`ns.Glide`'s default, App/Lifecycle.lua).

## Pane sizes and long titles (13 Dec 2026; the user's picks in the pane-size round, `..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md`)
- M1 (built): a ready quest's " (Complete)" is its own string after the name, always whole (as Blizzard's quest log);
  the name is cut to make room; a cut title shows its whole name and (Complete) in the game's tooltip, in its colour.

## The painted theme removed, the XP bar rebuilt (13 Dec 2026; the user, via the build-A session; screenshots of the bar and the list's left edge)
5. "The bar on the left-hand side of the quest list overlaps the outer window border": the Panel trim idea's three
   1-unit rings (black, #9a7a44, black) drawn outside the list; on its left they lay on the frame's rail. The list's
   rings leave out their left side, the page's their right (the frame's right edge, C2's seam when open); the top and
   bottom stop at that side.

## Map mode: the map is Blizzard's own (14 Dec 2026)
- Reversed 21 Dec 2026: MM3's list style choice (14 Dec: ours or Blizzard's zone bars). The user: "Can you remove
  blizzards option here? I don't want blizzards at all. It should be just ours as default." Gone with its code, art and
  setting; a saved "bz" is cleared at load. (At the chain's end with no known items, rewards show the whole chain's XP
  and first reputation: the mock's reading.)

## The list's rows, the breadcrumbs and the header's edges (14 Dec 2026)
Superseded parts: `docs/history/decisions-archive.md`, The list's rows, the breadcrumbs and the header's edges (the quest title and the chain icon: see Quest focus from the list).

## The quest page review (14 Dec 2026; memory `cql-page-review-round`, notes `cql-page-review.md`)
- The scroll bars (same day, the user's asks, from notes): the list's bar hover-only like the page's
  (`ns.HoverThumb`, `Core/Scroll.lua`); then slim, 3 wide (`L.lbar`), for the list, the chain pane and the tray's tab
  lists. Every scroll bar is slim and shows only under the pointer: it fades in softly over 0.4 s (smoothstep) and is
  gone at once when the pointer leaves (`L.barFade`).

## Quest focus from the list (15 Dec 2026)
Focus is the game's super-track. Playground "Quest focus from the list" (`CQL-session-prompts/35-quest-focus/`). The
user, word for word: "I kind of want to follow the Blizzard pattern here and be as native as possible", then "Build
Native". Built (`UI/List/RowFocus.lua`), as Blizzard's log row: the game's quest icon in the slot on every quest, the
same tracked or not, lit while focused (soft glow); its click is the game's (focus, tracking first; again stops;
shift-click untracks); the game's tick box ends the row (click tracks); the chain just before it; the row menu's
"Focus" / "Stop focusing" after Track, tracking nothing (as Blizzard's). No ctrl-click, F key or folded-zone mark.
My calls: the game's hover light on both buttons (Blizzard's have it); at the 25-quest limit the icon still focuses,
untracked, and also shows the game's red "too many" line (Blizzard's icon says nothing); the playground's focus icon
on the quest page is not built (Blizzard's page has none).
Then "Picking on a quest should also still track and untrack toggle, much like Blizzard's original" and, asked,
"Shift-click only toggles": a shift-click on a row tracks or untracks it and does nothing else (no select, no page),
as Forever's Blizzard log; it and the tick box play the game's checkbox sound.
Then (with a drawing): indent the quest rows so the icon's centre sits "exactly halfway between aligned where it is
right now and where it would be if it was to be aligned directly with the zone header": `L.quest.padL` 8 to 17.1 (the
centre from the fold button's 15.2 to 24.3, half way to a ring left-aligned with the zone's name; the title follows to
35.5). And "get rid of that divider completely ... have the number of quests ... just sit beside the zone name
comfortably on the right": the Z3 rule (line + diamond) is gone, the count 6 after the name.

## The scroll bars' gutters (17 Dec 2026; the user, via the top session: "fight me back on this")
The slim bars (3 wide, hover only) still had the old 8.67 bar's room beside them. Asked: move the chain icon and tick
box right so the spacing to the frame is even with the bar shown or hidden, the same for the chain pane's rows and
hover band, and audit every scroll area. Built (`L.lbar`, `L.thumb.w`, `L.quest.padR`; before/after in game):
- Each slim bar's right edge 2 in from its pane's edge (the list's on its area's edge, 2 short of the frame); rows and
  their bands stop 1.5 before it; its grip reaches 1.5 toward the rows (never over them), 3 outward.
- The list: the rows one width whether the list scrolls or not (the tick boxes no longer jump when it starts to).
  21 Dec 2026 (the user: "maximising on screen real estate"): the tick box column (`L.quest.padR` 5.5 to 0.5) moved to
  the rows' end, 7 from the frame (was 12), the tick just clear of the hover bar. Blizzard's list look unchanged.
- The chain pane: scrolling rows 2.5 narrower (was 8.67), the band ending 1.5 before the bar; the tray's lists' bar
  in line with the chain's. Blizzard's rewards block on a scrolling page now stops 1.5 short of the page's bar (it
  overlapped it by 0.83).
- My calls: the page ("Even 16", the bar in its margin) and the settings window (Clean Quest Tracker's numbers, its bar always shown)
  kept as they are.

## The foot's fade (21 Dec 2026)
The user: "a subtle fade at the bottom whenever there's an overflow"; then "I don't think the fade is going up enough ...
That needs to be flush with the bottom." Built: two rows high into the list's own background while rows lie below, the
rows running to 2 above the pane's foot. Top too (the user: "Yes add the top fade too"): the same, mirrored, while
rows are scrolled out above; a reveal keeps the pick clear of both. Each thins out over the last row's scroll to its
end (the user: "Thin them out").
