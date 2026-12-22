-- Clean Quest Log: wearing a look (Settings > Colours; the "Quest log polish" round, 22 Dec 2026,
-- docs/decisions/colours.md). ns.WearLook puts the picks' colours into ns.C's own tables, so every file that kept one
-- reads the new value, then runs the painters: ns.Paint(fn) runs fn now and again after each change (for a colour a
-- region keeps from its building), and ns.Text's font strings take their own colour again. ns.Repaint draws the rest.
-- The game's art in the picked colours: ns.TintGold, TintLine, TintDone. The rules: Core/LookRules.lua.
local _, ns = ...
local C = ns.C
local Logic = ns.Logic

----------------------------------------
-- The painters
----------------------------------------
local painters, texts = {}, {}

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

-- A font string whose first colour is one of ns.C's (ns.Text calls it): it takes that colour again on a change.
function ns.PaintText(fs, c)
	texts[#texts + 1] = { fs, c }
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

-- The picks (Logic.LookPicks' shape) into ns.C, and what they make of the game's art (C.art) and of quest names.
function ns.WearLook(o)
	base = base or copy(C)
	local colors, jobs = Logic.LookColors(base, o)
	for name, c in pairs(colors) do
		local a, b = name:match("^(%w+)%.(%w+)$")
		set(a and C[a][b] or C[name], c)
	end
	C.art = Logic.LookArt(o, jobs)
	C.names = o.names
end

-- The kept colours again, in the ones worn now.
function ns.PaintAll()
	for _, t in ipairs(texts) do
		local m = t[1].textMemo -- placed by K.PlaceText (UI/Drawer/Pane/DrawerFrame.lua): the colour it was given there
		local c = m and m.c or t[2]
		t[1]:SetTextColor(c[1], c[2], c[3], c[4] or 1)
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
	tex:SetDesaturated(c ~= nil)
	c = c or C.white
	tex:SetVertexColor(c[1] * k, c[2] * k, c[3] * k)
end

function ns.TintGold(tex, k)
	tint(tex, C.art.gold, k)
end

function ns.TintLine(tex, k)
	tint(tex, C.art.line, k)
end

function ns.TintDone(tex, k)
	tint(tex, C.art.done, k)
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
