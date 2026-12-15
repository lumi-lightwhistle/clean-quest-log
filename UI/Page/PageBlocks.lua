-- Clean Quest Log: the page's blocks: title, chips, objective and goals, headings and the description, each a place
-- function over the render's context (PageRender.lua adds them in order). The turn-in line and the chain link are in
-- PageLinks.lua, rewards in PageRewards.lua.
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
function K.MAKE.chips(content)
	local c = { icon = content:CreateTexture(nil, "ARTWORK"),
		text = ns.Text(content, P.chip.size, C.chip, nil, "OVERLAY", false) }
	function c:Hide()
		self.icon:Hide()
		self.text:Hide()
	end
	return c
end

function K.MAKE.goals(content)
	return K.Para(content, P.goal, C.ink)
end

function K.MAKE.heads(content)
	return K.Para(content, P.head, C.ink)
end

function K.MAKE.paras(content)
	return K.Para(content, P.body, C.ink)
end

----------------------------------------
-- What the blocks show
----------------------------------------
local function chipList(q)
	local out, CH = {}, L.chip
	if q.ready then
		out[#out + 1] = { text = "Ready to turn in", icon = "ready", w = CH.ready.w, h = CH.ready.h }
	end
	if q.elite then
		out[#out + 1] = { text = "Elite", icon = "EliteIcon", w = CH.elite.w, h = CH.elite.h }
	end
	if q.tag then
		local ti = Logic.TYPE_ICON[q.tag]
		local media = ti and ns.Idea("icons") and (ti == "dungeon" and "Dungeon" or "PvPIcon") or nil
		out[#out + 1] = { text = q.tag, icon = media, w = CH.tag.w, h = CH.tag.h }
	end
	return out
end
ns.PageChips = chipList

function ns.PlaceText(p)
	local s = (p.name or "?") .. " \194\183 " .. (p.zone or "")
	if p.x and p.y then
		s = s .. " " .. tostring(p.x) .. ", " .. tostring(p.y)
	end
	return s
end

-- A goal in the game's own wording (the page review's "Game's wording", 14 Dec 2026): "Name: 1/12", and a done goal
-- says so, as Blizzard's quest log: "Name: 6/6 (Complete)".
local function goalText(g, done)
	local s
	if (g.need or 0) > 0 then
		s = (g.name or "") .. ": " .. g.have .. "/" .. g.need
	else
		s = g.text or g.name or ""
	end
	if done then
		s = s .. " (" .. (rawget(_G, "COMPLETE") or "Complete") .. ")"
	end
	return s
end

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
	if not ctx.rulesOn then
		return th
	end
	return K.PlaceTitleRules(ctx, top, th)
end

function K.AddTitle(ctx)
	ctx.play = K.PlayButton(ctx.q)
	K.Add(ctx, BM.title.mt, BM.title.mb, title, "title")
end

local function chipRow(ctx, top, chips)
	local content, W, x0 = ctx.content, ctx.W, ctx.x0
	local x, y = 0, 0
	for _, ch in ipairs(chips) do
		local c = K.Next(ctx, "chips")
		c.text:SetText(ch.text)
		local tw = c.text:GetStringWidth() / L.k
		local iw = ch.icon and (ch.w + P.chipGap.icon) or 0
		if x > 0 and x + iw + tw > W then
			x, y = 0, y + P.chip.lh + P.chipGap.y
		end
		local cy = top + y + P.chip.lh / 2
		if ch.icon then
			local swirl = false
			if ch.icon == "ready" then
				ns.ReadyIcon(c.icon)
			else
				swirl = ns.SetIcon(c.icon, ch.icon)
			end
			c.icon:ClearAllPoints()
			if swirl then
				c.icon:SetSize(U(ch.w * L.swirl), U(ch.h * L.swirl))
				c.icon:SetPoint("CENTER", content, "TOPLEFT", U(x0 + x + ch.w / 2), -U(cy))
			else
				c.icon:SetSize(U(ch.w), U(ch.h))
				c.icon:SetPoint("LEFT", content, "TOPLEFT", U(x0 + x), -U(cy))
			end
			c.icon:Show()
		else
			c.icon:Hide()
		end
		c.text:ClearAllPoints()
		c.text:SetPoint("LEFT", content, "TOPLEFT", U(x0 + x + iw), -U(cy))
		c.text:Show()
		x = x + iw + tw + P.chipGap.x
	end
	return y + P.chip.lh
end

local function spacer()
	return L.block.spacerH
end

function K.AddChips(ctx)
	local chips = chipList(ctx.q)
	if #chips > 0 then
		K.Add(ctx, BM.chips.mt, BM.chips.mb, chipRow, "chips", chips)
	else
		K.Add(ctx, BM.spacer.mt, BM.spacer.mb, spacer, "spacer")
	end
end

local function objective(ctx, top)
	return K.FirstPara(ctx, ctx.B.objective, top, ctx.e.obj)
end

-- A goal that only repeats the objective sentence (the game's one-step "log" objectives) is left out.
local function trim(t)
	return ((t or ""):gsub("^%s+", ""):gsub("[%s%.]+$", ""))
end

local function goalLines(ctx, top, goals)
	local W, x0 = ctx.W, ctx.x0
	local y = 0
	for _, g in ipairs(goals) do
		local fs = K.Next(ctx, "goals")
		local done = ((g.need or 0) > 0 and (g.have or 0) >= g.need) or g.finished
		local col = done and C.goalDone or C.ink
		fs:SetTextColor(col[1], col[2], col[3])
		y = y + K.PlacePara(fs, P.goal, x0, top + y, W, goalText(g, done))
	end
	return y
end

function K.AddGoals(ctx)
	local q, e = ctx.q, ctx.e
	if e.obj and e.obj ~= "" then
		K.Add(ctx, BM.objective.mt, BM.objective.mb, objective, "objective")
	end
	local goals = {}
	for _, g in ipairs(q.goals or {}) do
		local said = trim(g.name or g.text)
		if not (e.obj and said ~= "" and said == trim(e.obj)) then
			goals[#goals + 1] = g
		end
	end
	if #goals > 0 then
		K.Add(ctx, BM.goals.mt, BM.goals.mb, goalLines, "goals", goals)
	end
end

-- A heading as written ("Description", "Rewards": the user dropped the capitals, 14 Dec 2026; the reading size in
-- ink), with ink rules a hairline under it.
local function heading(ctx, top, text)
	local fs = K.Next(ctx, "heads")
	local h = K.PlacePara(fs, P.head, ctx.x0, top, ctx.W, text)
	if ctx.rulesOn then
		h = h + K.PlaceHeadingRule(ctx, fs, top)
	end
	return h
end

function K.AddHeading(ctx, text)
	K.Add(ctx, BM.heading.mt, BM.heading.mb, heading, "heading", text)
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
