-- Clean Quest Log: Swap's gliding motion, "slide" (One glide; round 72, the user, 24 Dec 2026, docs/decisions/swap-motion.md).
-- One number, p, goes from the list (0) to the page (1) with a speed of its own, and every part follows it: Back is the open's
-- mirror, a click halfway turns it round with its speed kept, and it lands without a crawl. The rows go 30 units left and the
-- page's writing comes in from 30 right, the header's controls with them, and the quest chain slides out over the map as its
-- page comes. The list lies over the page in two layers: its slate, which crosses over to the parchment, and all that is on
-- it: the rows' writing goes early, and the page's comes as it has gone. Sizes: L.mm.swapMotion. Its clock, starts and ends,
-- and the alphas: UI/Frame/SwapMotion.lua.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local max, min = math.max, math.min

local G = {}
ns.SwapGlide = G

----------------------------------------
-- The way
----------------------------------------
-- The motion r, r.t of its r.dur seconds in: where it is on the way from r.from to r.to, and its speed (a second). It begins
-- at the speed r.v and comes to rest at the end.
function G.At(r)
	local s, way = min(1, r.t / r.dur), r.to - r.from
	if s >= 1 then
		return r.to, 0
	end
	local left, kick = 1 - s, way ~= 0 and r.v * r.dur / way or 0
	return r.from + way * (kick * s * left * left + s * s * (3 - 2 * s)),
		way / r.dur * (kick * left * (1 - 3 * s) + 6 * s * left)
end

-- 0 up to `from`, 1 once `over` further, softly between.
local function ease(p, from, over)
	local x = min(1, max(0, (p - from) / over))
	return x * x * (3 - 2 * x)
end

