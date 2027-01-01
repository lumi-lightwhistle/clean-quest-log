-- Clean Quest Log: the scroll bars (round 92, docs/decisions/scroll-bar.md): a soft groove pressed in the page and what lies in it, as
-- picked (Settings > Window): the plain bar, here, or the thread that sews itself along (ScrollThread.lua). Where the panes are and what
-- drags them: Core/Scroll.lua; sizes and times: L.scroll; pictures: tools/scroll_art.py.
local _, ns = ...
local L, C, U = ns.Layout, ns.C, ns.U
local S = L.scroll
local abs, exp, max, min = math.abs, math.exp, math.max, math.min

-- What can lie in the groove, by the setting's value: build(bar) its pictures on a frame of its own (look.frame), lay(bar) for another track,
-- at rest, move(bar) as the pane was scrolled, paint(bar) its colours, length(run, share) how long it is.
ns.ScrollLooks = {}

-- Soft at both ends.
function ns.Smooth(t)
	return t * t * (3 - 2 * t)
end

----------------------------------------
-- Pictures in three pieces: both ends as they are, the middle stretched
----------------------------------------
local WAYS = { "head", "mid", "foot" }

-- cap: how long an end is, units; v: how much of the picture that is; w: how wide it is, units.
local function strip(f, art, sub, w, cap, v, add)
	local s = { cap = cap, v = v, list = {} }
	for i, way in ipairs(WAYS) do
		local t = ns.Free(f:CreateTexture(nil, "ARTWORK", nil, sub))
		ns.Media(t, art)
		t:SetWidth(U(w))
		if add then
			t:SetBlendMode("ADD")
		end
		s[way], s.list[i] = t, t
	end
	s.mid:SetTexCoord(0, 1, 0.5, 0.5)
	s.mid:SetPoint("TOP", s.head, "BOTTOM")
	s.mid:SetPoint("BOTTOM", s.foot, "TOP")
	return s
end

-- A strip lying on `s`, as long as that always is, so that one of the two is moved.
local function over(s, t)
	s.over = t
	t.head:SetAllPoints(s.head)
	t.foot:SetAllPoints(s.foot)
	return s, t
end

-- From y0 to y1 down the bar's track; one shorter than its two ends has less of each. Only what has moved is touched.
local function span(bar, s, y0, y1)
	local cap, x = min(s.cap, (y1 - y0) / 2), bar.x
	local a, b = -U(bar.top + y0), -U(bar.top + y1)
	if s.cut ~= cap then
		s.cut = cap
		s.head:SetTexCoord(0, 1, 0, s.v * cap / s.cap)
		s.foot:SetTexCoord(0, 1, 1 - s.v * cap / s.cap, 1)
		s.head:SetHeight(U(cap))
		s.foot:SetHeight(U(cap))
		if s.over then
			s.over.head:SetTexCoord(0, 1, 0, s.v * cap / s.cap)
			s.over.foot:SetTexCoord(0, 1, 1 - s.v * cap / s.cap, 1)
		end
	end
	if s.a ~= a or s.x ~= x then
		s.head:SetPoint("TOP", bar.area, "TOPRIGHT", x, a)
	end
	if s.b ~= b or s.x ~= x then
		s.foot:SetPoint("BOTTOM", bar.area, "TOPRIGHT", x, b)
	end
	s.a, s.b, s.x = a, b, x
end

local function tint(s, c, a)
	for _, t in ipairs(s.list) do
		t:SetVertexColor(c[1], c[2], c[3], a)
	end
end

----------------------------------------
-- The groove
----------------------------------------
local G = S.groove

local function groove(bar)
	local bed = CreateFrame("Frame", nil, bar.rail)
	bed:Hide()
	bar.bed = bed
	bar.groove = { over(strip(bed, "ScrollGroove", 0, G.w, G.cap, 0.48), strip(bed, "ScrollGrooveLit", 1, G.w, G.cap, 0.48, true)) }
	bar.wide = { over(strip(bed, "ScrollWide", 2, G.w, G.cap, 0.48), strip(bed, "ScrollWideLit", 3, G.w, G.cap, 0.48, true)) }
end

-- Wider round what lies from y0 to y1 in it, by no more than there is groove.
function ns.WidenGroove(bar, y0, y1)
	y0, y1 = max(y0 - G.give, -G.past), min(y1 + G.give, bar.run + G.past)
	span(bar, bar.wide[1], y0, y1)
end

local function paintGroove(bar)
	local P = bar.paper and G.paper or G.dark
	for _, s in ipairs({ bar.groove, bar.wide }) do
		tint(s[1], bar.paper and C.scrollInk or C.scrollShade, s == bar.wide and bar.paper and bar.look == "bar" and S.bar.shade or P.shade)
		tint(s[2], P.light, 1)
	end
end

