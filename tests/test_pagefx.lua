-- pagefx: the page's ink against the mock (index.html 263-268; tests/fixtures/boxes.lua, measured with both on):
-- ink rules (the title 9 taller with the knot and its lines in a band at its bottom; a rule after each heading to an
-- end diamond; always drawn since 17 Dec 2026) and the drop cap idea (the first paragraph's first letter across two
-- lines, the words beside it measured, the rest full width) with its off state; all of it drawn inside the page's
-- scrolling content.
local B = dofile(CQL_ROOT .. "/tests/fixtures/boxes.lua")
local TOL = 0.05
-- The mock's boxes were measured at its own sizes (the title 19 on 21.85, text 14 on 17.5); the page now takes the
-- type scale (Core/Type.lua, 13 Dec 2026), so positions that follow a title line are moved by the difference.
local MOCK_TITLE_LH = 21.85

local function open(sel, prep)
	T.MockLog()
	if prep then
		prep()
	end
	T.FakeQuestie()
	-- the rewards in the page's flow, where a block goes that fits no pinned step (no room for the pin here), as these
	-- tests measure the page's stack (the pinned block: tests/test_looks.lua)
	local ns = T.Load({ cdb = { selected = sel } })
	ns.Layout.rw.pin.share = 0
	ns.Show()
	ns.OpenSwap() -- the quest's page, in the list's place
	return ns
end

-- 6184's text four times over: a page taller than the panel (the page has the whole panel since 17 Dec 2026, and
-- every mock quest fits it).
local function long()
	local q = WOW.quests[6184]
	q.desc = q.desc .. "\n\n" .. q.desc .. "\n\n" .. q.desc .. "\n\n" .. q.desc
end

