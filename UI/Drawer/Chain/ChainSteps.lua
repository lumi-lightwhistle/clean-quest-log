-- Clean Quest Log: the chain's steps drawn as a plan has them (ChainRender.lua: where each place and step goes): the places' headings,
-- the rows, the bars beside them. Whole (K.DrawSteps), or what is drawn only put elsewhere (K.PlacePlan, ChainBlend.lua).
local _, ns = ...
local L = ns.Layout
local F = ns.F
local K = ns.DrawerKit

----------------------------------------
-- The parts
----------------------------------------
local function pooled(pool, n, make)
	return K.Pooled(pool, n, make, F.drawerContent)
end

-- Plan p's places; passing: on their way to another plan's, for one frame.
local function drawHeads(p, passing)
	K.DrawFoldGround(p.folded and K.FoldOpen() and p.high or 0)
	for i, h in ipairs(p.heads) do
		local to = p.heads[i + 1] and p.heads[i + 1].y or p.total
		K.FillHead(pooled(F.chainHeads, i, K.MakeHead), h.part, F.drawerContent, h.y, L.wing.w, to - h.y, passing)
	end
end

-- What goes by where the rows are: the shades behind their words, the bars beside them.
local function drawBeside(p)
	for i, h in ipairs(p.heads) do
		K.ShadeHead(F.chainHeads[i], math.max(0, unpack(p.far, h.part.first, h.part.last)))
	end
	K.DrawBar(F.chainLine, K.BarPieces(p.chain, p.parts, p))
end

----------------------------------------
-- All of them
----------------------------------------
-- The rows, places and bars of plan p; on: who is on each row. p.far from here on: where each row's words end.
function K.DrawSteps(p, on)
	local w = L.wing.w
	drawHeads(p)
	K.HideFrom(F.chainHeads, #p.heads + 1)
	p.far = {}
	for k, r in ipairs(p.chain.rows) do
		local at, row = p.rows[k], F.chainRows[k]
		if at then
			p.far[k] = K.FillRow(pooled(F.chainRows, k, K.MakeRow), r, k, at.y, w, at.h, at.two, ns.S.pick == k, on[k])
		else -- folded away
			row = pooled(F.chainRows, k, K.MakeRow)
			row:Hide()
			row.data = nil
		end
	end
	K.HideFrom(F.chainRows, #p.chain.rows + 1, "data")
	drawBeside(p)
end

function K.SetSteps(p)
	K.SetTotal(K.StepsView, p.total, L.chainPlace.after + L.chainRow.foot)
end

-- What is drawn, put where plan p has it, the panel as high: no words, no colours.
function K.PlacePlan(p, passing)
	ns.PlaceMapChain(p.need)
	if K.OnRewards() then
		K.SetTotal(K.GainsView, K.GainsView.need, L.chainGains.foot)
		return
	end
	drawHeads(p, passing)
	for k, at in pairs(p.rows) do
		ns.Place(F.chainRows[k], F.drawerContent, 0, at.y, L.wing.w, at.h)
	end
	drawBeside(p)
	ns.S.drawerOff = p.off
	K.SetSteps(p)
end

function K.BuildSteps()
	local content = F.drawerContent
	F.chainRows = {}
	F.chainHeads = {}
	local over = CreateFrame("Frame", nil, content) -- the bars, over the rows' lights
	over:SetAllPoints(content)
	over.raise = 4
	ns.LevelNew(over)
	F.chainLine = K.MakeBar(over)
end
