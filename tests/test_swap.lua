-- swap (SW, the user's pick of 14 Dec 2026; CQL-session-prompts/29-map-mode/site/mm.js panelHTML, swapOpen): the one
-- way a quest opens since 17 Dec 2026 ("Under the list" went): the list alone; a pick (a list click, OpenQuest, the
-- row menu, the chain's "show") puts the quest's page in its place (the whole box) and a red Back button in the
-- header's row; Back or Esc brings the list back. The old setting's saved values are dropped; /cql check passes in each
-- view; the chain's tab and drawer still place.
local TOL = 0.01

local function open(db, sel, cdb)
	T.MockLog()
	T.FakeQuestie()
	cdb = cdb or {}
	cdb.selected = sel or 6184
	local ns = T.Load({ db = db, cdb = cdb })
	ns.KeepSettings({ sortGroups = "game" }) -- the made-up log's own order: which quest otherRow finds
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

-- The panel's content box: under the header down to the footer (the list); `page`: down to its button bar, which
-- shows with the page only (round 39, 21 Dec 2026).
local function box(ns, page)
	local L = ns.Layout
	local top = L.head.y + L.head.cap + L.head.line
	return { x = L.list.x, y = top, w = L.mm.panel, h = (page and L.strip.y or L.sec.bot) - top }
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
T.test("Under the list gone: its saved choice and split dropped at load; the list alone at open", function()
	local ns = open({ mapSel = "split", mapSplit = 0.6 })
	T.eq(CleanQuestLogDB.mapSel, nil, "the old choice dropped")
	T.eq(CleanQuestLogDB.mapSplit, nil, "the list's old share dropped")
	T.eq(ns.SwapView(), "list")
	T.eq(ns.F.page:IsShown(), false, "the list alone")
	near(rel(ns, ns.F.list), box(ns), "the list")
end)

----------------------------------------
-- Swap
----------------------------------------
T.test("swap: the list takes the whole box; a click puts the quest's page there with Back in the header's row", function()
	local ns = open(nil)
	local F, L = ns.F, ns.Layout
	local B = box(ns)
	T.eq(ns.SwapView(), "list")
	T.ok(F.list:IsShown())
	T.eq(F.page:IsShown(), false)
	T.eq(F.pageStrip:IsShown(), false, "no buttons with no quest open")
	near(rel(ns, F.list), B, "the list, down to the footer")
	T.near(L.ls.h, B.h - 2, TOL, "its rows' area")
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
	near(rel(ns, F.page), box(ns, true), "the page")
	T.near(L.ps.y, B.y, TOL, "its text from the top")
	T.ok(F.pageStrip:IsShown(), "its button bar under it")
	T.near(rel(ns, F.pageStrip).y, B.y + B.h - L.strip.h, TOL, "the bar on the footer, flush under the page")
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
	T.eq(F.pageStrip:IsShown(), false, "the bar gone with the page")
	near(rel(ns, F.list), B, "the list, full height")
	T.eq(controls(ns), SHOWN)
	T.eq(ns.S.sel, id, "the selection kept")
	checkPasses(ns, "page")
end)
-- Swap's page short of the list's place instead of taking the whole box
T.catches("put(L.page, x, top, w, h - S.h)", "put(L.page, x, top + 40, w, h - S.h - 40)")

T.test("swap: OpenQuest and the row menu open the page; Esc shuts the whole window from the page", function()
	local ns = open(nil)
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
	T.eq(ns.SwapView(), "list", "reopened on the list, never the page left open")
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
end)

T.test("swap: a right-click on the quest's side goes Back; the map keeps Blizzard's; the Back tip says so", function()
	local ns = open(nil)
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
end)

T.test("swap: a right-click anywhere on the quest's side goes Back, its children too; each keeps its left click", function()
	local ns = open(nil)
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
	local kids = { turnin = B.metaBtn, chain = F.chainBar, abandon = F.abandon, track = F.track, share = F.share }
	for _, key in ipairs({ "slots", "rwIcons", "medals" }) do -- the rewards' makers (the stub's quest has none)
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
	WOW.RunScript(F.chainBar, "OnMouseDown", "RightButton")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.chainBar, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapView(), "list", "released on the page beside the line: Back")
	-- the page's scroll grip
	ns.PickQuest(6184)
	rightUp(F.pageGrip, true)
	T.eq(ns.SwapView(), "list", "the grip: a right-click on it goes Back")
	-- a strip button's press shows only for its own (left) button
	ns.PickQuest(6184)
	WOW.RunScript(F.abandon, "OnMouseDown", "RightButton")
	T.ok(not F.abandon.down, "a right press doesn't press Abandon")
	WOW.RunScript(F.abandon, "OnMouseDown", "LeftButton")
	T.eq(F.abandon.down, true)
	WOW.RunScript(F.abandon, "OnMouseUp", "LeftButton")
	WOW.RunScript(F.swapBack, "OnMouseDown", "RightButton")
	T.eq(F.swapBack.down, true, "Back's press shows for both")
	WOW.RunScript(F.swapBack, "OnMouseUp", "RightButton")
	-- the turn-in line's left click still shows the NPC (and stays on the page)
	B.metaBtn:Click()
	T.eq(ns.SwapView(), "page", "a left click on the turn-in line stays on the page")
end)

