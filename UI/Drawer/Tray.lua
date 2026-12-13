-- Clean Quest Log: the selection panel (the design round's P3 "Card", picked 12 Dec 2026: ..\CQL-session-prompts\
-- 18-test-and-polish\design-round\site\dr.js P3() and panel()). It replaced build 2's rewards tray and build 3's
-- "Where to go": at the foot of the chain pane, on the frame plate, a caps badge, the title in Morpheus, "who ·
-- where", the dungeon chip, a rule, "... gives" with the game's XP icon and a white number, the
-- items as item buttons (quality borders, "or" between choose-one items, the game's tooltips), money and reputation;
-- a picked step's objective under "who · where" and an objective's "Then turn in to ..." ("Leads to" went on 12 Dec
-- 2026: the chain's rows say it). What it says comes from Logic.Tray and where its lines go from Logic.TrayLayout
-- (UI/Drawer/DrawerRules.lua): the chain's rewards, a picked step, a picked objective (a map pin), the turn-in or
-- the quest itself. On a chain it is 133 high on the footer's foot, a seam above it (UI/Frame/Sections.lua); with no
-- chain it runs up to the map and the quest's objectives lead it (UI/Drawer/Places.lua).
local _, ns = ...
local L = ns.Layout
local C = ns.C
local F = ns.F
local Logic = ns.Logic
local K = ns.DrawerKit -- created in UI/Drawer/DrawerFrame.lua

local XP_ICON = "Interface\\Icons\\XP_Icon"

local U = ns.U

------------------------------------------------------------------------------------------------------------------------
-- The quest's place: the instance a dungeon quest is inside
------------------------------------------------------------------------------------------------------------------------
-- The instance a dungeon quest is inside: the first objective Questie places inside one, else the quest's zone.
local function insideOf(ctx)
	for _, o in ipairs(ctx and ctx.pl and ctx.pl.objs or {}) do
		if o.why == "inside" and o.z then
			return ns.Questie.ZoneName(o.z)
		end
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------------
-- Building: the panel and its card (the badge, title, lines, bar, chips, rule, items: UI/Drawer/DrawerFrame.lua's kit)
------------------------------------------------------------------------------------------------------------------------
function ns.BuildTray()
	local T = L.tray
	local tray = CreateFrame("Frame", nil, F.drawerBody)
	F.tray = tray
	ns.PlaceBox(tray, ns.frame, T)
	tray:EnableMouse(true)
	tray:SetClipsChildren(true)
	F.trayPlate, F.trayShade = ns.PlateSection(tray, T.w, T.h)
	ns.BuildPlaces(tray) -- UI/Drawer/Places.lua: the objectives that lead it with no chain
	local card = CreateFrame("Frame", nil, tray)
	F.trayCard = card
	card:SetPoint("TOPLEFT", tray, "TOPLEFT", 0, 0)
	card:SetSize(U(T.w), U(T.h))
	F.trayText = {}
	for _, key in ipairs({ "badge", "status", "title", "count", "sub", "obj", "label", "xp", "money", "rep",
		"plain", "after", "level", "fromKey", "from", "fromZone", "toKey", "to", "toZone", "goal", "goalN", "party" }) do
		F.trayText[key] = ns.Text(card, T.sub.font, C.trayText)
	end
	F.trayText.obj:SetWordWrap(true) -- a picked step's objective wraps, to at most Layout tray.obj.lines
	F.trayText.obj:SetMaxLines(T.obj.lines)
	F.trayMeasure = ns.Text(card, T.obj.font, C.trayText) -- the next card's objective, measured before it is drawn
	F.trayMeasure:SetWordWrap(true)
	F.trayMeasure:SetMaxLines(T.obj.lines)
	F.trayMeasure:SetPoint("TOPLEFT")
	F.trayMeasure:SetAlpha(0)
	for _, key in ipairs({ "status", "count", "xp", "money", "rep", "goalN", "level", "party" }) do
		F.trayText[key]:SetJustifyH("RIGHT")
	end
	K.MakeTrayParty(card) -- UI/Drawer/TrayItems.lua: a picked step's party count and its hover box
	F.trayRepLines = {}
	F.trayXPIcon = card:CreateTexture(nil, "ARTWORK")
	F.trayXPIcon:SetTexture(XP_ICON)
	F.trayRule = K.MakeRule(card)
	F.trayChips = {}
	F.trayIcons = {}
	F.trayItemDiv = ns.Solid(card, "ARTWORK", C.mapLine[1], C.mapLine[2], C.mapLine[3], L.tray.item.div.a)
	K.BuildTabs(card) -- UI/Drawer/TrayTabs.lua: the chain's tabs (13 Dec 2026), on the card so the motion fades them
end

------------------------------------------------------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------------------------------------------------------
-- A colour key from Logic.Tray: "ice" reads C.ice, "trayTitle.done" reads C.trayTitle.done.
local function colour(key)
	local a, b = key:match("^(%w+)%.(%w+)$")
	local c = a and C[a] and C[a][b] or C[key]
	return c or C.trayText
end

-- The game's difficulty colour for a quest level (as the list's titles).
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

-- One font string at a line: its size (and family), colour and text, its top at the line's top moved down so a
-- smaller font shares the line's baseline (rowFont: the line's largest). Right-justified ones end at `right`
-- (units), the others start at `left`; `room` cuts the text short. Returns its width.
local function put(fs, text, size, c, top, rowFont, left, right, room, family)
	if not text or text == "" then
		fs:Hide()
		return 0
	end
	ns.SetFontSize(fs, size, family)
	fs:SetTextColor(c[1], c[2], c[3])
	fs:ClearAllPoints()
	local y = top + (rowFont - size) * L.tray.base
	local w = K.Fit(fs, text, room or 9999)
	if right then
		fs:SetPoint("TOPRIGHT", F.trayCard, "TOPLEFT", U(right), -U(y))
	else
		fs:SetPoint("TOPLEFT", F.trayCard, "TOPLEFT", U(left), -U(y))
	end
	fs:Show()
	return w
end

K.TrayPut = put -- for UI/Drawer/TrayItems.lua's party count

-- The reputations after the first: a line each (pool F.trayRepLines, made as needed).
local function repLine(i)
	local pool = F.trayRepLines
	local fs = pool[i]
	if not fs then
		fs = ns.Text(F.trayCard, L.tray.item.font, C.trayRep)
		pool[i] = fs
	end
	return fs
end

-- A picked step's "From" and "Hand in to" side by side from `top`: a caps label, the name, its zone (cut to a column).
-- With no From (Questie knows no giver) "Hand in to" takes the left column, no gap beside it (the user, 13 Dec 2026).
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

-- Your progress on a picked step in your log: the goal and its count at the right, or "Ready to turn in" in green.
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

-- A picked step's objective, its label ("Objective", or "Do" for one cut short) in the label colour before its words,
-- wrapped to `room`: sets the text and returns how many lines it takes (1 to Layout tray.obj.lines), or nil with none.
local function measureObj(fs, text, room, label)
	local O = L.tray.obj
	if not text then
		fs:Hide()
		return nil
	end
	local c = C.trayLabel
	ns.SetFontSize(fs, O.font)
	fs:SetTextColor(C.trayText[1], C.trayText[2], C.trayText[3])
	fs:SetWidth(U(room))
	fs:SetText(("|cff%02x%02x%02x%s|r  %s"):format(c[1] * 255, c[2] * 255, c[3] * 255, label or "Objective", text))
	local lh = fs.GetLineHeight and fs:GetLineHeight() or 0
	local n = math.max(lh > 0 and math.floor(fs:GetStringHeight() / lh + 0.5) or 1, fs:GetNumLines())
	return math.max(1, math.min(O.lines, n))
end

-- The height model t's lines need, measured before it is drawn (the motion draws it later: UI/Drawer/TrayMotion.lua).
-- The chain's tabs are always Layout tray.h.
local function cardHeight(t)
	local T = L.tray
	if t.state == "chain" then
		return T.h
	end
	t.objLines = measureObj(F.trayMeasure, t.objText, T.w - T.padR - T.padL, t.objLabel)
	return Logic.TrayLayout(t, T).h
end

-- The card for model t (Logic.Tray); its lines from Logic.TrayLayout. Returns the height its lines need. The chain's
-- state (a chain, nothing picked) is the tabs instead (the chain overview round, 13 Dec 2026: UI/Drawer/TrayTabs.lua;
-- rw: the chain's rewards).
local function renderCard(t, q, chain, rw)
	local T = L.tray
	if t.state == "chain" and chain then
		K.HideCard()
		K.RenderTabs(chain, q, rw)
		return T.h
	end
	K.HideTabs()
	local fs = F.trayText
	local right = T.w - T.padR
	local room = right - T.padL
	t.objLines = measureObj(fs.obj, t.objText, room, t.objLabel)
	local p = Logic.TrayLayout(t, T)
	-- the badge, the status at the right (a picked step: its level, in its difficulty colour)
	local B, xr = T.badge, right - K.TrayClose(ns.S.pick or ns.S.obj, p.badge, right) -- a pick's X, then the status
	local rowFont = (t.status or t.level) and math.max(B.font, B.status) or B.font
	local sw = t.status and put(fs.status, t.status[1], B.status, colour(t.status[2]), p.badge, rowFont, nil, xr)
		or put(fs.status, nil)
	sw = sw + put(fs.level, t.level and t.level[1], B.status, t.level and diffColour(t.level[2]) or C.trayText,
		p.badge, rowFont, nil, xr) + right - xr
	sw = sw + K.TrayParty(t.party, p.badge, rowFont, right - sw - (sw > 0 and T.party.before or 0))
	put(fs.badge, t.badge:upper(), B.font, C.traySub, p.badge, rowFont, T.padL, nil, room - sw - (sw > 0 and 6 or 0))
	-- the title (Morpheus), an objective's count at the right
	local Ti = T.title
	local size = #t.title[1] > Ti.long and Ti.small or Ti.font
	rowFont = t.count and math.max(size, Ti.count) or size
	local cw = put(fs.count, t.count, Ti.count, C.trayText, p.title, rowFont, nil, right)
	local tc = t.title[2] == "diff" and diffColour(q and q.level) or colour(t.title[2])
	put(fs.title, t.title[1], size, tc, p.title, rowFont, T.padL, nil, room - cw - (cw > 0 and 6 or 0), ns.MORPHEUS)
	-- who · where; a picked step's From | Hand in to
	put(fs.sub, t.sub and t.sub[1], T.sub.font, t.sub and colour(t.sub[2]) or C.traySub, p.sub or 0, T.sub.font, T.padL,
		nil, room)
	renderCols(t.cols, p.cols)
	-- a picked step's objective (measured above)
	if p.obj then
		fs.obj:ClearAllPoints()
		fs.obj:SetPoint("TOPLEFT", F.trayCard, "TOPLEFT", U(T.padL), -U(p.obj))
		fs.obj:Show()
	end
	-- your progress on a picked step (no bar under it, nor under an objective's count: the user, 13 Dec 2026)
	renderGoal(t.goal, p.goal)
	K.TrayChips(p.chips and t.chips or {}, p.chips)
	K.SetRule(F.trayRule, F.trayCard, T.padL, p.rule, room, T.rule.h)
	-- "... gives", the XP icon and its white number at the right
	local G = T.gives
	rowFont = t.xp and math.max(G.font, G.xp) or G.font
	local xw = put(fs.xp, t.xp and Logic.Fmt(t.xp), G.xp, C.xpWhite, p.gives, rowFont, nil, right)
	if t.xp then
		ns.Place(F.trayXPIcon, F.trayCard, right - xw - G.iconGap - G.icon, p.gives + (rowFont - G.xp) * T.base,
			G.icon, G.icon)
		F.trayXPIcon:Show()
	else
		F.trayXPIcon:Hide()
	end
	local xr = t.xp and xw + G.iconGap + G.icon + 6 or 0
	put(fs.label, t.label, G.font, C.trayLabel, p.gives, rowFont, T.padL, nil, room - xr)
	-- the items, money and reputation right of them; or money and reputation on one line
	local I = T.item
	local money = t.money and ns.MoneyText(t.money)
	local reps = t.reps or {}
	local more = 0 -- reputation lines past the first
	if p.items then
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
			local fs2 = repLine(i - 1)
			fs2:SetJustifyH("RIGHT")
			put(fs2, reps[i], I.font, C.trayRep, y, I.font, nil, right, free)
		end
		more = math.max(0, #reps - 1)
		put(fs.plain, nil)
	else
		K.TrayItems({}, {}, 0)
		put(fs.money, nil)
		put(fs.rep, nil)
		local parts = {}
		if money then
			parts[#parts + 1] = money
		end
		if reps[1] then
			local c = C.trayRep
			parts[#parts + 1] = ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, reps[1])
		end
		local dot = ("|cff%02x%02x%02x  \194\183  |r"):format(C.trayLabel[1] * 255, C.trayLabel[2] * 255,
			C.trayLabel[3] * 255)
		put(fs.plain, p.plain and table.concat(parts, dot), T.plain.font, C.trayText, p.plain or 0, T.plain.font,
			T.padL, nil, room)
		for i = 2, p.plain and #reps or 0 do
			local fs2 = repLine(i - 1)
			fs2:SetJustifyH("LEFT")
			put(fs2, reps[i], T.plain.font, C.trayRep, p.plain + (i - 1) * T.plain.adv, T.plain.font, T.padL, nil, room)
		end
		more = p.plain and math.max(0, #reps - 1) or 0
	end
	for i = more + 1, #F.trayRepLines do
		F.trayRepLines[i]:Hide()
	end
	-- an objective's "Then turn in to ..."
	local A = T.after
	put(fs.after, t.after and t.after.text, A.font, t.after and colour(t.after.colour) or C.traySub, p.after or 0,
		A.font, T.padL, nil, room)
	return p.h
end

-- Draws the panel for the selected quest (only while the pane is open): its model, its box (on a chain: on the
-- footer's foot, as high as its lines need, at least Layout tray.h; with no chain: from the map down, the objectives
-- first), its plate and seam. The chain's scroll area ends at its seam (ChainRender.lua reads F.trayLift); when that
-- changes outside a pane render, the pane is drawn again.
function ns.RenderTray()
	if not (F.tray and ns.DrawerIsOpen()) then
		return
	end
	local M, S = ns.M, ns.S
	local q = M and S.sel and M.byId[S.sel]
	if not q then
		return
	end
	local T, Sec, W, H = L.tray, L.sec, L.wing, L.head
	local chain = ns.SelectedChain()
	local ctx = F.mapCtx
	ctx = ctx and ctx.sel == S.sel and ctx or nil
	local Q = ns.Questie
	local obj = ctx and ctx.tray or nil
	local info = { turnin = Q.Turnin(q.id), inside = insideOf(ctx) }
	if chain then
		info.rewards = Logic.ChainRewards(chain, Q.RepOf, Q.PanelItems)
		local r = S.pick and chain.rows[S.pick]
		info.step = r and M.byId[r.id] or nil -- a picked step in your log: your progress on it
	end
	local pr = chain and S.pick and chain.rows[S.pick]
	if pr then -- the picked step's own items; the other members on it (Data/Party.lua)
		info.stepItems = Q.PanelItems(pr.id)
		local who, size = ns.Party.Who(pr)
		info.party = #who > 0 and { who = who, size = size } or nil
	end
	if not chain or (not (S.pick and chain.rows[S.pick]) and obj ~= nil) then -- the quest's own rewards: read only
		info.quest = Q.QuestRewards(q.id) -- when shown (the objective, the turn-in, a quest with no chain)
	end
	local t = Logic.Tray(q, chain, S.pick, info, obj)
	F.trayState = t.state
	F.trayModel = t
	local top, h, cardY, lift, seamY
	if chain then -- what it shows changing glides it to its new height (UI/Drawer/TrayMotion.lua)
		ns.HidePlaces()
		cardY = 0
		local want = math.max(T.h, cardHeight(t))
		h = ns.TrayMotion(S.sel .. ":" .. tostring(S.pick) .. ":" .. tostring(S.obj), want, function()
			renderCard(t, q, chain, info.rewards)
		end)
		top = Sec.b0 - h
		seamY = top - T.seam
		lift = (W.y + W.h) - (Sec.b0 - want - T.seam)
	else
		ns.TrayMotion(nil)
		local e = ns.Snapshot.Details.Get(q.id)
		top = W.y + H.cap + H.line + (F.mapH or 0)
		h = Sec.b0 - top
		local g = Logic.TrayGoals(q.goals, e and e.obj)
		for _, o in ipairs(ctx and ctx.pl and ctx.pl.objs or {}) do -- each goal's place: a row's click picks it
			local r = o.gi and g.rows[o.gi]
			if r then
				r.key, r.z = o.i, o.z
			end
		end
		if g.total == 0 and (g.text or "") == "" then -- nothing to lead with: the card alone
			ns.HidePlaces()
			cardY = 0
		else
			cardY = ns.RenderPlaces(g)
		end
		renderCard(t, q)
		lift = 0
	end
	if not chain then
		F.trayCard:ClearAllPoints()
		F.trayCard:SetPoint("TOPLEFT", F.tray, "TOPLEFT", 0, -U(cardY))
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
