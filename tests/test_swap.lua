-- swap (SW, the user's pick of 14 Dec 2026; CQL-session-prompts/29-map-mode/site/mm.js panelHTML, swapOpen): Map
-- mode's "Where the picked quest goes": split (the list over the page, the default, as before) or Swap, Blizzard's
-- way: the list alone; a pick (a list click, OpenQuest, the row menu, the chain's "show") puts the quest's page in its
-- place (the whole box) and a red Back button in the header's row; Back or Esc brings the list back. The setting is
-- saved and validated; /cql check passes in each view; the chain's tab and drawer still place.
local TOL = 0.01

local function open(db, sel, cdb)
	T.MockLog()
	T.FakeQuestie()
	cdb = cdb or {}
	cdb.selected = sel or 6184
	local ns = T.Load({ db = db, cdb = cdb })
	ns.Show()
	return ns
end

local rel = T.box

local rowFor = T.rowFor

-- A drawn quest row other than the selected one, and its quest.
local function otherRow(ns)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id ~= ns.S.sel then
			return row, row.data.q.id
		end
	end
end

-- The panel's content box: under the header to the strip's seam.
local function box(ns)
	local L = ns.Layout
	local top = L.head.y + L.head.cap + L.head.line
	return { x = L.mmBox.panelX, y = top, w = L.mm.panel, h = L.strip.y - L.sec.seam - top }
end

local function near(a, b, what)
	for _, k in ipairs({ "x", "y", "w", "h" }) do
		T.near(a[k], b[k], TOL, what .. " " .. k)
	end
end

-- The header's controls (glass, tabs, fold): seen or not (Swap hides their frame, F.listCtl), as one string.
local function controls(ns)
	local F = ns.F
	local out = {}
	for _, k in ipairs({ "searchBtn", "all", "ready", "fold" }) do
		out[#out + 1] = k .. "=" .. tostring(F[k]:IsVisible())
	end
	return table.concat(out, " ")
end
local SHOWN = "searchBtn=true all=true ready=true fold=true"
local HIDDEN = "searchBtn=false all=false ready=false fold=false"

local function checkPasses(ns, hidden)
	local out, fails = ns.CheckLines()
	local text = table.concat(out, "\n")
	T.eq(fails, 0, text)
	if hidden then
		T.ok(text:find(hidden .. " hidden (Swap)", 1, true), text)
	end
end

----------------------------------------
-- The setting
----------------------------------------
T.test("the setting: saved, validated at load, unknown values dropped; the choice lays it out at once", function()
	local ns = open({ mapSel = "swap" })
	T.eq(CleanQuestLogDB.mapSel, "swap")
	T.eq(ns.MapSel(), "swap")
	ns.SetMapSel("nonsense")
	T.eq(CleanQuestLogDB.mapSel, "split", "a setter saves the default for an unknown value")
	ns = open({ mapSel = "stack" })
	T.eq(CleanQuestLogDB.mapSel, nil, "an unknown value dropped at load")
	T.eq(ns.MapSel(), "split", "the default")
	local sel = T.Setting(ns, "Opening a quest").segs
	T.eq(#sel, 2, "General > Opening a quest")
	T.eq(sel[1].label:GetText(), "Under the list")
	T.eq(sel[2].label:GetText(), "In its place")
	T.ok(sel[1].fill:IsShown(), "split by default")
	sel[2]:Click()
	T.eq(CleanQuestLogDB.mapSel, "swap")
	T.ok(sel[2].fill:IsShown() and not sel[1].fill:IsShown(), "In its place picked")
	T.eq(ns.F.page:IsShown(), false, "laid out at once: the list alone")
	near(rel(ns, ns.F.list), box(ns), "the list")
end)

----------------------------------------
-- Split: as before
----------------------------------------
T.test("split (the default): the list over the page, the grip between, no Back button; a click only selects", function()
	local ns = open()
	local F, L = ns.F, ns.Layout
	T.eq(ns.SwapView(), nil)
	T.ok(F.list:IsShown() and F.page:IsShown() and F.mmGrip:IsShown())
	T.eq(F.swapBack, nil, "the Back button is never built in split")
	T.near(L.page.y, L.mmBox.grip.y + L.mm.grip.h, TOL, "the page under the grip")
	T.near(L.list.h, L.SplitHeight(ns.MapSplit(), L.SplitRoom()), TOL)
	T.eq(controls(ns), SHOWN)
	rowFor(ns, 6804):Click()
	T.eq(ns.S.sel, 6804)
	T.eq(ns.S.swapOpen, nil, "no swap state in split")
	T.ok(F.list:IsShown() and F.page:IsShown())
	checkPasses(ns)
end)

----------------------------------------
-- Swap
----------------------------------------
T.test("swap: the list takes the whole box; a click puts the quest's page there with Back in the header's row", function()
	local ns = open({ mapSel = "swap" })
	local F, L = ns.F, ns.Layout
	local B = box(ns)
	T.eq(ns.SwapView(), "list")
	T.ok(F.list:IsShown())
	T.eq(F.page:IsShown(), false)
	T.eq(F.mmGrip:IsShown(), false, "no grip")
	near(rel(ns, F.list), B, "the list")
	T.near(L.ls.h, B.h - 8, TOL, "its rows' area")
	T.eq(controls(ns), SHOWN)
	checkPasses(ns, "page")
	ns.MoveSelection(1)
	T.eq(ns.SwapView(), "list", "Up / Down move the selection in the list; only a pick opens")
	-- a click: the page in the list's place
	local row, id = otherRow(ns)
	row:Click()
	T.eq(ns.S.sel, id)
	T.eq(ns.SwapView(), "page")
	T.ok(F.page:IsShown())
	T.eq(F.list:IsShown(), false)
	T.eq(F.mmGrip:IsShown(), false)
	near(rel(ns, F.page), B, "the page")
	T.near(L.ps.y, B.y, TOL, "its text from the top")
	T.ok(ns.F.pageBlocks.title:GetText():find(ns.M.byId[id].title, 1, true), "the picked quest drawn")
	local back = F.swapBack
	T.ok(back and back:IsShown(), "Back")
	T.eq(back:GetParent(), F.listHead, "in the header's row")
	local b = rel(ns, back)
	T.near(b.x, L.listHead.tabX, TOL, "where the glass starts")
	T.near(b.w, L.mm.swap.back.w, TOL)
	T.near(b.h, L.mm.swap.back.h, TOL)
	T.near(b.y + b.h / 2, L.head.y + L.head.cap / 2, TOL, "centred in the header's cap")
	T.eq(controls(ns), HIDDEN, "the glass, tabs and fold give way")
	T.ok(F.listHead:IsShown(), "the header's fill and line stay")
	checkPasses(ns, "list")
	-- Back: the list again
	back:Click()
	T.eq(ns.SwapView(), "list")
	T.ok(F.list:IsShown())
	T.eq(F.page:IsShown(), false)
	T.eq(back:IsShown(), false)
	near(rel(ns, F.list), B, "the list, full height")
	T.eq(controls(ns), SHOWN)
	T.eq(ns.S.sel, id, "the selection kept")
	checkPasses(ns, "page")
end)

T.test("swap: OpenQuest and the row menu open the page; Esc shuts the whole window from the page", function()
	local ns = open({ mapSel = "swap" })
	local F = ns.F
	ns.Hide()
	T.eq(ns.OpenQuest(6805), true)
	T.ok(ns.frame:IsShown())
	T.eq(ns.SwapView(), "page", "a tracker's request opens the quest's page")
	T.eq(ns.S.sel, 6805)
	T.ok(F.page:IsShown() and not F.list:IsShown())
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "one Esc: the whole window, from the page")
	-- the row menu's Show on map opens the page too
	ns.Show()
	T.eq(ns.SwapView(), "page", "reopened where it was, as after the X")
	ns.SwapBack()
	local items = {}
	MenuUtil = { CreateContextMenu = function(owner, gen)
		local root = {}
		function root:CreateTitle() end
		function root:CreateDivider() end
		function root:CreateButton(t, fn)
			items[t] = fn
			return { SetEnabled = function() end }
		end
		gen(owner, root)
	end }
	WOW.RunScript(rowFor(ns, 6804), "OnClick", "RightButton")
	T.eq(ns.SwapView(), "list", "opening the menu picks nothing")
	items["Show on map"]()
	T.eq(ns.S.sel, 6804)
	T.eq(ns.SwapView(), "page")
	MenuUtil = nil
end)

T.test("swap: a right-click on the quest's side goes Back; the map keeps Blizzard's; the Back tip says so", function()
	local ns = open({ mapSel = "swap" })
	local F = ns.F
	local function rightUp(f, over, button)
		WOW.mouseOver[f] = over
		WOW.RunScript(f, "OnMouseUp", button or "RightButton")
		WOW.mouseOver[f] = nil
	end
	local function reopen()
		otherRow(ns):Click()
		T.eq(ns.SwapView(), "page")
	end
	reopen()
	for _, key in ipairs({ "page", "pageStrip", "listHead" }) do
		rightUp(F[key], true, "LeftButton")
		T.eq(ns.SwapView(), "page", key .. ": a left-click stays")
		rightUp(F[key], false)
		T.eq(ns.SwapView(), "page", key .. ": let go off it, stays")
		rightUp(F[key], true)
		T.eq(ns.SwapView(), "list", key .. ": a right-click goes back")
		T.ok(F.list:IsShown() and not F.page:IsShown(), key)
		reopen()
	end
	rightUp(F.mmMap, true)
	T.eq(ns.SwapView(), "page", "the map's host: not ours to take (Blizzard's right-click zooms out there)")
	-- the Back button's tooltip
	WOW.RunScript(F.swapBack, "OnEnter")
	local lines = WOW.tooltip.lines
	T.eq(lines[1].text, "Back to the list")
	T.eq(lines[2].text, "Or right-click the quest page")
	WOW.RunScript(F.swapBack, "OnLeave")
	-- in split a right-click does nothing
	ns.SetMapSel("split")
	rightUp(F.page, true)
	T.eq(ns.SwapView(), nil)
	T.ok(F.list:IsShown() and F.page:IsShown())
end)

T.test("swap: a right-click anywhere on the quest's side goes Back, its children too; each keeps its left click", function()
	local ns = open({ mapSel = "swap" })
	local F = ns.F
	local function rightUp(f, over)
		WOW.mouseOver[f] = over
		WOW.RunScript(f, "OnMouseDown", "RightButton")
		WOW.RunScript(f, "OnMouseUp", "RightButton")
		WOW.mouseOver[f] = nil
	end
	ns.PickQuest(6184)
	T.eq(ns.SwapView(), "page")
	local B = F.pageBlocks
	local kids = { turnin = B.metaBtn, chain = B.link, abandon = F.abandon, track = F.track, share = F.share }
	for _, key in ipairs({ "inks", "rwIcons", "medals" }) do -- the rewards' makers (the stub's quest has none)
		local b = ns.PageKit.MAKE[key](F.pageContent)
		b:EnableMouse(true) -- a medallion takes the mouse with a tooltip (reputation)
		kids[key] = b
	end
	local n = 0
	for what, f in pairs(kids) do
		n = n + 1
		ns.PickQuest(6184)
		rightUp(f, false)
		T.eq(ns.SwapView(), "page", what .. ": let go off it, stays")
		rightUp(f, true)
		T.eq(ns.SwapView(), "list", what .. ": a right-click on it goes Back")
	end
	T.eq(n, 8, "the links, the strip's buttons and the rewards")
	-- let go a little off a small child, still on the page: Back all the same
	ns.PickQuest(6184)
	WOW.RunScript(B.link, "OnMouseDown", "RightButton")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(B.link, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapView(), "list", "released on the page beside the line: Back")
	-- the page's scroll grip and the Quest | Chain tabs (the chain on the page's tabs)
	local tab = select(1, F.mmTabs:GetChildren())
	T.ok(F.pageGrip and tab, "the grip and a tab")
	for what, f in pairs({ grip = F.pageGrip, tab = tab }) do
		ns.PickQuest(6184)
		rightUp(f, true)
		T.eq(ns.SwapView(), "list", what .. ": a right-click on it goes Back")
	end
	-- a strip button's press shows only for its own (left) button
	ns.PickQuest(6184)
	WOW.RunScript(F.abandon, "OnMouseDown", "RightButton")
	T.ok(not F.abandon.pressed, "a right press doesn't press Abandon")
	WOW.RunScript(F.abandon, "OnMouseDown", "LeftButton")
	T.eq(F.abandon.pressed, true)
	WOW.RunScript(F.abandon, "OnMouseUp", "LeftButton")
	WOW.RunScript(F.swapBack, "OnMouseDown", "RightButton")
	T.eq(F.swapBack.pressed, true, "Back's press shows for both")
	WOW.RunScript(F.swapBack, "OnMouseUp", "RightButton")
	-- the turn-in line's left click still shows the NPC (and stays on the page)
	B.metaBtn:Click()
	T.eq(ns.SwapView(), "page", "a left click on the turn-in line stays on the page")
end)

T.test("swap: Back shuts the chain's drawer (saved), by the button or a right-click; Esc keeps it; the tab goes back to Quest", function()
	local ns = open({ mapSel = "swap" }, 6184, { drawerWant = true })
	local F = ns.F
	ns.PickQuest(6184)
	T.ok(ns.DrawerIsOpen(), "the drawer with the page")
	T.ok(F.pageBlocks.link.open, "the chain line reads open")
	F.swapBack:Click()
	T.eq(ns.SwapView(), "list")
	T.eq(ns.DrawerIsOpen(), false, "Back: the drawer shut with the page")
	T.eq(ns.cdb.drawerWant, false, "and saved, as the turn-in click")
	ns.PickQuest(6184)
	T.eq(ns.DrawerIsOpen(), false, "the next page opens without it")
	F.pageBlocks.link:Click()
	T.ok(ns.DrawerIsOpen(), "the chain line opens it")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapView(), "list")
	T.eq(ns.DrawerIsOpen(), false, "a right-click Back shuts it too")
	-- Esc: the whole window; reopened, the page and its drawer as left
	ns.PickQuest(6184)
	F.pageBlocks.link:Click()
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false)
	ns.Show()
	T.eq(ns.SwapView(), "page", "Esc isn't Back")
	T.ok(ns.DrawerIsOpen(), "the drawer as left")
	-- the Chain tab: Back puts the page back on Quest
	ns = open({ mapSel = "swap", mapChain = "tab" })
	ns.ShowChain()
	T.eq(ns.S.mmTab, "chain")
	ns.F.swapBack:Click()
	T.eq(ns.S.mmTab, "quest", "the next page opens on its Quest tab")
	ns.PickQuest(6184)
	T.eq(ns.DrawerIsOpen(), false)
