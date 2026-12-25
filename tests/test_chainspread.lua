-- chainspread (rework stage 4): a quest opened from the list with a long chain: the places in sight are drawn at once, the others one a frame,
-- so no frame is held up by nineteen steps. Whoever scrolls to a place, opens the finished ones or reads them all finds them drawn; and once
-- all are, the panel is as if it had been drawn whole.
local function open(id)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ cdb = { selected = 7003 }, db = { chainRows = "all" } })
	local real = ns.Questie.StepPlaces
	ns.Questie.StepPlaces = function(r) -- every step in a place of its own: more of them than the panel is high
		return { at = { name = "Place " .. r.id, k = 0, z = (real(r) or { at = {} }).at.z } }
	end
	ns.Show()
	WOW.Advance(1)
	ns.SetDrawer(false)
	ns.PickQuest(id or 3509, nil, true)
	T.ok(ns.SwapMoving() and not ns.F.drawer:IsVisible(), "fixture: its page on its way, the chain not there yet")
	WOW.NextFrame()
	return ns
end

-- The places not drawn: a name for each, in order.
local function missing(ns)
	local out, p = {}, ns.F.chainPlan
	for i, at in ipairs(p.places) do
		local whole = not at.head or ns.F.chainHeads[at.head] and ns.F.chainHeads[at.head]:IsShown()
		for k = at.part.first, at.part.last do
			local row = ns.F.chainRows[k]
			whole = whole and row ~= nil and row:IsShown() and row.data == p.chain.rows[k]
		end
		out[#out + 1] = not whole and i or nil
	end
	return out
end

-- Whether something of place i is in the steps' box as they are scrolled.
local function inSight(ns, i)
	local p, off = ns.F.chainPlan, ns.S.panel.off
	local at, nxt = p.places[i], p.places[i + 1]
	local top = at.head and p.heads[at.head].y or p.rows[at.part.first].y
	local foot = nxt and (nxt.head and p.heads[nxt.head].y or p.rows[nxt.part.first].y) or p.total
	return top < off + ns.DrawerKit.ChainAreaH() and foot > off
end

local function noneInSight(ns, what)
	for _, i in ipairs(missing(ns)) do
		T.ok(not inSight(ns, i), what .. ": place " .. i .. " is in sight, and not drawn")
	end
end

-- All that shows of the panel, by where it is.
local function picture(ns)
	local out = {}
	for _, f in ipairs(WOW.frames) do
		local up = f
		while up and up ~= ns.F.drawer do
			up = up:GetParent()
		end
		if up and f:IsVisible() then
			local ok, l, t, r, b = pcall(WOW.AbsRect, f)
			out[#out + 1] = ("%s %s %s %s"):format(f._kind, tostring(f._text), tostring(f._texture),
				ok and l and ("%.2f %.2f %.2f %.2f"):format(l, t, r, b) or "-")
		end
	end
	table.sort(out)
	return table.concat(out, "\n")
end

T.test("a long chain opened with its quest: what is in sight first, the rest a place a frame; then as if drawn whole", function()
	local ns = open()
	local left = #missing(ns)
	T.ok(left > 1, "not all of them in the first frame: " .. left)
	noneInSight(ns, "the first frame")
	for i = left - 1, 0, -1 do
		WOW.NextFrame()
		T.eq(#missing(ns), i, "one more a frame")
	end
	WOW.NextFrame()
	WOW.Advance(1)
	T.ok(ns.Resting(), "nothing goes on after the last")
	local spread = picture(ns)
	ns.Redraw({ panel = true })
	T.eq(spread, picture(ns), "as if drawn whole")
end)
-- all of it in one frame
T.catches('chain, on, party, how == "turn" or isAnother(chain))', "chain, on, party, false)")
T.catches("\t\tothers:Go()\n", "\t\tK.DrawRest()\n")
-- the places out of sight never drawn
T.catches("\t\tothers:Go()\n", "")

T.test("from one quest's page to another's long chain: spread as well; the pane never shown with the last quest's steps in it", function()
	local ns = open(6184)
	WOW.Advance(1)
	ns.PickQuest(3509, nil, true)
	T.ok(#missing(ns) > 1, "not all of them in the click's frame")
	noneInSight(ns, "the click's frame")
	for _ = 1, 60 do
		WOW.NextFrame()
	end
	T.eq(#missing(ns), 0, "all of them soon after")
	ns.PickQuest(6184, nil, true)
	local n = 0
	for _, h in ipairs(ns.F.chainHeads) do
		n = n + (h:IsShown() and 1 or 0)
	end
	T.eq(n, #ns.F.chainPlan.heads - #missing(ns), "a heading for each place drawn, none of the last quest's")
	WOW.Advance(1)
	ns.SwapBack()
	WOW.Advance(1)
	local old, show = 0, ns.ShowMapChain
	ns.ShowMapChain = function(...)
		for _, pool in ipairs({ ns.F.chainRows, ns.F.chainHeads }) do
			for _, f in ipairs(pool) do
				old = old + (f:IsShown() and 1 or 0)
			end
		end
		return show(...)
	end
	ns.PickQuest(3509, nil, true)
	WOW.NextFrame()
	T.ok(ns.F.drawer:IsVisible(), "fixture")
	T.eq(old, 0, "steps of the last quest there as the pane shows")
	WOW.Advance(1)
	T.eq(#missing(ns), 0, "the new one's all drawn")
end)
-- the last quest's headings left standing
T.catches("K.HideFrom(F.chainHeads, turn and 1 or", "K.HideFrom(F.chainHeads, turn and 99 or")
-- another quest's chain drawn whole from its page
T.catches('how == "turn" or isAnother(chain)', 'how == "turn"')
-- the last quest's steps laid out again, to be hidden
T.catches("\t\tK.ClearSteps()", "\t\tlocal _ = K.ClearSteps")

T.test("the last quest's steps are gone at once, the others of the new one not there before they are drawn", function()
	local ns = open()
	WOW.Advance(1)
	ns.SwapBack()
	WOW.Advance(1)
	ns.PickQuest(6184, nil, true)
	WOW.Advance(1)
	ns.SwapBack()
	WOW.Advance(1)
	ns.PickQuest(3509, nil, true)
	WOW.NextFrame()
	T.ok(#missing(ns) > 1, "fixture")
	local chain = ns.SelectedChain()
	for k, row in ipairs(ns.F.chainRows) do
		T.ok(not row:IsShown() or row.data == chain.rows[k], "row " .. k .. " is of another quest")
	end
	local n = 0
	for _, h in ipairs(ns.F.chainHeads) do
		n = n + (h:IsShown() and 1 or 0)
	end
	T.eq(n, #ns.F.chainPlan.heads - #missing(ns), "a heading for each place drawn, no other")
	WOW.Advance(1)
	ns.SwapBack()
	ns.KeepSettings({ chainRows = "open" })
	WOW.Advance(1)
	ns.PickQuest(3509, nil, true)
	WOW.NextFrame()
	T.ok(#missing(ns) > 1, "its own as another setting had them: gone too")
	for _, i in ipairs(missing(ns)) do
		T.ok(not ns.F.chainRows[ns.F.chainPlan.places[i].part.first]:IsShown(), "their rows as well: place " .. i)
	end
end)
-- the rows left standing
T.catches("if turn or not p.rows[k] then", "if not p.rows[k] then")

T.test("scrolled, opened or read before all are drawn: never a place in sight that isn't", function()
	local ns = open()
	for _ = 1, 6 do
		ns.ScrollDrawer(200)
		noneInSight(ns, "scrolled")
	end
	T.eq(ns.S.panel.off > 0, true, "fixture")
	ns = open()
	ns.TurnChainFold()
	for _ = 1, 40 do
		noneInSight(ns, "the finished ones opened")
		WOW.NextFrame()
	end
	ns = open()
	local function places()
		local n = 0
		ns.ChainParts("zones", function(head)
			T.ok(head:IsVisible())
			n = n + 1
		end)
		return n
	end
	WOW.Advance(1)
	local all = places()
	T.ok(all > 5, "its places said to the settings' dark")
	ns.PickQuest(6184, nil, true)
	WOW.Advance(1)
	local few = places()
	T.ok(few > 0 and few < all, "a shorter chain: only its own")
end)
-- scrolled to a place not drawn yet: a hole in the panel
T.catches("K.DrawRest(off, off + K.ChainAreaH())\n\t\tend", "\n\t\tend")
-- a place not there any more said to be there
T.catches('if b:IsVisible() and (name == "zones"', 'if (name == "zones"')

T.test("the same quest opened again: its chain's rows are kept, but not once anything on them changed", function()
	local ns = open()
	local n, fill = 0, ns.DrawerKit.FillRow
	ns.DrawerKit.FillRow = function(...)
		n = n + 1
		return fill(...)
	end
	local function again(id)
		WOW.Advance(1)
		ns.SwapBack()
		WOW.Advance(1)
		n = 0
		ns.PickQuest(id or 3509, nil, true)
		WOW.Advance(1)
		return n
	end
	T.eq(again(), 0, "nothing changed")
	T.ok(ns.F.drawer:IsVisible() and #missing(ns) == 0, "all of it there")
	ns.ScrollDrawer(100)
	T.eq(again(), 0)
	local r = ns.S.panel.off
	ns.JumpChain()
	ns.Redraw({ chain = true })
	T.near(r, ns.S.panel.off, 0.01, "at your step, as it is first opened")
	WOW.Advance(1)
	ns.SwapBack()
	ns.KeepSettings({ chainRows = "mine" })
	T.ok(again() > 0, "a setting changed while it was shut")
	WOW.Advance(1)
	ns.SwapBack()
	WOW.Advance(1)
	ns.Redraw({ gives = true })
	T.ok(again() > 0, "what it gives changed while it was shut")
	T.ok(again(6184) > 0 and again(3509) > 0, "another quest's since")
end)
-- drawn anew each time
T.catches('chain = all or "turn"', "chain = true", "rows are kept")
-- what a chain gives, changed while it is shut, never told
T.catches("\telse\n\t\tF.chainRowsKey = nil\n\tend\nend", "\tend\nend", "rows are kept")
