-- Clean Quest Log: the page's blocks: the title and the line under it, the objective, headings and the description, each
-- a place function over the render's context (PageRender.lua adds them in order). The goals are in PageGoals.lua, the
-- turn-in and giver links in PageLinks.lua, rewards in PageRewards.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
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
-- The first paragraph takes the drop cap (ctx.capFree); `fs` is its own string, not used then.
function K.FirstPara(ctx, fs, top, text)
	local W, x0 = ctx.W, ctx.x0
	if ctx.capFree then
		ctx.capFree = false
		local h = K.PlaceDropCap(P.body, x0, top, W, text)
		if h then
			fs:Hide() -- (a pool's: K.Next counted it)
			return h
		end
	end
	return K.PlacePara(fs, P.body, x0, top, W, text)
end

-- Title: Morpheus at the title size (P.title), wraps; Read aloud (14.4, 3 down) 8 to its right when Spoken can read
-- the quest.
local function title(ctx, top)
	local q, B, content, W, x0, play = ctx.q, ctx.B, ctx.content, ctx.W, ctx.x0, ctx.play
	local tw = W
	if play then
		tw = W - L.play.size - L.play.gap
		play:ClearAllPoints()
		play:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0 + tw + L.play.gap), -U(top + L.play.top))
		K.Show(play)
	end
	return max(K.PlacePara(B.title, P.title, x0, top, tw, q.title or ""), play and (L.play.top + L.play.size) or 0)
end

function K.AddTitle(ctx)
	ctx.play = K.PlayButton(ctx.q)
	K.Add(ctx, BM.title.mt, BM.title.mb, title, "title")
end

-- The line under the title (rounds 44 and 61, docs/decisions/page-head.md): "Level 54 · (icon) Dungeon", then the one
-- thing to know of the quest (l.state, in l.color), and a rule running on from the words. l: { level, words, icon, kind,
-- state, color, whole }; never a place's name (the user, 23 Dec 2026). Another step's page has the same line (PageStep.lua); whole: a state
-- too long for the line stands under it.
local function dot(c)
	return " |cff" .. K.Hex(c or C.levelDot) .. "\194\183|r"
end

local function say(fs, content, text, x, right, mid) -- one line from x, cut at `right`; returns where it ends
	fs:SetText(text)
	fs:SetWidth(0)
	local w = math.min(fs:GetStringWidth(), U(right - x))
	fs:SetWidth(w)
	fs:SetPoint("LEFT", content, "TOPLEFT", U(x), -U(mid))
	K.Show(fs)
	return x + w / L.k
end

local function wide(fs, text)
	fs:SetWidth(0)
	fs:SetText(text)
	return fs:GetStringWidth() / L.k
end

local function levelLine(ctx, top, l)
	local B, content, V = ctx.B, ctx.content, L.level
	local x, right, mid = ctx.x0, ctx.x0 + ctx.W, top + V.h / 2
	local words, stop = {}, right
	if (l.level or 0) > 0 then
		words[1] = "Level " .. l.level
	end
	for _, w in ipairs(l.words or {}) do
		words[#words + 1] = w
	end
	if not l.icon then
		words[#words + 1] = l.kind
	end
	local level = table.concat(words, dot() .. " ") .. (l.icon and dot() or "")
	local I = l.icon and (V.icon[l.icon] or V.icon.kind)
	local state, under = l.state and ((#words > 0 or l.icon) and dot(C.level) .. " " or "") .. l.state, false
	if state then -- whole, whatever is cut before it
		stop = right - wide(B.levelState, state)
		under = l.whole and stop < x + wide(B.level, level) + (I and 2 * V.iconGap + I.w + wide(B.levelKind, l.kind) or 0)
		stop = under and right or stop
	end
	if #words > 0 then
		x = say(B.level, content, level, x, stop, mid)
	end
	if l.icon then
		x = #words > 0 and x + V.iconGap or x
		if ns.SetIcon(B.levelIcon, l.icon) or l.icon == "PvPBadge" then
			ns.PlaceSwirl(B.levelIcon, content, x, mid - I.h / 2, I.h)
		else
			ns.Place(B.levelIcon, content, x, mid - I.h / 2, I.w, I.h)
		end
		K.Show(B.levelIcon)
		x = say(B.levelKind, content, l.kind, x + I.w + V.iconGap, stop, mid)
	end
	local h = V.h
	if under then
		local fs = B.levelUnder
		ns.Ink(fs, l.color)
		fs:SetText(l.state)
		fs:SetWidth(U(ctx.W))
		fs:SetPoint("TOPLEFT", content, "TOPLEFT", U(ctx.x0), -U(top + h))
		K.Show(fs)
		h = h + fs:GetStringHeight() / L.k
	elseif state then
		ns.Ink(B.levelState, l.color)
		x = say(B.levelState, content, state, x, right, mid)
	end
	K.PlaceRun(ctx, B.rule.line, x, mid, right)
	return h
end

function K.BuildLevel(B, content)
	B.level = K.Fixed(ns.Text(content, L.type.body, C.level, nil, "OVERLAY", false))
	B.levelKind = K.Fixed(ns.Text(content, L.type.body, C.level, nil, "OVERLAY", false))
	B.levelState = K.Fixed(ns.Text(content, L.type.body, C.stepDone, nil, "OVERLAY", false))
	B.levelUnder = K.Fixed(ns.Text(content, L.type.body, C.stepNotYet, nil, "OVERLAY", false))
	B.levelUnder:SetWordWrap(true)
	B.levelIcon = K.Fixed(content:CreateTexture(nil, "ARTWORK"))
end

function K.AddLevelLine(ctx, l)
	K.Add(ctx, BM.level.mt, BM.level.mb, levelLine, "level", l)
end

-- Your quest's: a dungeon, raid or PvP quest by its icon (PvP's your side's badge, as the list's battlegrounds) and word,
-- an elite by its own, any other kind its word; "Complete" once it can be handed in, "Failed" when it can't any more.
K.KIND_ICON = { Dungeon = "Dungeon", Raid = "Raid", PvP = "PvPBadge" }
function K.AddLevel(ctx)
	local q = ctx.q
	local icon, kind, words = K.KIND_ICON[q.tag or ""], q.tag, {}
	if icon then
		words[1] = q.elite and "Elite" or nil
	elseif q.elite then
		icon, kind = "EliteIcon", "Elite" .. (q.tag and dot() .. " " .. q.tag or "")
	end
	K.AddLevelLine(ctx, { level = q.level, words = words, icon = icon, kind = kind,
		state = q.ready and "Complete" or q.failed and "Failed" or nil, color = q.ready and C.stepDone or C.goalFailed })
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

-- A heading as written ("Description", "Rewards": the user dropped the capitals, 14 Dec 2026; the reading size in ink), a
-- rule running on from it as from the line under the title. `count`: the goals' "5 of 9" at its right.
local function heading(ctx, top, text, count)
	local fs = K.Next(ctx, "heads")
	local h, right, mid = K.PlacePara(fs, P.head, ctx.x0, top, ctx.W, text), ctx.x0 + ctx.W, top + P.head.lh / 2
	if count then
		local c = ctx.B.headCount
		c:SetText(count)
		c:SetPoint("RIGHT", ctx.content, "TOPLEFT", U(right), -U(mid))
		K.Show(c)
		right = right - c:GetStringWidth() / L.k - L.level.run.gap
	end
	K.PlaceRun(ctx, K.Next(ctx, "headRules").line, ctx.x0 + fs:GetStringWidth() / L.k, mid, right)
	return h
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