end)

T.test("swap: the hint after Back, 'or' and Blizzard's right-button mouse, on Back's centre line; none without the atlas", function()
	local ns = open({ mapSel = "swap" })
	local F, L = ns.F, ns.Layout
	local Wh = L.mm.swap.hint
	otherRow(ns):Click()
	local back, word, mouse = F.swapBack, F.swapOr, F.swapMouse
	T.ok(word and mouse, "built with Back")
	T.eq(word:GetText(), "or")
	T.eq(mouse:GetAtlas(), "newplayertutorial-icon-mouse-rightbutton")
	T.eq(word:GetParent(), back, "regions of the button: shown and hidden with it")
	T.eq(mouse:GetParent(), back)
	local b, w, m = rel(ns, back), rel(ns, word), rel(ns, mouse)
	T.near(w.x, b.x + b.w + Wh.gap, TOL, "'or' a gap after Back")
	T.near(m.x, w.x + w.w + Wh.word, TOL, "the mouse after 'or'")
	T.near(m.w, Wh.glyph, TOL)
	T.near(m.h, Wh.glyph, TOL)
	local mid = b.y + b.h / 2
	T.near(w.y + w.h / 2, mid, TOL, "'or' on Back's centre line")
	T.near(m.y + m.h / 2, mid, TOL, "the mouse on Back's centre line")
	local where = F.swapWhere
	T.eq(where:GetText(), "the quest page")
	T.eq(where:GetParent(), back)
	local p = rel(ns, where)
	T.near(p.x, m.x + m.w + Wh.word, TOL, "'the quest page' after the mouse")
	T.near(p.y + p.h / 2, mid, TOL, "on Back's centre line")
	T.ok(p.x + p.w < L.mmBox.panelX + L.mm.panel, "inside the panel's width")
	back:Click()
	T.eq(back:IsShown(), false, "gone with Back on the list")
	-- no atlas: no hint, Back as before
	WOW.missingAtlas["newplayertutorial-icon-mouse-rightbutton"] = true
	ns = open({ mapSel = "swap" })
	otherRow(ns):Click()
	T.ok(ns.F.swapBack:IsShown())
	T.eq(ns.F.swapOr, nil, "no 'or' without the mouse")
	T.eq(ns.F.swapMouse, nil)
	T.eq(ns.F.swapWhere, nil)
	WOW.missingAtlas["newplayertutorial-icon-mouse-rightbutton"] = nil
end)

