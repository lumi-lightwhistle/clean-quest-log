-- Clean Quest Log: wearing a look (Settings > Theme; the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md). ns.WearLook puts the picks' colours into ns.C's own tables, so every file that kept one
-- reads the new value, then runs the painters: ns.Paint(fn) runs fn now and again after each change (for a colour a
-- region keeps from its building), and ns.Text's font strings take their own colour again. ns.Repaint draws the rest.
-- The game's art in the picked colours: ns.TintGold, TintLine. The rules: Core/LookRules.lua.
local _, ns = ...
local C = ns.C
local Logic = ns.Logic

----------------------------------------
-- The painters
----------------------------------------
local painters, texts = {}, {}
local inked = setmetatable({}, { __mode = "k" }) -- each font string's colour now: the table it was last given (ns.Ink)

-- Runs fn now, and again each time the colours change.
function ns.Paint(fn)
	painters[#painters + 1] = fn
	fn()
	return fn
end

-- A solid texture in one of ns.C's colours, at alpha a (the colour's own, else whole).
function ns.PaintSolid(tex, c, a)
	ns.Paint(function()
		tex:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1)
	end)
	return tex
end

-- The same as a tint over grey art, and as a vertical gradient (ns.SetGradient) from c at the top to d at the foot.
function ns.PaintVertex(tex, c, a)
	ns.Paint(function()
		tex:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
	end)
end

function ns.PaintGradient(tex, c, d)
	ns.Paint(function()
		ns.SetGradient(tex, c, d)
	end)
end

