# Changelog

## Unreleased

Changed:

- The window no longer has a drop shadow, and its Drop shadow switch is gone from the cog menu.

Faster:

- Redrawing the window no longer builds new colour tables for the stone's warm and shade tints each time.
- The once-a-second check for quest log changes reuses one table instead of building a new one every second.

## 0.1.0 (2026-12-09)

The first version.

- The quest log window: the quest list with zones and search, the parchment page, the XP bar, the buttons and the
  abandon question.
- The quest chain drawer, turn-in places and Show on map, from Questie.
- Read aloud through Spoken.
- 20 touches to switch on and off from the cog menu.
- Clean Quest Tracker can open a quest in this window.
