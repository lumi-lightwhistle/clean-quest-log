-- Clean Quest Log: Map mode's boxes in layout units, and L.SetMapLayout, which lays the window's boxes out as Map mode
-- (Blizzard's map beside a 330 panel: the list, or the picked quest's page in its place), the window's one layout.
-- Part of ns.Layout (Core/Layout.lua). The playground: CQL-session-prompts/29-map-mode/site/mm.js (geo, panelHTML).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type
local px = ns.Px

----------------------------------------
-- Map mode's boxes
----------------------------------------
-- The map is Blizzard's windowed canvas, 697 x 465 (its minimizedWidth 702 and minimizedHeight 534 less the insets and
-- title band, UI/Frame/MapDock.lua: the game's own view fits the slot, so docking makes no new zoom levels; the user,
-- 16 Dec 2026), flush with the window's frame on one side, the panel 330 on the other, C1's seam between them. The map's foot is the panes' foot (sec.bot), and the band over it, from sec.top,
-- holds the breadcrumbs (World, continent, zone). `head`: both headers' height (15 Dec 2026); over C1 between them a
-- `join`: a groove `gw` wide, a pale `lip` beside it, both fading over `gf` of its height at each end (as the rewards'
-- join). `lift`: the headers' row (sec.top, head.y, its top line) rises this far, to meet the frame's top bar (in game,
-- 14 Dec). `crumb`: the left inset of Blizzard's nav bar (`ring`: past the book's ring when the map is on the left), `bar`
-- high (its buttons'), clear over our path (L.mm.path); the bar and the filter button at `scale` (their 12-point text at
-- our small, 10.5: the user's "more compact"), so every size of theirs below is Blizzard's own, times `scale` in the
-- band; `filter`: the map's filter button (`size` square), `gap` after the bar,
-- its right `r` in from the band's end, its box centred in the band's fill; its red reset badge (23 square, centred 5
-- in and 7 down from its corner) overlays the top wherever it falls (the user, 15 Dec 2026).
-- `max`: the maximise button, by the close box and as big; `glyph`: its icon:
-- cog, lock, maximise, close, `gap` apart (14 Dec 2026), all `shift` left: the fold button under the close box clears
-- the frame's rail (15 Dec). `chain`: the quest chain over the map (UI/Frame/MapChain.lua): its drawer `w` wide; `tabs`: the page's
-- Quest | Chain strip, `h` high, labels from `x`, `gap` apart, the picked one's rule `rule` thick, `pad` past each
-- label. `swap`: Swap (Blizzard's way, UI/Frame/Swap.lua): the quest's page in place of the
-- list, the header's row giving way to a red `back` button (the mock's 84 x 17) where the search glass starts; then
-- the hint (the user, 14 Dec 2026): "or" `gap` after it, Blizzard's right-button mouse `glyph` square `word` after
-- that, on the button's centre line ("the quest page" after it went 17 Dec 2026); `auto`: the Auto-open chains tick box
-- (UI/Frame/SwapBar.lua), the game's tick box art (`box` square, its tick `tick`), its label `gap` after, the pair's right
-- edge on the fold button's; `tip`: the first-time help tip under the mouse, Blizzard's HelpTip sizes (`w` wide, text
-- `text` wide from `textX`, `pad` added to the text's height; its arrow `arrowW` x `arrowH`, `overlap` into the box,
-- `drop` below the mouse; `inset` from the panel's sides at least; its yellow x `close` square, `closeIn` in).
-- `hide`: the quest list's hide arrow (round 40, the user's picks 21 Dec 2026; UI/Frame/Mode.lua) in the map's foot
-- corner by the panel: Blizzard's spellbook page arrow `size` square (drawn so the arrow itself is 21, the red buttons'
-- size: in game the art fills 70 % of its square), its centre `x` in from the map's side edge and `y` up from its foot; under it Blizzard's map corner
-- shadow (MapCornerShadow-Right, `shadow` its size when the client gives none) in the corner, as Blizzard's own
-- side-panel toggle has it.
-- `rest`: the slot while the game's map isn't in it (combat, shut; UI/Frame/MapPlace.lua, the user 21 Dec 2026): the
-- zone's art greyed to `dim`, the note on a plate of the map's ground at `a`, `padX` / `padY` round its text.
L.mm = {
	map = { w = 697, h = 465 },
	panel = 330,
	head = 28.47,
	join = { gw = 1.11, lip = 0.56, gf = 0.25 },
	lift = 2.6,
	crumb = { ring = 56, pad = 6.67, bar = 30, scale = TY.small / TY.body,
		filter = { size = 32, gap = 10, r = 5.5 } },
	max = { w = px(30), h = px(30), glyph = px(18), gap = px(6), shift = 5.2 },
	-- the drawer over the map: `edge` a bronze line on the map side and, short of the map's foot, below; `shadow`
	-- (SoftShadow) on the map side and below; flush under the header and on the footer, a `tuck` shade `h` high fading
	-- from `a` (round 2) (the chain panel round, 14 Dec 2026)
	chain = { w = 236, tabs = { h = 20, x = 12, gap = 12, rule = 1.25, pad = 0 }, edge = 1.33, shadow = { size = 12, a = 0.6 },
		tuck = { h = 6, a = 0.55 } },
	swap = { back = { w = 84, h = 17 }, hint = { gap = 6, word = 3, glyph = 16 }, auto = { gap = px(7.4) }, drop = px(2),
		tip = { w = 226, text = 190, textX = 15, pad = 31, arrowW = 53, arrowH = 21, overlap = 3, drop = 1, inset = 3,
		close = 18, closeIn = 2 } },
	hide = { size = 30, x = 12.5, y = 12.06, shadow = { w = 43.9, h = 40.6 } },
	rest = { dim = 0.4, a = 0.8, padX = 16, padY = 9 },
}

