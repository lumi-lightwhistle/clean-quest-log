-- Clean Quest Log: the page's ink: rules under the title and headings (rules idea), the drop cap (dropcap idea).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local max = math.max
local P = ns.PageText
local K = ns.PageKit

local U = ns.U

----------------------------------------
-- Ink rules (rules idea)
----------------------------------------
-- The title's rules (B.rule): the knot and a line each side, hidden until placed.
function K.BuildRules(B, content)
	local R = L.rules
	B.rule = {
		left = ns.Solid(content, "ARTWORK", C.rule[1], C.rule[2], C.rule[3], 1),
		right = ns.Solid(content, "ARTWORK", C.rule[1], C.rule[2], C.rule[3], 1),
		knot = content:CreateTexture(nil, "ARTWORK", nil, 1),
	}
	ns.Media(B.rule.knot, "RuleKnot")
	B.rule.knot:SetSize(U(R.knot.w), U(R.knot.h))
	B.rule.left:SetHeight(U(R.line))
	B.rule.right:SetHeight(U(R.line))
	for _, t in pairs(B.rule) do
		t:Hide()
	end
end

-- The title's rules: the knot and a line each side, in a band under the title (the block grows by R.pad).
function K.PlaceTitleRules(ctx, top, th)
	local content, W, x0 = ctx.content, ctx.W, ctx.x0
	local R, rl = L.rules, ctx.B.rule
	local band, mid, half = top + th + R.bandTop, x0 + W / 2, W / 2 - R.half
	rl.knot:ClearAllPoints()
	rl.knot:SetPoint("TOPLEFT", content, "TOPLEFT", U(mid - R.knot.w / 2), -U(band + (R.band - R.knot.h) / 2))
	rl.left:ClearAllPoints()
	rl.left:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(band + R.lineY))
	rl.left:SetWidth(U(half))
	rl.right:ClearAllPoints()
	rl.right:SetPoint("TOPLEFT", content, "TOPLEFT", U(mid + R.half), -U(band + R.lineY))
	rl.right:SetWidth(U(half))
	for _, t in pairs(rl) do
		t:Show()
	end
	return th + R.pad
end

function K.MAKE.headRules(content)
	local H = L.rules.head
	local r = { line = ns.Solid(content, "ARTWORK", C.rule[1], C.rule[2], C.rule[3], 1),
		diamond = content:CreateTexture(nil, "ARTWORK", nil, 1) }
	r.line:SetHeight(U(L.rules.line))
	ns.Media(r.diamond, "RuleEnd")
	r.diamond:SetSize(U(H.diamond), U(H.diamond))
	function r:Hide()
		self.line:Hide()
		self.diamond:Hide()
	end
	return r
end

function K.PlaceHeadingRule(ctx, fs, top)
	local content, W, x0 = ctx.content, ctx.W, ctx.x0
	local H = L.rules.head
	local r = K.Next(ctx, "headRules")
	local y = top + (P.head.lh - H.h) / 2
	local x1 = x0 + fs:GetStringWidth() / L.k + H.gap
	r.line:ClearAllPoints()
	r.line:SetPoint("TOPLEFT", content, "TOPLEFT", U(x1), -U(y + H.lineY))
	r.line:SetWidth(U(max(0, x0 + W - H.lineEnd - x1)))
	r.line:Show()
	r.diamond:ClearAllPoints()
	r.diamond:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0 + W - H.diamond), -U(y))
	r.diamond:Show()
end

----------------------------------------
-- Drop cap (dropcap idea): the letter in Morpheus over two lines; the words beside it measured with a hidden
-- body-font string and drawn as two single lines; the rest wraps below.
----------------------------------------
-- The drop cap's strings: the letter, the two lines beside it, the rest, and the hidden measuring string.
function K.BuildDropCap(B, content)
	B.cap = ns.Text(content, L.type.reading, C.link, ns.MORPHEUS, "OVERLAY", false)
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
