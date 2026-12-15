-- Clean Quest Log: rendering the page: the selected quest's blocks stacked with CSS margin collapsing at a fixed
-- content width, then scrolled and faded in. Blocks are functions over the render's context, so no closures.
local _, ns = ...
local L = ns.Layout
local F = ns.F
local Logic = ns.Logic
local K = ns.PageKit

----------------------------------------
-- Rendering
----------------------------------------
-- Adds the next block { mt, mb, place(ctx, top, arg, arg2) -> height, kind, arg, arg2 }; heights are measured on place.
function K.Add(ctx, mt, mb, place, kind, arg, arg2)
	local blocks = ctx.blocks
	blocks[#blocks + 1] = { mt = mt, mb = mb, place = place, kind = kind, arg = arg, arg2 = arg2 }
end

-- The fixed blocks (not pooled) start hidden; a place shows what it uses.
local function hideFixed(B)
	B.title:Hide()
	B.objective:Hide()
	B.link:Hide()
	B.metaKey:Hide()
	B.metaVal:Hide()
	B.metaWrap:Hide()
	B.metaIcon:Hide()
	B.metaBtn:Hide()
	if B.play then
		B.play:Hide()
	end
	for _, t in pairs(B.rule) do
		t:Hide()
	end
	B.cap:Hide()
	B.capLines[1]:Hide()
	B.capLines[2]:Hide()
	B.capRest:Hide()
end

-- No quest selected: an empty page at the top.
local function clearPage(ctx, S, D)
	if D.current ~= nil then
		D.Open(nil) -- no current page: data events and pending item loads stop reading the quest that left
	end
	F.pageFor = nil
	K.EndPools(ctx)
	K.PlaceArea(0)
	F.pageHeight = L.ps.h
	F.pageStack = {}
	S.pageOff = 0
	K.DrawScroll()
end

-- The quest's details: re-read on a page opening (reset, or another quest than the page shows); returns entry, reset.
local function openEntry(q, D, reset)
	if F.pageFor ~= q.id then
		reset = true
	end
	F.pageFor = q.id
	local e
	if reset or D.current ~= q.id then
		e = D.Open(q.id)
	else
		e = D.Get(q.id)
	end
	return e or {}, reset
end

-- The blocks in page order. Blizzard's details (db.mapPage "bz", MM3): no ink rules, no drop cap; Blizzard's rewards
-- (db.mapRewards not "cql"): the block of PageRewardsBz.lua, which may pin itself under the scroll area (ctx.pinH).
local function addBlocks(ctx)
	local bzPage = ns.MapPage() == "bz"
	ctx.rulesOn = ns.Idea("rules") and not bzPage
	ctx.capFree = ns.Idea("dropcap") and not bzPage
	K.AddTitle(ctx)
	K.AddChips(ctx)
	K.AddGoals(ctx)
	K.AddTurnin(ctx)
	K.AddChain(ctx)
	K.AddDescription(ctx)
	if ns.MapRewards() == "cql" then
		K.AddRewards(ctx)
	else
		K.AddRewardsBz(ctx)
	end
end

-- Logic.Stack's place: a block is placed (and measured) at its top.
local function placeBlock(ctx, b, top)
	b.top = top
	return b.place(ctx, top, b.arg, b.arg2)
end

-- The page for the selected quest. reset: a page opening (new selection or window shown) re-reads details and goes to
-- the top; fade: the `light` fade-in. Rebuilds pass neither and never re-read.
function ns.RenderPage(reset, fade)
	if not F.pageContent then
		return
	end
	local S, M = ns.S, ns.M
	local D = ns.Snapshot.Details
	local q = M and S.sel and M.byId[S.sel]
	local B = F.pageBlocks
	local ctx = { B = B, content = F.pageContent, W = L.ps.contentW, x0 = L.ps.padL, q = q, used = {}, blocks = {} }
	hideFixed(B)
	K.HideBz()
	K.HidePin()
	if not q then
		clearPage(ctx, S, D)
		return
	end
	local e
	e, reset = openEntry(q, D, reset)
	F.pageEntry = e
	ctx.e = e
	addBlocks(ctx)
	K.PlaceArea(ctx.pinH or 0)
	local _, h = Logic.Stack(ctx.blocks, L.ps.padT, L.ps.padB, placeBlock, ctx)
	K.FitBz(h > K.ViewH())
	F.pageHeight = h
	F.pageStack = ctx.blocks
	K.EndPools(ctx)
	if reset then
		S.pageOff = 0
	end
	K.DrawScroll()
	if fade and ns.Idea("light") then
		F.pageFade:Stop()
		F.pageFade:Play()
	end
end
