-- Clean Quest Log: how many of your party are on a quest: Clean Quest Tracker's pill in its Teal rim finish, a person and a number in
-- one colour whatever the count, every pill one width (docs/decisions/party.md). On the list's quests (UI/List/RowParty.lua), the chain's steps (UI/Drawer/Chain/ChainRows.lua)
-- and its line of finished ones (ChainFold.lua). Its tooltip names them, each with how
-- far they are. Who, and how far: Data/Party.lua. Sizes: L.party.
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

-- The pill's shape on `pill`: straight between its round ends, each half a disc; the outline round an end is a disc with a hole in it.
local function build(pill)
	local function solid(sub)
		local t = pill:CreateTexture(nil, "ARTWORK", nil, sub)
		t:SetColorTexture(1, 1, 1, 1)
		return t
	end
	pill.fill, pill.top, pill.foot, pill.ends = solid(0), solid(1), solid(1), {}
	for i = 1, 2 do
		local e = { side = i == 1 and 1 or -1, at = i == 1 and "TOPLEFT" or "TOPRIGHT" }
		for sub, key in ipairs({ "disc", "rim" }) do
			local t = ns.Free(pill:CreateTexture(nil, "ARTWORK", nil, sub - 1))
			ns.Media(t, "PillDisc")
			t:SetTexCoord((i - 1) / 2, i / 2, 0, 1)
			e[key] = t
		end
		e.hole = ns.Free(pill:CreateMaskTexture())
		e.hole:SetTexture(ns.MEDIA .. "PillHole", "CLAMP", "CLAMP")
		e.rim:AddMaskTexture(e.hole)
		pill.ends[i] = e
	end
	local lit = {}
	for i = 1, 3 do
		lit[i] = C.party[i] * L.party.lit
	end
	for t, c in pairs({ [pill.fill] = C.partyFill, [pill.top] = { lit, lit }, [pill.foot] = { C.partyRim, C.partyRim },
		[pill.ends[1].disc] = C.partyFill, [pill.ends[2].disc] = C.partyFill,
		[pill.ends[1].rim] = { lit, C.partyRim }, [pill.ends[2].rim] = { lit, C.partyRim } }) do
		ns.SetGradient(t, c[1], c[2])
	end
end

-- Laid out: its outline is whole pixels of the screen, so again when those are other ones.
local function lay(pill)
	if pill.px == ns.Pixel() then
		return
	end
	pill.px = ns.Pixel()
	local P = L.party
	local h, r, t = U(P.h), U(P.cap), U(ns.Thick(P.line))
	pill.fill:SetPoint("TOPLEFT", r, -t)
	pill.fill:SetPoint("BOTTOMRIGHT", -r, t)
	for edge, at in pairs({ [pill.top] = "TOP", [pill.foot] = "BOTTOM" }) do
		edge:SetPoint(at .. "LEFT", r, 0)
		edge:SetPoint(at .. "RIGHT", -r, 0)
		edge:SetHeight(t)
	end
	for _, e in ipairs(pill.ends) do
		e.disc:SetPoint(e.at, e.side * t, -t)
		e.disc:SetSize(r - t, h - 2 * t)
		e.rim:SetPoint(e.at)
		e.rim:SetSize(r, h)
		e.hole:SetPoint("CENTER", pill, e.side == 1 and "LEFT" or "RIGHT", e.side * r, 0)
		e.hole:SetSize(2 * (r - t) / P.hole, (h - 2 * t) / P.hole)
	end
end

-- A pill on `on`, hidden: its shape, the person and the number. A button: its clicks and hover are its owner's to set.
function ns.PartyPill(on)
	local P = L.party
	local pill = CreateFrame("Button", nil, on)
	pill:SetSize(U(ns.PartyPillW()), U(P.h))
	build(pill)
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

-- What the pill says: pt ({ who, size }) on quest `id` (nil: on more than one). Its number's ink on the middle of its room: a digit's
-- lies a little off its letter box's (L.party.off, drop).
function ns.SetPartyPill(pill, pt, id)
	local P = L.party
	local n = #pt.who
	pill.party, pill.quest = pt, id
	lay(pill)
	pill.label:SetText(tostring(n))
	pill.label:SetPoint("CENTER", pill, "LEFT",
		U(P.left + P.icon * P.ink + P.gap + P.num * P.font / 2 + (P.off[n] or 0) * P.font), -U(P.drop * P.font))
end

----------------------------------------
-- Who they are, and how far
----------------------------------------
local STEP = "   " -- a member's goals stand in from their name

-- The tooltip's lines for pill: { text, colour[, right, its colour] }, and all they say as one text.
local function lines(pill, title)
	local pt, dim, white = pill.party, C.trayLabel, C.xpWhite
	local out = { { title, C.gold } }
	local progress = pill.quest and ns.Party.Progress(pill.quest, pt.who)
	for k, m in ipairs(pt.who) do
		local cc = m.file and RAID_CLASS_COLORS[m.file]
		out[#out + 1] = { m.name, cc and { cc.r, cc.g, cc.b } or white, m.class or "", dim }
		local goals = progress and progress[k]
		if goals and goals.ready then
			out[#out + 1] = { STEP .. "Ready to turn in", C.done }
		elseif goals then
			for _, g in ipairs(goals) do
				out[#out + 1] = { STEP .. g.text, g.done and C.done or white }
			end
		elseif progress then
			out[#out + 1] = { STEP .. "Progress shows when they're nearby", dim }
		end
	end
	local group = IsInRaid() and "group" or "party"
	out[#out + 1] = { #pt.who >= pt.size and "The whole " .. group or #pt.who .. " of " .. pt.size .. " in your " .. group, dim }
	local said = {}
	for i, l in ipairs(out) do
		said[i] = l[1] .. (l[2] == C.done and "+" or "") .. (l[3] or "")
	end
	return out, table.concat(said, "\n")
end

local open -- the pill whose tooltip was last shown: { pill, title, said }

-- The tooltip over `pill`: `title`, each member in their class's colour with the class, under each their goals of its quest (the
-- user's pick 28 Dec 2026, docs/decisions/party.md), then how many of the group.
function ns.PartyTip(pill, title)
	local all, said = lines(pill, title)
	open = { pill = pill, title = title, said = said }
	GameTooltip:SetOwner(pill, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	for _, l in ipairs(all) do
		local a, b = l[2], l[4]
		if b then
			GameTooltip:AddDoubleLine(l[1], l[3], a[1], a[2], a[3], b[1], b[2], b[3])
		else
			GameTooltip:AddLine(l[1], a[1], a[2], a[3])
		end
	end
	GameTooltip:Show()
end

-- Once a second (App/Lifecycle.lua): a member's goal ticked up under a still pointer. Drawn again only when it says something else.
function ns.CheckPartyTip()
	if not open then
		return
	elseif not (GameTooltip:IsOwned(open.pill) and open.pill:IsVisible()) then
		open = nil
	elseif select(2, lines(open.pill, open.title)) ~= open.said then
		ns.PartyTip(open.pill, open.title)
	end
end
