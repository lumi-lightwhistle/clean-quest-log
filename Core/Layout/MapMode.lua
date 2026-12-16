-- Clean Quest Log: Map mode's boxes in layout units, and L.SetMapLayout, which lays the window's boxes out as Map mode
-- (Blizzard's map beside a 330 panel: the list over the page, a grip between), the window's one layout.
-- Part of ns.Layout (Core/Layout.lua). The playground: CQL-session-prompts/29-map-mode/site/mm.js (geo, panelHTML).
local _, ns = ...

local L = ns.Layout
local TY = ns.Type

----------------------------------------
-- Map mode's boxes
----------------------------------------
-- The map is Blizzard's windowed canvas, 697 x 465 (its minimizedWidth 702 and minimizedHeight 534 less the insets and
-- title band, UI/Frame/MapDock.lua: the game's own view fits the slot, so docking makes no new zoom levels; the user,
-- 16 Dec 2026), flush with the window's frame on one side, the panel 330 on the other, C1's seam between them. The map's foot is the panes' foot (sec.bot), and the band over it, from sec.top,
-- holds the breadcrumbs (World, continent, zone). `head`: both headers' height (15 Dec 2026); over C1 between them a
-- `join`: a groove `gw` wide, a pale `lip` beside it, both fading over `gf` of its height at each end (as the rewards'
-- join). `lift`: the headers' row (sec.top, head.y, its top line) rises this far, to meet the frame's top bar (in game,
-- 14 Dec). `crumb`: the crumbs' left inset (`ring`: past the book's ring when the map is on the left), Blizzard's nav
-- bar `bar` high (its buttons'), flush with the band's fill (its dressing hidden while docked: UI/Frame/MapDock.lua);
-- the bar and the filter button drawn at
-- `scale` (their 12-point text at our small, 10.5: the user's "more compact"), so every size of theirs below is
-- Blizzard's own, times `scale` in the band; `filter`: the map's filter button (`size` square), `gap` after the bar,
-- its right `r` in from the band's end, its box centred in the band's fill; its red reset badge (23 square, centred 5
-- in and 7 down from its corner) overlays the top wherever it falls (the user, 15 Dec 2026).
-- `grip`: the gold seam between the list and the page (`h`; it takes the mouse `reach` past the seam's edges: `list` up
-- into the list's foot (its rows stop 4 above the seam, so the last row loses at most 4 of its 18), `page` down into
-- the page (its text starts 13 below), `tabs` when the page's Quest | Chain strip is under it; its handle the scroll rod
-- `rod`, `h` high across the panel, an added-light copy of it at `over` hovered / held; the seam's glow `glow`
-- hovered and `held` held, the user's "Soft"); a second click within `double` s glides it back in `reset` s); the
-- list keeps at least `minList`, the page `minPage`, a drag past either yielding at most `give` under resistance and
-- settling back in `settle` s once let go; `split`: the list's share of the room (the mock's 0.4). `max`: the
-- maximise button (Blizzard's 21-unit red button), by the close box:
-- cog, lock, maximise, close, `gap` apart (14 Dec 2026), all `shift` left: the fold button under the close box clears
-- the frame's rail (15 Dec). `chain`: the quest chain over the map (UI/Frame/MapChain.lua): its drawer `w` wide; `tabs`: the page's
-- Quest | Chain strip, `h` high, labels from `x`, `gap` apart, the picked one's rule `rule` thick, `pad` past each
-- label; the map's chain button `btn` square, `in` from the map's corner (`noW`: the "No chain" one's width, its icon
-- `iconX` in, the words `gap` after). `swap`: Swap (Blizzard's way, UI/Frame/Swap.lua): the quest's page in place of the
-- list, the header's row giving way to a red `back` button (the mock's 84 x 17) where the search glass starts; then
-- the hint (the user, 14 Dec 2026): "or" `gap` after it, Blizzard's right-button mouse `glyph` square `word` after
-- that, then "the quest page" `word` after the mouse, all on the button's centre line.
L.mm = {
	map = { w = 697, h = 465 },
	panel = 330,
	head = 28.47,
	join = { gw = 1.11, lip = 0.56, gf = 0.25 },
	lift = 2.6,
	crumb = { ring = 56, pad = 6.67, bar = 30, font = 12, scale = TY.small / TY.body,
		filter = { size = 32, gap = 10, r = 5.5 } },
	grip = { h = 3.4, reach = { list = 8, page = 10, tabs = 3 }, rod = { h = 10, over = { hover = 0.22, held = 0.38 } },
		glow = 0.3, held = 0.55, minList = 90, minPage = 150, split = 0.4, double = 0.3, reset = 0.2, give = 6,
		settle = 0.14 },
	max = { w = 21, h = 21, gap = 2.67, shift = 5.2 },
	-- the drawer over the map: `edge` a bronze line on the map side and, short of the map's foot, below; `shadow`
	-- (SoftShadow) on the map side and below; flush under the header and on the footer, a `tuck` shade `h` high fading
	-- from `a` (round 2); the button: a `rim` all round, the `glyph` square (the chain panel round, 14 Dec 2026)
	chain = { w = 236, tabs = { h = 20, x = 12, gap = 12, rule = 1.25, pad = 0 }, edge = 0.8, shadow = { size = 12, a = 0.6 },
		tuck = { h = 6, a = 0.55 },
		btn = { size = 22, ["in"] = 6, noW = 78, iconX = 5, gap = 4, rim = 0.8, glyph = 15 } },
	swap = { back = { w = 84, h = 17 }, hint = { gap = 6, word = 3, glyph = 16 } },
}

L.SetHeadHeight(L.mm.head) -- both headers, the crumbs' fit and the window's height (Core/Widths.lua)

----------------------------------------
-- Map mode's looks (MM3): Blizzard's list, page and rewards block
----------------------------------------
-- The mock's px are units here (its panel is 330). `list` (UI/List/ListBz.lua), rows at L.row.h: a zone `bar`
-- (Options_ListExpand, `h` high, from `x` in, `x` short of the row's end; its caps at the atlases' aspect, `l` and `r`
-- wide), the name `textX` in; a quest's POI `poi` square `poiX` in, the title from `titleX`, the chain icon `chain`
-- square `gap` after it, "(Dungeon)" `tagGap` after, the check `check` square `checkR` from the row's end; goal lines
-- from `titleX`; the selected quest's band `band` in from each end, its edge `edge` thick. `rw` (UI/Page/
-- PageRewardsBz.lua): the "Rewards" `band`, labels (`labT` above, `labB` below, `pad` in), slots `slot` high in two
-- columns `gapX` apart, rows `gapY` apart, the name plate `plateL` after the icon, its text `textL` in; `foot` under the
-- last row; the chain's end row `endT` under a rule `endLine` thick, `endPad` under it; in the page's flow `mt` under
-- the text; pinned only while the page keeps `minPage`, the seam's fade `fade` high.
L.bz = {
	list = { bar = { h = 17, x = 1, l = 7.85, r = 18.31, textX = 7, font = ns.Type.reading }, poi = 17, poiX = 1,
		titleX = 25, chain = 9, gap = 4, tagGap = 3, check = 13, checkR = 4, font = ns.Type.body,
		goalFont = ns.Type.small, band = 1, edge = 1 },
	rw = { band = 22, bandFont = ns.Type.heading, font = ns.Type.small, labT = 6, labB = 4, pad = 8, slot = 19,
		gapX = 4, gapY = 3, plateL = 1, textL = 4, foot = 6, endT = 6, endLine = 1, endPad = 5, mt = 10,
		minPage = 130, fade = 16 },
}

----------------------------------------
-- Map mode's marks (MM4): the game's quest area and our glow on Blizzard's docked map
----------------------------------------
-- `level`: our frame's level on the map canvas when the game's own quest blob pin can't be found (its level in this
-- client, probed 14 Dec: over the art and fog, under every pin). In the canvas's own units (1002 x 668, so they zoom
-- with the art): `glow`, the soft glow's square on each spawn point of the picked and hovered quests, at most `max` a
-- draw.
L.mm.marks = { level = 2007, glow = 60, max = 400 }

