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
	for _, key in ipairs({ "title", "level", "levelKind", "levelState", "levelIcon", "objective", "headCount", "giver" }) do
		B[key]:Hide()
	end
	K.HideLinks(B)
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
	F.pageFor, F.pageStep = nil, nil
	K.EndPools(ctx)
	K.EndLinks(ctx.B)
	K.PaperFor(nil)
	K.PlaceBar()
	K.PlaceArea(0)
	F.pageHeight = K.ViewH()
	F.pageStack = {}
	S.pageOff = 0
	K.PlaceMap(nil)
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

-- The blocks in page order; the rewards may pin themselves under the scroll area (ctx.pinH, PageRewardsPin.lua).
-- Another step of the chain has blocks of its own (PageStep.lua).
local function addBlocks(ctx)
	ctx.capFree = true
	K.AddTitle(ctx)
	if ctx.step then
		K.AddStepLevel(ctx)
		K.AddObjective(ctx)
		K.AddGiver(ctx)
		K.AddRewards(ctx)
		return
	end
	K.AddLevel(ctx)
	ctx.turnin = not ns.ExampleQuest() and ns.Questie.Turnin(ctx.q.id) or nil -- in the objective's words (PageLinks.lua)
	K.AddObjective(ctx)
	K.AddGoals(ctx)
	K.AddDescription(ctx)
	K.AddRewards(ctx)
end

-- Logic.Stack's place: a block is placed (and measured) at its top.
local function placeBlock(ctx, b, top)
	b.top = top
	return b.place(ctx, top, b.arg, b.arg2)
end

-- The page for the selected quest, or the chain step picked in its place (ns.StepOnPage). reset: a page opening (new
-- selection or window shown) re-reads details and goes to the top; fade: the fade-in ("step": a chain step's, quicker).
-- Rebuilds pass neither and never re-read. The settings' example quest (PageExample.lua) takes the place of both.
function ns.RenderPage(reset, fade)
	if not F.pageContent then
		return
	end
	local S, M = ns.S, ns.M
	local D = ns.Snapshot.Details
	ns.SettlePick()
	local example, words = ns.ExampleQuest()
	local q = example or M and S.sel and M.byId[S.sel]
	local B = F.pageBlocks
	local ctx = { B = B, content = F.pageContent, W = L.ps.contentW, x0 = L.ps.padL, q = q, used = {}, blocks = {} }
	hideFixed(B)
	K.HidePin()
	if not q then
		clearPage(ctx, S, D)
		return
	end
	local step = not example and ns.StepOnPage() or nil
	if example then
		ctx.e, reset = words, reset or F.pageFor ~= q.id
		F.pageFor = q.id
	elseif step then
		K.StepCtx(ctx, step)
		reset = reset or F.pageFor ~= "step " .. step.id
		F.pageFor = "step " .. step.id
	else
		ctx.e, reset = openEntry(q, D, reset)
	end
	if reset then
		S.goalsOpen = nil -- a page opens with its finished goals folded (PageGoals.lua)
	end
	F.pageStep = step and step.id or nil
	F.pageEntry = ctx.e
	K.PaperFor(step)
	K.PlaceBar()
	addBlocks(ctx)
	K.PlaceArea(ctx.pinH or 0)
	local top = F.pageBar > 0 and L.chainBar.padT or L.ps.padT
	local _, h = Logic.Stack(ctx.blocks, top, L.ps.padB, placeBlock, ctx)
	F.pageHeight = h
	F.pageStack = ctx.blocks
	K.EndPools(ctx)
	K.EndLinks(B)
	K.PlaceMap(ctx, reset)
	if reset then
		S.pageOff = 0
	end
	K.DrawScroll()
	if fade then
		K.FadeIn(fade == "step" and L.chainStep.fade or nil)
	end
end