----------------------------------------
-- What shows at p, into s: alphas (SwapMotion.lua's paint) and units
----------------------------------------
-- The list lies over all of the page meanwhile, so what is the page's is as it would be alone. slate / rows, the list's two
-- layers (all of it, a and cl, whole); cp, the page's writing; pin, ground, bars: the pinned rewards, the plate's edge, the
-- chain's header and buttons; ctl / back, the header's row; xl / xp, how far what is the list's / the page's stands from its
-- place; chain, the panel over the map.
local depth = 1 -- how many whole pictures the slate is made of (ns.SurfaceDepth), from the start on

function G.Pose(s, p)
	local M = L.mm.swapMotion
	local S = M.slide
	local gone, come = 1 - ease(p, 0, S.gone), ease(p, S.from, S.over)
	s.pos, s.xl, s.xp, s.a, s.cl = p, -M.dist * p, M.dist * (1 - p), 1, 1
	s.slate, s.rows, s.cp = 1 - max(0, p) ^ (1 / depth), (1 - p) * gone, come -- each picture fades alone: p of the page shows through them
	s.pin, s.ground, s.bars = come, 1, come
	s.ctl, s.back = gone, come
	s.chain = ease(p, M.chain.from, M.chain.over)
end

----------------------------------------
-- The header's row
----------------------------------------
-- What Back and its tick box slide in: a frame as big as the header's row, which cuts them at the window's border while they
-- move only (never the row's own frame: its line runs across the window). Made at the first glide.
local function backRow()
	local r = F.swapRow
	if not r then
		r = CreateFrame("Frame", nil, F.listHead)
		F.swapRow = r
		r:SetAllPoints(F.listHead)
		F.swapBack:SetParent(r)
		ns.SetTreeLevel(r, F.listHead:GetFrameLevel() + 1) -- cut, it draws whole at its level: over the row's own ground
	end
	return r
end

----------------------------------------
-- The quest chain over the map: out from behind the quest's side as its page comes, back with it
----------------------------------------
-- What it slides in: a frame over the map that clips it to there, while it moves only. Made at the first motion with a chain.
local function chainClip()
	local c, tab = F.mmClip, ns.MapChainPlace() == "tab"
	if not c then
		c = CreateFrame("Frame", nil, F.mmOver)
		F.mmClip = c
		F.drawer:SetParent(c)
		F.mmEdge:SetParent(c)
		ns.LevelMapOver()
	end
	ns.PlaceBox(c, ns.frame, tab and L.page or L.mmBox.map)
	if not c.cuts then
		c.cuts = true
		c:SetClipsChildren(true)
	end
end

local comes -- true while a glide takes the panel along: not one open beside the list (its row menu) as a quest opens

-- The panel at alpha a, x units from its place (nil: whole, in place, unclipped).
local function chainAt(a, x)
	local W, d = L.wing, F.drawer
	d:SetAlpha(a or 1)
	F.mmEdge:SetAlpha(a or 1)
	ns.Move(d, W.x + (x or 0))
end

local function paintChain(s, snap)
	if not (comes and F.drawer and F.drawer:IsShown() and L.mmBox and F.mmOver) then
		return
	end
	chainClip()
	local B = L.mmBox
	local right = ns.MapChainPlace() == "tab" or L.wing.x + L.wing.w / 2 > B.map.x + B.map.w / 2
	chainAt(s.chain, snap(right and s.xp or -s.xp))
end

----------------------------------------
-- From SwapMotion.lua: a start or turn, each frame, the end
----------------------------------------
local level -- from a start to its end: the list's own frame level, else nil

-- The list over the page, in its two layers: the slate on a frame of its own, made at the first glide, under the clip with
-- all the rest (a clipping frame draws whole at its level).
local function lift()
	local s, over = F.listSlate, F.page:GetFrameLevel() + L.mm.swapMotion.lift
	if not s then
		s = CreateFrame("Frame", nil, F.list)
		F.listSlate = s
		s:SetAllPoints(F.list)
		s:SetClipsChildren(true)
	end
	level = F.listClip:GetFrameLevel()
	s:SetFrameLevel(over)
	F.listClip:SetFrameLevel(over + 1)
	ns.MoveSurface(F.listSurf, s)
	depth = ns.SurfaceDepth(F.listSurf)
end

function G.Start()
	if not level then
		lift()
	end
	if F.swapBack then
		backRow():SetClipsChildren(true)
	end
	comes = comes or ns.SwapTakesChain() or not (F.drawer and F.drawer:IsShown()) -- before the pick's own draw opens it
	if F.pageFadeFrame then -- the paper over the page's foot whole while the writing under it comes
		F.pageFadeFrame:SetIgnoreParentAlpha(true)
	end
end

-- After paint: the list's two layers, the header's row, your held zone's rows and the chain as s has them; snap: to whole
-- pixels.
function G.Paint(s, snap)
	local xl, xp = snap(s.xl), snap(s.xp)
	F.listSlate:SetAlpha(s.slate)
	F.listClip:SetAlpha(s.rows)
	ns.ShiftListCtl(xl)
	ns.ShiftSwapBar(xp)
	local held = F.listHeld
	if held and held:IsShown() then
		ns.ShiftHeld(xl)
	end
	paintChain(s, snap)
end

function G.End()
	if not level then
		return
	end
	F.listClip:SetFrameLevel(level)
	F.listClip:SetAlpha(1)
	level = nil
	ns.MoveSurface(F.listSurf, F.listHolder)
	if F.pageFadeFrame then
		F.pageFadeFrame:SetIgnoreParentAlpha(false)
	end
	comes = nil
	ns.ShiftListCtl(0)
	ns.ShiftSwapBar(0)
	if F.swapRow then
		F.swapRow:SetClipsChildren(false)
	end
	if F.listHeld then
		ns.ShiftHeld(0)
	end
	if F.mmClip then
		F.mmClip.cuts = nil
		F.mmClip:SetClipsChildren(false)
		chainAt()
	end
	ns.ShowMapChain() -- gone with its page, or open
end