-- the right button presses a button it doesn't click
T.catches('which == "LeftButton" or which == "RightButton" and b.right', "true")

-- The add-on's buttons share one press (Core/Press.lua): a window shut by a key sends no release (seen on the stand-in).
T.test("a button held down as its window shuts: up again when it opens, whichever kind it is", function()
	local ns = open()
	local F = ns.F
	local function held(b, what)
		WOW.RunScript(b, "OnEnter")
		WOW.RunScript(b, "OnMouseDown", "MiddleButton")
		T.eq(b.down, nil, what .. ": not by a button that doesn't click it")
		WOW.RunScript(b, "OnMouseDown", "LeftButton")
		T.ok(b.over and b.down, what .. ": over it and down")
		ns.Hide()
		T.eq(b.over or b.down, nil, what .. ": neither, once off the screen")
		ns.Show()
	end
	held(F.fold, "a square of the header")
	T.eq(F.fold.dark:IsShown() or F.fold.lit:IsShown(), false, "drawn so")
	held(F.cog, "the title bar's")
	T.ok(F.cog.up:IsShown() and not F.cog.sunk:IsShown(), "drawn so")
	held(F.editSwitch, "the edit switch")
	ns.PickQuest(6184)
	local _, _, _, _, y = F.abandon.label:GetPoint(1)
	held(F.abandon, "a red button")
	ns.PickQuest(6184)
	T.eq(select(5, F.abandon.label:GetPoint(1)), y, "its word where it was")
	T.eq(F.abandon.hl:IsShown(), false, "not lit")
	held(F.chainBar, "the chain's header")
end)
-- a button hidden while it is held stays pressed
T.catches('\tb:HookScript("OnHide", b.Rest)\n', "")

T.test("swap: Back shuts the chain's drawer (saved), by the button or a right-click, and so does shutting the window", function()
	local ns = open({ autoChain = false }, 6184, { drawerWant = true })
	local F = ns.F
	ns.PickQuest(6184)
	T.ok(ns.DrawerIsOpen(), "the drawer with the page")
	T.ok(F.chainBar.open, "the chain header reads open")
	F.swapBack:Click()
	T.eq(ns.SwapView(), "list")
	T.eq(ns.DrawerIsOpen(), false, "Back: the drawer shut with the page")
	T.eq(ns.cdb.drawerWant, false, "and saved, as the turn-in click")
	ns.PickQuest(6184)
	T.eq(ns.DrawerIsOpen(), false, "the next page opens without it")
	F.chainBar:Click()
	T.ok(ns.DrawerIsOpen(), "the chain header opens it")
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapView(), "list")
	T.eq(ns.DrawerIsOpen(), false, "a right-click Back shuts it too")
	-- the window shut from a page (Esc, the key): reopened on the list, the drawer shut, as after Back
	for _, how in ipairs({ "Esc", "the key" }) do
		ns.PickQuest(6184)
		F.chainBar:Click()
		if how == "Esc" then
			WOW.PressEscape()
			WOW.NextFrame()
		else
			ns.Toggle()
		end
		T.eq(ns.frame:IsShown(), false, how)
		ns.Show()
		T.eq(ns.SwapView(), "list", how .. ": the list")
		T.ok(F.list:IsShown() and not F.page:IsShown(), how .. ": the list showing")
		T.eq(F.swapBack:IsShown(), false, how .. ": no Back")
		T.eq(ns.DrawerIsOpen(), false, how .. ": the drawer shut")
		T.eq(ns.cdb.drawerWant, false, how .. ": saved")
		T.eq(ns.S.sel, 6184, how .. ": the selection kept")
	end
	-- the whole UI hidden (Alt+Z, a cinematic): the window never shut, so the page stays
	ns.PickQuest(6184)
	WOW.RunScript(ns.frame, "OnHide")
	T.eq(ns.SwapView(), "page", "a hidden UI keeps the page")
end)