----------------------------------------
-- The plain bar
----------------------------------------
local B = S.bar
local plain = {}
ns.ScrollLooks.bar = plain

-- Half as long as the share of it all that is seen.
function plain.length(run, share)
	return max(L.thumb.minH, run * share * B.share)
end

local function rest(bar)
	local p = bar.looks.bar
	p.gone, p.warm, p.lit, p.at, p.heal = 0, 0, 0, 0, 0
	if p.clock then
		p.clock:Stop()
	end
end

-- A piece of the light in it from y0 to y1 of its run, `tight` of its picture round `p.mid` on the whole `long` from `top`.
local function glow(bar, t, y0, y1, top, long, tight, side)
	local p = bar.looks.bar
	if p.moved then
		t:SetPoint("TOP", bar.area, "TOPRIGHT", bar.x, -U(bar.top + y0))
		t:SetHeight(U(y1 - y0))
	end
	t:SetTexCoord(side, 1 - side, 0.5 + ((y0 - top) / long - p.mid) * tight, 0.5 + ((y1 - top) / long - p.mid) * tight)
end

-- At its place. The light in it is out at rest; as it goes it comes up and gathers at its front, and goes out there: never back to the
-- middle, which would be against the way one scrolls. The groove gives way before it and closes behind. On the page's paper it is still: no
-- light, its groove just round it.
local function draw(bar)
	local p = bar.looks.bar
	local y0, y1, body = bar.head + B.inset, bar.head + bar.th - B.inset, p.body
	local was, wasTo, wasX = body.a, body.b, body.x
	span(bar, body, y0 - B.round, y1 + B.round)
	if bar.paper then
		ns.WidenGroove(bar, bar.head, bar.head + bar.th)
		return
	end
	p.moved = p.moved or was ~= body.a or wasTo ~= body.b or wasX ~= body.x
	local off = ns.Smooth(abs(p.at))
	p.mid = 0.5 + B.drift * (p.at < 0 and -off or off) -- how far down the bar its middle is
	local tight = B.wide + (B.tight - B.wide) * off
	local a, b, alpha = y0 + B.edge, y1 - B.edge, ns.Smooth(p.lit) ^ 2
	alpha = alpha > 1 / 255 and alpha or 0 -- what nobody can see
	if alpha > 0 and (p.moved or p.drawn ~= p.at) then
		glow(bar, p.light, a, b, a, b - a, tight, 0)
		glow(bar, p.tips[1], y0, a, a, b - a, tight, B.tip)
		glow(bar, p.tips[2], b, y1, a, b - a, tight, B.tip)
		p.moved, p.drawn = false, p.at
	end
	if p.alpha ~= alpha then
		p.alpha = alpha
		p.light:SetAlpha(alpha)
		p.tips[1]:SetAlpha(alpha)
		p.tips[2]:SetAlpha(alpha)
	end
	local ahead = B.ahead * p.lit * p.at
	ns.WidenGroove(bar, bar.head + min(0, p.heal) * B.trail + min(0, ahead),
		bar.head + bar.th + max(0, p.heal) * B.trail + max(0, ahead))
end

local function step(bar, dt)
	local p = bar.looks.bar
	if dt <= 0 then
		return
	end
	local fast = min(1, abs(p.gone) / dt / B.quick)
	p.warm = fast > p.warm and fast or p.warm * exp(-dt / B.cool)
	local part = 1 - exp(-dt / B.warm)
	p.lit, p.at = p.lit + (p.warm - p.lit) * part, p.at + (p.way - p.at) * part
	if abs(p.way - p.at) < 0.01 then
		p.at = p.way
	end
	p.heal = ns.Clamp(p.heal * exp(-dt / B.heal) - p.gone, -B.far, B.far)
	p.gone = 0
	if p.warm < p.lit and p.alpha == 0 and abs(p.heal) < 0.3 then -- out, and not on its way up
		rest(bar)
	end
	draw(bar)
end

function plain.build(bar)
	local p = { way = 1 }
	bar.looks.bar = p
	local f = CreateFrame("Frame", nil, bar)
	p.frame = f
	p.body = strip(f, "ScrollBar", 0, B.w, B.cap, 68 / 140)
	if bar.paper then
		rest(bar)
		return
	end
	local function light(w)
		local t = ns.Free(f:CreateTexture(nil, "ARTWORK", nil, 1))
		ns.Media(t, "ScrollBarLit")
		t:SetBlendMode("ADD")
		t:SetWidth(U(w))
		return t
	end
	p.light = light(B.light)
	p.tips = { light(B.light * (1 - 2 * B.tip)), light(B.light * (1 - 2 * B.tip)) } -- narrower, in its round ends
	p.clock = ns.Watch("scroll bar light", function(dt)
		step(bar, dt)
	end, function()
		rest(bar)
	end)
	rest(bar)
end

function plain.lay(bar)
	rest(bar)
	draw(bar)
