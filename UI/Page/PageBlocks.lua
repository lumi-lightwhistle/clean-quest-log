-- Clean Quest Log: the page's blocks: the title and the line under it, the objective, headings and the description, each
-- a place function over the render's context (PageRender.lua adds them in order). The goals are in PageGoals.lua, the
-- turn-in and giver links in PageLinks.lua, rewards in PageRewards.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local max = math.max
local P = ns.PageText
local K = ns.PageKit

local U = ns.U
local BM = L.block -- each block's CSS margins (mt, mb)

----------------------------------------
-- The blocks' pools (UI/Page/PagePane.lua's K.Next)
----------------------------------------
function K.MAKE.heads(content)
	return K.Para(content, P.head, C.head)
end

function K.MAKE.paras(content)
	return K.Para(content, P.body, C.ink)
end

----------------------------------------
-- What the blocks show
----------------------------------------
local function paragraphs(text)
	local out = {}
	text = (text or ""):gsub("\r", "")
	for p in (text .. "\n\n"):gmatch("(.-)\n%s*\n") do
		p = p:match("^%s*(.-)%s*$")
		if p ~= "" then
			out[#out + 1] = p
		end
	end
	return out
end

----------------------------------------
-- The blocks, in the page's order
----------------------------------------
-- The first paragraph takes the drop cap when that idea is on (ctx.capFree); `fs` is its own string, hidden then.
function K.FirstPara(ctx, fs, top, text)
	local W, x0 = ctx.W, ctx.x0
	if ctx.capFree then
		ctx.capFree = false
		local h = K.PlaceDropCap(P.body, x0, top, W, text)
		if h then
			fs:Hide()
			return h
		end
	end
	return K.PlacePara(fs, P.body, x0, top, W, text)
end

-- Title: Morpheus at the title size (P.title), wraps; Read aloud (14.4, 3 down) 8 to its right when Spoken can read
-- the quest.
-- With ink rules a hairline under it (PageInk.lua) adds to the block.
local function title(ctx, top)
	local q, B, content, W, x0, play = ctx.q, ctx.B, ctx.content, ctx.W, ctx.x0, ctx.play
	local tw = W
	if play then
		tw = W - L.play.size - L.play.gap
		play:ClearAllPoints()
		play:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0 + tw + L.play.gap), -U(top + L.play.top))
		play:Show()
	end
	local th = max(K.PlacePara(B.title, P.title, x0, top, tw, q.title or ""), play and (L.play.top + L.play.size) or 0)
	return K.PlaceTitleRules(ctx, top, th)
end

function K.AddTitle(ctx)
	ctx.play = K.PlayButton(ctx.q)
	K.Add(ctx, BM.title.mt, BM.title.mb, title, "title")
end

