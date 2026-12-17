-- Clean Quest Log: the type scale, the one set of font sizes every text takes (the user's pick, docs/decisions.md).
-- Core/Layout.lua and the page's text specs name a role here instead of a number.
local _, ns = ...

----------------------------------------
-- The scale: six roles, their sizes and line advances (units)
----------------------------------------
-- Morpheus: `title` the page's quest title (Blizzard's QuestTitleFont 18: the user, 14 Dec 2026, after a day in Friz
-- at `heading`); `heading` the panel's title.
-- Friz: `reading` parchment text, goals and the toast (QuestFont 13); `body` anything clicked or scanned, the page's
-- second lines, and a block's own figure or head (GameFontNormal 12); `small` second lines, counts, levels, the panel's
-- text; `tag` caps keys on art (SystemFont_Tiny 9).
-- Not in the scale: chain bead digits (chainBeads.num), the drop cap, the window title, the settings window and the tooltips.
ns.Type = {
	title = 18, heading = 14, reading = 13, body = 12, small = 10.5, tag = 9,
	adv = { title = 21, heading = 17.5, reading = 16.5, body = 15.5, small = 13.5, tag = 11 },
}
