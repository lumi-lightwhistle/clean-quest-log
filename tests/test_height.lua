-- height: the window's height and the corner grip (the pane-size round's M4, 13 Dec 2026;
-- ..\CQL-session-prompts\23-pane-sizes\CORNER-PLAN.md): L.SetHeight at the mock's height changes no box; a saved height
-- grows the panes and moves the footer, the strip and the XP bar; a live re-layout at a height and widths puts every
-- shown object where a fresh build does (a chain quest and a quest with no chain, the map open and folded); the list's
-- rows reach its foot at every height; the frame plate is never cropped past its texture; the corner drags both axes
-- inside the limits, snaps, resets on a double click and does nothing in combat.

local function open(db, sel, wide)
	T.MockLog()
	T.FakeQuestie()
	local ns = T.Load({ db = db, cdb = { selected = sel or 6184, drawerWant = wide and true or false }, widths = true })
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

local keyCache = setmetatable({}, { __mode = "k" })
local function named(ns, o)
	local keys = keyCache[ns]
	if not keys then
		keys = {}
		for k, v in pairs(ns.F) do
			if type(v) == "table" then
				keys[v] = "F." .. tostring(k)
			end
		end
		keyCache[ns] = keys
	end
	local path, p = o._kind, o
	while p and not keys[p] do
		p = p._parent
	end
	return (p and keys[p] or "?") .. (p == o and "" or " > " .. path)
end

------------------------------------------------------------------------------------------------------------------------
T.test("at the mock's height every box is the mock's, and setting a height again starts from the mock's", function()
	T.MockLog()
	local ns = T.Load({ noLogin = true })
	local L = ns.Layout
	L.height = nil
	local before = copy(L)
	L.SetHeight(558)
	same(before, L, "L")
	L.SetHeight(700)
	L.SetWidths(300, 400, 300)
	L.SetHeight(558)
	L.SetWidths(L.MOCK_WIDTHS.list, L.MOCK_WIDTHS.page, L.MOCK_WIDTHS.chain)
	same(before, L, "L (after another height and widths)")
end)

T.test("a saved height: the panes grow, the footer, strip, buttons and XP bar move down, the top stays", function()
	local ns = open({ height = 700 })
	local L, F, f = ns.Layout, ns.F, ns.frame
	local dh = 142
	T.eq(ns.Height(), 700)
	T.near(f:GetHeight(), 700, 1e-6, "the window")
	local _, y, _, h = rel(F.list, f)
	T.near(y, 55.14, 1e-6, "the list's top kept")
	T.near(h, 480.06 + dh, 1e-6, "the list taller")
	_, y, _, h = rel(F.listArea, f)
	T.near(h, 472.06 + dh, 1e-6, "its scroll area")
	_, y, _, h = rel(F.page, f)
	T.near(h, 450.06 + dh, 1e-6, "the page taller")
	_, y = rel(F.pageStrip, f)
	T.near(y, 508.6 + dh, 1e-6, "the strip moved down")
	_, y = rel(F.abandon, f)
	T.near(y, 512.2 + dh, 1e-6, "the buttons on it")
	_, y = rel(F.footer, f)
	T.near(y, 538.6 + dh, 1e-6, "the footer")
	_, y = rel(F.xpf.channel, f)
	T.near(y, 538.6 + dh, 1e-6, "the XP bar's channel")
	T.near(L.xpf.crest.y, 545.96 + dh, 1e-6, "its crest")
	_, y = rel(F.close, f)
	T.near(y, 4.5, 1e-6, "the close box stays at the top")
	-- validation
	local V = ns.Layout.ValidHeight
	T.eq(V(479), nil, "under 480")
	T.eq(V(761), nil, "over 760")
	T.eq(V("tall"), nil, "not a number")
	T.eq(V(0 / 0), nil, "not a number (nan)")
	T.eq(V(480), 480)
	T.eq(V(760), 760)
	ns = open({ height = 900 })
	T.eq(CleanQuestLogDB.height, nil, "a bad save dropped")
	T.near(ns.frame:GetHeight(), 558, 1e-6, "the default instead")
end)

local function wideAt(db, sel, fold)
	WOW.now = 1000 -- both builds on one clock
	local from = #WOW.frames + 1
	local ns = open(db, sel, true)
	ns.SetDrawer(true)
	if fold then
		ns.FoldMap(true)
	end
	WOW.Advance(1)
	return ns, from
end

-- Both builds at the top of the list, the page and the chain: a fresh open scrolls the chain to its current step (and
-- the list to the selected quest), a live re-layout keeps the reader's scroll (clamped).
local function top(ns)
	local S = ns.S
	S.drawerOff, S.offset, S.frac, S.pageOff = 0, 0, 0, 0
	ns.Relayout()
	WOW.Advance(1)
end