-- The ping on the map (UI/Frame/MapPing.lua; the turn-in click round, 14 Dec 2026), in pin units (a frame scaled `pin` /
-- the canvas's scale x the game's pin scale, as Blizzard's MapPinPingTemplate: its size kept at any zoom): `ring`, its
-- Expand ring (50 there, grown 0.5 to 1.2; larger here: the game's read faint on a bright map), grown `from` to
-- `to` over `grow` s while it blinks twice (`blink`: its DriverAnimation's fades of `dur` s at `at`), `loops` times (the
-- user: "the ping twice at max ... not too overdone"), every time x `pace` (16 Dec, the user: it comes and goes too
-- quickly to see; about 2.1 s); `glow`, the game's POI glow under the NPC (two added) at `glowA`; `disc` / `mark`, the
-- game's turn-in POI where Questie draws no finisher (solid grey, unglowed, till ready); `levels`, canvas
-- levels when the game's can't be read; `wait`, a ping's wait for its map (s); `every`, how often Questie's pins
-- are looked for (s); `max`, finishers at most. `soft`, a tracker click's pulse on an in-progress quest's icons (the
-- tracker ping round, 16 Dec 2026): `str` its peak, `size` of the ring, `max` icons; the pick's glow full for `hold` s
-- (the ping's length), then eased to its rest over `settle` s.
L.mm.ping = { pin = 0.65, ring = 64, from = 0.5, to = 1.5, grow = 0.575, loops = 1, pace = 1.8,
	blink = { dur = 0.2, at = { 0, 0.45, 0.575, 0.95 } },
	glow = 64, glowA = 1, disc = 32, mark = 32, levels = { ping = 2019, glow = 2010 }, wait = 4,
	every = 0.25, max = 4, soft = { str = 0.4, size = 0.55, max = 40, hold = 2.1, settle = 0.8 } }

-- Swap's open and back (UI/Frame/SwapMotion.lua, SwapPress.lua; the user's picks, 15 Dec 2026): seconds, units, shares
-- of the time (`seam`: of progress); tint = gradient left, right, plain, white alphas (hover: ListRows'
-- rowEnter); squeezes `row`, `page`.
L.mm.swapMotion = { open = 0.2, back = 0.8, dist = 30, turnMin = 0.35, seam = 0.35, sink = 1,
	tint = { press = { 0.30, 0.06, 0.18, 0.12 }, hover = { 0.19, 0.02, 0.12, 0.07 } }, row = 0.97, page = 0.985,
	press = 0.09, holdFor = 600, give = 0.15, settle = 0.1 }

-- A saved split: a number from 0.1 to 0.9, else nil.
function L.ValidSplit(v)
	if type(v) ~= "number" or v ~= v or v < 0.1 or v > 0.9 then
		return nil
	end
	return v
end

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

-- The list's height for a split: its share of the room under the panel's header, held at the limits (a split past
-- them is held there, never reset; no number: the default). give: units past either limit allowed (the grip's
-- resistance while held, UI/Frame/MapGrip.lua).
function L.SplitHeight(split, room, give)
	local G = L.mm.grip
	if type(split) ~= "number" or split ~= split then
		split = G.split
	end
	local h = math.floor(room * split + 0.5)
	local lo, hi = L.SplitLimits(room)
	give = give or 0
	return math.max(lo - give, math.min(hi + give, h))
end

-- The list's least and most heights in the room, in whole units (the page keeps at least its least).
function L.SplitLimits(room)
	local G = L.mm.grip
	return G.minList, math.floor(room - G.minPage)
end

-- The panel's room for the list and the page: under the header to the strip's seam, less the grip.
function L.SplitRoom()
	local H = L.head
	local top = H.y + H.cap + H.line
	return (L.strip.y - L.sec.seam) - top - L.mm.grip.h
end

-- Map mode's own places on the boxes SetWidths and SetHeight have made: the map, its band, the panel's list and page.
-- swap (the quest's place, UI/Frame/Swap.lua): nil, the list over the page with the grip between; "list" or "page",
-- the one shown takes the whole box (both boxes the same; the grip's box at its foot, unshown).
local function placePanel(side, split, chainTab, swap, give)
	local S, H, M = L.sec, L.head, L.mm
	local left = side == "left"
	local panelX = left and S.xl or (S.c1 + S.seam / 2)
	local mapX = left and (S.c1 + S.seam / 2) or S.xl
	local top = H.y + H.cap + H.line
	local lh = swap and (L.SplitRoom() + M.grip.h) or L.SplitHeight(split, L.SplitRoom(), give)
	local gripY = top + lh
	local pageY = swap and top or (gripY + M.grip.h)
	local pageH = (L.strip.y - S.seam) - pageY
	local pw = M.panel
	local tabsH = chainTab and M.chain.tabs.h or 0
	L.list.x, L.list.y, L.list.w, L.list.h = panelX, top, pw, lh
	L.ls.x, L.ls.y, L.ls.w, L.ls.h = panelX, top + 4, pw - 2, lh - 8 -- the mock's inset 4 / 2 / 4 / 0
	L.row.wScroll = L.ls.w - L.thumb.w
	L.listHead.x, L.listHead.w = panelX, pw
	-- the glass: after the ring when the panel is under it, else a pad in (the mock: tabX - x = 56)
	L.listHead.tabX = panelX + (left and (base.listHead.tabX - base.listHead.x) or H.pad)
	L.page.x, L.page.y, L.page.w, L.page.h = panelX, pageY, pw, pageH
	L.ps.x, L.ps.y, L.ps.w, L.ps.h = panelX, pageY + tabsH, pw - 2, pageH - 8 - tabsH
	L.ps.contentW = L.ps.w - L.ps.padL - L.ps.padR
	L.pageHead.x, L.pageHead.w = panelX, pw
	L.strip.x, L.strip.w = panelX, pw
	L.PlaceButtons()
	local mapY = S.bot - M.map.h
	L.mmBox = {
		side = left and "left" or "right",
		map = { x = mapX, y = mapY, w = M.map.w, h = M.map.h },
		band = { x = mapX, y = S.top, w = M.map.w, h = mapY - S.top },
		grip = { x = panelX, y = gripY, w = pw, h = M.grip.h },
		tabs = chainTab and { x = panelX, y = pageY, w = pw, h = tabsH } or nil,
		panelX = panelX, room = L.SplitRoom(), list = lh, chainTab = chainTab, swap = swap,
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

-- Puts the chain pane (Layout wing) and the selection panel (tray) in a box, the panel's foot on its foot (L.TrayFoot).
function L.PlaceMapChain(box)
	L.wing.x, L.wing.y, L.wing.w, L.wing.h = box.x, box.y, box.w, box.h
	L.tray.x, L.tray.w = box.x, box.w
	L.trayFoot = box.y + box.h
end

-- Lays the boxes out as Map mode: the map in the list's slot and the panel in the page's (L.SetWidths, the window
-- ending as far past the panes as it starts before them), Map mode's height, the headers' row lifted (L.mm.lift), the
-- title bar's cog and lock moved left of the maximise button (L.mm.max), then
-- the panel stacked (side "right": the map on the left, Blizzard's; "left": mirrored; opts.swap: nil, or
-- "list" / "page" alone in the panel) and the chain's box (opts.chain: "near", "far" or "tab").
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
	L.SetWidths(left and L.mm.panel or L.mm.map.w, left and L.mm.map.w or L.mm.panel, L.DEFAULT_WIDTHS.chain,
		base.top.trim)
	L.SetHeight(L.mm.height)
	local T, lift = base.top, L.mm.lift
	L.sec.top, L.head.y, L.head.topLine = T.sec - lift, T.y - lift, T.line - lift
	local X = L.mm.max
	L.close.x = L.close.x - X.shift
	X.x = L.close.x - X.gap - X.w
	L.lock.x = X.x - X.gap - L.lock.w
	L.cog.x = L.lock.x - X.gap - L.cog.w
	placePanel(opts.side, opts.split, opts.chain == "tab", opts.swap)
	L.mmChain = opts.chain or "near"
	L.PlaceMapChain(L.MapChainBox(L.mmChain))
end

-- Re-places the panel for a new split in Map mode (the grip's drag; give: as L.SplitHeight); returns the list's height.
function L.SetSplit(split, give)
	if not L.mmBox then
		return nil
	end
	placePanel(L.mmBox.side, split, L.mmBox.chainTab, L.mmBox.swap, give)
	return L.mmBox.list
end

-- Re-places the panel for Swap's view (nil: split at `split`; "list" or "page"); true when laid out. The chain's box
-- follows at its next draw (ns.PlaceMapChain), as for a split.
function L.SetSwap(view, split)
	local B = L.mmBox
	if not B then
		return false
	end
	placePanel(B.side, split, B.chainTab, view)
	return true
end