T.test("swap: the hint after Back, 'or' and Blizzard's right-button mouse, their middles on Back's; none without the atlas", function()
	local ns = open(nil)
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
	local label, drop = rel(ns, back.label), L.mm.swap.drop -- words lower, so that their capitals are on the middle (round 60)
	T.near(label.y + label.h / 2, mid + drop, TOL, "'Back' on its button's centre line")
	T.near(w.y + w.h / 2, mid + drop, TOL, "'or' with it")
	T.near(m.y + m.h / 2, mid, TOL, "the mouse on Back's centre line")
	back:Click()
	T.eq(back:IsShown(), false, "gone with Back on the list")
	-- no atlas: no hint, Back as before
	WOW.missingAtlas["newplayertutorial-icon-mouse-rightbutton"] = true
	ns = open(nil)
	otherRow(ns):Click()
	T.ok(ns.F.swapBack:IsShown())
	T.eq(ns.F.swapOr, nil, "no 'or' without the mouse")
	T.eq(ns.F.swapMouse, nil)
	T.eq(ns.F.swapTip, nil, "no help tip without the mouse it points at")
end)
-- the Back row's words above their middle
T.catches("drop = L.mm.swap.drop", "drop = 0")

-- The Back bar's tick box (the user's picks, 17 Dec 2026, docs/decisions/chain.md): "Auto-open chains", right-aligned
-- on the fold button's right edge; the list's tick box (round 60); it flips the saved switch, which Options shares.
T.test("swap: the Auto-open chains tick box, right-aligned on Back's row; a click flips the switch, saved", function()
	T.eq(open(nil).Setting("autoChain"), true, "on by default")
	local ns = open({ autoChain = false })
	local F, L = ns.F, ns.Layout
	otherRow(ns):Click()
	local a, back = F.swapAuto, F.swapBack
	T.ok(a and a:IsVisible(), "on the page's Back bar")
	T.eq(a:GetParent(), back, "shown and hidden with Back")
	T.eq(a.label:GetText(), "Auto-open chains")
	T.ok(tostring(a.box.fill:GetTexture()):find("SoftBox", 1, true), "the list's soft tick box")
	T.near(rel(ns, a.box).w, L.quest.box.w, TOL, "as big as there")
	T.eq(a.box.glow:IsShown(), false, "no light without the pointer")
	local r, b = rel(ns, a), rel(ns, back)
	local size, left = ns.ListHeadFold()
	T.near(r.x + r.w, L.listHead.x + left + size, TOL, "its right edge on the fold button's")
	T.near(r.y + r.h / 2, b.y + b.h / 2, TOL, "on Back's centre line")
	local word = rel(ns, a.label)
	T.near(word.x + word.w, r.x + r.w, TOL, "the label ends the row")
	T.near(word.y + word.h / 2, r.y + r.h / 2 + L.mm.swap.drop, TOL, "its capitals on the box's middle")
	T.near(rel(ns, a.box).y + rel(ns, a.box).h / 2, r.y + r.h / 2, TOL, "the box on the row's")
	T.ok(r.x > rel(ns, F.swapMouse).x + 20, "clear of the hint")
	T.eq(ns.Setting("autoChain"), false, "turned off by hand: kept")
	T.eq(a.check:IsShown(), false)
	a:Click()
	T.eq(ns.Setting("autoChain"), true)
	T.eq(CleanQuestLogDB.autoChain, true, "saved")
	T.ok(a.check:IsShown(), "ticked")
	local cr, cg = a.label:GetTextColor()
	T.near(cr + cg, ns.C.gold[1] + ns.C.gold[2], 0.001, "gold while on")
	WOW.RunScript(a, "OnEnter")
	T.eq(WOW.tooltip.lines[1].text, "Auto-open chains")
	T.ok(a.box.glow:IsShown() and a.box.hot:IsShown(), "the box alight with the pointer anywhere on the row")
	T.near((a.label:GetTextColor()), 1, 0.001, "the words white")
	WOW.RunScript(a, "OnLeave")
	T.eq(a.box.glow:IsShown(), false)
	a:Click()
	T.eq(ns.Setting("autoChain"), false)
	T.eq(a.check:IsShown(), false)
	ns.KeepSettings({ autoChain = true }) -- Options: the box follows
	T.ok(a.check:IsShown(), "Options' switch ticks it too")
	-- the list's side changed with the page open: Back and its bar go with the panel
	local fromX = r.x
	ns.KeepSettings({ mapSide = ns.Setting("mapSide") == "left" and "right" or "left" })
	r, b = rel(ns, a), rel(ns, back)
	size, left = ns.ListHeadFold()
	T.ok(math.abs(r.x - fromX) > 100, "moved with the panel")
	T.near(r.x + r.w, L.listHead.x + left + size, TOL, "still on the fold button's right edge")
	T.near(b.x, L.listHead.tabX, TOL, "Back where the search glass starts")
	T.ok(a:IsVisible() and F.swapTip:IsVisible(), "still shown, the tip too")
	local t = rel(ns, F.swapTip)
	T.ok(t.x >= L.listHead.x and t.x + t.w <= L.listHead.x + L.listHead.w + TOL, "the tip inside the panel")
	back:Click()
	T.eq(a:IsVisible(), false, "gone with Back")
	ns = open({ autoChain = "yes" })
	T.eq(CleanQuestLogDB.autoChain, nil, "an odd saved value dropped")
	T.eq(ns.Setting("autoChain"), true)
end)
-- the Auto-open box dark under the pointer
T.catches("glow:SetShown(a.hot or false", "glow:Hide(")

