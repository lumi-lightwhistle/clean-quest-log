-- Clean Quest Log: the page's blocks (PLAN.md 4.6): title (with Read aloud), chips, objective and goals, turn-in,
-- chain link, headings and the description, each a place function over the render's context (UI/Page/PageRender.lua
-- calls the K.Add* in the page's order); the rewards are UI/Page/PageRewards.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local Logic = ns.Logic
local floor, max = math.floor, math.max
local P = ns.PageText
local K = ns.PageKit -- created in UI/Page/PagePane.lua

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The blocks' pools (UI/Page/PagePane.lua's K.Next)
------------------------------------------------------------------------------------------------------------------------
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
	return K.Para(content, P.head, C.title, ns.MORPHEUS)
end

function K.MAKE.paras(content)
	return K.Para(content, P.body, C.ink)
end

------------------------------------------------------------------------------------------------------------------------
-- What the blocks show
------------------------------------------------------------------------------------------------------------------------
local function chipList(q)
	local out = {}
	if q.ready then
		out[#out + 1] = { text = "Ready to turn in", icon = "ready", w = 12, h = 13.9 }
	end
	if q.elite then
		out[#out + 1] = { text = "Elite", icon = "EliteIcon", w = 16, h = 14.5 }
	end
	if q.tag then
		local ti = Logic.TYPE_ICON[q.tag]
		local media = ti and ns.Idea("icons") and (ti == "dungeon" and "Dungeon" or "PvPIcon") or nil
		out[#out + 1] = { text = q.tag, icon = media, w = 13, h = 13 }
	end
	return out
end
ns.PageChips = chipList

-- An NPC's place as the mock writes it (place 592): "name · zone x, y", the coordinates only when known.
function ns.PlaceText(p)
	local s = (p.name or "?") .. " \194\183 " .. (p.zone or "")
	if p.x and p.y then
		s = s .. " " .. tostring(p.x) .. ", " .. tostring(p.y)
	end
	return s
end

local function goalText(g)
	if (g.need or 0) > 0 then
		return g.have .. "/" .. g.need .. " " .. (g.name or "")
	end
	return g.text or g.name or ""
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
ns.Paragraphs = paragraphs

------------------------------------------------------------------------------------------------------------------------
-- The blocks, in the page's order
------------------------------------------------------------------------------------------------------------------------
-- The first paragraph (.ps > p:first-of-type: the objective, else the first of the description) takes the drop cap
-- when that idea is on (ctx.capFree); `fs` is the paragraph's own string, hidden when the drop cap draws it.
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

-- Title (.ph h2): Morpheus (L.type.title), wraps; Read aloud (14.4, 3 down) 8 to its right when Spoken can read the quest.
-- With ink rules the block is 9 taller, the knot and its lines in a band at its bottom (UI/Page/PageInk.lua).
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
	K.Add(ctx, 0, 0, title, "title")
end

-- Chips (.stt), or a 7-unit spacer.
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
				swirl = ns.SetIcon(c.icon, ch.icon) -- the dungeon's swirl (13 Dec 2026): bigger, centred on its box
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
	return 7
end

function K.AddChips(ctx)
	local chips = chipList(ctx.q)
	if #chips > 0 then
		K.Add(ctx, 5, 8, chipRow, "chips", chips)
	else
		K.Add(ctx, 0, 0, spacer, "spacer")
	end
end

-- Objective paragraph, then goals ("n/m name"; finished ones dimmed).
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
		y = y + K.PlacePara(fs, P.goal, x0, top + y, W, goalText(g))
	end
	return y
end

function K.AddGoals(ctx)
	local q, e = ctx.q, ctx.e
	if e.obj and e.obj ~= "" then
		K.Add(ctx, 0, 8, objective, "objective")
	end
	local goals = {}
	for _, g in ipairs(q.goals or {}) do
		local said = trim(g.name or g.text)
		if not (e.obj and said ~= "" and said == trim(e.obj)) then
			goals[#goals + 1] = g
		end
	end
	if #goals > 0 then
		K.Add(ctx, -2, 8, goalLines, "goals", goals)
	end
end

-- Turn in (.meta, margin 0 0 4): the quest's turn-in NPC and place from Questie, then the map icon (build 3); the
-- place and the icon are one link (B.metaBtn) that opens the map with the turn-in picked.
local function meta(ctx, top, turnin)
	local B, content, W, x0 = ctx.B, ctx.content, ctx.W, ctx.x0
	local M = L.meta
	local value = ns.PlaceText(turnin)
	local ty = top + (P.small.lh - P.small.size) / 2
	local kw = B.metaKey:GetStringWidth() / L.k
	B.metaVal:SetText(value)
	local vw = (B.metaVal.GetUnboundedStringWidth and B.metaVal:GetUnboundedStringWidth()
		or B.metaVal:GetStringWidth()) / L.k
	local btn, icon = B.metaBtn, B.metaIcon
	btn:ClearAllPoints()
	-- The one-line rule is the mock's (key, gap, value); the map icon follows only where it fits, so it never makes
	-- a line wrap that fitted before (the button still covers the value).
	if kw + M.gap + vw <= W then
		B.metaKey:ClearAllPoints()
		B.metaKey:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(ty))
		B.metaKey:Show()
		local vx = x0 + kw + M.gap
		B.metaVal:ClearAllPoints()
		B.metaVal:SetPoint("TOPLEFT", content, "TOPLEFT", U(vx), -U(ty))
		B.metaVal:Show()
		local room = kw + M.gap + vw + M.iconGap + M.icon <= W
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", content, "TOPLEFT", U(vx + vw + M.iconGap), -U(ty + (P.small.size - M.icon) / 2 + 1))
		icon:SetShown(room)
		btn:SetPoint("TOPLEFT", content, "TOPLEFT", U(vx), -U(top))
		btn:SetSize(U(vw + (room and (M.iconGap + M.icon) or 0)), U(P.small.lh))
		btn:Show()
		return P.small.lh
	end
	-- too long for one line: one wrapping string as before, with no icon (so the line breaks where it always did)
	local k = C.metaKey
	local key = ("|cff%02x%02x%02xTurn in|r "):format(floor(k[1] * 255 + 0.5), floor(k[2] * 255 + 0.5),
		floor(k[3] * 255 + 0.5))
	icon:Hide()
	local h = K.PlacePara(B.metaWrap, P.small, x0, top, W, key .. value)
	btn:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top))
	btn:SetSize(U(W), U(h))
	btn:Show()
	return h
end

function K.AddTurnin(ctx)
	local turnin = ns.Questie.Turnin(ctx.q.id)
	if turnin then
		K.Add(ctx, 0, 4, meta, "meta", turnin)
	end
end

-- Chain link (.chl): opens the drawer. An inline-block (margin 1 0 2) in a line box of its own, whose margins
-- don't collapse with its neighbours': a block of its outer height, the link 1 unit down.
local function chainLink(ctx, top, chain)
	local B, content, x0 = ctx.B, ctx.content, ctx.x0
	local link = B.link
	local iconsOn = ns.Idea("icons")
	link.text:SetText(("Quest chain \194\183 step %d of %d \226\128\186"):format(chain.current, chain.total))
	local iw = iconsOn and (13 + 4) or 0
	link.icon:SetShown(iconsOn)
	link.icon:ClearAllPoints()
	link.icon:SetPoint("LEFT", link, "LEFT", 0, -U(1))
	link.text:ClearAllPoints()
	link.text:SetPoint("LEFT", link, "LEFT", U(iw), 0)
	link:SetSize(U(iw) + link.text:GetStringWidth(), U(P.small.lh))
	link:ClearAllPoints()
	link:SetPoint("TOPLEFT", content, "TOPLEFT", U(x0), -U(top + 1))
	link:Show()
	return 1 + P.small.lh + 2
end

function K.AddChain(ctx)
	local chain = ns.SelectedChain and ns.SelectedChain()
	if chain then
		K.Add(ctx, 0, 0, chainLink, "chain", chain)
	end
end

-- Headings (.ps h3, margin 12 0 5); with ink rules, a line after the text to an end diamond at the right edge.
local function heading(ctx, top, text)
	local fs = K.Next(ctx, "heads")
	local h = K.PlacePara(fs, P.head, ctx.x0, top, ctx.W, text)
	if ctx.rulesOn then
		K.PlaceHeadingRule(ctx, fs, top)
	end
	return h
end

function K.AddHeading(ctx, text)
	K.Add(ctx, 12, 5, heading, "heading", text)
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
			K.Add(ctx, 0, 8, para, "para", text)
		end
	end
end
