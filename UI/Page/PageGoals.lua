-- Clean Quest Log: the quest's goals on the page (the approved "Quest log polish" picture, round 44 part 3, 22 Dec 2026,
-- docs/decisions/page.md): their own heading with how many are done, then a row each: the icon Questie marks it with on
-- the map, a brown dot when no place is known, a green tick once done. Under the pointer a goal with a known place lights
-- up, and its places on the map (UI/Map/MapLight.lua; a tooltip says where when no map can); a click goes there.
-- From L.goals.fold.from goals on the finished ones fold away under one row ("5 finished"), which a click opens. The
-- rules: PageRules.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local P = ns.PageText
local K = ns.PageKit

local G, BM = L.goals, L.block

----------------------------------------
-- The light under the pointer: one wash, behind whichever row holds it
----------------------------------------
local function leave(b)
	local hot = F.pageBlocks.goalHot
	if hot.row == b then
		hot.row = nil
		ns.HideRound(hot)
		ns.MapLight.Unpeek(b)
		if GameTooltip:IsOwned(b) then
			GameTooltip:Hide()
		end
	end
end

local function enter(b)
	local hot = F.pageBlocks.goalHot
	if not (b.where or b.fold) then
		leave(b) -- drawn again under the pointer as a row with nothing to say
		return
	end
	hot.row = b
	ns.PlaceRound(hot, b, 0, 0, b.w, b.h, G.round)
	if b.where and not ns.MapLight.Peek(b, "goal", b.o) then
		ns.Tip(b, b.goal, { { key = b.where, dim = true } }, true)
	elseif GameTooltip:IsOwned(b) then
		GameTooltip:Hide()
	end
end

local function click(b)
	if b.fold then
		local S = ns.S
		S.goalsOpen = not S.goalsOpen
		ns.Redraw({ page = true })
	elseif b.where then
		ns.PickGoal(b.o, b) -- UI/Map/MapPick.lua
	end
end

----------------------------------------
-- A row
----------------------------------------
local function flat(c)
	return function()
		return c[1], c[2], c[3], c[4] or 1
	end
end

function K.BuildGoals(B, content)
	B.goalHot = ns.Round(content, "BACKGROUND", 0)
	ns.ShadeRound(B.goalHot, flat(C.goalHot))
	B.headCount = K.Fixed(ns.Text(content, L.type.body, C.level, nil, "OVERLAY", false))
end

function K.MAKE.goals(content)
	local b = CreateFrame("Button", nil, content)
	b.text = K.Para(b, P.goal, C.ink)
	b.mark = b:CreateTexture(nil, "ARTWORK")
	b:SetScript("OnEnter", enter)
	b:SetScript("OnLeave", leave)
	b:SetScript("OnHide", leave)
	b:SetScript("OnClick", click)
	ns.ArmRightBack(b) -- a right-click goes Back, as anywhere on the page (UI/Frame/Swap.lua)
	return b
end

-- The mark before the words, in the middle of its box on the first line: "tick", "cross" (the quest log's own of a failed
-- quest), "dot", or the map icon's file.
local function setMark(b, mark)
	local box, mid = G.side + G.boxX, G.row / 2
	local function at(size)
		return box + (G.box - size) / 2, mid - size / 2, size, size
	end
	b.mark:SetShown(mark ~= "dot")
	if mark == "dot" then
		if not b.dot then
			b.dot = ns.Round(b, "ARTWORK", 0)
			ns.ShadeRound(b.dot, flat(C.goalDot))
		end
		local x, y, w, h = at(G.dot)
		ns.PlaceRound(b.dot, b, x, y, w, h, G.dot / 2)
		return
	end
	ns.HideRound(b.dot)
	if mark == "tick" then
		ns.Atlas(b.mark, "common-icon-checkmark", "Interface\\RaidFrame\\ReadyCheck-Ready")
		b.mark:SetDesaturated(true)
		b.mark:SetVertexColor(C.goalTick[1], C.goalTick[2], C.goalTick[3])
		ns.Place(b.mark, b, at(G.tick))
	elseif mark == "cross" then
		ns.Atlas(b.mark, "questlog-questtypeicon-questfailed", "Interface\\RaidFrame\\ReadyCheck-NotReady")
		b.mark:SetDesaturated(false)
		b.mark:SetVertexColor(1, 1, 1)
		ns.Place(b.mark, b, at(G.cross))
	else
		b.mark:SetTexture(mark)
		b.mark:SetTexCoord(0, 1, 0, 1) -- an atlas's cut, when this row was a tick or a cross
		b.mark:SetDesaturated(false)
		b.mark:SetVertexColor(1, 1, 1)
		ns.Place(b.mark, b, at(G.box))
	end
