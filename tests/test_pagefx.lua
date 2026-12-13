-- pagefx: the page's two ideas against the mock (index.html 263-268; tests/fixtures/boxes.lua, measured with both on):
-- ink rules (the title 9 taller with the knot and its lines in a band at its bottom; a rule after each heading to an
-- end diamond) and the drop cap (the first paragraph's first letter across two lines, the words beside it measured,
-- the rest full width), each with its off state; all of it drawn inside the page's scrolling content.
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
	local ns = T.Load({ cdb = { selected = sel } })
	ns.Show()
	return ns
end

-- A page region's box in the mock's window units: the page moved up under its header (build 1: its scroll area's
-- top from the mock's 66 to Layout ps.y), so y is measured back from where the mock's page starts.
local MOCK_PS_Y = B.states.default.boxes["div#ps"].y

local function box(ns, region)
	local wl, wt = WOW.AbsRect(ns.frame)
	local l, t, r, b = WOW.AbsRect(region)
	return { x = l - wl, y = wt - t - (ns.Layout.ps.y - MOCK_PS_Y), w = r - l, h = t - b }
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

------------------------------------------------------------------------------------------------------------------------
T.test("ink rules under the title: 9 more below it, the knot and its lines where the mock draws them", function()
	for _, st in ipairs({ { "default", 6184 }, { "progress", 92069 }, { "longchain", 3509 } }) do
		local D = B.states[st[1]].boxes
		local ns = open(st[2])
		local bl = blocks(ns)
		local mph = D["div#ps>div.ph:0"]
		local lines = math.floor((mph.h - 9) / MOCK_TITLE_LH + 0.5)
		local dT = lines * (MOCK_TITLE_LH - ns.Type.adv.title)
		local ph = { x = mph.x, y = mph.y, w = mph.w, h = mph.h - dT }
		local top = pageTop(ns)
		near(top + bl.title.top, ph.y, st[1] .. " title top")
		near(bl.title.h, ph.h, st[1] .. " title block (.ph) height, in the scale's title lines")
		-- the next block where the mock has it (less the title's difference): the chips, or the 7-unit spacer
		local nxt = bl[2]
		local m = D["div#ps>div.stt:1"] or D["div#ps>div:1"]
		near(top + nxt.top, m.y - dT, st[1] .. " " .. nxt.kind .. " top")
		-- the band: 7 high at the bottom of the block; the knot centred on the content width. That width is fixed at
		-- the mock's with its scrollbar (PLAN.md 4.6), so on the long-chain page, which doesn't scroll in the mock
		-- (389.2 wide), it sits 4.3 further left than the mock's.
		local W = ns.Layout.ps.contentW
		if st[1] ~= "longchain" then
			near(ph.w, W, st[1] .. " content width")
		end
		local R = ns.F.pageBlocks.rule
		local band = ph.y + ph.h - 7
		local k = box(ns, R.knot)
		near(k.x, ph.x + W / 2 - 11, "knot x")
		near(k.y, band, "knot y")
		near(k.w, 22, "knot w")
		near(k.h, 7, "knot h")
		local l, r = box(ns, R.left), box(ns, R.right)
		near(l.x, ph.x, "left line x")
		near(l.x + l.w, ph.x + W / 2 - 9.5, "left line end")
		near(r.x, ph.x + W / 2 + 9.5, "right line x")
		near(r.x + r.w, ph.x + W, "right line end")
		near(l.y, band + 3, "left line y")
		near(r.y, band + 3, "right line y")
		near(l.h, 1, "1 unit")
		T.eq(R.left:GetTexture(), "color")
		T.ok(R.knot:IsShown() and R.left:IsShown() and R.right:IsShown(), "shown")
	end
end)

T.test("ink rules after headings: a line from the text to an end diamond at the right edge", function()
	local D = B.states.default.boxes
	local ns = open(6184)
	local P = ns.F.pageBlocks
	local top = pageTop(ns)
	local heads = {}
	for _, b in ipairs(ns.F.pageStack) do
		if b.kind == "heading" then
			heads[#heads + 1] = b
		end
	end
	T.eq(#heads, 2, "Description and Rewards")
	local h3 = D["div#ps>h3:0"]
	local right = h3.x + h3.w
	for i, hb in ipairs(heads) do
		local fs, r = P.heads[i], P.headRules[i]
		T.ok(r.line:IsShown() and r.diamond:IsShown(), "rule " .. i)
		local y = top + hb.top + (ns.Type.adv.heading - 6) / 2 -- the 6-unit band centred on the heading's line box
		local line, dia = box(ns, r.line), box(ns, r.diamond)
		local textEnd = box(ns, fs).x + fs:GetStringWidth()
		near(line.x, textEnd + 8, "line starts 8 after the text")
		near(line.x + line.w, right - 8, "line ends 8 short of the edge")
		near(line.y, y + 2.5, "line y")
		near(line.h, 1, "line h")
		near(dia.x, right - 6, "diamond x")
		near(dia.y, y, "diamond y")
		near(dia.w, 6, "diamond w")
		near(dia.h, 6, "diamond h")
		T.eq(dia.x + dia.w, right)
	end
	T.eq(P.headRules[1].diamond:GetTexture(), ns.MEDIA .. "RuleEnd")
	-- a page with one heading uses one rule; the other hides
	ns.SelectQuest(2741)
	T.ok(P.headRules[1].line:IsShown(), "Rewards' rule")
	T.eq(P.headRules[2].line:IsShown(), false, "no second rule")
end)

T.test("ink rules off: no knot, lines or heading rules, and the page 9 higher", function()
	local ns = open(6184)
	local before = blocks(ns)
	local chipsTop, titleH = before.chips.top, before.title.h
	ns.SetIdea("rules", false)
	local P = ns.F.pageBlocks
	local bl = blocks(ns)
	T.ok(not P.rule.knot:IsShown() and not P.rule.left:IsShown() and not P.rule.right:IsShown(), "no title rule")
	for _, r in ipairs(P.headRules) do
		T.ok(not r.line:IsShown() and not r.diamond:IsShown(), "no heading rule")
	end
	near(bl.title.h, titleH - 9, "title block")
	near(bl.chips.top, chipsTop - 9, "chips 9 higher")
	ns.SetIdea("rules", true)
	near(blocks(ns).chips.top, chipsTop, "back")
end)

------------------------------------------------------------------------------------------------------------------------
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
	near(ob.top - (bl.chips.top + bl.chips.h), p0.y - (stt.y + stt.h), "the paragraph the mock's gap under the chips")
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
	T.eq(table.concat({ P.cap:GetTextColor() }, ","), table.concat(ns.C.link, ",") .. ",1")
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
	T.eq(P.cap:GetText() .. P.capLines[1]:GetText() .. " " .. P.capLines[2]:GetText() .. " " .. P.capRest:GetText(), text)
	near(ob.h, 3 * lh, "two lines beside the letter + the rest")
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
	near(blocks(ns).objective.h, ns.Type.adv.reading, "one stub line")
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

------------------------------------------------------------------------------------------------------------------------
T.test("the rules and drop cap draw in the page's scrolling content, over the parchment", function()
	local ns = open(6184)
	local P = ns.F.pageBlocks
	local content = ns.F.pageContent
	local parts = { P.rule.knot, P.rule.left, P.rule.right, P.cap, P.capLines[1], P.capLines[2], P.capRest,
		P.headRules[1].line, P.headRules[1].diamond }
	for i, r in ipairs(parts) do
		T.eq(r:GetParent(), content, "part " .. i .. " in the content")
		T.ok(r:GetDrawLayer() == "ARTWORK" or r:GetDrawLayer() == "OVERLAY", "part " .. i .. " above BACKGROUND")
	end
	T.eq(P.measure:IsShown(), false, "the measuring string never shows")
	-- the content frame (holding them) sits above the pane with the parchment, and scrolls
	T.ok(content:GetFrameLevel() > ns.F.page:GetFrameLevel(), "over the parchment's frame")
	local y0 = box(ns, P.rule.knot).y
	ns.F.pageHeight = 1000
	ns.ScrollPage(40)
	near(box(ns, P.rule.knot).y, y0 - 40, "scrolls with the page")
end)
