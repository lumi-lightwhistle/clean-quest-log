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

local function rel(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t, w = r - l, h = t - b }
end

local function rowFor(ns, id)
	for _, row in ipairs(ns.F.rows) do
		if row:IsShown() and row.data and row.data.kind == "quest" and row.data.q.id == id then
			return row
		end
	end
end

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

-- The header's controls (glass, tabs, fold): shown or not, as one string.
local function controls(ns)
	local F = ns.F
	local out = {}
	for _, k in ipairs({ "searchBtn", "all", "ready", "fold" }) do
		out[#out + 1] = k .. "=" .. tostring(F[k]:IsShown())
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
T.test("the setting: saved, validated at load, unknown values dropped; the cog's radios shut the menu", function()
	local ns = open({ mapSel = "swap" })
	T.eq(CleanQuestLogDB.mapSel, "swap")
	T.eq(ns.MapSel(), "swap")
	ns.SetMapSel("nonsense")
	T.eq(CleanQuestLogDB.mapSel, "split", "a setter saves the default for an unknown value")
	ns = open({ mapSel = "stack" })
	T.eq(CleanQuestLogDB.mapSel, nil, "an unknown value dropped at load")
	T.eq(ns.MapSel(), "split", "the default")
	local items = {}
	local function root(list)
		local r = {}
		function r:CreateTitle(t)
			list[#list + 1] = { kind = "t", text = t }
		end
		function r:CreateDivider() end
		function r:CreateCheckbox() end
		function r:CreateButton(t)
			local sub = {}
			list[#list + 1] = { kind = "b", text = t, items = sub }
			return root(sub)
		end
		function r:CreateRadio(t, isSel, setSel)
			list[#list + 1] = { kind = "r", text = t, isSel = isSel, setSel = setSel }
			return { SetEnabled = function() end }
		end
		return r
	end
	MenuResponse = { Refresh = 2, CloseAll = 4 }
	MenuUtil = { CreateContextMenu = function(owner, gen)
		gen(owner, root(items))
	end }
	ns.F.cog:GetScript("OnClick")(ns.F.cog)
	local function find(list, text)
		for _, it in ipairs(list) do
			if it.text == text then
				return it
			end
		end
	end
	local sel = find(find(items, "Map mode options").items, "Where the picked quest goes")
	T.ok(sel, "the submenu")
	T.eq(#sel.items, 2)
	T.eq(sel.items[1].text, "Split panel: list over the quest")
	T.eq(sel.items[2].text, "Swap (Blizzard): the quest replaces the list")
	T.ok(sel.items[1].isSel(), "split by default")
	T.eq(sel.items[2].setSel(), MenuResponse.CloseAll, "it re-lays the panel out: the menu shuts")
	T.eq(CleanQuestLogDB.mapSel, "swap")
	T.eq(ns.F.page:IsShown(), false, "laid out at once: the list alone")
	near(rel(ns, ns.F.list), box(ns), "the list")
	MenuUtil, MenuResponse = nil, nil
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

T.test("swap: OpenQuest and the row menu open the page; Esc goes back first, then shuts the window", function()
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
	T.ok(ns.frame:IsShown(), "1: back to the list, the window stays")
	T.eq(ns.SwapView(), "list")
	T.ok(F.list:IsShown())
	WOW.PressEscape()
	WOW.NextFrame()
	T.eq(ns.frame:IsShown(), false, "2: the window")
	-- the row menu's Show on map opens the page too
	ns.Show()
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