-- Each sound asks its own switch (Core/Core.lua ns.Sound; before 24 Dec 2026 this box and the tip's x clicked with it off).
T.test("the page's tick box and the help tip's x click as the list's box does: not with Clicks and page turns off", function()
	local was, on, off = PlaySound, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF
	SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF = 856, 857
	local function clicks(db)
		local ns = open(db)
		otherRow(ns):Click()
		local heard = {}
		PlaySound = function(id)
			heard[#heard + 1] = id
		end
		ns.F.swapAuto:Click()
		ns.F.swapAuto:Click()
		ns.F.swapTip.close:Click()
		ns.TrackClick(ns.S.sel)
		PlaySound = was
		return table.concat(heard, " ")
	end
	T.eq(clicks({}), "857 856 856 856")
	T.eq(clicks({ soundFocus = false, soundWindow = true }), "", "off")
	SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF = on, off
end)
-- the clicks ask the log's own switch
T.catches('ns.Setting(log and "soundWindow" or "soundFocus")', 'ns.Setting("soundWindow")')

-- The first-time help tip (the user, 17 Dec 2026): Blizzard's HelpTip look under the hint's mouse, "Right-click the
-- quest page to close it."; shown on every page until its x or a right-click puts it away, then never (account-wide).
T.test("swap: the first-time help tip at the mouse; Back alone keeps it; its x or a right-click puts it away for good", function()
	local ns = open(nil)
	local F, L = ns.F, ns.Layout
	otherRow(ns):Click()
	local tip = F.swapTip
	T.ok(tip and tip:IsVisible(), "on the first page")
	T.eq(tip.text:GetText(), "Right-click the quest page to close it.")
	T.eq(tip:GetParent(), F.swapBack, "with the Back button")
	local t, m = rel(ns, tip), rel(ns, F.swapMouse)
	T.near(t.w, L.mm.swap.tip.w, TOL)
	T.ok(t.y > m.y + m.h, "below the mouse")
	T.ok(t.x >= L.listHead.x and t.x + t.w <= L.listHead.x + L.listHead.w + TOL, "inside the panel")
	T.ok(tip:GetFrameLevel() > F.page:GetFrameLevel() + 10, "over the page")
	F.swapBack:Click()
	otherRow(ns):Click()
	T.ok(tip:IsVisible(), "Back alone: it comes back on the next page")
	tip.close:Click()
	T.eq(tip:IsShown(), false, "its x puts it away")
	T.eq(CleanQuestLogDB.tipRightBack, true, "seen, saved for the account")
	F.swapBack:Click()
	otherRow(ns):Click()
	T.eq(tip:IsVisible(), false, "never again")
	ns = open({ tipRightBack = true })
	otherRow(ns):Click()
	T.eq(ns.F.swapTip, nil, "seen before: not made")
	-- a right-click on the quest's side puts it away too
	ns = open(nil)
	F = ns.F
	otherRow(ns):Click()
	T.ok(F.swapTip:IsVisible())
	WOW.mouseOver[F.page] = true
	WOW.RunScript(F.page, "OnMouseUp", "RightButton")
	WOW.mouseOver[F.page] = nil
	T.eq(ns.SwapView(), "list", "Back")
	T.eq(CleanQuestLogDB.tipRightBack, true, "learnt")
	otherRow(ns):Click()
	T.eq(F.swapTip:IsVisible(), false)
end)

----------------------------------------
-- The chain
----------------------------------------
T.test("the chain: the drawer over the map, in both views", function()
	local ns = open(nil, 6184, { drawerWant = true })
	local F, L = ns.F, ns.Layout
	local m = L.mmBox.map
	T.ok(ns.DrawerIsOpen(), "the drawer with the list")
	T.near(rel(ns, F.drawerBody).x, m.x + m.w - L.mm.chain.w, TOL)
	otherRow(ns):Click()
	T.eq(ns.SwapView(), "page")
	T.ok(ns.DrawerIsOpen(), "and with the page")
	T.near(rel(ns, F.drawerBody).x, m.x + m.w - L.mm.chain.w, TOL, "at the map's near edge")
	T.eq(F.drawer:GetParent(), F.mmOver)
end)
