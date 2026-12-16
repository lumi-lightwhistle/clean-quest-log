-- Clean Quest Log: the page's ink: rules under the title and headings (rules idea), the drop cap (dropcap idea).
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
	local ok = CreateColor and pcall(t.SetGradient, t, o, CreateColor(c1[1], c1[2], c1[3], a1),
		CreateColor(c2[1], c2[2], c2[3], a2))
	if not ok then
		pcall(t.SetGradientAlpha, t, o, c1[1], c1[2], c1[3], a1, c2[1], c2[2], c2[3], a2)
	end
end

-- A soft rule on `parent`, colour c at alpha `a` in its middle; `vert` runs it top to bottom. Hidden until placed.
function K.SoftRule(parent, c, a, vert)
	local r = setmetatable({ vert = vert }, Soft)
	for i = 1, 2 do
		local t = parent:CreateTexture(nil, "ARTWORK")
		t:SetColorTexture(1, 1, 1, 1)
		local rise = (i == 1) ~= (vert == true) -- the left half, or the lower one: clear, then full
		K.Grad(t, vert and "VERTICAL" or "HORIZONTAL", c, rise and 0 or a, c, rise and a or 0)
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
-- Ink rules (rules idea): the page review's "Ledger caps" (14 Dec 2026), soft since 15 Dec
----------------------------------------
local function hairline(content)
	return K.SoftRule(content, C.rule, L.rules.alpha)
end

-- The title's rule (B.rule.line): the full width, hidden until placed.
function K.BuildRules(B, content)
	B.rule = { line = hairline(content) }
end

-- The title's rule, L.rules.gap under the title (the block grows by the gap and the line).
function K.PlaceTitleRules(ctx, top, th)
	local R = L.rules
	ctx.B.rule.line:Place(ctx.content, ctx.x0, top + th + R.gap, ctx.W, R.line)
	return th + R.gap + R.line
end

function K.MAKE.headRules(content)
	return { line = hairline(content), Hide = function(self)
		self.line:Hide()
	end }
end

-- A heading's rule: the full width, head.gap under its line; returns what it adds to the block.
function K.PlaceHeadingRule(ctx, fs, top)
	local R = L.rules
	K.Next(ctx, "headRules").line:Place(ctx.content, ctx.x0, top + P.head.lh + R.head.gap, ctx.W, R.line)
	return R.head.gap + R.line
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

-- Places `text` as a drop-cap paragraph at `top`; returns its height, or nil when it has no first letter.
local function placeDropCap(spec, x0, top, W, text)
	local B = F.pageBlocks
	local D = L.dropcap
	local letter, rest = splitFirst(text)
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
