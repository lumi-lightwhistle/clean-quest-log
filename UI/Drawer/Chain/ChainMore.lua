-- Clean Quest Log: a step that opens many side quests (the user's pick "E1", 28 Dec 2026, docs/decisions/chain.md): the first few, then
-- "11 more" on a line of its own; a click opens them under it, another shuts them (S.panel.more). One pill for everyone of your party
-- on those shut in. Which are shut in: Logic.SidesShown (DrawerRules.lua); where the line goes: ChainRender.lua.
local _, ns = ...
local L = ns.Layout
local C = ns.C
local K = ns.DrawerKit

local U = ns.U
local SHUT = math.pi / 2 -- the arrow's art points down; a quarter turn: right

----------------------------------------
-- Its words and its click
----------------------------------------
local function words(row)
	ns.Ink(row.title, K.Lit(C.prizeSub, row.over and L.chainRow.lit or 1))
	return row.more.n .. " more"
end

local function turn(row)
	ns.TurnMore(row.more.under, not row.more.open)
end

-- Those under step `by` (its row) shown, or shut in; it stays so for the quest selected.
function ns.TurnMore(by, open)
	K.EndFold()
	ns.StopGlide("chain")
	ns.S.panel.more[by.id] = open
	ns.Redraw({ panel = true })
end

----------------------------------------
-- Making and filling one
----------------------------------------
function K.MakeMore(parent)
	local row = K.MakeRow(parent)
	row.words, row.click, row.who = words, turn, "On these quests"
	for i, key in ipairs({ "shade", "arrow" }) do
		local t = row:CreateTexture(nil, "ARTWORK", nil, i - 1)
		ns.Media(t, "FoldArrow")
		row[key] = t
	end
	row.shade:SetVertexColor(0, 0, 0, L.softBox.shadeA)
	ns.PaintVertex(row.arrow, C.foldChain)
	return row
end

-- m: a line of a plan's `more` { y, h, n, open, under }; pt: the party on those shut in, or nil. Returns where its words end.
function K.FillMore(row, m, pt)
	local V, R = L.chainFold, L.chainRow
	row.more = m
	for i, t in ipairs({ row.shade, row.arrow }) do
		t:SetSize(U(V.size), U(V.size))
		t:SetPoint("CENTER", row, "TOPLEFT", U(L.chainLine.x + L.chainSide.x), -U(R.mid + V.low) - (i == 1 and U(L.softBox.shade) or 0))
		t:SetRotation(m.open and 0 or SHUT)
	end
	return K.FillLine(row, m.y, L.wing.w, m.h, R.x + L.chainSide.x, pt)
end