L.SetHeadHeight(L.mm.head) -- both headers, the crumbs' fit and the window's height (Core/Widths.lua)

-- The party pill (round 43-party-count, 17 Dec 2026; UI/Frame/PartyPill.lua): Clean Quest Tracker's, as high as the tick box
-- beside it (the user, 23 Dec 2026: "smaller ... to fit the row") and as narrow as it reads (round 49, the user's pick "68"): the
-- air at its `left`, the person (`icon` its art's square, `ink` of it drawn), `gap`, the number's room (`num` of its size, the
-- widest digit's ink), the air at its `right`. off: how far each digit's ink lies off its letter box's middle, of its size (Friz
-- Quadrata): put right, so 1 to 5 stand on one middle. Its round ends `cap` of its height (the texture's 9 of 32), its fill and
-- edge at `fill` / `edge` strength.
L.party = { h = L.quest.box.w, left = px(7), gap = px(5), right = px(6.4), icon = 10.5, ink = 0.75, font = TY.small, num = 0.6025,
	off = { 0.022, -0.005, 0.008, 0.006, 0 }, cap = 9 / 32, fill = 0.18, edge = 0.6 }

----------------------------------------
-- Where Map mode puts things
----------------------------------------
-- The boxes Map mode rewrites from Core/Layout's own (the mock's), kept the first time.
local OWN = { "list", "ls", "row", "listHead", "page", "ps", "pageHead", "strip" }
local base -- Core/Layout's own boxes for OWN, before the first lay-out (where each part sits inside its box)

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = type(v) == "table" and copy(v) or v
	end
	return c
end

-- Map mode's own places on the boxes SetWidths and SetHeight have made: the map, its band, the panel's list and page.
-- swap (the quest's place, UI/Frame/Swap.lua): "list" or "page", the one shown; both in the panel under the header
-- (since 17 Dec 2026 a quest always opens in the list's place: "Under the list" went), the list down to the footer and
-- the page down to its button bar, which shows with it only (round 39, 21 Dec 2026: no buttons with no quest open).
local function placePanel(side, chainTab, swap)
	local S, H, M = L.sec, L.head, L.mm
	local left = side == "left"
	local panelX = left and S.xl or (S.c1 + S.seam / 2)
	local mapX = left and (S.c1 + S.seam / 2) or S.xl
	local top = H.y + H.cap + H.line
	local lh = S.bot - top -- the list's height; the page's ends at the bar
	local ph = L.strip.y - top
	local pw = M.panel
	local tabsH = chainTab and M.chain.tabs.h or 0
	L.list.x, L.list.y, L.list.w, L.list.h = panelX, top, pw, lh
	L.ls.x, L.ls.y, L.ls.w, L.ls.h = panelX, top, pw, lh - 2 -- inset 2 at its foot: the foot's fade ends flush
	L.row.wScroll = L.ls.w - L.thumb.w
	L.listHead.x, L.listHead.w = panelX, pw
	-- the glass: after the ring when the panel is under it, else a pad in (the mock: tabX - x = 56)
	L.listHead.tabX = panelX + (left and (base.listHead.tabX - base.listHead.x) or H.pad)
	L.page.x, L.page.y, L.page.w, L.page.h = panelX, top, pw, ph
	L.ps.x, L.ps.y, L.ps.w, L.ps.h = panelX, top + tabsH, pw - 2, ph - 8 - tabsH
	L.ps.contentW = L.ps.w - L.ps.padL - L.ps.padR
	L.pageHead.x, L.pageHead.w = panelX, pw
	L.strip.x, L.strip.w = panelX, pw
	L.PlaceButtons()
	local mapY = S.bot - M.map.h
	L.mmBox = {
		side = left and "left" or "right",
		map = { x = mapX, y = mapY, w = M.map.w, h = M.map.h },
		band = { x = mapX, y = S.top, w = M.map.w, h = mapY - S.top },
		tabs = chainTab and { x = panelX, y = top, w = pw, h = tabsH } or nil,
		panelX = panelX, list = lh, chainTab = chainTab, swap = swap,
	}
end

----------------------------------------
-- Map mode's quest chain box (UI/Frame/MapChain.lua)
----------------------------------------
-- The chain's box for a place ("near": a drawer at the map's edge by the panel, "far": at its other edge, "tab": the
-- page under its tabs), `h` high at most (a drawer is as tall as its content, never past the map).
function L.MapChainBox(place, h)
	local B = L.mmBox
	if place == "tab" then
		local t = B.tabs
		local y = t.y + t.h
		return { x = t.x, y = y, w = t.w, h = L.page.y + L.page.h - y }
	end
	local m, w = B.map, L.mm.chain.w
	local right = (B.side == "right") == (place ~= "far") -- the drawer on the map's right edge
	return { x = right and (m.x + m.w - w) or m.x, y = m.y, w = w, h = math.min(m.h, h or m.h) }
end

-- Puts the chain pane (Layout wing) in a box.
function L.PlaceMapChain(box)
	L.wing.x, L.wing.y, L.wing.w, L.wing.h = box.x, box.y, box.w, box.h
end

-- Lays the boxes out as Map mode: the map in the list's slot and the panel in the page's (L.SetWidths, the window
-- ending as far past the panes as it starts before them), Map mode's height, the headers' row lifted (L.mm.lift), the
-- title bar's cog and lock moved left of the maximise button (L.mm.max), then
-- the panel (side "right": the map on the left, Blizzard's; "left": mirrored; opts.swap: "list" or "page", alone in
-- the panel) and the chain's box (opts.chain: "near", "far" or "tab"). opts.hidden: the quest list hidden (round 40,
-- 21 Dec 2026): the panel and C1's seam go and the window is the map's own width, the frame flush with it both sides;
-- the panel's boxes stay laid out (past the window's edge, not shown) for its return. The XP bar follows the width, its
-- dividers a twentieth of the full bar apart either way (L.xpf.step: the user's "Same spacing", fewer when narrow).
function L.SetMapLayout(opts)
	opts = opts or {}
	if not base then
		base = {}
		for _, key in ipairs(OWN) do
			base[key] = copy(L[key])
		end
		-- the headers' row, and the mock's C2 past its page's edge (the window's right edge follows C2)
		base.top = { sec = L.sec.top, y = L.head.y, line = L.head.topLine, trim = L.sec.c2 - L.sec.xr }
	end
	local left = opts.side == "left"
	local function widths(panel)
		L.SetWidths(left and panel or L.mm.map.w, left and L.mm.map.w or panel, L.DEFAULT_WIDTHS.chain, base.top.trim)
	end
	widths(L.mm.panel)
	L.xpf.step = L.xpf.fill.bw / L.xpf.segs
	if opts.hidden then
		widths(-L.sec.seam) -- the panel and its seam's share gone: the map's edge on the window's
	end
	L.SetHeight(L.mm.height)
	local T, lift = base.top, L.mm.lift
	L.sec.top, L.head.y, L.head.topLine = T.sec - lift, T.y - lift, T.line - lift
	local X = L.mm.max
	L.close.x = L.close.x - X.shift
	X.x = L.close.x - X.gap - X.w
	L.lock.x = X.x - X.gap - L.lock.w
	L.cog.x = L.lock.x - X.gap - L.cog.w
	placePanel(opts.side, opts.chain == "tab", opts.swap or "list")
	L.mmBox.hidden = opts.hidden and true or false
	L.mmBox.hide = L.MapHideBox()
	L.mmChain = opts.chain or "near"
	L.PlaceMapChain(L.MapChainBox(L.mmChain))
end

-- Re-places the panel for Swap's view ("list" or "page"); true when laid out. The chain's box follows at its next
-- draw (ns.PlaceMapChain).
function L.SetSwap(view)
	local B = L.mmBox
	if not B then
		return false
	end
	placePanel(B.side, B.chainTab, view)
	L.mmBox.hidden, L.mmBox.hide = B.hidden, B.hide
	return true
end

-- The hide arrow's box (L.mm.hide) in the map's foot corner on the panel's side, and the corner's shadow's.
function L.MapHideBox()
	local B, H = L.mmBox, L.mm.hide
	local m, right = B.map, B.side == "right"
	local cx = right and (m.x + m.w - H.x) or (m.x + H.x)
	local cy = m.y + m.h - H.y
	return { x = cx - H.size / 2, y = cy - H.size / 2, w = H.size, h = H.size, right = right,
		corner = { x = right and (m.x + m.w) or m.x, y = m.y + m.h } }
end