-- Font string fs in colour c, one of ns.C's or worked out from them. Always this, never SetTextColor: on a change of colours each takes the
-- colour it has now again, whatever it was built with, so none falls back to an older one on the way (round 82's flicker).
local function ink(fs, c)
	inked[fs] = c
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end
ns.Ink = ink

-- On its way there from `was`, k of it.
function ns.InkFrom(fs, was, k)
	fs:SetTextColor(ns.MixRGB(was, inked[fs], k))
end

-- That for a colour with no table of its own.
function ns.InkRGB(fs, r, g, b, a)
	local c = inked[fs]
	if not (c and c.own) then
		c = { own = true }
	end
	c[1], c[2], c[3], c[4] = r, g, b, a
	ink(fs, c)
end

-- A font string that takes its colour again on a change (ns.Text calls it), c the first.
function ns.PaintText(fs, c)
	texts[#texts + 1] = fs
	ink(fs, c)
end

----------------------------------------
-- The look worn
----------------------------------------
-- ns.C as Core/Colors.lua writes it, kept whole the first time.
local base
local function copy(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = type(v) == "table" and copy(v) or v
	end
	return out
end

local function set(to, from)
	to[1], to[2], to[3] = from[1], from[2], from[3]
end

-- What picks (Logic.LookPicks' shape) make: ns.C's colours, the game's art (C.art), quest names; plain: the colours before the
-- player's own (Core/OwnColors.lua).
local function made(o)
	base = base or copy(C)
	local colors, jobs = Logic.LookColors(base, o)
	local art, plain, own = Logic.LookArt(o, jobs), colors, o.own
	art.warm = colors.gold -- what the stones are toned by (UI/Frame/SurfaceArt.lua), whatever the highlight is
	if own then
		colors = {}
		for name, c in pairs(plain) do
			colors[name] = c
		end
		Logic.WearOwn(colors, art, own)
	end
	return { colors = colors, plain = plain, art = art, names = o.names, kinds = Logic.KindColors(o.quests) }
end

-- C.worn: these colours' own number (the same again when they are worn again: ns.InLook); what a file worked out from the colours, or
-- drew in them, is stale with another.
local worn, count = nil, 0
local goal -- the look on its way (ns.LookWay)
local at = setmetatable({}, { __index = function(t, name) -- a name's own table in ns.C, which it always keeps
	local a, b = name:match("^(%w+)%.(%w+)$")
	t[name] = a and C[a][b] or C[name]
	return t[name]
end })

local function wear(m)
	worn = m
	if not m.number then
		count = count + 1
		m.number = count
	end
	for name, c in pairs(m.colors) do
		set(at[name], c)
	end
	C.art, C.names, C.kinds, C.worn = m.art, m.names, m.kinds, m.number
end

-- The worn look's own colour of name (a key of ns.C), whatever the player made of it.
function ns.ThemeColor(name)
	return worn.plain[name]
end

-- The picks into ns.C.
function ns.WearLook(o)
	goal, C.kindsWay = nil, nil
	wear(made(o))
end

-- From the colours worn now to the picks', a little at a time (UI/Frame/Blend.lua): a function that wears them k of the way there, at 1
-- the picks' own. The game's art that one of the two leaves as it comes goes grey by as much (tint, UI/Frame/FrameArt.lua); a red
-- button's own art changes half way.
ns.GILD = 0.42 -- how strong the frame's gild is while it is the game's
local WHITE, NONE = { 1, 1, 1 }, { 0, 0, 0 }
local function mix(a, b, k, plain)
	local none = plain or WHITE
	local x, y = a or none, b or none
	local c = { ns.MixRGB(x, y, k) }
	c.grey = ns.Mix(a and (a.grey or 1) or 0, b and (b.grey or 1) or 0, k)
	c.a = ns.Mix(x.a or 1, y.a or 1, k)
	return c
end

local function pair(a, b, k, second)
	if a or b then
		return { mix(a and a[1], b and b[1], k), mix(a and a[2], b and b[2], k, second) }
	end
end

local function mixArt(a, b, k)
	local out, gild = { warm = mix(a.warm, b.warm, k) }, { C.gild[1], C.gild[2], C.gild[3], a = ns.GILD }
	for _, part in ipairs({ "gold", "line" }) do
		out[part] = (a[part] or b[part]) and mix(a[part], b[part], k) or nil
	end
	out.metal, out.stone = pair(a.metal, b.metal, k, gild), pair(a.stone, b.stone, k, NONE)
	local btn, to = a.btn, b.btn
	out.btn = btn and to and { face = mix(btn.face, to.face, k), rim = mix(btn.rim, to.rim, k) } or k < 0.5 and btn or k >= 0.5 and to or nil
	return out
end

function ns.LookWay(o)
	local from, to, was = worn, made(o), { ns.KindsNow(), 0 }
	goal = to
	local mixed = {}
	for name in pairs(to.colors) do
		mixed[name] = {}
	end
	return function(k)
		if k >= 1 then
			goal, C.kindsWay = nil, nil
			wear(to)
			return
		end
		local m = { colors = mixed, plain = to.plain, art = mixArt(from.art, to.art, k), names = to.names, kinds = to.kinds }
		for name, c in pairs(to.colors) do
			local way = mixed[name]
			way[1], way[2], way[3] = ns.MixRGB(from.colors[name] or c, c, k)
		end
		wear(m)
		was[2] = k
		C.kindsWay = was -- (Core/QuestColors.lua)
	end
end

-- Runs fn with the picks `o` worn, then the look worn before is back: a picture of another look (the settings' tiles). What
-- fn builds is painted with `kept` ({} the first time), not with the window: fn = ns.PaintAll paints it again.
function ns.InLook(o, kept, fn)
	local was, way, p, t = worn, C.kindsWay, painters, texts
	C.kindsWay = nil
	kept.painters, kept.texts = kept.painters or {}, kept.texts or {}
	painters, texts = kept.painters, kept.texts
	wear(made(o))
	ns.Try("look picture", fn)
	painters, texts = p, t
	wear(was)
	C.kindsWay = way
end

-- The kept colours again, in the ones worn now.
function ns.PaintAll()
	for _, fs in ipairs(texts) do
		ink(fs, inked[fs])
	end
	for _, fn in ipairs(painters) do
		ns.Try("paint", fn)
	end
end

-- Everything drawn again: those, then the window (a hidden one is drawn as it opens).
function ns.Repaint()
	if not ns.frame then
		return
	end
	ns.PaintAll()
	if ns.frame:IsShown() then
		ns.RenderAll()
	end
end

----------------------------------------
-- The game's art in the picked colours: grey, then tinted; as it is while the look leaves its part alone
----------------------------------------
-- `k`: a share of its brightness (a dimmed icon's).
local function tint(tex, c, k)
	k = k or 1
	if c and c.grey then
		tex:SetDesaturation(c.grey) -- from one look to the next (ns.LookWay)
	else
		tex:SetDesaturated(c ~= nil)
	end
	c = c or C.white
	tex:SetVertexColor(c[1] * k, c[2] * k, c[3] * k)
end

function ns.TintGold(tex, k)
	tint(tex, C.art.gold, k)
end

function ns.TintLine(tex, k)
	tint(tex, C.art.line, k)
end

-- A texture of gold art, or with a metal rim, kept so from its building.
function ns.PaintGold(tex)
	ns.Paint(function()
		ns.TintGold(tex)
	end)
end

function ns.PaintLine(tex)
	ns.Paint(function()
		ns.TintLine(tex)
	end)
end

ns.WearLook(Logic.LookPicks(Logic.LOOK_DEFAULT))