T.test("switching back to split restores the list over the page, the grip and the header", function()
	local ns = open({ mapSel = "swap" })
	local F, L = ns.F, ns.Layout
	rowFor(ns, 6804):Click()
	T.eq(ns.SwapView(), "page")
	ns.SetMapSel("split")
	T.eq(ns.SwapView(), nil)
	T.ok(F.list:IsShown() and F.page:IsShown() and F.mmGrip:IsShown())
	T.eq(F.swapBack:IsShown(), false)
	T.eq(controls(ns), SHOWN)
	T.near(L.list.h, L.SplitHeight(ns.MapSplit(), L.SplitRoom()), TOL, "the split as saved")
	T.near(rel(ns, F.page).y, L.mmBox.grip.y + L.mm.grip.h, TOL)
	checkPasses(ns)
	rowFor(ns, 6805):Click()
	T.ok(F.list:IsShown() and F.page:IsShown(), "a click in split only selects")
end)

----------------------------------------
-- The chain
----------------------------------------
T.test("the chain: its tab over the full-height page (none while the list shows); the drawer over the map", function()
	local ns = open({ mapSel = "swap", mapChain = "tab" })
	local F, L = ns.F, ns.Layout
	local B = box(ns)
	T.eq(F.mmTabs:IsShown(), false, "no Quest | Chain tabs over the list")
	T.eq(ns.DrawerIsOpen(), false)
	ns.ShowChain() -- the page's chain line, the row menu's "Show quest chain"
	T.eq(ns.SwapView(), "page", "the chain's show opens the page")
	T.ok(ns.DrawerIsOpen())
	T.ok(F.mmTabs:IsShown())
	T.near(rel(ns, F.mmTabs).y, B.y, TOL, "the tabs at the panel's top")
	local body = rel(ns, F.drawerBody)
	T.near(body.y, B.y + L.mm.chain.tabs.h, TOL, "the chain under them")
	T.near(body.x, B.x, TOL)
	local t = rel(ns, F.tray)
	T.near(t.y + t.h, B.y + B.h, TOL, "to the page's foot")
	F.swapBack:Click()
	T.eq(ns.DrawerIsOpen(), false, "Back: the list, the chain with the page")
	T.eq(F.mmTabs:IsShown(), false)
	-- the drawer by the list, over the map, in both views
	ns = open({ mapSel = "swap" }, 6184, { drawerWant = true })
	F, L = ns.F, ns.Layout
	local m = L.mmBox.map
	T.ok(ns.DrawerIsOpen(), "the drawer with the list")
	T.near(rel(ns, F.drawerBody).x, m.x + m.w - L.mm.chain.w, TOL)
	otherRow(ns):Click()
	T.eq(ns.SwapView(), "page")
	T.ok(ns.DrawerIsOpen(), "and with the page")
	T.near(rel(ns, F.drawerBody).x, m.x + m.w - L.mm.chain.w, TOL, "at the map's near edge")
	T.eq(F.drawer:GetParent(), F.mmOver)
end)