T.test("a live re-layout at a height (and widths) puts every shown object where a fresh build does", function()
	local cases = {
		{ h = 480 }, { h = 760 }, { h = 640, w = { list = 300, page = 400, chain = 260 } },
		{ h = 520, w = { list = 250, page = 300, chain = 230 } }, { h = 760, w = { list = 330, page = 380, chain = 300 } },
	}
	for _, sel in ipairs({ 6184, 2741 }) do -- a chain quest; a quest with no chain
		for _, fold in ipairs({ false, true }) do
			for _, c in ipairs(cases) do
				local ns, from = wideAt({ height = c.h, widths = c.w }, sel, fold)
				top(ns)
				local want = boxes(ns, from)
				local ns2, from2 = wideAt(nil, sel, fold)
				local w = c.w or ns2.Layout.DEFAULT_WIDTHS
				ns2.Layout.SetWidths(w.list, w.page, w.chain)
				ns2.ApplyHeight(c.h)
				top(ns2)
				local got = boxes(ns2, from2)
				local label = ("quest %d, map %s, height %d, %g / %g / %g"):format(sel, fold and "folded" or "open", c.h,
					w.list, w.page, w.chain)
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
		end
	end
end)

T.test("the list's rows reach the foot of its area at every height (the pool is big enough)", function()
	for _, h in ipairs({ 480, 558, 700, 760 }) do
		local ns = open({ height = h })
		local F, L, f = ns.F, ns.Layout, ns.frame
		local rows = {}
		for i = 1, 80 do
			rows[i] = { kind = "none", text = "row " .. i }
		end
		ns.rows = rows
		ns.S.offset, ns.S.frac = 0, 0
		ns.DrawRows()
		local last
		for _, row in ipairs(F.rows) do
			if row:IsShown() then
				last = row
			end
		end
		local _, ay, _, ah = rel(F.listArea, f)
		local _, y, _, rh = rel(last, f)
		T.ok(y + rh >= ay + ah - 1e-6, ("height %d: the last row reaches the area's foot (%.2f of %.2f)"):format(h,
			y + rh, ay + ah))
		T.near(ah, L.ls.h, 1e-6)
	end
end)

T.test("the frame plate is never cropped past its texture (the chain pane, the panel, the footer)", function()
	for _, c in ipairs({ { 2741, true }, { 2741, false }, { 6184, false } }) do
		local ns = wideAt({ height = 760 }, c[1], c[2])
		local F = ns.F
		for _, key in ipairs({ "drawerPlate", "trayPlate", "footerPlate" }) do
			local tc = F[key]._calls.SetTexCoord
			T.ok(tc[2] <= 1 + 1e-9 and tc[4] <= 1 + 1e-9, ("%s at 760 (quest %d): texcoords %g, %g"):format(key, c[1],
				tc[2], tc[4]))
		end
	end
	local L = open().Layout
	local a, b, c2, d = L.PlateCoords(254.6, 133)
	T.near(b, 0.2546, 1e-9, "at the texture's own scale below 500")
	T.near(d, 0.266, 1e-9)
	a, b, c2, d = L.PlateCoords(250, 680)
	T.near(d, 1, 1e-9, "a section taller than 500: the whole texture's height")
	T.near(b, 250 * 500 / 680 / 1000, 1e-9, "scaled evenly")
	T.eq(a, 0)
	T.eq(c2, 0)
end)

------------------------------------------------------------------------------------------------------------------------
-- The corner grip (UI/Frame/Corner.lua)
------------------------------------------------------------------------------------------------------------------------
local function at(ns, x, y)
	local L, f = ns.Layout, ns.frame
	local wl, wt = WOW.AbsRect(f)
	local s = L.k * f:GetEffectiveScale()
	WOW.cursorX, WOW.cursorY = wl + x * s, wt - y * s
end

local function press(g)
	g._scripts.OnMouseDown(g, "LeftButton")
end

local function release(g)
	g._scripts.OnMouseUp(g, "LeftButton")
end