end

function plain.move(bar, went)
	local p = bar.looks.bar
	if bar.paper then
		draw(bar)
		return
	end
	p.gone, p.way = p.gone + went, went > 0 and 1 or -1
	p.clock:Go() -- it draws, still in this frame when the glide moved the pane (Core/Clock.lua)
end

function plain.paint(bar)
	local p, gold, warm = bar.looks.bar, C.scrollGold, C.scrollWarm
	local by, more = B.tint, B.more
	if bar.paper then
		tint(p.body, C.scrollSepia, 1)
		return
	end
	tint(p.body, { min(1, gold[1] * by), min(1, gold[2] * by), min(1, gold[3] * by) }, 1)
	for _, t in ipairs({ p.light, p.tips[1], p.tips[2] }) do
		t:SetVertexColor(ns.Clamp((warm[1] - gold[1]) * more, 0, 1), ns.Clamp((warm[2] - gold[2]) * more, 0, 1), ns.Clamp((warm[3] - gold[3]) * more, 0, 1),
			p.alpha or 0) -- a colour without it is fully lit
	end
end
plain.rest = rest

----------------------------------------
-- A bar
----------------------------------------
-- What it is made of, and that where the light is on it: gold, on the page's paper ink.
function ns.ScrollGold(bar)
	return bar.paper and C.scrollInk or C.scrollGold, bar.paper and C.scrollInkWarm or C.scrollWarm
end

local function picked()
	return ns.Setting("scrollLook")
end

-- How long the bar is of a pane whose track is `run` long and which shows `share` of what is in it.
function ns.BarLength(run, share)
	return ns.ScrollLooks[picked()].length(run, share)
end

-- The look picked, its pictures made when it is first worn; the others out of sight.
local function wear(bar)
	local name = picked()
	if bar.look ~= name then
		local now = bar.looks[bar.look]
		if now then
			ns.ScrollLooks[bar.look].rest(bar)
			now.frame:Hide()
		end
		bar.look = name
		if not bar.looks[name] then
			ns.ScrollLooks[name].build(bar)
			ns.LevelNew(bar.looks[name].frame)
			ns.ScrollLooks[name].paint(bar)
		end
		bar.looks[name].frame:Show()
		paintGroove(bar)
	end
	return ns.ScrollLooks[name]
end

-- The bar of a pane `at` of its way down (0 to 1), th long, on a track `top` down the area, `run` long and `right` in from its side. It moves
-- by a scroll in sight (`seen`), and is there at once for a pane, or what is in it, grown or shrunk.
function ns.MoveBar(bar, right, top, run, th, at, seen)
	local px, was = ns.Pixel(), bar.at
	local same = seen and bar.look == picked() and bar.run == run and bar.top == top and bar.th == th and bar.right == right and bar.px == px
	if same and was == at then
		return
	end
	local head = at * (run - th)
	local went = head - (bar.head or head)
	bar.at, bar.head = at, head
	local look = wear(bar)
	if same then
		look.move(bar, went)
		return
	end
	bar.right, bar.top, bar.run, bar.th, bar.px = right, top, run, th, px
	-- its middle half way across one of the screen's pixels
	bar.x = U(ns.Whole(-(right + L.lbar.w / 2 + (bar.left or 0)) - px / 2, (bar.area:GetRight() or 0) / L.k) + px / 2)
	span(bar, bar.groove[1], -G.past, run + G.past)
	look.lay(bar)
end

function ns.ShowBar(bar, on)
	bar:SetShown(on)
	bar.bed:SetShown(on)
end

-- Another look picked: every bar drawn where its pane is.
function ns.ApplyScrollLook()
	ns.Redraw({ list = true, page = true, chain = true })
end

-- A bar for `area`, on a frame of its own (bar.rail) `raise` levels over the pane and not cut off at the area's sides. The bar itself is as
-- long as what lies in the groove, for the grip. paper: it lies on the page's.
function ns.ScrollBar(pane, area, raise, paper)
	local rail = CreateFrame("Frame", nil, pane)
	rail.raise = raise -- kept by ns.SetTreeLevel
	rail:SetAllPoints(area)
	local bar = CreateFrame("Frame", nil, rail)
	bar.raise = 2 -- over the groove
	bar.rail, bar.area, bar.paper, bar.looks = rail, area, paper, {}
	bar:SetWidth(U(L.lbar.w))
	groove(bar)
	ns.ShowBar(bar, false)
	bar:SetScript("OnHide", function() -- nothing is on its way when it comes back
		if bar.look then
			ns.ScrollLooks[bar.look].rest(bar)
		end
	end)
	ns.LevelNew(rail)
	ns.Paint(function()
		paintGroove(bar)
		for name in pairs(bar.looks) do
			ns.ScrollLooks[name].paint(bar)
		end
	end)
	return bar
end
