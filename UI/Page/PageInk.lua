-- Clean Quest Log: the page's ink: the title's rule and the headings', the drop cap (dropcap idea), a paragraph with a
-- link in its words.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local P = ns.PageText
local K = ns.PageKit

local U = ns.U

----------------------------------------
-- Soft rules (15 Dec 2026; the user: "stronger in the middle and ... fades out towards the edges ... softer"): every
-- divider on the page is two halves, clear at its ends and full at its middle, as the chain panel's (DrawerFrame.lua).
----------------------------------------
local Soft = {}
Soft.__index = Soft

-- A texture shaded from colour c1 at alpha a1 (its left, or with "VERTICAL" its bottom) to c2 at a2, on either API.
function K.Grad(t, o, c1, a1, c2, a2)
	ns.Gradient(t, o, c1[1], c1[2], c1[3], a1, c2[1], c2[2], c2[3], a2)
end

-- A soft rule on `parent`, colour c at alpha `a` in its middle; `vert` runs it top to bottom; `run`: full from its start, on
-- from words before it. Hidden until placed.
function K.SoftRule(parent, c, a, vert, run)
	local r = setmetatable({ vert = vert }, Soft)
	for i = 1, 2 do
		local t = parent:CreateTexture(nil, "ARTWORK")
		t:SetColorTexture(1, 1, 1, 1)
		local rise = (i == 1) ~= (vert == true) -- the left half, or the lower one: clear, then full
		ns.Paint(function()
			K.Grad(t, vert and "VERTICAL" or "HORIZONTAL", c, rise and not run and 0 or a, c, rise and a or 0)
		end)
		t:Hide()
		r[i] = t
	end
	r[2]:SetPoint("TOPLEFT", r[1], vert and "BOTTOMLEFT" or "TOPRIGHT", 0, 0)
	return r
end

-- Lays the rule from (x, y) units off rel's top left, `len` long and `th` thick, and shows it.
function Soft:Place(rel, x, y, len, th)
	local w, h = self.vert and th or len / 2, self.vert and len / 2 or th
	self[1]:ClearAllPoints()
	self[1]:SetPoint("TOPLEFT", rel, "TOPLEFT", U(x), -U(y))
	for i = 1, 2 do
		self[i]:SetSize(U(w), U(h))
		self[i]:Show()
	end
end

function Soft:Hide()
	self[1]:Hide()
	self[2]:Hide()
end

function Soft:IsShown()
	return self[1]:IsShown()
end

-- A colour's digits for a |c escape ("rrggbb").
function K.Hex(c)
	local function d(v)
		return math.floor(v * 255 + 0.5)
	end
	return string.format("%02x%02x%02x", d(c[1]), d(c[2]), d(c[3]))
end

-- A font string in colour c, returned; `lite`: light writing on the pinned rewards' plate (PagePlate.lua), with the
-- game's dark shadow under it (on the parchment, none: its shadow is touched only when that changes).
function K.Ink(fs, lite, c)
	fs:SetTextColor(c[1], c[2], c[3])
	if (fs.lite or false) ~= (lite or false) then
		fs.lite = lite or false
		fs:SetShadowOffset(lite and 1 or 0, lite and -1 or 0)
		fs:SetShadowColor(0, 0, 0, 1)
	end
	return fs
end

----------------------------------------
-- Ink rules: the page review's "Ledger caps" (14 Dec 2026), soft since 15 Dec
----------------------------------------
local function hairline(content)
	return K.SoftRule(content, C.rule, L.rules.alpha, nil, true)
end

-- A rule that runs on from words (round 61, docs/decisions/page-head.md): the title's (B.rule.line), from those of the line
-- under it, and each heading's. `run.gap` after them (they end at x, their middle `mid`) to `right`; none in less than
-- `run.least`.
function K.PlaceRun(ctx, rule, x, mid, right)
	local N = L.level.run
	local len = right - x - N.gap
	if len >= N.least then
		rule:Place(ctx.content, x + N.gap, mid + N.drop, len, L.rules.line)
	else
		rule:Hide()
	end
end

function K.BuildRules(B, content)
	B.rule = { line = hairline(content) }
end

function K.MAKE.headRules(content)
	return { line = hairline(content), Hide = function(self)
		self.line:Hide()
	end }
end