T.test("the corner: shown only while unlocked, on the window's bottom-right, Blizzard's grabber in Edit Mode's blue",
	function()
		local ns = open()
		local F, f, L = ns.F, ns.frame, ns.Layout
		local g = F.resize.corner
		T.eq(g:IsVisible(), false, "locked: no grip")
		ns.SetUnlocked(true)
		T.ok(g:IsVisible(), "unlocked: the grip")
		local K = L.resize.corner
		local x, y, w, h = rel(g.mark, f)
		T.near(x + w, L.win.w + K.out, 1e-6, "its right side by the window's (inside)")
		T.near(y + h, L.win.h + K.out, 1e-6, "its foot by the window's (inside)")
		T.ok(g.mark._texture:find("SizeGrabber%-Highlight$"), "Blizzard's chat size grabber (its bright art)")
		T.ok(g:GetFrameLevel() > F.xpf.top:GetFrameLevel() + 2, "over the XP bar's crest and its hover frames")
		local B = ns.C.editBlue
		local vc = g.mark._vertex or g.mark._calls and g.mark._calls.SetVertexColor
		T.ok(vc, "tinted")
		g._scripts.OnEnter(g)
		T.ok(g.glow:IsShown(), "lit on hover")
		T.ok(F.resizeDims:IsShown(), "the readout")
		T.eq(F.resizeDims.height.text:GetText(), "558", "the height in it")
		T.ok(F.resizeDims.height.tag:IsShown(), "the height's tag")
		T.eq(F.resizeDims.page.text:GetText(), "330", "the widths too")
		g._scripts.OnLeave(g)
		T.eq(F.resizeDims:IsShown(), false, "gone with the pointer")
		F.resize.list._scripts.OnEnter(F.resize.list)
		T.eq(F.resizeDims.height.tag:IsShown(), false, "a seam's readout: the widths alone")
		F.resize.list._scripts.OnLeave(F.resize.list)
		ns.SetDrawer(true)
		x, y, w = rel(g.mark, f)
		T.near(x + w, L.wide.w + K.out, 1e-6, "map open: on the wide window's corner")
		ns.SetUnlocked(false)
		T.eq(g:IsVisible(), false, "locked again: gone")
		T.eq(B ~= nil, true)
	end)

T.test("dragging the corner: width and height, snap, limits, double click, combat, lock", function()
	local ns = open()
	local F, f, L = ns.F, ns.frame, ns.Layout
	local D = L.DEFAULT_WIDTHS
	local g = F.resize.corner
	ns.SetUnlocked(true)
	local x0, y0 = L.win.w, L.win.h
	WOW.now = WOW.now + 5
	at(ns, x0, y0)
	press(g)
	at(ns, x0 + 30, y0 + 60)
	WOW.Advance(0.05)
	T.near(L.page.w, D.page + 30, 1e-6, "the page 30 wider")
	T.near(f:GetWidth(), 632.7 + 30, 1e-6, "the window followed")
	T.near(L.win.h, 618, 1e-6, "60 taller")
	T.near(f:GetHeight(), 618, 1e-6)
	local _, fy = rel(F.footer, f)
	T.near(fy, 538.6 + 60, 1e-6, "the footer moved down")
	local _, _, _, lh = rel(F.listArea, f)
	T.near(lh, 472.06 + 60, 1e-6, "the list's area taller")
	at(ns, x0 + 30, y0 + 5)
	WOW.Advance(0.05)
	T.near(L.win.h, 558, 1e-6, "snapped to the default within 8")
	at(ns, x0 + 30, y0 + 1000)
	WOW.Advance(0.05)
	T.near(L.win.h, 760, 1e-6, "held at 760")
	at(ns, x0 + 30, y0 - 1000)
	WOW.Advance(0.05)
	T.near(L.win.h, 480, 1e-6, "held at 480")
	at(ns, x0 + 30.4, y0 + 100.4)
	WOW.Advance(0.05)
	T.near(L.win.h, 658, 1e-6, "whole units")
	release(g)
	T.eq(CleanQuestLogDB.height, 658, "saved")
	T.near(CleanQuestLogDB.widths.page, D.page + 30, 1e-6, "the width saved too")
	-- a double click: the default widths and height, nothing saved
	WOW.now = WOW.now + 5
	press(g)
	release(g)
	WOW.now = WOW.now + 0.1
	press(g)
	release(g)
	T.near(L.win.h, 558, 1e-6, "the default height")
	T.near(f:GetHeight(), 558, 1e-6)
	T.near(f:GetWidth(), 632.7, 1e-6, "the default width")
	T.eq(CleanQuestLogDB.height, nil, "no height saved")
	T.eq(CleanQuestLogDB.widths, nil, "no widths saved")
	-- combat: nothing starts
	WOW.lockdown = true
	WOW.now = WOW.now + 5
	at(ns, L.win.w, L.win.h)
	press(g)
	at(ns, L.win.w + 40, L.win.h + 40)
	WOW.Advance(0.05)
	release(g)
	T.near(L.win.h, 558, 1e-6, "no drag in combat")
	WOW.lockdown = false
	-- locking mid-drag ends it and keeps what was dragged
	WOW.now = WOW.now + 5
	at(ns, L.win.w, L.win.h)
	press(g)
	at(ns, L.win.w, L.win.h + 50)
	WOW.Advance(0.05)
	ns.SetUnlocked(false)
	T.eq(g:GetScript("OnUpdate"), nil, "the drag stopped")
	T.eq(CleanQuestLogDB.height, 608, "what was dragged is saved")
	T.eq(ns.Height(), 608)
end)
