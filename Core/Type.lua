-- Clean Quest Log: the type scale, the one set of font sizes every text takes (the type-scale round, 13 Dec 2026, the
-- user's pick "Six": ..\CQL-session-prompts\27-type-scale\, claude.ai/artifact/CQPa5nFT7RCwikaSSu6KjJ). Before it the
-- add-on drew 14 sizes; Core/Layout.lua and the page's text specs now name a role here instead of a number.
local _, ns = ...

------------------------------------------------------------------------------------------------------------------------
-- The scale: six roles, their sizes and line advances (units)
------------------------------------------------------------------------------------------------------------------------
-- Morpheus: `title` the quest's name on the page (the game's quest title, QuestFont_Huge 18); `heading` the page's
-- section heads and the selection panel's title.
-- Friz: `reading` the parchment's text and goals (the game's QuestFont 13) and the toast; `body` everything clicked or
-- scanned (tabs, headers, list and chain rows, buttons, search, the popup), the page's second lines (chips, turn-in,
-- chain link, rewards), and a block's own figure or head (the list's number, step XP, the panel's XP and heads;
-- GameFontNormal 12); `small` second lines, counts, levels and the panel's text; `tag` caps keys and words on art (map
-- chips and beads, stack counts; SystemFont_Tiny 9).
-- Not in the scale: the chain beads' digits (Layout chainBeads.num, sized to their art) and the drop cap (it spans two
-- reading lines), the window's title, the cog menu and the tooltips (the game's own fonts).
ns.Type = {
	title = 18, heading = 14, reading = 13, body = 12, small = 10.5, tag = 9,
	adv = { title = 21, heading = 17.5, reading = 16.5, body = 15.5, small = 13.5, tag = 11 },
}