----------------------------------------
-- Drop cap (dropcap idea): the letter in Morpheus over two lines; the words beside it measured with a hidden
-- body-font string and drawn as two single lines; the rest wraps below.
----------------------------------------
-- The drop cap's strings: the letter, the two lines beside it, the rest, and the hidden measuring string.
function K.BuildDropCap(B, content)
	B.cap = ns.Text(content, L.type.reading, C.capInk, ns.MORPHEUS, "OVERLAY", false)
	B.cap:SetJustifyV("TOP")
	B.capLines = { ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false),
		ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false) }
	B.capRest = K.Para(content, P.body, C.ink)
	B.measure = ns.Text(content, P.body.size, C.ink, nil, "OVERLAY", false)
	B.cap:Hide()
	B.capLines[1]:Hide()
	B.capLines[2]:Hide()
	B.capRest:Hide()
	B.measure:Hide()
end

local QUOTES = { ["\226\128\156"] = true, ["\226\128\157"] = true, ["\226\128\152"] = true, ["\226\128\153"] = true,
	["\226\128\158"] = true, ["\194\171"] = true, ["\194\187"] = true }

-- The first letter (as CSS ::first-letter: punctuation before it comes along) and the text after it; nil when the
-- paragraph doesn't start with a letter or digit, or with a colour or texture escape.
local function splitFirst(text)
	text = (text or ""):gsub("^%s+", "")
	local pos, lead = 1, ""
	while true do
		local ch = text:match("^[%z\1-\127\194-\244][\128-\191]*", pos)
		if not ch or ch == "|" or ch:match("^[%s%c]$") then
			return nil
		end
		if ch:match("^%p$") or QUOTES[ch] then
			lead, pos = lead .. ch, pos + #ch
		else
			return lead .. ch, text:sub(pos + #ch)
		end
	end
end
ns.SplitFirstLetter = splitFirst

local function measure(text)
	local m = F.pageBlocks.measure
	m:SetText(text)
	return m:GetStringWidth() / L.k
end
K.Measure = measure

-- A space's width.
function K.Space()
	return measure("x x") - measure("xx")
end

-- The words from words[i] that fit `width` on one line (at least one), after `lead`; returns the line, next index.
local function fillLine(words, i, width, lead)
	local line, n = lead, 0
	while i <= #words do
		local try = (n == 0) and (lead .. words[i]) or (line .. " " .. words[i])
		if n > 0 and measure(try) > width then
			break
		end
		line, i, n = try, i + 1, n + 1
	end
	return line, i
end

----------------------------------------
-- A paragraph with a link in its words (the turn-in in the words, round 42, 21 Dec 2026)
----------------------------------------
-- The game wraps a string where it likes and tells nowhere where a word landed, so a paragraph holding a link is laid
-- here line by line, the breaks chosen together (Logic.EvenLines, round 65). K.LinkWords makes its words: `words` measured,
-- `show` drawn (the link's colour a "\1" in it, K.LinkText), the link the words[at] token, never broken: `pre` and `post`
-- the letters stuck to it (a quote, "'s", a full stop).
function K.LinkWords(before, name, after, tail)
	local words = {}
	for w in before:gmatch("%S+") do
		words[#words + 1] = w
	end
	local pre = (before ~= "" and not before:match("%s$") and table.remove(words)) or ""
	local post = after:match("^%S+") or ""
	local show = {}
	for i, w in ipairs(words) do
		show[i] = w
	end
	local at = #words + 1
	words[at] = pre .. name .. tail .. post
	show[at] = pre .. "\1" .. name .. tail .. "|r" .. post
	for w in after:sub(#post + 1):gmatch("%S+") do
		words[#words + 1] = w
		show[#show + 1] = w
	end
	return { words = words, show = show, at = at, pre = pre, name = name }
end

-- A wrapping string's lines are laid this much short of its width, so the game's own measure never wraps one again.
local SLACK = 1

-- The lines of `link`'s words: the first `n1` of width `w1` (the first after `lead`), the rest of `w2`. Returns the
-- lines (drawn) and where the link's name starts: its line and x.
local function layLines(link, n1, w1, w2, lead)
	local words, show, at = link.words, link.show, link.at
	local sp = K.Space()
	local ends = { [0] = -sp }
	for i = 1, #words do
		ends[i] = measure(lead .. table.concat(words, " ", 1, i))
	end
	local lines, i, hit = {}, 1, nil
	for n, j in ipairs(ns.Logic.EvenLines(ends, sp, n1, w1, w2, at)) do
		local ld = n == 1 and lead or ""
		if at >= i and at <= j then
			local head = ld .. table.concat(words, " ", i, at - 1) .. (at > i and " " or "")
			hit = { line = n, x = measure(head .. link.pre) }
		end
		lines[n] = ld .. table.concat(show, " ", i, j)
		i = j + 1
	end
	return lines, hit
end

-- A link paragraph without the drop cap in `fs` at `top`; returns its height and the link's place { fs, raw, x, y }
-- (the string holding it, undyed; the name's left; its line's top).
function K.PlaceLinkPara(fs, spec, x0, top, W, link)
	local lines, hit = layLines(link, 0, W - SLACK, W - SLACK, "")
	local raw = table.concat(lines, "\n")
	K.PlacePara(fs, spec, x0, top, W, K.LinkText(raw))
	return #lines * spec.lh, { fs = fs, raw = raw, x = x0 + hit.x, y = top + (hit.line - 1) * spec.lh }
end

-- Places `text` (or `link`'s words) as a drop-cap paragraph at `top`; returns its height (and with a link its place,
-- as K.PlaceLinkPara), or nil when it has no first letter or the link comes first.
local function placeDropCap(spec, x0, top, W, text, link)
	local B = F.pageBlocks
	local D = L.dropcap
	local letter, rest
	if link then
		if link.at == 1 then
			return nil
		end
		letter, rest = splitFirst(link.words[1])
		if letter then
			link.lead = rest == "" and " " or ""
			if rest == "" then
				table.remove(link.words, 1)
				table.remove(link.show, 1)
				link.at = link.at - 1
			else
				link.words[1], link.show[1] = rest, rest
			end
		end
	else
		letter, rest = splitFirst(text)
	end
	if not letter then
		return nil
	end
	local lh, size = spec.lh, spec.size
	-- Line 1's cap top (its string sits half a leading down); the letter sized so its cap reaches line 2's baseline.
	local inkTop = top + (lh - size) / 2 + D.friz.top * size
	local capSize = ((D.lines - 1) * lh + D.friz.cap * size) / D.morpheus.cap
	ns.SetFontSize(B.cap, capSize, ns.MORPHEUS)
	B.cap:SetText(letter)
	B.cap:ClearAllPoints()
	B.cap:SetPoint("TOPLEFT", F.pageContent, "TOPLEFT", U(x0), -U(inkTop - D.morpheus.top * capSize))
	B.cap:Show()
	local indent = B.cap:GetStringWidth() / L.k + D.gap
	if link then
		return K.PlaceCapLines(B, spec, x0, top, W, indent, link)
	end
	local words = {}
	for w in rest:gmatch("%S+") do
		words[#words + 1] = w
	end
	local i = 1
	for n = 1, D.lines do
		local fs = B.capLines[n]
		local line
		line, i = fillLine(words, i, W - indent, (n == 1 and rest:match("^%s")) and " " or "")
		fs:SetText(line)
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", F.pageContent, "TOPLEFT", U(x0 + indent), -U(top + (n - 1) * lh + (lh - size) / 2))
		fs:SetShown(line:find("%S") ~= nil)
	end
	local h = D.lines * lh
	if i <= #words then
		h = h + K.PlacePara(B.capRest, spec, x0, top + h, W, table.concat(words, " ", i))
	end
	return h
end
K.PlaceDropCap = placeDropCap

-- The drop cap's lines for a link paragraph: D.lines beside the letter, the rest under it in one string.
function K.PlaceCapLines(B, spec, x0, top, W, indent, link)
	local n1, lh, size = L.dropcap.lines, spec.lh, spec.size
	local lines, hit = layLines(link, n1, W - indent, W - SLACK, link.lead)
	for n = 1, n1 do
		local fs, line = B.capLines[n], lines[n] or ""
		fs:SetText(K.LinkText(line))
		fs:ClearAllPoints()
		fs:SetPoint("TOPLEFT", F.pageContent, "TOPLEFT", U(x0 + indent), -U(top + (n - 1) * lh + (lh - size) / 2))
		fs:SetShown(line:find("%S") ~= nil)
	end
	local rest = {}
	for n = n1 + 1, #lines do
		rest[#rest + 1] = lines[n]
	end
	local under = table.concat(rest, "\n")
	if #rest > 0 then
		K.PlacePara(B.capRest, spec, x0, top + n1 * lh, W, K.LinkText(under))
	end
	local beside = hit.line <= n1
	return (n1 + #rest) * lh, { fs = beside and B.capLines[hit.line] or B.capRest,
		raw = beside and lines[hit.line] or under, x = (beside and (x0 + indent) or x0) + hit.x, y = top + (hit.line - 1) * lh }
end
