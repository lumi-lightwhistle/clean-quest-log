-- draw: the one way the window is drawn (Core/Draw.lua): whoever changes something says which parts show it, and each is drawn
-- once at the end of what the player did, guarded on its own; a hidden window isn't drawn until it shows.
local PARTS = { "RenderList", "RenderPage", "RenderXP", "RenderDrawer", "RenderButtons" }

local function load(cdb, db)
	T.MockLog()
	T.FakeQuestie()
	return T.Load({ db = db, cdb = cdb or { selected = 6184, drawerWant = true } })
end

local function open(cdb, db)
	local ns = load(cdb, db)
	ns.Show()
	WOW.RunTimers()
	WOW.Advance(1)
	return ns
end

-- The parts drawn from now on: read(what, { the draws wanted }) checks them and starts again.
local function watch(ns)
	local seen = {}
	for _, name in ipairs(PARTS) do
		local real = ns[name]
		ns[name] = function(...)
			seen[name] = (seen[name] or 0) + 1
			return real(...)
		end
	end
	return function(what, want)
		T.same(seen, want, what)
		seen = {}
	end
end

local ALL = { RenderList = 1, RenderPage = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 }
local ON_LIST = { RenderList = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 } -- all of it but the page, which nobody sees
local ON_PAGE = { RenderPage = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 } -- the list under it

