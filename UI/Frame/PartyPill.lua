-- Clean Quest Log: how many of your party are on a quest: Clean Quest Tracker's pill, a person and a number in one colour
-- whatever the count, every pill one width (round 43-party-count, 17 Dec 2026; as narrow as it reads since round 49, 23 Dec
-- 2026: docs/decisions/party.md). On the list's quests (UI/List/RowParty.lua), the chain's steps (UI/Drawer/Chain/ChainRows.lua)
-- and its line of finished ones (ChainFold.lua). Its tooltip names them. Who: Data/Party.lua. Sizes: L.party.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local U = ns.U

----------------------------------------
-- The pill
----------------------------------------
-- The pill's width (units): the air at its left, the person, the air between, the widest number's room, the air at its right.
function ns.PartyPillW()
	local P = L.party
	return P.left + P.icon * P.ink + P.gap + P.num * P.font + P.right
end

-- A pill on `on`, hidden: its fill and edge each three pieces (round ends `cap` of its height, a stretched middle), the person and
-- the number. A button: its clicks and hover are its owner's to set.
function ns.PartyPill(on)
	local P = L.party
	local pill = CreateFrame("Button", nil, on)
	pill:SetSize(U(ns.PartyPillW()), U(P.h))
	local capW = U(P.cap * P.h)
	for i, name in ipairs({ "BadgePill", "BadgePillEdge" }) do
		local a = i == 1 and P.fill or P.edge
		local l, m, r = pill:CreateTexture(nil, "ARTWORK", nil, i - 1), pill:CreateTexture(nil, "ARTWORK", nil, i - 1),
			pill:CreateTexture(nil, "ARTWORK", nil, i - 1)
		for _, t in ipairs({ l, m, r }) do
			ns.Media(t, name)
			t:SetVertexColor(C.party[1], C.party[2], C.party[3], a)
		end
		l:SetTexCoord(0, P.cap, 0, 1)
		l:SetPoint("TOPLEFT")
		l:SetPoint("BOTTOMLEFT")
		l:SetWidth(capW)
		r:SetTexCoord(1 - P.cap, 1, 0, 1)
		r:SetPoint("TOPRIGHT")
		r:SetPoint("BOTTOMRIGHT")
		r:SetWidth(capW)
		m:SetTexCoord(P.cap, 1 - P.cap, 0, 1)
		m:SetPoint("TOPLEFT", l, "TOPRIGHT")
		m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
	end
	pill.icon = pill:CreateTexture(nil, "ARTWORK", nil, 2)
	ns.Media(pill.icon, "PartyIcon") -- Clean Quest Tracker's
	pill.icon:SetSize(U(P.icon), U(P.icon))
	pill.icon:SetVertexColor(C.party[1], C.party[2], C.party[3], 1)
	pill.icon:SetPoint("LEFT", pill, "LEFT", U(P.left - P.icon * (1 - P.ink) / 2), 0)
	pill.label = ns.Text(pill, P.font, C.partyText)
	pill.label:SetJustifyH("CENTER")
	pill:Hide()
	return pill
end

-- The pill's number, its ink on the middle of its room: a digit's lies a little off its letter box's (L.party.off).
function ns.SetPartyPill(pill, n)
	local P = L.party
	pill.label:SetText(tostring(n))
	pill.label:SetPoint("CENTER", pill, "LEFT",
		U(P.left + P.icon * P.ink + P.gap + P.num * P.font / 2 + (P.off[n] or 0) * P.font), 0)
end

----------------------------------------
-- Who they are
----------------------------------------
-- The tooltip over `on`: `title`, each of pt's ({ who, size }) in their class's colour with the class, then how many of the group.
function ns.PartyTip(on, title, pt)
	GameTooltip:SetOwner(on, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(title, C.gold[1], C.gold[2], C.gold[3])
	local d = C.trayLabel
	for _, m in ipairs(pt.who) do
		local cc = m.file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.file]
		GameTooltip:AddDoubleLine(m.name, m.class or "", cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1, d[1], d[2],
			d[3])
	end
	local group = IsInRaid and IsInRaid() and "group" or "party"
	GameTooltip:AddLine(#pt.who >= pt.size and ("The whole " .. group) or (#pt.who .. " of " .. pt.size .. " in your "
		.. group), d[1], d[2], d[3])
	GameTooltip:Show()
end