end

-- Lays the next row at `top`: its words (wrapping), their colour, its mark; where: the place it lights up for (nil: the
-- pointer passes through it), fold: the finished ones' row. Returns the row and its height.
local function row(ctx, top, words, c, mark, where, fold)
	local b = K.Next(ctx, "goals")
	b.where, b.fold = where, fold
	b.text:SetTextColor(c[1], c[2], c[3])
	local lead = (G.row - P.goal.lh) / 2 -- a line stands in the middle of its row; more lines make it higher
	b.w = ctx.W + 2 * G.side
	b.h = K.PlacePara(b.text, P.goal, ctx.x0 + G.text, top + lead, ctx.W - G.text, words) + 2 * lead
	ns.Place(b, ctx.content, ctx.x0 - G.side, top, b.w, b.h)
	setMark(b, mark)
	b:EnableMouse((where or fold) ~= nil)
	if b.arrow then
		b.arrow:SetShown(fold == true)
	end
	b:Show()
	return b, b.h
end

-- A goal in the game's own wording (the page review's "Game's wording", 14 Dec 2026): "Name: 1/12"; one that is done, or
-- failed, is its name alone: its mark says the rest (round 61, docs/decisions/page-head.md).
local function goalText(g, name, over)
	if over then
		return name
	end
	return (g.need or 0) > 0 and name .. ": " .. g.have .. "/" .. g.need or g.text or name
end

local function goalRow(ctx, top, g, places)
	local done = Logic.GoalDone(g)
	local failed = not done and ctx.q.failed
	local o = places[g]
	local name = g.name or g.text or o and o.name or "?" -- the game's words can come late: Questie's till then
	o = not (done or failed) and o or nil
	local where = o and Logic.GoalWhere(o, o.z and ns.Questie.ZoneName(o.z))
	local mark = done and "tick" or failed and "cross" or where and ns.Questie.KindIcon(o.kind, o.icon) or "dot"
	local b, h = row(ctx, top, goalText(g, name, done or failed), done and C.goalDone or failed and C.goalFailed or C.ink, mark,
		where)
	b.goal, b.o = name, o
	return h
end

-- "5 finished" and its arrow: right while they are folded away, down over them.
local function foldRow(ctx, top, n)
	local b, h = row(ctx, top, n .. " finished", C.goalDone, "tick", nil, true)
	if not b.arrow then
		b.arrow = b:CreateTexture(nil, "ARTWORK")
		ns.Media(b.arrow, "Chevron")
		b.arrow:SetVertexColor(C.goalArrow[1], C.goalArrow[2], C.goalArrow[3])
	end
	local s = G.fold.arrow
	b.arrow:SetRotation(ns.S.goalsOpen and -math.pi / 2 or 0)
	ns.Place(b.arrow, b, G.side + G.text + b.text:GetStringWidth() / L.k + G.fold.gap, (G.row - s) / 2, s, s)
	b.arrow:Show()
	return h
end

----------------------------------------
-- The block
----------------------------------------
-- m: { rows, done (the folded ones; nil: no fold), places }.
local function goalRows(ctx, top, m)
	local y = 0
	local function add(h)
		y = y + h + G.gap
	end
	for _, g in ipairs(m.rows) do
		add(goalRow(ctx, top + y, g, m.places))
	end
	if m.done then
		add(foldRow(ctx, top + y, #m.done))
		for _, g in ipairs(ns.S.goalsOpen and m.done or {}) do
			add(goalRow(ctx, top + y, g, m.places))
		end
	end
	local hot = ctx.B.goalHot.row
	if hot then
		enter(hot) -- drawn again under the pointer: its light and words for what it is now
	end
	return y - G.gap
end

function K.AddGoals(ctx)
	local q = ctx.q
	local goals = Logic.GoalsTold(q.goals, ctx.e.obj)
	if #goals == 0 then
		return
	end
	local rows, done, n = Logic.GoalRows(goals, G.fold.from, G.fold.least)
	local places = {}
	for _, o in ipairs(ns.QuestPlaces(q).objs) do
		if o.gi then
			places[q.goals[o.gi]] = o
		end
	end
	local many = #goals > 1
	K.AddHeading(ctx, many and "Objectives" or "Objective", BM.goalHead, many and ("%d of %d"):format(n, #goals) or nil)
	K.Add(ctx, BM.goals.mt, BM.goals.mb, goalRows, "goals", { rows = rows, done = done, places = places })
end
