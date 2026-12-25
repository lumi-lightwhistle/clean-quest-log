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

-- The fixed parts (one of each; the pools: PagePane.lua). A draw goes over what is there: a part it uses it shows (K.Show), and its
-- end hides the rest. None is taken down first, so what the pointer does on one, and its tooltip, go on through a draw.
local fixed, used = {}, {}

-- A fixed part as it is made: hidden until a draw uses it.
function K.Fixed(part)
	part:Hide()
	fixed[#fixed + 1] = part
	return part
end

function K.Show(part)
	used[part] = true
	part:Show()
end

local function endDraw(ctx)
	K.EndPools(ctx)
	for _, part in ipairs(fixed) do
		if not used[part] then
			part:Hide()
		end
	end
	if not ctx.pinH then
		K.HidePin()
	end
	K.EndLinks(ctx.B)
end

-- No quest selected: an empty page at the top.
local function clearPage(ctx, S, D)
	if D.current ~= nil then
		D.Open(nil) -- no current page: data events and pending item loads stop reading the quest that left
	end
	F.pageFor, F.pageStep = nil, nil
	endDraw(ctx)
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

-- The blocks in page order (K.Add...); the rewards may pin themselves under the scroll area (ctx.pinH, PageRewardsPin.lua). Another step
-- of the chain has blocks of its own (PageStep.lua). Each guarded, as each place is: the page reads without one that fails.
local OWN = { "Title", "Level", "Objective", "Goals", "Description", "Rewards" }
local STEP = { "Title", "StepLevel", "Objective", "Giver", "Rewards" }
local function addBlocks(ctx)
	ctx.capFree = true
	if not (ctx.step or ns.ExampleQuest()) then
		ctx.turnin = ns.Questie.Turnin(ctx.q.id) -- in the objective's words (PageLinks.lua)
	end
	for _, name in ipairs(ctx.step and STEP or OWN) do
		ns.Try("page block", K["Add" .. name], ctx)
	end
end

-- Logic.Stack's place: a block is placed (and measured) at its top; one that fails takes no room.
local function placeBlock(ctx, b, top)
	b.top = top
	local ok, h = ns.Try("page block", b.place, ctx, top, b.arg, b.arg2)
	return ok and h or 0
end

-- The page as it stands, put by while an example takes its place (UI/Frame/Lend.lua), and drawn as it was once that is gone: next draw
-- only, and only for the same quest or step.
function ns.PageAsLeft()
	return { id = F.pageFor, off = ns.S.pageOff, goals = ns.S.goalsOpen }
end
local left
function ns.PageBack(as)
	left = as
end

-- The page for the selected quest, or the chain step picked in its place (ns.StepOnPage). reset: a page opening (new
-- selection or window shown) re-reads details and goes to the top; fade: the fade-in ("step": a chain step's, quicker).
-- Rebuilds pass neither and never re-read. The settings' examples (PageExample.lua) take the place of both.
function ns.RenderPage(reset, fade)
	if not F.pageContent then
		return
	end
	local S, M = ns.S, ns.M
	local D = ns.Snapshot.Details
	local as = not reset and left or nil
	left = nil
	ns.SettlePick()
	local example, words = ns.ExampleQuest()
	local q = example or M and S.sel and M.byId[S.sel]
	local B = F.pageBlocks
	local ctx = { B = B, content = F.pageContent, W = L.ps.contentW, x0 = L.ps.padL, q = q, used = {}, blocks = {} }
	wipe(used)
	if not q then
		clearPage(ctx, S, D)
		return
	end
	local step = ns.StepOnPage()
	if step then
		K.StepCtx(ctx, step)
		reset = reset or F.pageFor ~= "step " .. step.id
		F.pageFor = "step " .. step.id
	elseif example then
		ctx.e, reset = words, reset or F.pageFor ~= q.id
		F.pageFor = q.id
	else
		ctx.e, reset = openEntry(q, D, reset)
	end
	as = as and as.id == F.pageFor and as or nil
	if reset then
		S.goalsOpen = as and as.goals or nil -- a page opens with its finished goals folded (PageGoals.lua)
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
	endDraw(ctx)
	K.PlaceMap(ctx, reset)
	if reset then
		S.pageOff = as and as.off or 0
	end
	K.DrawScroll()
	if fade then
		K.FadeIn(fade == "step" and L.chainStep.fade or nil)
	end
end
