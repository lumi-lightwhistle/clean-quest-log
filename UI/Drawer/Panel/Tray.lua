-- Clean Quest Log: the selection panel, a card at the foot of the chain pane. Its content comes from Logic.Tray and its
-- layout from Logic.TrayLayout (DrawerRules.lua); with no chain it runs up to the map (Places.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit

local U = ns.U

----------------------------------------
-- The quest's place: the instance a dungeon quest is inside
----------------------------------------
-- The first objective Questie places inside an instance, else the quest's zone.
local function insideOf(ctx)
	for _, o in ipairs(ctx and ctx.pl and ctx.pl.objs or {}) do
		if o.why == "inside" and o.z then
			return ns.Questie.ZoneName(o.z)
		end
	end
	return nil
end

----------------------------------------
-- Building: the panel and its card
----------------------------------------
function ns.BuildTray()
	local T = L.tray
	local tray = CreateFrame("Frame", nil, F.drawerBody)
	F.tray = tray
	ns.PlaceBox(tray, ns.frame, T)
	tray:EnableMouse(true)
	tray:SetClipsChildren(true)
	F.trayPlate, F.trayShade = ns.PlateSection(tray, T.w, T.h)
	ns.BuildPlaces(tray)
	local card = CreateFrame("Frame", nil, tray)
	F.trayCard = card
	card:SetPoint("TOPLEFT", tray, "TOPLEFT", 0, 0)
	card:SetSize(U(T.w), U(T.h))
	F.trayText = {}
	for _, key in ipairs({ "badge", "status", "title", "count", "sub", "obj", "label", "xp", "money", "rep",
		"plain", "after", "level", "fromKey", "from", "fromZone", "toKey", "to", "toZone", "goal", "goalN", "party" }) do
		F.trayText[key] = ns.Text(card, T.sub.font, C.trayText)
	end
	F.trayText.obj:SetWordWrap(true)
	F.trayText.obj:SetMaxLines(T.obj.lines)
	F.trayMeasure = ns.Text(card, T.obj.font, C.trayText)
	F.trayMeasure:SetWordWrap(true)
	F.trayMeasure:SetMaxLines(T.obj.lines)
	F.trayMeasure:SetPoint("TOPLEFT")
	F.trayMeasure:SetAlpha(0)
	for _, key in ipairs({ "status", "count", "xp", "money", "rep", "goalN", "level", "party" }) do
		F.trayText[key]:SetJustifyH("RIGHT")
	end
	K.MakeTrayParty(card)
	F.trayRepLines = {}
	F.trayXPIcon = card:CreateTexture(nil, "ARTWORK")
	F.trayXPIcon:SetTexture(K.XP_ICON)
	F.trayRule = K.MakeRule(card)
	F.trayChips = {}
	F.trayIcons = {}
	F.trayItemDiv = ns.Solid(card, "ARTWORK", C.mapLine[1], C.mapLine[2], C.mapLine[3], L.tray.item.div.a)
	K.BuildTabs(card) -- the chain's tabs, on the card so the motion fades them
end

----------------------------------------
-- Rendering
----------------------------------------
-- A Logic.Tray colour key: "trayTitle.done" reads C.trayTitle.done.
local function colour(key)
	local a, b = key:match("^(%w+)%.(%w+)$")
	local c = a and C[a] and C[a][b] or C[key]
	return c or C.trayText
end

local function diffColour(level)
	if GetQuestDifficultyColor then
		local c = GetQuestDifficultyColor(level or 0)
		if c then
			return { c.r, c.g, c.b }
		end
	end
	local r, g, b = Logic.DifficultyRGB(level or 0, UnitLevel("player"))
	return { r, g, b }
end

-- One font string on the card (K.PlaceText); no text hides it. Returns its width (units).
local function put(fs, text, size, c, top, rowFont, left, right, room, family)
	if not text or text == "" then
		fs:Hide()
		return 0
	end
	return K.PlaceText(fs, F.trayCard, text, size, c, top, rowFont, left, right, room, family)
end

K.TrayPut = put

-- The reputations after the first: a line each (pool F.trayRepLines).
local function newRepLine()
	return ns.Text(F.trayCard, L.tray.item.font, C.trayRep)
end

-- A picked step's "From" and "Hand in to" side by side; with no From, "Hand in to" takes the left column.
local function renderCols(cols, top)
	local T = L.tray
	local Co = T.cols
	local fs = F.trayText
	local w = (T.w - T.padR - T.padL - Co.gap) / 2
	local col = 1
	for _, side in ipairs({ "from", "to" }) do
		local c = cols and cols[side]
		local x, y = T.padL + (col - 1) * (w + Co.gap), top or 0
		col = col + (c and 1 or 0)
		put(fs[side .. "Key"], c and (side == "from" and "FROM" or "HAND IN TO"), Co.key, C.trayLabel, y, Co.key, x, nil,
			w)
		put(fs[side], c and c[1], Co.font, c and c.dim and C.traySub or C.trayText, y + Co.keyAdv, Co.font, x, nil, w)
		put(fs[side .. "Zone"], c and c[2], Co.font, C.traySub, y + Co.keyAdv + Co.line, Co.font, x, nil, w)
	end
end

-- Your progress on a picked step: the goal and its count, or "Ready to turn in".
local function renderGoal(g, top)
	local T = L.tray
	local G = T.goal
	local fs = F.trayText
	if not g then
		put(fs.goal, nil)
		put(fs.goalN, nil)
		return
	end
	local right = T.w - T.padR
	local nw = put(fs.goalN, not g.ready and (g.have .. "/" .. g.need) or nil, G.font, C.trayText, top, G.font, nil,
		right)
	put(fs.goal, g.ready and "Ready to turn in" or g.text, G.font, g.ready and C.trayTitle.done or C.trayText, top,
		G.font, T.padL, nil, right - T.padL - nw - (nw > 0 and 6 or 0))
end

-- A picked step's objective wrapped to `room`: returns its line count (1 to Layout tray.obj.lines), nil with none.
local function measureObj(fs, text, room, label)
	local O = L.tray.obj
	if not text then
		fs:Hide()
		return nil
	end
	ns.SetFontSize(fs, O.font)
	fs:SetTextColor(C.trayText[1], C.trayText[2], C.trayText[3])
	fs:SetWidth(U(room))
	fs:SetText(K.Code(C.trayLabel) .. (label or "Objective") .. "|r  " .. text)
	local lh = fs.GetLineHeight and fs:GetLineHeight() or 0
	local n = math.max(lh > 0 and math.floor(fs:GetStringHeight() / lh + 0.5) or 1, fs:GetNumLines())
	return math.max(1, math.min(O.lines, n))
end

-- The height model t's lines need, measured before drawing (the motion draws later). The tabs are Layout tray.h.
local function cardHeight(t)
	local T = L.tray
	if t.state == "chain" then
		return T.h
	end
	t.objLines = measureObj(F.trayMeasure, t.objText, T.w - T.padR - T.padL, t.objLabel)
	return Logic.TrayLayout(t, T).h
end

-- The badge line: the badge, then from the right the close X, status, level and party.
local function renderBadge(t, q, p)
	local T = L.tray
	local fs = F.trayText
	local right = T.w - T.padR
	local room = right - T.padL
	local B, xr = T.badge, right - K.TrayClose(ns.S.pick or ns.S.obj, p.badge, right)
	local rowFont = (t.status or t.level) and math.max(B.font, B.status) or B.font
	local sw = t.status and put(fs.status, t.status[1], B.status, colour(t.status[2]), p.badge, rowFont, nil, xr)
		or put(fs.status, nil)
	sw = sw + put(fs.level, t.level and t.level[1], B.status, t.level and diffColour(t.level[2]) or C.trayText,
		p.badge, rowFont, nil, xr) + right - xr
	sw = sw + K.TrayParty(t.party, p.badge, rowFont, right - sw - (sw > 0 and T.party.before or 0))
	put(fs.badge, t.badge:upper(), B.font, C.traySub, p.badge, rowFont, T.padL, nil, room - sw - (sw > 0 and 6 or 0))
end

-- The title (Morpheus, smaller when long) with its count at the right, and the line under it.
local function renderTitle(t, q, p)
	local T = L.tray
	local fs = F.trayText
	local right = T.w - T.padR
	local room = right - T.padL
	local Ti = T.title
	local size = #t.title[1] > Ti.long and Ti.small or Ti.font
	local rowFont = t.count and math.max(size, Ti.count) or size
	local cw = put(fs.count, t.count, Ti.count, C.trayText, p.title, rowFont, nil, right)
	local tc = t.title[2] == "diff" and diffColour(q and q.level) or colour(t.title[2])
	put(fs.title, t.title[1], size, tc, p.title, rowFont, T.padL, nil, room - cw - (cw > 0 and 6 or 0), ns.MORPHEUS)
	put(fs.sub, t.sub and t.sub[1], T.sub.font, t.sub and colour(t.sub[2]) or C.traySub, p.sub or 0, T.sub.font, T.padL,
		nil, room)
end

-- The "gives" line: its label, and the XP with its icon at the right.
local function renderGives(t, p)
	local T = L.tray
	local G = T.gives
	local fs = F.trayText
	local right = T.w - T.padR
	local rowFont = t.xp and math.max(G.font, G.xp) or G.font
	local xw = put(fs.xp, t.xp and Logic.Fmt(t.xp), G.xp, C.xpWhite, p.gives, rowFont, nil, right)
	if t.xp then
		ns.Place(F.trayXPIcon, F.trayCard, right - xw - G.iconGap - G.icon, p.gives + (rowFont - G.xp) * T.base,
			G.icon, G.icon)
		F.trayXPIcon:Show()
	else
		F.trayXPIcon:Hide()
	end
	local xr = t.xp and xw + G.iconGap + G.icon + 6 or 0
	put(fs.label, t.label, G.font, C.trayLabel, p.gives, rowFont, T.padL, nil, right - T.padL - xr)
end

-- With item buttons: the money and the reputations stacked right of them. Returns the extra rep lines used.
local function rewardsBeside(t, p, money, reps)
	local T = L.tray
	local I = T.item
	local fs = F.trayText
	local right = T.w - T.padR
	local iw = K.TrayItems(t.choose, t.fixed, p.items)
	local free = right - (T.padL + iw + I.after)
	local y = p.items + I.textY
	if money then
		put(fs.money, money, I.font, C.trayText, y, I.font, nil, right, free)
		y = y + I.font + I.lineGap
	else
		put(fs.money, nil)
	end
	put(fs.rep, reps[1], I.font, C.trayRep, y, I.font, nil, right, free)
	for i = 2, #reps do
		y = y + I.font + I.lineGap
		local fs2 = K.Pooled(F.trayRepLines, i - 1, newRepLine)
		fs2:SetJustifyH("RIGHT")
		put(fs2, reps[i], I.font, C.trayRep, y, I.font, nil, right, free)
	end
	put(fs.plain, nil)
	return math.max(0, #reps - 1)
end

-- With no items: the money and the first reputation on one dotted line, the rest a line each. Returns the extra lines.
local function rewardsInline(t, p, money, reps)
	local T = L.tray
	local fs = F.trayText
	local room = T.w - T.padR - T.padL
	K.TrayItems({}, {}, 0)
	put(fs.money, nil)
	put(fs.rep, nil)
	local parts = {}
	if money then
		parts[#parts + 1] = money
	end
	if reps[1] then
		parts[#parts + 1] = K.Code(C.trayRep) .. reps[1] .. "|r"
	end
	local dot = K.Code(C.trayLabel) .. "  \194\183  |r"
	put(fs.plain, p.plain and table.concat(parts, dot), T.plain.font, C.trayText, p.plain or 0, T.plain.font,
		T.padL, nil, room)
	for i = 2, p.plain and #reps or 0 do
		local fs2 = K.Pooled(F.trayRepLines, i - 1, newRepLine)
		fs2:SetJustifyH("LEFT")
		put(fs2, reps[i], T.plain.font, C.trayRep, p.plain + (i - 1) * T.plain.adv, T.plain.font, T.padL, nil, room)
	end
	return p.plain and math.max(0, #reps - 1) or 0
end

-- The card for model t (Logic.Tray): returns its height. A chain with nothing picked is the tabs instead.
local function renderCard(t, q, chain, rw)
	local T = L.tray
	if t.state == "chain" and chain then
		K.HideCard()
		K.RenderTabs(chain, q, rw)
		return T.h
	end
	K.HideTabs()
	local fs = F.trayText
	local room = T.w - T.padR - T.padL
	t.objLines = measureObj(fs.obj, t.objText, room, t.objLabel)
	local p = Logic.TrayLayout(t, T)
	renderBadge(t, q, p)
	renderTitle(t, q, p)
	renderCols(t.cols, p.cols)
	if p.obj then
		fs.obj:ClearAllPoints()
		fs.obj:SetPoint("TOPLEFT", F.trayCard, "TOPLEFT", U(T.padL), -U(p.obj))
		fs.obj:Show()
	end
	renderGoal(t.goal, p.goal)
	K.TrayChips(p.chips and t.chips or {}, p.chips)
	K.SetRule(F.trayRule, F.trayCard, T.padL, p.rule, room, T.rule.h)
	renderGives(t, p)
	local money = t.money and ns.MoneyText(t.money)
	local more = (p.items and rewardsBeside or rewardsInline)(t, p, money, t.reps or {})
	K.HideFrom(F.trayRepLines, more + 1)
	local A = T.after
	put(fs.after, t.after and t.after.text, A.font, t.after and colour(t.after.colour) or C.traySub, p.after or 0,
		A.font, T.padL, nil, room)
	return p.h
end

-- What Logic.Tray reads beyond the quest: the turn-in, the dungeon it is inside, the chain's rewards and picked step,
-- the step's items and party, and the quest's own rewards (read only when shown).
local function trayInfo(q, chain, ctx, obj)
	local M, S = ns.M, ns.S
	local Q = ns.Questie
	local info = { turnin = Q.Turnin(q.id), inside = insideOf(ctx) }
	local pr = chain and S.pick and chain.rows[S.pick]
	if chain then
		info.rewards = Logic.ChainRewards(chain, Q.RepOf)
		info.step = pr and M.byId[pr.id] or nil
	end
	if pr then
		info.stepItems = Q.PanelItems(pr.id)
		local who, size = ns.Party.Who(pr)
		info.party = #who > 0 and { who = who, size = size } or nil
	end
	if not chain or (not pr and obj ~= nil) then
		info.quest = Q.QuestRewards(q.id)
	end
	return info
end

-- On a chain the card glides to its new height on the footer's foot (TrayMotion.lua): top, h, cardY, lift, seamY.
local function chainCard(t, q, chain, info)
	local T, W, S, foot = L.tray, L.wing, ns.S, L.TrayFoot() -- foot: the lip, or Map mode's chain box's foot
	ns.HidePlaces()
	local want = t.state == "chain" and chain and K.TabsHeight(chain) or math.max(T.h, cardHeight(t))
	local h = ns.TrayMotion(S.sel .. ":" .. tostring(S.pick) .. ":" .. tostring(S.obj), want, function()
		renderCard(t, q, chain, info.rewards)
	end)
	local top = foot - h
	return top, h, 0, (W.y + W.h) - (foot - want - T.seam), top - T.seam
end

-- With no chain: the panel runs from the map down, the objectives (Places.lua) over the card. Returns top, h, cardY,
-- lift (0).
local function placesCard(t, q, ctx)
	local W = L.wing
	ns.TrayMotion(nil)
	local e = ns.Snapshot.Details.Get(q.id)
	local top = W.y
	local g = Logic.TrayGoals(q.goals, e and e.obj)
	for _, o in ipairs(ctx and ctx.pl and ctx.pl.objs or {}) do
		local r = o.gi and g.rows[o.gi]
		if r then
			r.key, r.z = o.i, o.z
		end
	end
	local cardY = 0
	if g.total == 0 and (g.text or "") == "" then
		ns.HidePlaces()
	else
		cardY = ns.RenderPlaces(g)
	end
	renderCard(t, q)
	F.trayCard:ClearAllPoints()
	F.trayCard:SetPoint("TOPLEFT", F.tray, "TOPLEFT", 0, -U(cardY))
	return top, L.TrayFoot() - top, cardY, 0
end

-- Draws the panel for the selected quest while the pane is open: on a chain it sits on the footer's foot, at least
-- Layout tray.h high; with no chain it runs from the map down. ChainRender.lua reads F.trayLift; a change outside a
-- pane render redraws the pane.
function ns.RenderTray()
	if not (F.tray and ns.DrawerIsOpen()) then
		return
	end
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	if not q then
		return
	end
	local chain = ns.SelectedChain()
	local ctx = F.mapCtx
	ctx = ctx and ctx.sel == S.sel and ctx or nil
	local obj = ctx and ctx.tray or nil
	local info = trayInfo(q, chain, ctx, obj)
	local t = Logic.Tray(q, chain, S.pick, info, obj)
	F.trayState = t.state
	F.trayModel = t
	local top, h, cardY, lift, seamY
	if chain then
		top, h, cardY, lift, seamY = chainCard(t, q, chain, info)
	else
		top, h, cardY, lift = placesCard(t, q, ctx)
	end
	ns.PlaceTray(top, h, cardY, seamY)
	for _, b in ipairs(F.trayIcons) do -- a hovered icon whose item changed shows the new item's tooltip
		if b:IsShown() and GameTooltip.IsOwned and GameTooltip:IsOwned(b) then
			b:GetScript("OnEnter")(b)
		end
	end
	if lift ~= F.trayLift then
		F.trayLift = lift
		if not F.inDrawerRender then
			ns.RenderDrawer()
		end
	end
end