-- A page region's box in the mock's window units: the page moved up under its header (build 1: its scroll area's
-- top from the mock's 66 to Layout ps.y), so y is measured back from where the mock's page starts; and Map mode puts
-- the page in its panel (Layout ps.x), so x is measured back from the mock's page text's left. Map mode's page is narrower
-- than the mock's (Layout ps.contentW): right edges are checked against that width.
local MOCK_PS = B.states.default.boxes["div#ps"]
local MOCK_TEXT_X = B.states.default.boxes["div#ps>div.ph:0"].x -- the page text's left

local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	local P = ns.Layout.ps
	-- a chain's header stands over the page's text (round 44 part 2): measured back to where the page starts without it
	local bar = ns.F.pageBar or 0
	local up = bar > 0 and bar + ns.Layout.chainBar.padT - P.padT or 0
	return { x = l - wl - (P.x + P.padL - MOCK_TEXT_X), y = wt - t - (P.y - MOCK_PS.y) - up, w = r - l, h = t - b }
end

local function near(a, b, what)
	T.near(a, b, TOL, what)
end

local function blocks(ns)
	local out = {}
	for _, b in ipairs(ns.F.pageStack) do
		out[#out + 1] = b
		out[b.kind] = out[b.kind] or b
	end
	return out
end

-- The page content's top in window units (the blocks' tops are measured from it).
local function pageTop(ns)
	return box(ns, ns.F.pageContent).y
end

----------------------------------------
-- Ink rules: the page review's "Ledger caps" (14 Dec 2026): a hairline running on beside each heading (the title's from
-- the level's words since round 61, 23 Dec 2026); the headings as written (the user dropped the capitals, 14 Dec 2026).
-- Soft since 15 Dec 2026: two even halves, full where the words end, clear at the text's right end. Returns the whole box.
local function hairline(ns, r, what)
	local R = ns.Layout.rules
	for i = 1, 2 do
		near(box(ns, r[i]).h, R.line, what .. " height")
		T.eq(r[i]:GetTexture(), "color")
		T.ok(r[i]:IsShown(), what .. " shown")
	end
	local a, b = box(ns, r[1]), box(ns, r[2])
	near(b.x, a.x + a.w, what .. ": the halves meet")
	near(b.w, a.w, what .. ": even halves")
	near(b.y, a.y, what .. ": on one line")
	local g1, g2 = r[1]._calls.SetGradient, r[2]._calls.SetGradient
	local al = R.alpha
	T.eq(table.concat({ g1[1], g1[2].a, g1[3].a, g2[2].a, g2[3].a }, " "), table.concat({ "HORIZONTAL", al, al, al, 0 }, " "),
		what .. ": fades at its end only")
	return { x = a.x, y = a.y, w = a.w + b.w, h = a.h }
end

T.test("the rule under the title: on from the level's words, full where it starts, clear at its end; the title its lines alone",
	function()
	for _, id in ipairs({ 6184, 92069, 3509 }) do
		local ns = open(id)
		local L, r = ns.Layout, ns.F.pageBlocks.rule.line
		local bl = blocks(ns)
		local pad = ns.F.pageBar > 0 and L.chainBar.padT or L.ps.padT -- under the chain header, or the page's top
		near(bl.title.top, pad, id .. " title at its top pad")
		local lines = bl.title.h / ns.PageText.title.lh
		near(lines, math.floor(lines + 0.5), id .. " whole title lines, nothing under them")
		near(bl[2].top, bl.title.top + bl.title.h + L.block.level.mt, id .. " the level under it")
		local a, b = box(ns, r[1]), box(ns, r[2])
		near(a.h, L.rules.line, id .. " a hairline")
		near(a.y, pageTop(ns) + bl.level.top + bl.level.h / 2 + L.level.run.drop, id .. " on the words' middle")
		near(b.x, a.x + a.w, id .. " the halves meet")
		local g1, g2, al = r[1]._calls.SetGradient, r[2]._calls.SetGradient, L.rules.alpha
		T.eq(table.concat({ g1[2].a, g1[3].a, g2[2].a, g2[3].a }, " "), table.concat({ al, al, al, 0 }, " "), "fades at its end only")
	end
end)

T.test("ink rules after headings: as written in ink, a hairline on from the words' middle to the text's right end", function()
	local ns = open(6184)
	local L = ns.Layout
	local P = ns.F.pageBlocks
	local top = pageTop(ns)
	local heads = {}
	for _, b in ipairs(ns.F.pageStack) do
		if b.kind == "heading" then
			heads[#heads + 1] = b
		end
	end
	T.eq(#heads, 2, "Description and Rewards")
	T.eq(P.heads[1]:GetText(), "Description", "as written: no capitals (the user, 14 Dec 2026)")
	T.eq(P.heads[2]:GetText(), "Rewards")
	local font, size = P.heads[1]:GetFont()
	T.eq(font, ns.FRIZ, "Friz")
	near(size, ns.Type.reading, "the reading size")
	T.eq(table.concat({ P.heads[1]:GetTextColor() }, ","), table.concat(ns.C.ink, ",") .. ",1")
	for i, hb in ipairs(heads) do
		local fs, r = P.heads[i], P.headRules[i]
		local b = hairline(ns, r.line, "rule " .. i)
		local words = box(ns, fs).x + fs:GetStringWidth()
		near(b.x, words + L.level.run.gap, "its gap after the words")
		near(b.x + b.w, box(ns, fs).x + L.ps.contentW, "to the text's right end")
		near(b.y, top + hb.top + L.rules.head.lh / 2 + L.level.run.drop, "on the words' middle")
		near(hb.h, L.rules.head.lh, "the block: its line alone")
	end
	-- a page with one heading uses one rule; the other hides
	ns.SelectQuest(2741)
	T.ok(P.headRules[1].line:IsShown(), "Rewards' rule")
	T.eq(P.headRules[2].line:IsShown(), false, "no second rule")
	-- nothing to choose: no reward label (round 2's "Short")
	for _, l in ipairs(P.labels or {}) do
		T.eq(l:IsShown(), false, "no label")
	end
end)

----------------------------------------
T.test("drop cap: the objective's first letter across two lines, the words beside it, the rest full width", function()
	local D = B.states.default.boxes
	-- long enough to leave a rest under the two lines (the stub's text is 7 units a character)
	local text = "Travel to Chillwind Camp in the Western Plaguelands and meet up with your contact, Flint Shadowmore."
		.. " He will tell you what he has learned."
	local ns = open(6184, function()
		WOW.quests[6184].obj = text
	end)
	local P = ns.F.pageBlocks
	local L = ns.Layout
	local DC = L.dropcap
	local bl = blocks(ns)
	local ob = bl.objective
	local top = pageTop(ns)
	local p0 = D["div#ps>p:0"]
	local stt = D["div#ps>div.stt:1"]
	near(ob.top - (bl.level.top + bl.level.h), L.block.level.mb, "the paragraph its gap under the level line")
	local lh, size = ns.Type.adv.reading, ns.Type.reading
	T.eq(P.cap:GetText(), "T")
	T.eq(P.objective:IsShown(), false, "the plain paragraph hidden")
	-- the letter: Morpheus, #7c1d04, its cap from line 1's cap top to line 2's baseline (a reading line + its cap)
	local font, got = P.cap:GetFont()
	T.eq(font, ns.MORPHEUS)
	local capSize = (lh + DC.friz.cap * size) / DC.morpheus.cap
	near(got, capSize, "letter size")
	-- line 1's cap top to line 2's baseline: one line box plus a body cap (27.3 in the mock's fonts, 25.6 in the scale)
	near(capSize * DC.morpheus.cap, lh + DC.friz.cap * size, "cap height spans the two lines")
	local c = box(ns, P.cap)
	near(c.x, p0.x, "letter x")
	local capTop = top + ob.top + (lh - size) / 2 + DC.friz.top * size
	near(c.y + DC.morpheus.top * capSize, capTop, "letter's cap top on line 1's")
	T.eq(table.concat({ P.cap:GetTextColor() }, ","), table.concat(ns.C.capInk, ",") .. ",1", "in ink (the page review)")
	-- the two lines beside it: the letter's width + 4 in, one line box apart, single lines
	local indent = P.cap:GetStringWidth() + DC.gap
	local l1, l2 = box(ns, P.capLines[1]), box(ns, P.capLines[2])
	near(l1.x, p0.x + indent, "line 1 x")
	near(l2.x, p0.x + indent, "line 2 x")
	near(l1.y, top + ob.top + (lh - size) / 2, "line 1 y")
	near(l2.y, top + ob.top + (lh - size) / 2 + lh, "line 2 y")
	local avail = L.ps.contentW - indent
	for n = 1, 2 do
		local fs = P.capLines[n]
		T.ok(fs:GetStringWidth() <= avail, "line " .. n .. " fits")
		local more = n == 1 and P.capLines[2]:GetText() or P.capRest:GetText()
		local next = more:match("^(%S+)")
		T.ok(next and (fs:GetStringWidth() + (1 + #next) * 7 > avail), "line " .. n .. " takes every word that fits")
	end
	-- the rest wraps full width under them; nothing is lost
	local rest = box(ns, P.capRest)
	near(rest.x, p0.x, "rest x")
	near(rest.y, top + ob.top + 2 * lh + (lh - size) / 2, "rest y")
	near(P.capRest:GetWidth(), L.ps.contentW, "rest width")
	-- the turn-in's name in the words is its link (tests/test_turnin.lua): read without its colour and icon
	local read = P.cap:GetText() .. P.capLines[1]:GetText() .. " " .. P.capLines[2]:GetText() .. " " .. P.capRest:GetText()
	T.eq((read:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " "):gsub("  +", " "):gsub(" %.", ".")), text)
	local restLines = select(2, P.capRest:GetText():gsub("\n", "")) + 1 -- laid here, the stub's 7 a character
	near(ob.h, (2 + restLines) * lh, "two lines beside the letter + the rest")
	-- only the first paragraph: the description's are plain
	T.ok(P.paras[1]:IsShown() and P.paras[1]:GetText():find("^The only information"), "description plain")
end)

T.test("drop cap off: the plain paragraph; on again: the letter", function()
	local ns = open(6184)
	local P = ns.F.pageBlocks
	ns.SetIdea("dropcap", false)
	T.ok(P.objective:IsShown(), "plain")
	T.eq(P.objective:GetText():sub(1, 6), "Travel")
	T.ok(not P.cap:IsShown() and not P.capLines[1]:IsShown() and not P.capLines[2]:IsShown()
		and not P.capRest:IsShown(), "no drop-cap parts")
	local lines = select(2, P.objective:GetText():gsub("\n", "")) + 1 -- laid line by line, with the turn-in in its words
	near(blocks(ns).objective.h, lines * ns.Type.adv.reading, "its lines")
	ns.SetIdea("dropcap", true)
	T.ok(P.cap:IsShown() and not P.objective:IsShown(), "the letter back")
end)

T.test("drop cap: the first description paragraph when there's no objective; short, quoted and odd starts", function()
	local ns = open(2741, function()
		WOW.quests[2741].obj = nil
		WOW.quests[2741].desc = "\"Go.\"\n\nSecond paragraph."
	end)
	local P = ns.F.pageBlocks
	T.eq(P.cap:GetText(), "\"G", "punctuation comes with the letter")
	T.eq(P.capLines[1]:GetText(), "o.\"")
	T.eq(P.capLines[2]:IsShown(), false, "nothing for line 2")
	T.eq(P.capRest:IsShown(), false)
	local para
	for _, b in ipairs(ns.F.pageStack) do
		if b.kind == "para" then
			para = para or b
		end
	end
	near(para.h, 2 * ns.Type.adv.reading, "still two lines high")
	T.eq(P.paras[1]:IsShown(), false, "its plain string hidden")
	T.ok(P.paras[2]:IsShown() and P.paras[2]:GetText() == "Second paragraph.", "the next is plain")
	-- first letters as ::first-letter takes them
	local S = ns.SplitFirstLetter
	local function split(s)
		local a, b = S(s)
		return tostring(a) .. "|" .. tostring(b)
	end
	T.eq(split("Travel to"), "T|ravel to")
	T.eq(split("  A quest"), "A| quest")
	T.eq(split("3 wolves"), "3| wolves")
	T.eq(split("\226\128\156Hello\226\128\157"), "\226\128\156H|ello\226\128\157", "a curly quote comes along")
	T.eq(split("..."), "nil|nil", "punctuation only")
	T.eq(split("\195\137b\195\168ne"), "\195\137|b\195\168ne", "a two-byte letter")
	T.eq(split("|cffff0000Red|r"), "nil|nil", "a colour code")
	T.eq(split(""), "nil|nil")
	-- a one-letter word: line 1 starts with its space
	ns = open(2741, function()
		WOW.quests[2741].obj = "A quest."
	end)
	P = ns.F.pageBlocks
	T.eq(P.cap:GetText(), "A")
	T.eq(P.capLines[1]:GetText(), " quest.")
end)

----------------------------------------
T.test("the rules and drop cap draw in the page's scrolling content, over the parchment", function()
	local ns = open(6184)
	local P = ns.F.pageBlocks
	local content = ns.F.pageContent
	local parts = { P.rule.line[1], P.rule.line[2], P.cap, P.capLines[1], P.capLines[2], P.capRest, P.headRules[1].line[1],
		P.headRules[1].line[2] }
	for i, r in ipairs(parts) do
		T.eq(r:GetParent(), content, "part " .. i .. " in the content")
		T.ok(r:GetDrawLayer() == "ARTWORK" or r:GetDrawLayer() == "OVERLAY", "part " .. i .. " above BACKGROUND")
	end
	T.eq(P.measure:IsShown(), false, "the measuring string never shows")
	-- the content frame (holding them) sits above the pane with the parchment, and scrolls
	T.ok(content:GetFrameLevel() > ns.F.page:GetFrameLevel(), "over the parchment's frame")
	local y0 = box(ns, P.rule.line[1]).y
	ns.F.pageHeight = 1000
	ns.ScrollPage(40)
	near(box(ns, P.rule.line[1]).y, y0 - 40, "scrolls with the page")
	near(box(ns, P.rule.line[2]).y, y0 - 40, "both halves")
end)

----------------------------------------
-- The page review's "Soft fade" and "Only when needed" (14 Dec 2026)
----------------------------------------
T.test("the foot fades while there is more below: the pane's art cut to the strip, clear at the top", function()
	local ns = open(6184, long)
	local L, F = ns.Layout, ns.F
	local fr = F.pageFadeFrame
	T.ok(F.pageHeight > L.ps.h, "the page overflows")
	T.ok(fr:IsShown(), "faded at the top of the page")
	local fb, ab = box(ns, fr), box(ns, F.pageArea)
	near(fb.h, L.ps.fade, "the last 22 units")
	near(fb.y + fb.h, ab.y + ab.h, "at the scroll area's foot")
	T.ok(fb.x + fb.w <= ab.x + ab.w - L.ps.bar.right - L.ps.bar.w, "short of the scroll bar")
	T.ok(fr:GetFrameLevel() > F.pageContent:GetFrameLevel(), "over the text")
	T.ok(fr:GetFrameLevel() < F.pageGrip:GetFrameLevel(), "under the bar's grip")
	T.ok(not fr:IsMouseEnabled(), "clicks go through")
	ns.ScrollPage(10000)
	T.eq(fr:IsShown(), false, "at the end: nothing more, no fade")
	ns.ScrollPage(-10)
	T.ok(fr:IsShown(), "more below again")
	ns.SelectQuest(2741)
	if F.pageHeight <= L.ps.h then
		T.eq(fr:IsShown(), false, "a page that fits: no fade")
	end
end)

T.test("the scroll bar: 3 wide at the page's right edge, under the corner, short of the foot, shown only while the pointer is on the page", function()
	local ns = open(6184, long)
	local L, F = ns.Layout, ns.F
	local thumb = F.pageThumb
	T.ok(thumb:IsShown(), "a bar: the page overflows")
	local tb, ab = box(ns, thumb), box(ns, F.pageArea)
	near(tb.w, L.ps.bar.w, "3 wide")
	near(ab.x + ab.w - (tb.x + tb.w), L.ps.bar.right, "at the right edge")
	near(tb.y, ab.y + L.ps.bar.top, "under the corner's metal")
	WOW.Advance(0.1)
	T.eq(thumb:GetAlpha(), 0, "hidden at rest")
	WOW.mouseOver[F.page] = true
	WOW.Advance(1)
	T.eq(thumb:GetAlpha(), 1, "shown with the pointer on the page")
	WOW.mouseOver[F.page] = nil
	WOW.Advance(1)
	T.eq(thumb:GetAlpha(), 0, "gone when it leaves")
	ns.ScrollPage(40)
	near(ab.x + ab.w - (box(ns, thumb).x + box(ns, thumb).w), L.ps.bar.right, "kept there on a scroll")
	ns.ScrollPage(10000)
	tb = box(ns, thumb)
	near(tb.y + tb.h, ab.y + ab.h - L.ps.bar.foot, "at the end: its foot's gap over the page's")
end)

T.test("the scroll bars fade in softly and are gone at once when the pointer leaves", function()
	local ns = open(6184, long)
	local F, FD = ns.F, ns.Layout.barFade
	local thumb = F.pageThumb
	WOW.Advance(0.1)
	WOW.mouseOver[F.page] = true
	WOW.Advance(FD.inT / 2) -- the next check (a 0.05 s phase), then part of the fade in
	local a = thumb:GetAlpha()
	T.ok(a > 0 and a < 1, "part way in: " .. a)
	WOW.Advance(FD.inT)
	T.eq(thumb:GetAlpha(), 1, "in")
	WOW.mouseOver[F.page] = nil
	WOW.Advance(0.05) -- the next check
	T.eq(thumb:GetAlpha(), 0, "gone at the first check after the pointer leaves")
	WOW.mouseOver[F.page] = true
	WOW.Advance(FD.inT / 2)
	WOW.mouseOver[F.page] = nil
	WOW.Advance(0.05)
	T.eq(thumb:GetAlpha(), 0, "gone mid fade too")
	WOW.mouseOver[F.page] = true
	WOW.Advance(1)
	T.eq(thumb:GetAlpha(), 1, "and back in")
end)

