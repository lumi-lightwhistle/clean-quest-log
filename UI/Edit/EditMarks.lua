-- Clean Quest Log: Edit mode's outlines (round 68, 24 Dec 2026, docs/decisions/edit-mode.md): a thin line round the part that was
-- picked, a fainter one round everything that changes with it, and round the part under the pointer a line with its name on
-- a small tag. Each lies on the part itself, cut to its pane, so it scrolls with it.
local _, ns = ...
local L, C = ns.Layout, ns.C
local F = ns.F
local OC = C.opt
local E, K = ns.Edit, ns.Opt
local M = L.edit.mark
local P = K.P

----------------------------------------
-- The panes the lines are cut to
----------------------------------------
local clips = {} -- by name, and `all`, which cuts nothing: each with its outlines and how many are in use (used)
local PANE = { list = function() return F.listArea end, held = function() return F.listClip end,
	page = function() return F.pageArea end, chain = function() return F.drawerArea end }

-- How much of an end of the list, the page or the chain is more fade than words while there is more that way (units): what is
-- there is neither outlined nor clicked. In the list it is its background then, which a long one shows nowhere else.
local function faded(fr, high)
	return fr and fr:IsShown() and high * M.faded or 0
end

local ENDS = {
	list = function()
		local row = 2 * L.row.h -- UI/List/ListPane.lua's fades
		return ns.HeldH() + faded(F.listFadeTop, row), faded(F.listFade, row)
	end,
	page = function()
		return 0, faded(F.pageFadeFrame, L.ps.fade)
	end,
	chain = function()
		local ends = F.chainFades.steps
		return faded(ends[1], L.chainFade.top), faded(ends[2], L.chainFade.foot)
	end,
}

-- The pane `name` as it is now; the scrolled list's starts under the zone held at its top.
function E.Clip(name)
	local f, on = clips[name], PANE[name]()
	local top, foot = 0, 0
	if ENDS[name] then
		top, foot = ENDS[name]()
	end
	if f.on ~= on or f.top ~= top or f.foot ~= foot then
		f.on, f.top, f.foot = on, top, foot
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", on, "TOPLEFT", 0, -ns.U(top))
		f:SetPoint("BOTTOMRIGHT", on, "BOTTOMRIGHT", 0, ns.U(foot))
	end
	return f
end

function E.BuildMarks(layer)
	for _, name in ipairs({ "all", "list", "held", "page", "chain" }) do
		local f = CreateFrame("Frame", nil, layer)
		f.raise = 4
		f.marks, f.used = {}, 0
		clips[name] = f
		if name == "all" then
			f:SetAllPoints(layer)
		else
			f:SetClipsChildren(true)
		end
	end
	local tag = CreateFrame("Frame", nil, layer)
	tag.raise = 20
	K.Fill(tag, OC.window, 0.97)
	K.Edge(tag, OC.accent, 0.6)
	tag.words = K.Text(tag, M.font, "", nil, nil, OC.accent)
	tag:SetHeight(P(M.tag))
	tag:Hide()
	E.tag = tag
end

----------------------------------------
-- One outline
----------------------------------------
local function take(clip)
	clip.used = clip.used + 1
	local m = clip.marks[clip.used]
	if not m then
		m = CreateFrame("Frame", nil, clip)
		m.fill = K.Fill(m, OC.accent, M.fill)
		m.line = K.Edge(m, OC.accent, 1, M.w)
		ns.LevelNew(m)
		clip.marks[clip.used] = m
	end
	return m
end

local NONE = { 0, 0, 0 }

-- Round part `it` (whole: its band, when it has one) with the line `a` strong; filled: a breath of the same inside it.
local function outline(it, whole, a, filled)
	local m = take(it.clip and E.Clip(it.clip) or clips.all)
	local from, to, high = it.a, it.b, it.high
	if whole and it.band then
		from, to, high = it.band, it.band, nil
	end
	local grow = not high and it.grow or nil
	local wide = not (whole and it.band) and it.wide or nil
	if m.from ~= from or m.to ~= to or m.high ~= high or m.grow ~= grow or m.wide ~= wide then
		m.from, m.to, m.high, m.grow, m.wide = from, to, high, grow, wide
		local out = P(M.out)
		m:ClearAllPoints()
		if wide then
			m:SetPoint(high and "LEFT" or "TOPLEFT", from, high and "LEFT" or "TOPLEFT", -out, 0)
			m:SetSize(wide + 2 * out, high and P(high) or from:GetHeight())
		elseif high then
			m:SetPoint("LEFT", from, "LEFT", -out, 0)
			m:SetPoint("RIGHT", to, "RIGHT", out, 0)
			m:SetHeight(P(high))
		else
			local U, g = ns.U, grow or NONE
			m:SetPoint("TOPLEFT", from, "TOPLEFT", -U(g[1]), U(g[3]))
			m:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", U(g[2]), -U(g[3]))
		end
	end
	local c = it.ink and OC.window or OC.accent -- dark on the parchment, where the light one is lost
	if m.a ~= a or m.c ~= c then
		m.a, m.c = a, c
		K.Recolor(m.line, c, a)
	end
	m.big = (m:GetHeight() or 0) > P(M.big)
	m.fill:SetShown(filled and not m.big)
	m:Show()
	return m
end

-- The name over the part's outline m: on its top left corner, or inside it where the part is a whole pane (the map: at its foot,
-- clear of the card).
local function name(m, text, foot)
	local tag = E.tag
	if tag.text ~= text then
		tag.text = text
		tag.words:SetText(text)
		tag:SetWidth(tag.words:GetStringWidth() + 2 * P(M.tagPad))
	end
	local big = m.big
	if tag.over ~= m or tag.big ~= big or tag.foot ~= foot then
		tag.over, tag.big, tag.foot = m, big, foot
		tag:ClearAllPoints()
		if big then
			local at = foot and "BOTTOMLEFT" or "TOPLEFT"
			tag:SetPoint(at, m, at, P(M.inside), foot and P(M.inside) or -P(M.inside))
		else
			tag:SetPoint("BOTTOMLEFT", m, "TOPLEFT", 0, P(M.tagGap))
		end
	end
	tag:Show()
end

----------------------------------------
-- All of them, from the parts on screen (each frame: UI/Edit/EditMode.lua)
----------------------------------------
-- Which row of All colours a part belongs to, where it isn't its own: every kind of quest and of step is the quests'.
local GROUP = { buttons = "btn" }
for _, all in ipairs({ ns.Logic.QUEST_KINDS, ns.Logic.CHAIN_STEPS }) do
	for _, k in ipairs(all) do
		GROUP[k.key] = "quests"
	end
end

-- items: the first n of the parts; picked: { key, id } or nil; group: what changes with it, or with the colour pointed at; over: the
-- part under the pointer.
function E.Mark(items, n, picked, group, over)
	for _, clip in pairs(clips) do
		clip.used = 0
	end
	local named
	for i = 1, n do
		local it = items[i]
		local mine = picked and it.key == picked.key and it.id == picked.id
		if mine or it == over then
			local m = outline(it, mine, 1, mine)
			named = it == over and m or named
		elseif it.key and group and not it.own and (it.key == group or GROUP[it.key] == group) then
			outline(it, it.key == "line", M.half)
		end
	end
	for _, clip in pairs(clips) do
		for i = clip.used + 1, #clip.marks do
			clip.marks[i]:Hide()
		end
	end
	if named then
		name(named, E.BOXES[over.key].name, over.key == "map")
	else
		E.tag:Hide()
	end
end