-- The line under the title (round 44 part 3, docs/decisions/page.md): "Level 59 · Dungeon · Blackrock Depths", the kind's
-- icon before it, and at the right the one thing to know of the quest (l.state, in l.color; l.ready: the game's "?" before
-- it). l: { icon, level, kinds, zone, state, color, ready }. Another step's page has the same line (PageStep.lua).
local function levelLine(ctx, top, l)
	local B, content, V = ctx.B, ctx.content, L.level
	local x, right, mid = ctx.x0, ctx.x0 + ctx.W, top + V.h / 2
	if l.state then
		local fs = B.levelState
		fs:SetText(l.state)
		fs:SetTextColor(l.color[1], l.color[2], l.color[3])
		right = right - fs:GetStringWidth() / L.k
		fs:SetPoint("LEFT", content, "TOPLEFT", U(right), -U(mid))
		fs:Show()
		if l.ready then
			local I = V.icon.ready
			right = right - V.iconGap - I.w
			ns.Place(B.levelReady, content, right, mid - I.h / 2, I.w, I.h)
			B.levelReady:Show()
		end
		right = right - V.gap
	end
	if l.icon then
		local I = l.icon == "EliteIcon" and V.icon.elite or V.icon.kind
		if ns.SetIcon(B.levelIcon, l.icon) then
			ns.PlaceSwirl(B.levelIcon, content, x, mid - I.h / 2, I.h)
		else
			ns.Place(B.levelIcon, content, x, mid - I.h / 2, I.w, I.h)
		end
		B.levelIcon:Show()
		x = x + I.w + V.iconGap
	end
	local function say(n) -- with the first n kinds; returns its width
		local parts = {}
		if (l.level or 0) > 0 then
			parts[1] = "Level " .. l.level
		end
		for i = 1, n do
			parts[#parts + 1] = l.kinds[i]
		end
		parts[#parts + 1] = l.zone
		B.level:SetText(table.concat(parts, " |cff" .. K.Hex(C.levelDot) .. "\194\183|r "))
		B.level:SetWidth(0)
		return B.level:GetStringWidth()
	end
	if say(#l.kinds) > U(right - x) and l.icon and #l.kinds > 0 then
		say(#l.kinds - 1) -- no room: the zone whole before the kind its icon says already
	end
	B.level:SetWidth(U(right - x))
	B.level:SetPoint("LEFT", content, "TOPLEFT", U(x), -U(mid))
	B.level:Show()
	return V.h
end

function K.BuildLevel(B, content)
	B.level = ns.Text(content, L.type.body, C.level, nil, "OVERLAY", false)
	B.levelState = ns.Text(content, L.type.body, C.stepDone, nil, "OVERLAY", false)
	B.levelIcon, B.levelReady = content:CreateTexture(nil, "ARTWORK"), content:CreateTexture(nil, "ARTWORK")
	ns.ReadyIcon(B.levelReady)
end

function K.AddLevelLine(ctx, l)
	K.Add(ctx, BM.level.mt, BM.level.mb, levelLine, "level", l)
end

-- Your quest's: its kinds as the game tags it; "Ready" once it can be handed in, "Failed" when it can't any more.
function K.AddLevel(ctx)
	local q, kinds = ctx.q, {}
	if q.elite then
		kinds[1] = "Elite"
	end
	kinds[#kinds + 1] = q.tag
	local icon = (q.tag == "Dungeon" or q.tag == "Raid") and q.tag or Logic.TYPE_ICON[q.tag or ""] == "pvp" and "PvPIcon"
		or q.elite and "EliteIcon" or nil
	local state = q.ready and "Ready" or q.failed and "Failed" or nil
	K.AddLevelLine(ctx, { icon = icon, level = q.level, kinds = kinds, zone = q.zone, state = state,
		color = q.ready and C.stepDone or C.goalFailed, ready = q.ready })
end

-- The objective; with the turn-in known it holds it in its words (PageLinks.lua), even with no objective of its own.
local function objective(ctx, top)
	if ctx.turnin then
		return K.PlaceTurninPara(ctx, ctx.B.objective, top)
	end
	return K.FirstPara(ctx, ctx.B.objective, top, ctx.e.obj)
end

function K.AddObjective(ctx)
	if (ctx.e.obj and ctx.e.obj ~= "") or ctx.turnin then
		K.Add(ctx, BM.objective.mt, BM.objective.mb, objective, "objective")
	end
end

-- A heading as written ("Description", "Rewards": the user dropped the capitals, 14 Dec 2026; the reading size in
-- ink), an ink rule a hairline under it. `count`: the goals' "5 of 9 done" at its right.
local function heading(ctx, top, text, count)
	local fs = K.Next(ctx, "heads")
	local h = K.PlacePara(fs, P.head, ctx.x0, top, ctx.W, text)
	if count then
		local c = ctx.B.headCount
		c:SetText(count)
		c:SetPoint("RIGHT", ctx.content, "TOPLEFT", U(ctx.x0 + ctx.W), -U(top + P.head.lh / 2))
		c:Show()
	end
	return h + K.PlaceHeadingRule(ctx, fs, top)
end

function K.AddHeading(ctx, text, margins, count)
	margins = margins or BM.heading
	K.Add(ctx, margins.mt, margins.mb, heading, "heading", text, count)
end

-- Description
local function para(ctx, top, text)
	return K.FirstPara(ctx, K.Next(ctx, "paras"), top, text)
end

function K.AddDescription(ctx)
	local desc = paragraphs(ctx.e.desc)
	if #desc > 0 then
		K.AddHeading(ctx, "Description")
		for _, text in ipairs(desc) do
			K.Add(ctx, BM.para.mt, BM.para.mb, para, "para", text)
		end
	end
end