T.test("whatever the player does, each part that shows it is drawn once", function()
	local ns = open()
	local drawn = watch(ns)
	ns.SelectQuest(3509)
	drawn("another quest: its page is out of sight", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.PickQuest(6184)
	drawn("a quest opened from the list: laid out and picked", { RenderList = 1, RenderPage = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.SwapBack()
	drawn("back to the list: neither it nor the page has changed", { RenderDrawer = 1, RenderButtons = 1 })
	ns.SetListHidden(true)
	drawn("the list hidden, and the page with it: the rest at its new size", { RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.PickQuest(3509)
	drawn("a quest opened while it is: shown, laid out and picked", ON_PAGE)
	ns.Hide()
	drawn("shut", {})
	ns.Show()
	drawn("open again", ON_LIST)
	ns.KeepSettings({ scale = 90, xpShow = false, texHeads = "line", headText = 14, repMedal = true, chainRows = "all" })
	drawn("many settings at once", ON_LIST)
	ns.ResetSettings()
	drawn("all of them back", ON_LIST)
	ns.ResetSettings()
	drawn("nothing to put back", {})
	ns.SetFilter("ready")
	T.ok(ns.M.byId[ns.S.sel].ready, "the first ready quest is picked with it")
	drawn("Ready", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.SetFilter("all")
	drawn("All", { RenderList = 1 })
	ns.F.searchBtn:Click()
	ns.F.search:SetText("a")
	drawn("a search", { RenderList = 1 })
	ns.MoveSelection(1)
	T.eq(ns.S.q, "", "the search goes")
	drawn("the next quest by the arrow", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.PickQuest(6184, nil, true)
	T.ok(ns.DrawerIsOpen(), "the row menu's Show quest chain")
	drawn("a quest with its chain", { RenderPage = 1, RenderDrawer = 1, RenderButtons = 1 })
end)
-- each part drawn as soon as one asks, not once at the action's end
T.catches("if held == 0 and ns.M and ns.frame and", "if ns.M and ns.frame and")
-- an arrow during a search draws the list for the quest and again for the search's end
T.catches('ns.AsOne("up and down", function()\n\t\t\tns.SelectQuest(id, nil, true)\n\t\t\tns.CloseSearch()\n\t\tend)', "ns.SelectQuest(id)\n\t\tns.CloseSearch()")
-- a quest picked while the page comes is drawn beside its lay-out
T.catches('ns.AsOne("pick", function()\n\t\tmoved = ns.OpenSwap()', '(function(_, fn) fn() end)("pick", function()\n\t\tmoved = ns.OpenSwap()')

T.test("a step of the chain picked takes the page and its buttons along; the same step again, the chain alone", function()
	local ns = open()
	ns.PickQuest(6184) -- its page
	local drawn = watch(ns)
	ns.SetPick(5)
	ns.Redraw({ chain = true })
	drawn("a step picked", { RenderDrawer = 1, RenderPage = 1, RenderButtons = 1 })
	T.ok(ns.F.pageStep, "the step is on the page")
	ns.Redraw({ chain = true })
	drawn("the same step", { RenderDrawer = 1 })
	ns.SetPick(nil)
	ns.Redraw({ chain = true })
	drawn("let go", { RenderDrawer = 1, RenderPage = 1, RenderButtons = 1 })
	T.eq(ns.F.pageStep, nil, "your quest is on it again")
end)
-- the page stays behind the chain
T.catches("if ok and behind then", "if false then")

T.test("a hidden window isn't drawn: what was asked waits, and how it was asked", function()
	local ns = open()
	local drawn = watch(ns)
	local list, how = ns.RenderList, {}
	ns.RenderList = function(reveal)
		how[#how + 1] = reveal
		return list(reveal)
	end
	ns.Hide()
	ns.Redraw({ list = "reveal" })
	ns.Redraw({ list = true })
	drawn("hidden", {})
	ns.Show()
	drawn("shown", ON_LIST)
	T.same(how, { true }, "scrolled to the quest, though the last who asked didn't need it")
end)
-- of two ways a part was asked for, the last one said
T.catches("RANK[how] > RANK[to[part]]", "true")
-- a hidden window drawn all the same
T.catches("ns.M and ns.frame and ns.frame:IsShown() then\n\t\tdraw()", "ns.M and ns.frame then\n\t\tdraw()")

T.test("the list under the page, the page behind the list: drawn once, as they come into view, with all that was asked", function()
	local ns = open()
	local drawn = watch(ns)
	local page, how = ns.RenderPage, nil
	ns.RenderPage = function(read, new)
		how = { read, new }
		return page(read, new)
	end
	ns.SelectQuest(3509)
	ns.Redraw({ page = true })
	drawn("two asks for a page nobody sees", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.OpenSwap()
	WOW.NextFrame()
	drawn("in sight", { RenderPage = 1, RenderDrawer = 1, RenderButtons = 1 })
	T.same(how, { true, true }, "as the new quest's, though the last who asked said less")
	WOW.Advance(1)
	T.ok(not ns.F.list:IsShown(), "fixture: the list is under the page")
	ns.Redraw({ list = "reveal" })
	ns.Redraw({ list = true })
	drawn("two asks for the list", {})
	ns.SwapBack()
	drawn("back on it, before its first frame", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	WOW.Advance(1)
	ns.SelectQuest(6184)
	drawn("the page again", { RenderList = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.SetListHidden(true)
	ns.DrawUnseen(true)
	drawn("read by someone", { RenderList = 1, RenderPage = 1, RenderXP = 1, RenderDrawer = 1, RenderButtons = 1 })
	ns.DrawUnseen(true)
	drawn("nothing waits", {})
end)
-- what nobody sees drawn all the same
T.catches("now[p] and not whole and away(p, now[p])", "false", "drawn once, as they come into view")
-- a part that comes into view with its marks still waiting: the last quest's page for as long as nothing else is drawn
T.catches("\tns.DrawUnseen()\n", "", "drawn once, as they come into view")
-- the waiting marks dropped
T.catches("add(unseen, p, now[p])", "", "drawn once, as they come into view")
-- each turn of the view draws both again
T.catches("buttons = true, list = all and \"after\", page = all }", "buttons = true, list = true, page = true }", "drawn once, as they come into view")

T.test("a quest opened from the list: its page in the click, the map and the chain in the frame after, once", function()
	local ns = open({ selected = 3509 })
	T.ok(not ns.F.drawer:IsVisible(), "fixture: no chain in sight")
	local drawn, map = watch(ns), nil
	local render = ns.RenderDrawer
	ns.RenderDrawer = function(...)
		map = ns.S.sel
		return render(...)
	end
	ns.PickQuest(6184, nil, true)
	T.ok(ns.SwapMoving(), "fixture: the page on its way")
	drawn("the click", { RenderList = 1, RenderPage = 1, RenderButtons = 1 })
	T.ok(ns.DrawerIsOpen() and not ns.F.drawer:IsShown(), "its header says the chain is open; nothing of an undrawn one shows")
	WOW.Advance(0)
	drawn("still the click's own frame", {})
	WOW.NextFrame()
	drawn("the next", { RenderDrawer = 1 })
	T.eq(map, 6184, "of the quest picked")
	T.ok(ns.F.drawer:IsShown() and ns.F.drawer:GetAlpha() < 0.01, "there, as clear as the motion has it")
	WOW.NextFrame()
	drawn("and no more", {})
	WOW.Advance(1)
	ns.SwapBack()
	WOW.Advance(1)
	drawn("back", { RenderDrawer = 1, RenderButtons = 1 })
	ns.PickQuest(3509)
	ns.PickQuest(6184)
	drawn("two in one frame: the second takes the first one's along", { RenderList = 2, RenderPage = 2, RenderDrawer = 1, RenderButtons = 2 })
	ns.PickQuest(3509)
	ns.Hide()
	WOW.NextFrame()
	WOW.Advance(1)
	ns.Show()
	T.eq(map, 3509, "shut before it was drawn: as the log opens again")
	ns = open({ selected = 3509 }, { swapMotion = "instant" })
	drawn = watch(ns)
	ns.PickQuest(6184)
	drawn("with no motion, all of it in the click", { RenderPage = 1, RenderDrawer = 1, RenderButtons = 1 })
end)
-- the click waits for all of it
T.catches("elseif now.chain and now.page and ns.SwapMoving()", "elseif false and ns.SwapMoving()", "in the frame after, once")
-- drawn in the click's own frame all the same: the game runs each frame's work after its clicks
T.catches("beside and beside.at == GetTime()", "false", "in the frame after, once")
-- the page drawn with the chain shut in its header
T.catches("and ns.Try(\"chain pane\", ns.ReadyDrawer) then", "then", "in the frame after, once")
-- the panel whole for a frame before the motion has it
T.catches("if now.list or now.page or now.chain then", "if now.list or now.page then", "in the frame after, once")

T.test("one part failing on a pick or a lay-out: kept, the others drawn, and the next pick draws all of them", function()
	T.ExpectErrors()
	local ns = open()
	local page = ns.RenderPage
	for _, act in ipairs({ { "a pick", function() ns.PickQuest(3509) end }, { "a lay-out", function() ns.KeepSettings({ scale = 90 }) end } }) do
		ns.RenderPage = function()
			error("page probe", 0)
		end
		local n, buttons = 0, ns.RenderButtons
		ns.RenderButtons = function()
			n = n + 1
			return buttons()
		end
		act[2]()
		T.eq(n, 1, act[1] .. ": the buttons drawn after it")
		T.eq(ns.errors[1].area, "page", act[1])
		T.eq(ns.errors[1].msg, "page probe", act[1])
		ns.RenderPage, ns.RenderButtons = page, buttons
	end
	T.eq(#ns.errors, 1, "that one alone, twice")
	local drawn = watch(ns)
	ns.PickQuest(6184)
	WOW.NextFrame()
	drawn("the next pick, the list still on its way out", { RenderList = 1, RenderPage = 1, RenderDrawer = 1, RenderButtons = 1 })
end)
-- an error in one part stops the others
T.catches("ns.Try(p.name, p.draw, now[p.mark])", "p.draw(now[p.mark])")

T.test("an action failing half way: kept under its name, what it asked for drawn, and the next one draws again", function()
	T.ExpectErrors()
	local ns = open()
	local drawn = watch(ns)
	ns.AsOne("probe", function()
		ns.AsOne("inner", function()
			ns.Redraw({ xp = true })
		end)
		drawn("inside", {})
		error("action probe", 0)
	end)
	drawn("at its end", { RenderXP = 1 })
	T.eq(ns.errors[1].area, "probe")
	ns.Redraw({ buttons = true })
	drawn("the next", { RenderButtons = 1 })
end)
-- an action that fails leaves the window undrawn for good
T.catches("ns.Try(area, fn, ...)\n\theld = held - 1", "fn(...)\n\theld = held - 1")

T.test("a part nobody draws, a change nobody shows: kept as an error, never dropped without a word", function()
	T.ExpectErrors()
	local ns = open()
	local drawn = watch(ns)
	ns.Redraw({ pane = true, buttons = true })
	T.ok(ns.errors[1].msg:find("pane", 1, true), ns.errors[1].msg)
	drawn("the rest of it", { RenderButtons = 1 })
	ns.DataChanged("weather")
	WOW.NextFrame()
	T.ok(ns.errors[1].msg:find("weather", 1, true), ns.errors[1].msg)
end)
-- a part's name mistyped: nothing drawn, nothing said
T.catches('ns.Record("redraw", ("no part', '(function() end)("redraw", ("no part')
-- a new kind of change that nobody listed: the same
T.catches("\tif next(all) then\n\t\tns.Record", "\tif false then\n\t\tns.Record")
