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
	if not q then
		if D.current ~= nil then
			D.Open(nil) -- no current page: data events and pending item loads stop reading the quest that left
		end
		F.pageFor = nil
		K.EndPools(ctx)
		F.pageHeight = L.ps.h
		F.pageStack = {}
		S.pageOff = 0
		K.DrawScroll()
		return
	end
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
	e = e or {}
	F.pageEntry = e
	ctx.e = e

	ctx.rulesOn = ns.Idea("rules")
	ctx.capFree = ns.Idea("dropcap")
	K.AddTitle(ctx)
	K.AddChips(ctx)
	K.AddGoals(ctx)
	K.AddTurnin(ctx)
	K.AddChain(ctx)
	K.AddDescription(ctx)
	K.AddRewards(ctx)

	local blocks = ctx.blocks
	local y, prevMB = L.ps.padT, nil
	for _, b in ipairs(blocks) do
		if prevMB == nil then
			y = y + b.mt
		else
			y = y + Logic.Collapse(prevMB, b.mt)
		end
		b.top = y
		b.h = b.place(ctx, y, b.arg, b.arg2) or 0
		y = y + b.h
		prevMB = b.mb
	end
	F.pageHeight = y + (prevMB or 0) + L.ps.padB
	F.pageStack = blocks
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
