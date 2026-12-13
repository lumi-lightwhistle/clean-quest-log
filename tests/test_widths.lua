-- widths: the pane widths (the pane-size round, 13 Dec 2026; ..\CQL-session-prompts\23-pane-sizes\BUILD-PLAN.md):
-- L.SetWidths at the mock's widths changes no box, the default widths narrow the window to 632.7 (926.3 with the
-- chain pane open) with every pane, seam, button and footer box following, and a saved width is used and a bad one
-- dropped.
local function open(db, cdb)
	T.MockLog()
	T.FakeQuestie()
	local c = cdb or {}
	c.selected = c.selected or 6184
	local ns = T.Load({ db = db, cdb = c, widths = true })
	ns.Show()
	WOW.RunTimers()
	return ns
end

local function rel(region, f)
	local wl, wt = WOW.AbsRect(f)
	local l, t, r, b = WOW.AbsRect(region)
	return l - wl, wt - t, r - l, t - b
end

local function copy(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = type(v) == "table" and copy(v) or v
	end
	return out
end

local function same(a, b, path)
	for k, v in pairs(a) do
		local p = path .. "." .. tostring(k)
		if type(v) == "table" then
			same(v, b[k], p)
		elseif type(v) == "number" then
			T.near(b[k], v, 1e-9, p)
		end
	end
end

------------------------------------------------------------------------------------------------------------------------
T.test("at the mock's widths every box is the mock's, and setting widths again starts from the mock's", function()
	T.MockLog()
	local ns = T.Load({ noLogin = true })
	local L = ns.Layout
	L.widths = nil
	local before = copy(L)
	local M = L.MOCK_WIDTHS
	L.SetWidths(M.list, M.page, M.chain)
	same(before, L, "L")
	L.SetWidths(300, 400, 300)
	L.SetWidths(M.list, M.page, M.chain)
	same(before, L, "L (after another width)")
end)

T.test("the default widths: list 287.6, page 327.8, chain 290.2; the window 632.7 wide, 926.3 open", function()
	local ns = open(nil, { drawerWant = false })
	local L, F, f = ns.Layout, ns.F, ns.frame
	local W = L.DEFAULT_WIDTHS
	T.same(ns.Widths(), W, "nothing saved: the default")
	T.near(L.win.w, 632.7, 1e-6, "the window")
	T.near(f:GetWidth(), 632.7, 1e-6)
	T.near(L.wide.w, 926.3, 1e-6, "open")
	-- the panes
	local x, _, w = rel(F.list, f)
	T.near(x, 6.1, 1e-6, "the list where it was")
	T.near(w, W.list, 1e-6, "the list's width")
	x, _, w = rel(F.page, f)
	T.near(x, 6.1 + W.list + 3.4, 1e-6, "the page after the list's seam")
	T.near(w, W.page, 1e-6, "the page's width")
	T.near(L.ps.contentW, W.page - 44.135, 1e-6, "its text 283.7")
	T.near(L.sec.xr, 6.1 + W.list + 3.4 + W.page, 1e-6, "the panes' right edge")
	T.near(L.win.w - L.sec.xr, 7.8, 1e-6, "the frame's right margin kept")
	-- the list's rows
	for _, row in ipairs(F.rows) do
		if row:IsShown() then
			T.ok(row:GetWidth() <= L.ls.w + 1e-6, "a row inside the list")
		end
	end
	-- the buttons fit the page, centred, 6 apart
	local B = L.buttons
	T.ok(B.abandon.x >= L.page.x + 2.6, "Abandon inside the page")
	T.ok(B.share.x + B.share.w <= L.page.x + L.page.w - 2.6, "Share inside the page")
	T.near(B.track.x - (B.abandon.x + B.abandon.w), 6, 1e-6, "6 apart")
	T.near(B.track.x + B.track.w / 2, L.page.x + L.page.w / 2, 1e-6, "centred on the page")
	x, _, w = rel(F.share, f)
	T.near(x, B.share.x, 1e-6, "Share placed there")
	T.near(w, B.share.w, 1e-6)
	-- the close box, the cog and the footer follow the right edge
	x = rel(F.close, f)
	T.near(x, L.win.w - (836 - 812), 1e-6, "the close box at the right")
	x = rel(F.cog, f)
	T.near(x, L.win.w - (836 - 789.33), 1e-6, "the cog beside it")
	x, _, w = rel(F.footer, f)
	T.near(x + w, L.sec.xr, 1e-6, "the footer to the panes' edge")
	T.near(L.xpf.crest.x, L.sec.c2, 1e-6, "the crest's centre on C2 (13 Dec 2026)")
	-- the chain pane open: the window wider by the seam and the pane
	ns.SetDrawer(true)
	T.near(f:GetWidth(), 926.3, 1e-6, "open")
	x, _, w = rel(F.drawer, f)
	T.near(x, L.sec.xr + 3.4, 1e-6, "the chain pane after C2's seam")
	T.near(w, W.chain, 1e-6, "the chain pane's width")
	T.near(L.wide.w - (x + w), 7.8, 1e-6, "the right margin kept")
	x = rel(F.close, f)
	T.near(x, L.wide.w - (836 - 812), 1e-6, "the close box at the right, open")
end)

T.test("a saved width is used; out of its limits, wider than the mock or not a number it is dropped", function()
	local ns = open({ widths = { list = 300, page = 400, chain = 320 } })
	T.same(ns.Widths(), { list = 300, page = 400, chain = 320 })
	T.near(ns.frame:GetWidth(), 6.1 + 300 + 3.4 + 400 + 7.8, 1e-6, "the window from the saved widths")
	local V = ns.Layout.ValidWidths
	T.eq(V(nil), nil)
	T.eq(V({ list = 249, page = 400, chain = 300 }), nil, "a list under 250")
	T.eq(V({ list = 300, page = 621, chain = 300 }), nil, "a page over 620")
	T.eq(V({ list = 300, page = 400, chain = "wide" }), nil, "not a number")
	T.eq(V({ list = 470, page = 620, chain = 300 }), nil, "wider than the mock's window")
	T.same(V({ list = 250, page = 300, chain = 230 }), { list = 250, page = 300, chain = 230 }, "the narrowest")
	ns = open({ widths = { list = 100, page = 400, chain = 300 } })
	T.eq(CleanQuestLogDB.widths, nil, "a bad save dropped")
	T.near(ns.frame:GetWidth(), 632.7, 1e-6, "the default instead")
end)

------------------------------------------------------------------------------------------------------------------------
-- M3: the lock and the drags (UI/Frame/Resize.lua)
------------------------------------------------------------------------------------------------------------------------
-- Every shown object's box against the window, in creation order from `from`.
local function boxes(ns, from)
	local wl, wt = WOW.AbsRect(ns.frame)
	local out = {}
	for i = from, #WOW.frames do
		local o = WOW.frames[i]
		if o.IsVisible and o:IsVisible() then
			local l, t, r, b = WOW.AbsRect(o)
			if l then
				out[#out + 1] = { i - from, l - wl, wt - t, r - l, t - b }
			end
		end
	end
	return out
end

-- A name for a failure: the F key of the object or its nearest named parent ("F.list > Texture").
local function named(ns, o)
	local keys = {}
	for k, v in pairs(ns.F) do
		if type(v) == "table" then
			keys[v] = "F." .. tostring(k)
			for k2, v2 in pairs(v) do
				if type(v2) == "table" and not keys[v2] then
					keys[v2] = "F." .. tostring(k) .. "." .. tostring(k2)
				end
			end
		end
	end
	local path, p = o._kind, o
	while p and not keys[p] do
		p = p._parent
	end
	return (p and keys[p] or "?") .. (p == o and "" or " > " .. path)
end

local function wideAt(widths)
	WOW.now = 1000 -- both builds on one clock: the bar's glint shows by the time
	local from = #WOW.frames + 1
	local ns = open(widths and { widths = widths } or nil, { drawerWant = true })
	ns.SetDrawer(true)
	WOW.Advance(1)
	return ns, from
end

T.test("a live re-layout puts every shown object where a fresh build at those widths does", function()
	for _, w in ipairs({ { list = 330, page = 380, chain = 260 }, { list = 250, page = 300, chain = 230 },
		{ list = 394.035, page = 424.665, chain = 254.6 }, { list = 300, page = 520, chain = 230 } }) do
		local ns, from = wideAt(w)
		WOW.Advance(1)
		local want = boxes(ns, from)
		local ns2, from2 = wideAt(nil)
		ns2.ApplyWidths(w)
		WOW.Advance(1)
		local got = boxes(ns2, from2)
		local label = ("%g / %g / %g"):format(w.list, w.page, w.chain)
		for i = 1, math.min(#got, #want) do
			local a, b = want[i], got[i]
			T.eq(b[1], a[1], ("%s: the same object shown at %d (%s, %s)"):format(label, i,
				named(ns, WOW.frames[from + a[1]]), named(ns2, WOW.frames[from2 + b[1]])))
			for k = 2, 5 do
				T.near(b[k], a[k], 1e-6, ("%s: object #%d (%s)'s box [%d]"):format(label, a[1],
					named(ns2, WOW.frames[from2 + a[1]]), k - 1))
			end
		end
		T.eq(#got, #want, label .. ": as many shown objects")
	end
end)

local function at(ns, x)
	local L = ns.Layout
	WOW.cursorX = (WOW.AbsRect(ns.frame) + x * L.k * ns.frame:GetEffectiveScale())
end

local function press(h, button)
	h._scripts.OnMouseDown(h, button or "LeftButton")
end

local function release(h)
	h._scripts.OnMouseUp(h, "LeftButton")
end

T.test("the lock: shut at first and on every open; while shut nothing moves or resizes", function()
	local ns = open(nil, { drawerWant = false })
	local F, f, L = ns.F, ns.frame, ns.Layout
	T.ok(F.lock:IsShown(), "the lock is there")
	local x = rel(F.lock, f)
	T.near(x, L.win.w - (836 - 766.66), 1e-6, "left of the cog")
	T.eq(ns.Unlocked(), false, "shut")
	T.eq(F.resize:IsShown(), false, "no handles")
	T.ok(F.lock.glyph._texture:find("GlyphLock$"), "the shut glyph")
	-- the title strip: no move while shut
	WOW.cursorY = select(2, WOW.AbsRect(f)) - 5
	f._calls.StartMoving = nil
	F.face._scripts.OnMouseDown(F.face, "LeftButton")
	T.eq(f._calls.StartMoving, nil, "the title doesn't move the window")
	F.lock._scripts.OnClick(F.lock)
	T.eq(ns.Unlocked(), true, "open")
	T.ok(F.lock.glyph._texture:find("GlyphUnlock$"), "the open glyph")
	T.ok(F.resize:IsShown(), "the handles")
	T.eq(F.resize.chain:IsShown(), false, "no chain seam while the window is shut")
	T.eq(F.resize.list.glow:IsShown(), false, "H1: nothing shown until the pointer finds a seam")
	F.face._scripts.OnMouseDown(F.face, "LeftButton")
	T.ok(f._calls.StartMoving, "the title moves the window")
	F.face._scripts.OnMouseUp(F.face, "LeftButton")
	F.resize.list._scripts.OnEnter(F.resize.list)
	T.ok(F.resize.list.glow:IsShown(), "lit on hover")
	T.eq(WOW.cursor, nil, "the game's own pointer kept")
	T.eq(F.resizeArrow, nil, "no arrow of the add-on's own (Edit Mode's way: the border lights)")
	local rc, B = F.resize.list.rail._colorTex, ns.C.editBlue
	T.ok(rc[1] == B[1] and rc[2] == B[2] and rc[3] == B[3], "the rail in Edit Mode's blue")
	T.ok(F.resizeDims:IsShown(), "the widths drawn")
	F.resize.list._scripts.OnLeave(F.resize.list)
	T.eq(WOW.cursor, nil, "the cursor back")
	f:Hide()
	f:Show()
	T.eq(ns.Unlocked(), false, "shut again when the window opens")
end)

T.test("dragging: the seams trade widths, the edge grows the window, snaps, limits, double click, combat", function()
	local ns = open(nil, { drawerWant = false })
	local F, f, L = ns.F, ns.frame, ns.Layout
	local D = L.DEFAULT_WIDTHS
	ns.SetUnlocked(true)
	local h = F.resize.list
	local x0 = L.sec.c1
	at(ns, x0)
	WOW.now = WOW.now + 5
	press(h)
	at(ns, x0 + 40)
	WOW.Advance(0.05)
	T.near(L.page.w, 300, 1e-6, "the page held at its 300")
	T.near(L.list.w, D.list + D.page - 300, 1e-6, "the list given the rest")
	at(ns, x0 + 20)
	WOW.Advance(0.05)
	T.near(L.list.w, D.list + 20, 1e-6, "the list 20 wider")
	T.near(L.page.w, D.page - 20, 1e-6, "the page 20 narrower")
	T.near(f:GetWidth(), 632.7, 1e-6, "the window as wide")
	local lx = rel(F.page, f)
	T.near(lx, 6.1 + D.list + 20 + 3.4, 1e-6, "the page placed after the moved seam")
	release(h)
	T.near(CleanQuestLogDB.widths.list, D.list + 20, 1e-6, "saved")
	-- the edge: the page grows and the window with it; snapping to the mock's page
	h = F.resize.edge
	local w = ns.Widths()
	local right = L.sec.xr
	WOW.now = WOW.now + 5
	at(ns, right)
	press(h)
	at(ns, right + (L.MOCK_WIDTHS.page - w.page) - 5)
	WOW.Advance(0.05)
	T.near(L.page.w, L.MOCK_WIDTHS.page, 1e-6, "snapped to the mock's page within 8")
	T.near(f:GetWidth(), 6.1 + w.list + 3.4 + L.MOCK_WIDTHS.page + 7.8, 1e-6, "the window followed")
	at(ns, right + 1000)
	WOW.Advance(0.05)
	local M = L.MOCK_WIDTHS
	T.near(L.page.w, math.min(620, M.list + M.page + M.chain - w.list - w.chain), 1e-6, "held at the limit")
	release(h)
	-- a double click: the defaults, nothing saved
	WOW.now = WOW.now + 5
	press(h)
	release(h)
	WOW.now = WOW.now + 0.1
	press(h)
	release(h)
	T.near(L.page.w, D.page, 1e-6, "the default page")
	T.near(f:GetWidth(), 632.7, 1e-6, "the default window")
	T.eq(CleanQuestLogDB.widths, nil, "nothing saved")
	h._scripts.OnEnter(h)
	T.eq(F.resizeDims.list.text:GetText(), "290", "the readout: the list in the user's numbers")
	T.eq(F.resizeDims.page.text:GetText(), "330", "the readout: the page")
	T.eq(F.resizeDims.chain.tag:IsShown(), false, "no chain width while the map is shut")
	h._scripts.OnLeave(h)
	T.eq(F.resizeDims:IsShown(), false, "the readout goes with the pointer")
	-- the chain seam, while wide: the page against the chain pane, list = chain snaps
	ns.SetDrawer(true)
	T.ok(F.resize.chain:IsShown(), "the chain seam while wide")
	ns.ApplyWidths({ list = 300, page = D.page, chain = D.chain })
	h = F.resize.chain
	WOW.now = WOW.now + 5
	at(ns, L.sec.c2)
	press(h)
	at(ns, L.sec.c2 + (D.chain - 300) - 4)
	WOW.Advance(0.05)
	T.eq(L.Shown("chain", L.wing.w), L.Shown("list", L.list.w), "the chain pane snapped to the list's width, as shown")
	T.near(L.page.w + L.wing.w, D.page + D.chain, 1e-6, "traded with the page")
	release(h)
	-- combat: nothing starts
	WOW.lockdown = true
	local before = ns.Widths()
	WOW.now = WOW.now + 5
	press(F.resize.list)
	at(ns, L.sec.c1 + 30)
	WOW.Advance(0.05)
	release(F.resize.list)
	T.same(ns.Widths(), before, "no drag in combat")
	WOW.lockdown = false
end)
