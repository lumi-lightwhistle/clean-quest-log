# Decisions: other quests dimmed on the docked map

Questie's own map icons faded while a quest is open (`UI/Frame/MapDim.lua`, the rule `Logic.DimAlpha`), word for word.

## Other quests dimmed (17 Dec 2026)
- The user's picks (prototype https://claude.ai/artifact/AN1Ypf8wquga9FyyTT7Bac): "Map: dim other quests / Look: Dim
  others, other quests at 35% / When: while a quest is open". Not 14 Dec's "Other quests: dimmed" (our own drawing,
  removed; `map.md`): Questie's own icons, faded.
- While a quest's page is open (Map mode or Swap's page; not Back, not the list), every other quest's Questie icon on
  the docked map is at 35% (`C.mapDim`) of Questie's own alpha, the open quest's at full. Town icons (vendors,
  trainers), manual pins and the minimap are left alone.
- Where Questie's focus fade (its "follow super tracking") already dimmed an icon to its fade level, another quest
  ends at 35% overall, never fainter; the open quest's faded icons get Questie's own FadeIn, and FadeOut back when we
  restore while Questie still fades them.
- The user's OK (relayed 17 Dec) on the one exception to "Questie is read-only" (AGENTS.md "Never"): CQL may set the
  frame alpha of Questie's own world-map icons, and call their FadeIn / FadeOut, for this feature. Never their
  colours (Forever Quest Tint's tint fades with the frame), Questie's settings, focus or data. It fails safe to no
  dimming: only with Questie 12.x and its HereBeDragons layer present; on any error every icon is put back and it
  stays off for the session. Every icon is restored on Back, the list, the window's close and the map's release.
- The user, relayed 17 Dec: a setting to turn it on or off, a tick box under Map, on by default, off restoring every
  icon at once, account-wide; greyed with a hover note when Questie isn't loaded or its version can't be dimmed. Built:
  Map, Quest icons, "Dim other quests' icons" ("While a quest is open, other quests' Questie icons show faint"); greyed:
  "Needs Questie 12: other versions' icons can't be dimmed" (`dimOthers`, `ns.DimOthers`).

- Beside the map highlight (22 Dec 2026, `map-light.md`): its darkness lies under every icon, so this alone decides an
  icon's strength; both hold at once.

## What it rests on: Questie's icons (12.21, 17 Dec 2026)
- Buttons `QuestieFrame<n>` from a pool, each with `.data` (`Id`, `Type`: available, complete, monster, object, item,
  event, manual), `.miniMapIcon`, `.isManualIcon`, `.faded`. The world ones sit under one HereBeDragons pin;
  `HBDPins.EnumerateWorldMapIcons()` (`QuestieLoader:ImportModule("HBDPins")`) gives those placed on the shown map.
- Questie sets a frame's alpha only on a draw (`UpdateTexture`: 1, or 0.5 for a party member's objective), and every
  draw gives the icon a new `data` table; the pool's release clears `data`, and its reuse (`GetFrame`) sets 1. So a new `data` is the one time to
  read the alpha again.
- Its focus fade (`FadeOut` / `FadeIn`) is the texture's vertex alpha at `iconFadeLevel` (0.3), not the frame's.
  Forever Quest Tint adds child textures and hooks the colour: frame alpha fades them with the icon.
