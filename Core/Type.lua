-- Clean Quest Log: the type scale, the one set of font sizes every text takes (the user's pick, docs/decisions.md).
-- Core/Layout.lua and the page's text specs name a role here instead of a number.
local _, ns = ...

----------------------------------------
-- The scale: six roles, their sizes and line advances (units)
----------------------------------------
-- Morpheus: `title` the quest's name on the page (QuestFont_Huge 18); `heading` page section heads and the panel's
-- title.
-- Friz: `reading` parchment text, goals and the toast (QuestFont 13); `body` anything clicked or scanned, the page's
-- second lines, and a block's own figure or head (GameFontNormal 12); `small` second lines, counts, levels, the panel's
-- text; `tag` caps keys on art (SystemFont_Tiny 9).
-- Not in the scale: chain bead digits (chainBeads.num), the drop cap, the window title, the cog menu and the tooltips.
ns.Type = {
	title = 18, heading = 14, reading = 13, body = 12, small = 10.5, tag = 9,
	adv = { title = 21, heading = 17.5, reading = 16.5, body = 15.5, small = 13.5, tag = 11 },
}
